// Reports how macOS is set to look, and owns the coalesced wakeup pipe for the UI loop.
#import <AppKit/AppKit.h>
#include <errno.h>
#include <fcntl.h>
#include <stdatomic.h>
#include <stdint.h>
#include <unistd.h>

static _Atomic int wake_rd = -1;
static _Atomic int wake_wr = -1;
static _Atomic uint32_t wake_pending = 0;

static _Atomic uint32_t look_dirty = 1;
static uint32_t look_cached = 1;
static uint32_t look_posed = 0;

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

int32_t bloodson_wake_open(void) {
    int cur = atomic_load_explicit(&wake_rd, memory_order_acquire);
    if (cur >= 0) return cur;
    int p[2];
    if (pipe(p) != 0) return -1;
    for (int i = 0; i < 2; i++) {
        fcntl(p[i], F_SETFD, FD_CLOEXEC);
        int fl = fcntl(p[i], F_GETFL, 0);
        if (fl >= 0) fcntl(p[i], F_SETFL, fl | O_NONBLOCK);
    }
    atomic_store_explicit(&wake_wr, p[1], memory_order_release);
    atomic_store_explicit(&wake_rd, p[0], memory_order_release);
    return p[0];
}

static void observe_look(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        dispatch_async(dispatch_get_main_queue(), ^{
            void (^mark)(NSNotification *) = ^(NSNotification *n) {
                (void)n;
                atomic_store_explicit(&look_dirty, 1, memory_order_release);
                bloodson_wake_ring();
            };
            [[NSDistributedNotificationCenter defaultCenter]
                addObserverForName:@"AppleInterfaceThemeChangedNotification" object:nil queue:[NSOperationQueue mainQueue] usingBlock:mark];
            [[[NSWorkspace sharedWorkspace] notificationCenter]
                addObserverForName:NSWorkspaceAccessibilityDisplayOptionsDidChangeNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:mark];
        });
    });
}

// Bit 0: dark. Bit 1: reduce motion. Bit 2: reduce transparency. Bit 3: increase contrast.
uint32_t bloodson_look(void) {
    if (look_posed) return look_posed == 2 ? 1u : 0u;
    observe_look();
    if (atomic_exchange_explicit(&look_dirty, 0, memory_order_acq_rel) == 0) {
        return look_cached;
    }
    @autoreleasepool {
        NSAppearanceName name = [[NSApplication sharedApplication].effectiveAppearance
            bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]];
        NSWorkspace *ws = [NSWorkspace sharedWorkspace];
        uint32_t out = 0;
        if ([name isEqualToString:NSAppearanceNameDarkAqua]) out |= 1u;
        if (ws.accessibilityDisplayShouldReduceMotion) out |= 2u;
        if (ws.accessibilityDisplayShouldReduceTransparency) out |= 4u;
        if (ws.accessibilityDisplayShouldIncreaseContrast) out |= 8u;
        look_cached = out;
        return out;
    }
}

// The system region as two ASCII letters in the low 16 bits, or 0 when it is unknown.
uint32_t bloodson_region(void) {
    @autoreleasepool {
        NSString *code = [NSLocale currentLocale].countryCode;
        if (code.length != 2) return 0;
        unichar a = [code characterAtIndex:0], b = [code characterAtIndex:1];
        if (a < 'A' || a > 'Z' || b < 'A' || b > 'Z') return 0;
        return ((uint32_t)a << 8) | b;
    }
}

// Draws this process light (1) or dark (2) whatever the system says. For demo pictures only.
void bloodson_pose(uint32_t how) {
    look_posed = how;
    [NSApplication sharedApplication].appearance = [NSAppearance appearanceNamed:how == 2 ? NSAppearanceNameDarkAqua : NSAppearanceNameAqua];
}

// For the updater of the other systems; macOS starts programs with `open`.
int64_t bloodson_quiet(const uint8_t *line, uint64_t n, const uint8_t *out, uint64_t out_n, uint64_t ms) { (void)line; (void)n; (void)out; (void)out_n; (void)ms; return -1; }
uint32_t bloodson_start(const uint8_t *path, uint64_t n) { (void)path; (void)n; return 0; }
