// Native macOS HTTP/HTTPS client:
// - Plain `http://` (local Sonos speakers on port 1400) uses a minimal POSIX TCP HTTP/1.1
//   keep-alive client with zero Objective-C / CFNetwork / Skywalk overhead.
// - `https://` (Apple Music, TuneIn, HTTPS artwork) lazily initializes an ephemeral
//   NSURLSession with full macOS system TLS certificate verification (no trust bypasses).
#import <Foundation/Foundation.h>
#import <Security/Security.h>
#include <arpa/inet.h>
#include <errno.h>
#include <netdb.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <poll.h>
#include <pthread.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <unistd.h>

typedef struct {
    uint8_t *data;
    uint64_t len;
} NetBuf;

// Small keep-alive pool for LAN HTTP/1.1 speakers.
enum { POOL_CAP = 6 };
typedef struct {
    int fd;
    uint16_t port;
    char host[64];
} PoolSlot;

static pthread_mutex_t pool_mu = PTHREAD_MUTEX_INITIALIZER;
static PoolSlot pool[POOL_CAP];
static bool pool_inited = false;

static void pool_init_locked(void) {
    if (pool_inited) return;
    for (int i = 0; i < POOL_CAP; i++) pool[i].fd = -1;
    pool_inited = true;
}

static int pool_take(const char *host, uint16_t port) {
    pthread_mutex_lock(&pool_mu);
    pool_init_locked();
    int fd = -1;
    for (int i = 0; i < POOL_CAP; i++) {
        if (pool[i].fd >= 0 && pool[i].port == port && strcmp(pool[i].host, host) == 0) {
            fd = pool[i].fd;
            pool[i].fd = -1;
            pool[i].host[0] = '\0';
            break;
        }
    }
    pthread_mutex_unlock(&pool_mu);
    return fd;
}

static void pool_put(const char *host, uint16_t port, int fd) {
    if (fd < 0 || strlen(host) >= sizeof(pool[0].host)) {
        if (fd >= 0) close(fd);
        return;
    }
    pthread_mutex_lock(&pool_mu);
    pool_init_locked();
    int slot = -1;
    for (int i = 0; i < POOL_CAP; i++) {
        if (pool[i].fd < 0) { slot = i; break; }
    }
    if (slot < 0) {
        close(pool[0].fd);
        slot = 0;
    }
    pool[slot].fd = fd;
    pool[slot].port = port;
    strlcpy(pool[slot].host, host, sizeof(pool[slot].host));
    pthread_mutex_unlock(&pool_mu);
}

static int connect_tcp(const char *host, uint16_t port, uint64_t timeout_ms) {
    struct sockaddr_in sin;
    memset(&sin, 0, sizeof sin);
    sin.sin_family = AF_INET;
    sin.sin_port = htons(port);
    if (inet_pton(AF_INET, host, &sin.sin_addr) != 1) return -1;

    int fd = socket(AF_INET, SOCK_STREAM, 0);
    if (fd < 0) return -1;
    int one = 1;
    setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &one, sizeof one);
    setsockopt(fd, IPPROTO_TCP, TCP_NODELAY, &one, sizeof one);

    // Non-blocking connect with bounded timeout.
    int flags = fcntl(fd, F_GETFL, 0);
    if (flags >= 0) fcntl(fd, F_SETFL, flags | O_NONBLOCK);
    int rc = connect(fd, (struct sockaddr *)&sin, sizeof sin);
    if (rc < 0 && errno != EINPROGRESS) { close(fd); return -1; }
    if (rc < 0) {
        struct pollfd pfd = { .fd = fd, .events = POLLOUT };
        int wait = (int)(timeout_ms > 2000 ? 2000 : (timeout_ms > 0 ? timeout_ms : 2000));
        if (poll(&pfd, 1, wait) <= 0) { close(fd); return -1; }
        int err = 0;
        socklen_t elen = sizeof err;
        if (getsockopt(fd, SOL_SOCKET, SO_ERROR, &err, &elen) < 0 || err != 0) { close(fd); return -1; }
    }
    if (flags >= 0) fcntl(fd, F_SETFL, flags);

    uint64_t io_ms = timeout_ms > 0 ? timeout_ms : 8000;
    struct timeval tv = { .tv_sec = (time_t)(io_ms / 1000), .tv_usec = (suseconds_t)((io_ms % 1000) * 1000) };
    setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof tv);
    setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &tv, sizeof tv);
    return fd;
}

