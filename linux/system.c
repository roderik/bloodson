// What the window asks of a Linux desktop. The same functions as mac/look.m. Media keys are in media.c.
#include <errno.h>
#include <fcntl.h>
#include <locale.h>
#include <poll.h>
#include <signal.h>
#include <stdatomic.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/epoll.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

static _Atomic int wake_rd = -1;
static _Atomic int wake_wr = -1;
static _Atomic uint32_t wake_pending = 0;
// What the window waits for: the pipe above, and the session bus once media.c listens to it.
static int wake_all = -1;

int32_t bloodson_wake_open(void) {
    if (wake_all >= 0) return wake_all;
    int p[2];
    if (pipe(p) != 0) return -1;
    for (int i = 0; i < 2; i++) {
        fcntl(p[i], F_SETFD, FD_CLOEXEC);
        int fl = fcntl(p[i], F_GETFL, 0);
        if (fl >= 0) fcntl(p[i], F_SETFL, fl | O_NONBLOCK);
    }
    atomic_store_explicit(&wake_wr, p[1], memory_order_release);
    atomic_store_explicit(&wake_rd, p[0], memory_order_release);
    wake_all = epoll_create1(EPOLL_CLOEXEC);
    struct epoll_event e = {.events = EPOLLIN};
    if (wake_all < 0 || epoll_ctl(wake_all, EPOLL_CTL_ADD, p[0], &e) != 0) {
        if (wake_all >= 0) close(wake_all);
        // The pipe alone still wakes the window for everything but the bus.
        wake_all = p[0];
    }
    return wake_all;
}

// Lets `fd` wake the window too, or no longer. Main thread only, like `bloodson_wake_open`.
void bloodson_wake_watch(int fd, int on) {
    struct epoll_event e = {.events = EPOLLIN};
    if (wake_all >= 0 && fd >= 0) (void)epoll_ctl(wake_all, on ? EPOLL_CTL_ADD : EPOLL_CTL_DEL, fd, &e);
}

void bloodson_wake_ring(void) {
    int wr = atomic_load_explicit(&wake_wr, memory_order_acquire);
    if (wr < 0) return;
    if (atomic_exchange_explicit(&wake_pending, 1, memory_order_acq_rel) == 0) {
        uint8_t b = 1;
        ssize_t r;
        do { r = write(wr, &b, 1); } while (r < 0 && errno == EINTR);
    }
}

void bloodson_wake_drain(void) {
    int rd = atomic_load_explicit(&wake_rd, memory_order_acquire);
    atomic_store_explicit(&wake_pending, 0, memory_order_release);
    if (rd < 0) return;
    uint8_t buf[64];
    for (;;) {
        ssize_t r = read(rd, buf, sizeof buf);
        if (r <= 0) {
            if (r < 0 && errno == EINTR) continue;
            break;
        }
    }
}

static uint32_t posed;

// Reads a GNOME setting; false when it is absent or the tool is not installed.
static int setting(const char *command, char *out, int cap) {
    FILE *p = popen(command, "r");
    if (!p) return 0;
    int ok = fgets(out, cap, p) != NULL;
    pclose(p);
    return ok;
}

// Bit 0: dark. Bit 1: reduce motion. Bit 2: solid surfaces, always. Bit 3: increase contrast.
uint32_t bloodson_look(void) {
    static uint32_t kept;
    static time_t next;
    if (posed) return (posed == 2 ? 1u : 0u) | 4u;
    time_t now = time(NULL);
    if (now < next) return kept;
    next = now + 10;
    char line[128];
    uint32_t out = 4u;
    if (setting("gsettings get org.gnome.desktop.interface color-scheme 2>/dev/null", line, sizeof line) && strstr(line, "dark")) out |= 1u;
    if (setting("gsettings get org.gnome.desktop.interface enable-animations 2>/dev/null", line, sizeof line) && strstr(line, "false")) out |= 2u;
    if (setting("gsettings get org.gnome.desktop.a11y.interface high-contrast 2>/dev/null", line, sizeof line) && strstr(line, "true")) out |= 8u;
    kept = out;
    return out;
}

uint32_t bloodson_region(void) {
    const char *l = getenv("LC_ALL");
    if (!l || !*l) l = getenv("LANG");
    const char *u = l ? strchr(l, '_') : NULL;
    if (!u || u[1] < 'A' || u[1] > 'Z' || u[2] < 'A' || u[2] > 'Z') return 0;
    return ((uint32_t)u[1] << 8) | (uint32_t)u[2];
}