static bool write_all(int fd, const uint8_t *p, size_t n) {
    while (n > 0) {
        ssize_t w = send(fd, p, n, 0);
        if (w < 0) {
            if (errno == EINTR) continue;
            return false;
        }
        p += (size_t)w;
        n -= (size_t)w;
    }
    return true;
}

typedef struct {
    uint8_t *buf;
    size_t len;
    size_t cap;
} DynBuf;

static bool db_grow(DynBuf *b, size_t extra, uint64_t max_bytes) {
    size_t need = b->len + extra;
    if (max_bytes > 0 && need > max_bytes) return false;
    if (need <= b->cap) return true;
    size_t ncap = b->cap ? b->cap : 4096;
    while (ncap < need) ncap *= 2;
    if (max_bytes > 0 && ncap > max_bytes) ncap = (size_t)max_bytes;
    uint8_t *p = (uint8_t *)realloc(b->buf, ncap);
    if (!p) return false;
    b->buf = p;
    b->cap = ncap;
    return true;
}

static bool db_append(DynBuf *b, const void *src, size_t n, uint64_t max_bytes) {
    if (n == 0) return true;
    if (!db_grow(b, n, max_bytes)) return false;
    memcpy(b->buf + b->len, src, n);
    b->len += n;
    return true;
}

// Fast HTTP/1.1 client for plain `http://<ipv4>[:port]/path`.
// Returns 1 if handled (results written to out_status/out_len/out_handle), 0 to fall back to NSURLSession.
static int try_http1_lan(
    const uint8_t *method, uint64_t method_n,
    const uint8_t *url_p, uint64_t url_n,
    const uint8_t *headers_p, uint64_t headers_n,
    const uint8_t *body_p, uint64_t body_n,
    uint64_t timeout_ms, uint64_t max_bytes,
    uint32_t *out_status, uint64_t *out_len, uint64_t *out_handle
) {
    if (url_n < 8 || memcmp(url_p, "http://", 7) != 0) return 0;
    const uint8_t *hp = url_p + 7;
    const uint8_t *end = url_p + url_n;
    const uint8_t *slash = hp;
    while (slash < end && *slash != '/') slash++;
    const uint8_t *colon = hp;
    while (colon < slash && *colon != ':') colon++;

    size_t host_n = (size_t)(colon - hp);
    if (host_n == 0 || host_n >= 64) return 0;
    char host[64];
    memcpy(host, hp, host_n);
    host[host_n] = '\0';

    // Only handle numeric IPv4 directly; hostnames fall back to NSURLSession/DNS.
    struct in_addr addr;
    if (inet_pton(AF_INET, host, &addr) != 1) return 0;

    uint16_t port = 80;
    if (colon < slash) {
        unsigned long p = 0;
        for (const uint8_t *c = colon + 1; c < slash; c++) {
            if (*c < '0' || *c > '9') return 0;
            p = p * 10 + (unsigned long)(*c - '0');
            if (p > 65535) return 0;
        }
        if (p == 0) return 0;
        port = (uint16_t)p;
    }

    // Build request head.
    DynBuf req = { 0 };
    char host_hdr[96];
    int host_hdr_n = port == 80
        ? snprintf(host_hdr, sizeof host_hdr, "%s", host)
        : snprintf(host_hdr, sizeof host_hdr, "%s:%u", host, (unsigned)port);
    db_append(&req, method, (size_t)method_n, 0);
    db_append(&req, " ", 1, 0);
    if (slash < end) db_append(&req, slash, (size_t)(end - slash), 0);
    else db_append(&req, "/", 1, 0);
    db_append(&req, " HTTP/1.1\r\nHost: ", 17, 0);
    db_append(&req, host_hdr, (size_t)host_hdr_n, 0);
    db_append(&req, "\r\nConnection: keep-alive\r\n", 26, 0);
    if (body_n > 0) {
        char cl[48];
        int cl_n = snprintf(cl, sizeof cl, "Content-Length: %llu\r\n", (unsigned long long)body_n);
        db_append(&req, cl, (size_t)cl_n, 0);
    }
    uint64_t pos = 0;
    while (headers_p && pos < headers_n) {
        uint64_t nl = pos;
        while (nl < headers_n && headers_p[nl] != '\n') nl++;
        uint64_t tab = pos;
        while (tab < nl && headers_p[tab] != '\t') tab++;
        if (tab > pos && tab < nl) {
            db_append(&req, headers_p + pos, (size_t)(tab - pos), 0);
            db_append(&req, ": ", 2, 0);
            db_append(&req, headers_p + tab + 1, (size_t)(nl - tab - 1), 0);
            db_append(&req, "\r\n", 2, 0);
        }
        pos = nl + 1;
    }
    db_append(&req, "\r\n", 2, 0);
    if (body_p && body_n > 0) db_append(&req, body_p, (size_t)body_n, 0);

    for (int attempt = 0; attempt < 2; attempt++) {
        bool reused = false;
        int fd = (attempt == 0) ? pool_take(host, port) : -1;
        if (fd >= 0) reused = true;
        else fd = connect_tcp(host, port, timeout_ms);
        if (fd < 0) {
            free(req.buf);
            *out_status = 0;
            return 1;
        }
        if (!write_all(fd, req.buf, req.len)) {
            close(fd);
            if (reused) continue;
            free(req.buf);
            *out_status = 0;
            return 1;
        }

        // Read response headers.
        DynBuf raw = { 0 };
        size_t hdr_end = 0;
        uint8_t tmp[8192];
        bool ok = true;
        bool late = false;
        while (hdr_end == 0) {
            ssize_t r = recv(fd, tmp, sizeof tmp, 0);
            if (r <= 0) {
                if (r < 0 && errno == EINTR) continue;
                late = r < 0 && (errno == EAGAIN || errno == EWOULDBLOCK);
                ok = false;
                break;
            }
            if (!db_append(&raw, tmp, (size_t)r, 65536 + (max_bytes ? max_bytes : 16777216u))) {
                ok = false;
                break;
            }
            for (size_t i = 0; i + 3 < raw.len; i++) {
                if (raw.buf[i] == '\r' && raw.buf[i + 1] == '\n' && raw.buf[i + 2] == '\r' && raw.buf[i + 3] == '\n') {
                    hdr_end = i + 4;
                    break;
                }
            }
            if (raw.len > 65536 && hdr_end == 0) { ok = false; break; }
        }
        if (!ok || hdr_end < 12) {
            free(raw.buf);
            close(fd);
            // Only a connection the player had closed is tried again. After a timeout the player may
            // still carry out the command, and it must not get it twice.
            if (reused && raw.len == 0 && !late) continue;
            free(req.buf);
            *out_status = late ? 2 : 0;
            return 1;
        }

        // Parse status line `HTTP/1.x NNN ...`.
        uint32_t status = 0;
        const char *sp = memchr(raw.buf, ' ', hdr_end);
        if (sp && (size_t)(sp - (const char *)raw.buf) + 4 <= hdr_end) {
            status = (uint32_t)strtoul(sp + 1, NULL, 10);
        }
        if (status < 100 || status > 599) {
            free(raw.buf);
            close(fd);
            free(req.buf);
            *out_status = 0;
            return 1;
        }

        // Redirects fall back to NSURLSession.
        if (status == 301 || status == 302 || status == 303 || status == 307 || status == 308) {
            free(raw.buf);
            close(fd);
            free(req.buf);
            return 0;
        }

        bool chunked = false;
        bool has_cl = false;
        bool conn_close = false;
        uint64_t content_len = 0;
        // Scan headers line by line.
        size_t lp = 0;
        while (lp < hdr_end) {
            size_t le = lp;
            while (le + 1 < hdr_end && !(raw.buf[le] == '\r' && raw.buf[le + 1] == '\n')) le++;
            if (le > lp) {
                size_t ll = le - lp;
                const char *line = (const char *)(raw.buf + lp);
                if (ll > 15 && strncasecmp(line, "Content-Length:", 15) == 0) {
                    const char *v = line + 15;
                    while (v < line + ll && (*v == ' ' || *v == '\t')) v++;
                    content_len = strtoull(v, NULL, 10);
                    has_cl = true;
                } else if (ll > 18 && strncasecmp(line, "Transfer-Encoding:", 18) == 0) {
                    for (size_t k = 18; k + 7 <= ll; k++) {
                        if (strncasecmp(line + k, "chunked", 7) == 0) chunked = true;
                    }
                } else if (ll > 11 && strncasecmp(line, "Connection:", 11) == 0) {
                    for (size_t k = 11; k + 5 <= ll; k++) {
                        if (strncasecmp(line + k, "close", 5) == 0) conn_close = true;
                    }
                }
            }
            lp = le + 2;
        }

        DynBuf body = { 0 };
        bool too_large = false;
        bool body_ok = true;
        uint64_t cap_lim = max_bytes > 0 ? max_bytes : 16777216u;

        if (chunked) {
            // Decode chunked transfer encoding.
            size_t cur = hdr_end;
            for (;;) {
                // Find CRLF terminating chunk size line.
                size_t crlf = 0;
                for (;;) {
                    for (size_t i = cur; i + 1 < raw.len; i++) {
                        if (raw.buf[i] == '\r' && raw.buf[i + 1] == '\n') { crlf = i; break; }
                    }
                    if (crlf > 0) break;
                    ssize_t r = recv(fd, tmp, sizeof tmp, 0);
                    if (r <= 0) { if (r < 0 && errno == EINTR) continue; body_ok = false; break; }
                    if (!db_append(&raw, tmp, (size_t)r, 65536 + cap_lim + 65536)) { too_large = true; body_ok = false; break; }
                }
                if (!body_ok) break;
                char hexbuf[32];
                size_t hl = crlf - cur;
                if (hl >= sizeof hexbuf) hl = sizeof hexbuf - 1;
                memcpy(hexbuf, raw.buf + cur, hl);
                hexbuf[hl] = '\0';
                uint64_t csz = strtoull(hexbuf, NULL, 16);
                cur = crlf + 2;
                if (csz == 0) {
                    // Consume trailing CRLF (or trailers ending in CRLFCRLF).
                    while (raw.len < cur + 2) {
                        ssize_t r = recv(fd, tmp, sizeof tmp, 0);
                        if (r <= 0) break;
                        db_append(&raw, tmp, (size_t)r, 0);
                    }
                    break;
                }
                if (csz > cap_lim || body.len + csz > cap_lim) { too_large = true; body_ok = false; break; }
                while (raw.len < cur + csz + 2) {
                    ssize_t r = recv(fd, tmp, sizeof tmp, 0);
                    if (r <= 0) { if (r < 0 && errno == EINTR) continue; body_ok = false; break; }
                    if (!db_append(&raw, tmp, (size_t)r, 0)) { body_ok = false; break; }
                }
                if (!body_ok) break;
                if (!db_append(&body, raw.buf + cur, (size_t)csz, cap_lim)) { too_large = true; body_ok = false; break; }
                cur += (size_t)csz + 2;
            }
        } else if (has_cl) {
            if (content_len > cap_lim) {
                too_large = true;
                body_ok = false;
            } else {
                size_t have = raw.len - hdr_end;
                if (have > content_len) have = (size_t)content_len;
                if (content_len > 0) {
                    if (!db_grow(&body, (size_t)content_len, cap_lim)) { body_ok = false; }
                    else {
                        if (have > 0) { memcpy(body.buf, raw.buf + hdr_end, have); body.len = have; }
                        while (body.len < content_len) {
                            ssize_t r = recv(fd, body.buf + body.len, (size_t)content_len - body.len, 0);
                            if (r <= 0) { if (r < 0 && errno == EINTR) continue; body_ok = false; break; }
                            body.len += (size_t)r;
                        }
                    }
                }
            }
        } else {
            conn_close = true;
            if (raw.len > hdr_end) {
                if (!db_append(&body, raw.buf + hdr_end, raw.len - hdr_end, cap_lim)) { too_large = true; body_ok = false; }
            }
            while (body_ok) {
                ssize_t r = recv(fd, tmp, sizeof tmp, 0);
                if (r == 0) break;
                if (r < 0) { if (errno == EINTR) continue; body_ok = false; break; }
                if (!db_append(&body, tmp, (size_t)r, cap_lim)) { too_large = true; body_ok = false; break; }
            }
        }

        free(raw.buf);
        free(req.buf);
        if (!body_ok) {
            free(body.buf);
            close(fd);
            *out_status = too_large ? 1 : ((errno == EAGAIN || errno == EWOULDBLOCK) ? 2 : 0);
            return 1;
        }
        if (conn_close) close(fd);
        else pool_put(host, port, fd);

        *out_status = status;
        *out_len = (uint64_t)body.len;
        if (body.len == 0) {
            free(body.buf);
            *out_handle = 0;
            return 1;
        }
        NetBuf *nb = (NetBuf *)malloc(sizeof(NetBuf));
        if (!nb) { free(body.buf); *out_status = 0; *out_len = 0; return 1; }
        nb->data = body.buf;
        nb->len = (uint64_t)body.len;
        *out_handle = (uint64_t)(uintptr_t)nb;
        return 1;
    }
    free(req.buf);
    *out_status = 0;
    return 1;
}