void bloodson_pose(uint32_t how) { posed = how; }

// The menu bar item and the mini player exist on a Mac only.
void bloodson_menus(uint32_t state) { (void)state; }
void bloodson_menubar(uint32_t on) { (void)on; }
void bloodson_mini(void) {}
uint32_t bloodson_pic_decode(const uint8_t *src, uint64_t src_n, uint32_t side, uint8_t *dst, uint64_t dst_cap) {
    (void)src; (void)src_n; (void)side; (void)dst; (void)dst_cap; return 0;
}
uint64_t bloodson_net_send(const uint8_t *m, uint64_t mn, const uint8_t *u, uint64_t un, const uint8_t *h, uint64_t hn,
    const uint8_t *b, uint64_t bn, uint64_t t, uint64_t mx, uint32_t *st, uint64_t *len) {
    (void)m; (void)mn; (void)u; (void)un; (void)h; (void)hn; (void)b; (void)bn; (void)t; (void)mx;
    if (st) *st = 0; if (len) *len = 0; return 0;
}
uint32_t bloodson_net_tell(const uint8_t *u, uint64_t un, const uint8_t *n, uint64_t nn, const uint8_t *m, uint64_t mn, const uint8_t *k, uint64_t kn, const uint8_t *b, uint64_t bn) {
    (void)u; (void)un; (void)n; (void)nn; (void)m; (void)mn; (void)k; (void)kn; (void)b; (void)bn;
    return 0;
}
void bloodson_net_take(uint64_t h, uint8_t *dst, uint64_t n) { (void)h; (void)dst; (void)n; }
uint32_t bloodson_clock_arm(float bx, float by, float bw, float bh, float tx, float ty, float tw, float th,
    uint32_t ar, uint32_t bg, uint32_t ld, uint32_t tr, uint32_t sf, uint32_t ed, uint64_t em, uint64_t ts) {
    (void)bx; (void)by; (void)bw; (void)bh; (void)tx; (void)ty; (void)tw; (void)th;
    (void)ar; (void)bg; (void)ld; (void)tr; (void)sf; (void)ed; (void)em; (void)ts; return 0;
}
void bloodson_clock_hide(void) {}
uint64_t bloodson_clock_elapsed_ms(void) { return 0; }
void bloodson_clock_tune_window(void) {}
uint32_t bloodson_clock_occluded(void) { return 0; }

int64_t bloodson_quiet(const uint8_t *line, uint64_t n, const uint8_t *out, uint64_t out_n, uint64_t ms) { (void)line; (void)n; (void)out; (void)out_n; (void)ms; return -1; }

// Starts a program in a session of its own. The process between the two ends at once, so nothing waits.
uint32_t bloodson_start(const uint8_t *path, uint64_t n) {
    char file[4096];
    if (n == 0 || n >= sizeof file) return 0;
    memcpy(file, path, n);
    file[n] = 0;
    if (access(file, X_OK) != 0) return 0;
    pid_t child = fork();
    if (child < 0) return 0;
    if (child == 0) {
        setsid();
        if (fork() == 0) {
            for (int fd = 3; fd < 1024; fd++) close(fd);
            execl(file, file, (char *)0);
        }
        _exit(0);
    }
    waitpid(child, 0, 0);
    return 1;
}

// Opens a web page in the browser.
uint32_t bloodson_browse(const uint8_t *url, uint64_t n) {
    char page[4097];
    if (n < 9 || n >= sizeof page || memcmp(url, "https://", 8)) return 0;
    memcpy(page, url, n);
    page[n] = 0;
    pid_t child = fork();
    if (child < 0) return 0;
    if (child == 0) {
        // A second fork, so that the browser is not left as a child of this program.
        if (fork() == 0) { execlp("xdg-open", "xdg-open", page, (char *)NULL); _exit(127); }
        _exit(0);
    }
    waitpid(child, NULL, 0);
    return 1;
}

// Sign-ins of music services, in a file that only this account can read.
static bool vault_path(const uint8_t *file, uint64_t n, char *out, size_t room) {
    if (n == 0 || n + 5 > room) return false;
    memcpy(out, file, n);
    out[n] = 0;
    return true;
}