// A `HEAD` request asks where an address leads, so it stops at the first redirect.
@interface BloodsonStay : NSObject <NSURLSessionTaskDelegate>
@end
@implementation BloodsonStay
- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task willPerformHTTPRedirection:(NSHTTPURLResponse *)response
        newRequest:(NSURLRequest *)request completionHandler:(void (^)(NSURLRequest *))done {
    (void)session; (void)task; (void)response; (void)request;
    done(nil);
}
@end

static NSURLSession *shared_session(void) {
    static NSURLSession *s = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSURLSessionConfiguration *cfg = [NSURLSessionConfiguration ephemeralSessionConfiguration];
        cfg.URLCache = nil;
        cfg.HTTPCookieStorage = nil;
        cfg.HTTPShouldSetCookies = NO;
        cfg.requestCachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
        cfg.HTTPMaximumConnectionsPerHost = 6;
        cfg.waitsForConnectivity = NO;
        s = [NSURLSession sessionWithConfiguration:cfg];
    });
    return s;
}

static uint32_t classify_error(NSError *err) {
    if (!err) return 0;
    if ([err.domain isEqualToString:NSURLErrorDomain]) {
        switch (err.code) {
            case NSURLErrorTimedOut:
                return 2;
            case NSURLErrorSecureConnectionFailed:
            case NSURLErrorServerCertificateHasBadDate:
            case NSURLErrorServerCertificateUntrusted:
            case NSURLErrorServerCertificateHasUnknownRoot:
            case NSURLErrorServerCertificateNotYetValid:
            case NSURLErrorClientCertificateRejected:
            case NSURLErrorClientCertificateRequired:
                return 3;
            default:
                break;
        }
    }
    return 0;
}

// Performs one HTTP(S) request synchronously on the calling worker thread.
// `headers` encodes lines of `Name\tValue\n`.
// `out_status`: >=100 HTTP status, 1 body too large, 2 timeout, 3 TLS error, 0 other error.
// For `HEAD` the body is the `Location` header.
// Returns a NetBuf handle when `*out_len > 0` (caller must pass to `bloodson_net_take`), else 0.
uint64_t bloodson_net_send(
    const uint8_t *method, uint64_t method_n,
    const uint8_t *url_p, uint64_t url_n,
    const uint8_t *headers_p, uint64_t headers_n,
    const uint8_t *body_p, uint64_t body_n,
    uint64_t timeout_ms, uint64_t max_bytes,
    uint32_t *out_status, uint64_t *out_len
) {
    if (out_status) *out_status = 0;
    if (out_len) *out_len = 0;
    if (!method || method_n == 0 || !url_p || url_n == 0) return 0;

    uint32_t fast_status = 0;
    uint64_t fast_len = 0;
    uint64_t fast_handle = 0;
    if (try_http1_lan(method, method_n, url_p, url_n, headers_p, headers_n, body_p, body_n,
                      timeout_ms, max_bytes, &fast_status, &fast_len, &fast_handle)) {
        if (out_status) *out_status = fast_status;
        if (out_len) *out_len = fast_len;
        return fast_handle;
    }

    @autoreleasepool {
        NSString *url_str = [[NSString alloc] initWithBytes:url_p length:(NSUInteger)url_n encoding:NSUTF8StringEncoding];
        NSURL *url = url_str ? [NSURL URLWithString:url_str] : nil;
        if (!url) return 0;

        NSString *m_str = [[NSString alloc] initWithBytes:method length:(NSUInteger)method_n encoding:NSUTF8StringEncoding];
        if (!m_str) return 0;

        NSTimeInterval timeout = timeout_ms > 0 ? ((double)timeout_ms / 1000.0) : 10.0;
        NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url
            cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:timeout];
        req.HTTPMethod = m_str;

        uint64_t pos = 0;
        while (headers_p && pos < headers_n) {
            uint64_t nl = pos;
            while (nl < headers_n && headers_p[nl] != '\n') nl++;
            uint64_t tab = pos;
            while (tab < nl && headers_p[tab] != '\t') tab++;
            if (tab > pos && tab < nl) {
                NSString *k = [[NSString alloc] initWithBytes:headers_p + pos length:(NSUInteger)(tab - pos) encoding:NSUTF8StringEncoding];
                NSString *v = [[NSString alloc] initWithBytes:headers_p + tab + 1 length:(NSUInteger)(nl - tab - 1) encoding:NSUTF8StringEncoding];
                if (k && v) [req setValue:v forHTTPHeaderField:k];
            }
            pos = nl + 1;
        }
        if (body_p && body_n > 0) {
            req.HTTPBody = [NSData dataWithBytes:body_p length:(NSUInteger)body_n];
        }

        dispatch_semaphore_t sem = dispatch_semaphore_create(0);
        __block NSData *resp_data = nil;
        __block NSHTTPURLResponse *http_resp = nil;
        __block NSError *resp_err = nil;

        NSURLSessionDataTask *task = [shared_session() dataTaskWithRequest:req
            completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
                resp_data = data;
                if ([response isKindOfClass:[NSHTTPURLResponse class]]) {
                    http_resp = (NSHTTPURLResponse *)response;
                }
                resp_err = error;
                dispatch_semaphore_signal(sem);
            }];
        bool head = [m_str isEqualToString:@"HEAD"];
        if (head) task.delegate = [BloodsonStay new];
        [task resume];

        uint64_t wait_ms = (timeout_ms > 0 ? timeout_ms : 10000u) + 2000u;
        long timed_out = dispatch_semaphore_wait(sem, dispatch_time(DISPATCH_TIME_NOW, (int64_t)wait_ms * NSEC_PER_MSEC));
        if (timed_out != 0) {
            [task cancel];
            if (out_status) *out_status = 2;
            return 0;
        }
        if (resp_err || !http_resp) {
            if (out_status) *out_status = classify_error(resp_err);
            return 0;
        }
        NSInteger code = http_resp.statusCode;
        if (code < 100 || code > 599) return 0;

        // An answer to `HEAD` has no body; the place where it leads goes there instead.
        if (head) resp_data = [[http_resp valueForHTTPHeaderField:@"Location"] dataUsingEncoding:NSUTF8StringEncoding];

        uint64_t len = resp_data ? (uint64_t)resp_data.length : 0u;
        if (max_bytes > 0 && len > max_bytes) {
            if (out_status) *out_status = 1;
            if (out_len) *out_len = len;
            return 0;
        }
        if (out_status) *out_status = (uint32_t)code;
        if (len == 0) return 0;

        NetBuf *nb = (NetBuf *)malloc(sizeof(NetBuf));
        if (!nb) {
            if (out_status) *out_status = 0;
            return 0;
        }
        nb->data = (uint8_t *)malloc((size_t)len);
        if (!nb->data) {
            free(nb);
            if (out_status) *out_status = 0;
            return 0;
        }
        memcpy(nb->data, resp_data.bytes, (size_t)len);
        nb->len = len;
        if (out_len) *out_len = len;
        return (uint64_t)(uintptr_t)nb;
    }
}