uint32_t bloodson_vault_keep(const uint8_t *file, uint64_t fn, const uint8_t *secret, uint64_t n) {
    char path[4096], fresh[4100];
    if (!vault_path(file, fn, path, sizeof path)) return 0;
    if (n == 0) return unlink(path) == 0 || errno == ENOENT;
    snprintf(fresh, sizeof fresh, "%s.new", path);
    unlink(fresh);
    int fd = open(fresh, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, 0600);
    if (fd < 0) return 0;
    uint64_t done = 0;
    while (done < n) {
        ssize_t w = write(fd, secret + done, n - done);
        if (w < 0 && errno == EINTR) continue;
        if (w <= 0) break;
        done += (uint64_t)w;
    }
    bool ok = done == n && fsync(fd) == 0;
    ok = close(fd) == 0 && ok && rename(fresh, path) == 0;
    if (!ok) unlink(fresh);
    return ok;
}

uint64_t bloodson_vault_read(const uint8_t *file, uint64_t fn, uint8_t *out, uint64_t room) {
    char path[4096];
    if (!vault_path(file, fn, path, sizeof path)) return UINT64_MAX;
    int fd = open(path, O_RDONLY | O_CLOEXEC);
    if (fd < 0) return errno == ENOENT ? 0 : UINT64_MAX;
    uint64_t n = 0;
    ssize_t r = 0;
    while (n < room && ((r = read(fd, out + n, room - n)) > 0 || (r < 0 && errno == EINTR))) if (r > 0) n += (uint64_t)r;
    close(fd);
    return r < 0 || n == room ? UINT64_MAX : n;
}

// What this computer plays, recorded with the tool of PulseAudio, which PipeWire has as well.
static int sound_fd = -1;
static pid_t sound_pid;
static double sound_tone = -1;

void bloodson_sound_close(void) {
    if (sound_fd >= 0) close(sound_fd);
    if (sound_pid > 0) { kill(sound_pid, SIGTERM); waitpid(sound_pid, NULL, 0); }
    sound_fd = -1;
    sound_pid = 0;
    sound_tone = -1;
}

uint32_t bloodson_sound_open(uint32_t test) {
    bloodson_sound_close();
    if (test) { sound_tone = 0; return 44100; }
    if (access("/usr/bin/parec", X_OK)) return 0;
    int p[2];
    if (pipe2(p, O_CLOEXEC)) return 0;
    pid_t it = fork();
    if (it == 0) {
        int none = open("/dev/null", O_RDWR);
        dup2(none, 0);
        dup2(p[1], 1);
        dup2(none, 2);
        execl("/usr/bin/parec", "parec", "--device=@DEFAULT_MONITOR@", "--format=s16le", "--rate=44100", "--channels=2", "--latency-msec=40", (char *)NULL);
        _exit(127);
    }
    close(p[1]);
    if (it < 0) { close(p[0]); return 0; }
    sound_fd = p[0];
    sound_pid = it;
    // Without a sound server it ends at once.
    struct pollfd w = {sound_fd, POLLIN, 0};
    if (poll(&w, 1, 400) > 0 && (w.revents & POLLHUP) && !(w.revents & POLLIN)) { bloodson_sound_close(); return 0; }
    return 44100;
}

uint64_t bloodson_sound_read(uint8_t *out, uint64_t room, uint64_t ms) {
    static size_t held;
    static uint8_t odd[4];
    if (sound_tone >= 0) {
        usleep((useconds_t)(ms * 1000));
        uint64_t n = 0;
        for (; n < 44100 * ms / 1000 && (n + 1) * 4 <= room; n++) {
            // A quiet triangle of 220 Hz.
            double at = sound_tone - (long)sound_tone, v = (at < 0.5 ? 4 * at - 1 : 3 - 4 * at) * 2000;
            int16_t both[2] = {(int16_t)v, (int16_t)v};
            memcpy(out + n * 4, both, 4);
            sound_tone += 220.0 / 44100;
        }
        return n * 4;
    }
    if (sound_fd < 0 || room < 8) return 0;
    struct pollfd w = {sound_fd, POLLIN, 0};
    if (poll(&w, 1, (int)ms) <= 0) return 0;
    memcpy(out, odd, held);
    ssize_t got = read(sound_fd, out + held, room - held);
    if (got <= 0) { usleep((useconds_t)(ms * 1000)); return 0; }
    size_t all = held + (size_t)got, whole = all / 4 * 4;
    held = all - whole;
    memcpy(odd, out + whole, held);
    return whole;
}