void bloodson_net_take(uint64_t handle, uint8_t *dst, uint64_t dst_n) {
    if (handle == 0) return;
    NetBuf *nb = (NetBuf *)(uintptr_t)handle;
    if (nb->data && dst && dst_n > 0) {
        uint64_t n = nb->len < dst_n ? nb->len : dst_n;
        memcpy(dst, nb->data, (size_t)n);
    }
    free(nb->data);
    free(nb);
}

// Lets a connection go on only when the other side proves to be `name`, by a certificate that `maker` signed.
@interface BloodsonProof : NSObject <NSURLSessionTaskDelegate>
@property (copy) NSString *name;
@property (strong) NSData *maker;
@property (atomic) BOOL refused;
@end
@implementation BloodsonProof
- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didReceiveChallenge:(NSURLAuthenticationChallenge *)challenge
    completionHandler:(void (^)(NSURLSessionAuthChallengeDisposition, NSURLCredential *))done {
    (void)session; (void)task;
    SecTrustRef trust = challenge.protectionSpace.serverTrust;
    SecCertificateRef maker = SecCertificateCreateWithData(NULL, (__bridge CFDataRef)self.maker);
    bool ok = false;
    if (trust && maker) {
        SecPolicyRef policy = SecPolicyCreateSSL(true, (__bridge CFStringRef)self.name);
        ok = SecTrustSetPolicies(trust, policy) == errSecSuccess
            && SecTrustSetAnchorCertificates(trust, (__bridge CFArrayRef)@[(__bridge id)maker]) == errSecSuccess
            && SecTrustSetAnchorCertificatesOnly(trust, true) == errSecSuccess && SecTrustEvaluateWithError(trust, NULL);
        CFRelease(policy);
    }
    if (maker) CFRelease(maker);
    if (!ok) self.refused = YES;
    done(ok ? NSURLSessionAuthChallengeUseCredential : NSURLSessionAuthChallengeCancelAuthenticationChallenge, ok ? [NSURLCredential credentialForTrust:trust] : nil);
}
- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task willPerformHTTPRedirection:(NSHTTPURLResponse *)response
        newRequest:(NSURLRequest *)request completionHandler:(void (^)(NSURLRequest *))done {
    (void)session; (void)task; (void)response; (void)request;
    done(nil);
}
@end

static NSString *text_of(const uint8_t *p, uint64_t n) { return [[NSString alloc] initWithBytes:p length:(NSUInteger)n encoding:NSUTF8StringEncoding]; }

// Sends JSON to a speaker. `maker_p` is a certificate as PEM.
uint32_t bloodson_net_tell(const uint8_t *url_p, uint64_t url_n, const uint8_t *name_p, uint64_t name_n, const uint8_t *maker_p, uint64_t maker_n,
                           const uint8_t *key_p, uint64_t key_n, const uint8_t *body_p, uint64_t body_n) {
    @autoreleasepool {
        NSURL *url = [NSURL URLWithString:text_of(url_p, url_n) ?: @""];
        NSMutableString *pem = [text_of(maker_p, maker_n) mutableCopy];
        for (NSString *edge in @[@"-----BEGIN CERTIFICATE-----", @"-----END CERTIFICATE-----"]) [pem replaceOccurrencesOfString:edge withString:@"" options:0 range:NSMakeRange(0, pem.length)];
        BloodsonProof *proof = [BloodsonProof new];
        proof.name = text_of(name_p, name_n);
        proof.maker = [[NSData alloc] initWithBase64EncodedString:pem ?: @"" options:NSDataBase64DecodingIgnoreUnknownCharacters];
        if (![url.scheme isEqualToString:@"https"] || !proof.name.length || !proof.maker.length) return 0;
        NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:6];
        req.HTTPMethod = @"POST";
        req.HTTPBody = [NSData dataWithBytes:body_p length:(NSUInteger)body_n];
        [req setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
        [req setValue:text_of(key_p, key_n) forHTTPHeaderField:@"X-Sonos-Api-Key"];
        dispatch_semaphore_t sem = dispatch_semaphore_create(0);
        __block uint32_t status = 0;
        // A session of its own: a connection that proved itself is not left open for other requests.
        NSURLSession *session = [NSURLSession sessionWithConfiguration:[NSURLSessionConfiguration ephemeralSessionConfiguration]];
        NSURLSessionDataTask *task = [session dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            (void)data;
            if (!error && [response isKindOfClass:[NSHTTPURLResponse class]]) status = (uint32_t)((NSHTTPURLResponse *)response).statusCode;
            dispatch_semaphore_signal(sem);
        }];
        task.delegate = proof;
        [task resume];
        long late = dispatch_semaphore_wait(sem, dispatch_time(DISPATCH_TIME_NOW, 8 * (int64_t)NSEC_PER_SEC));
        [session invalidateAndCancel];
        if (late) return 0;
        return proof.refused ? 3 : status;
    }
}
