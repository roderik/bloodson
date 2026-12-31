// Lightweight CoreAnimation 1 Hz overlay for the seek bar and elapsed time label on macOS.
// It has no background of its own: the window leaves these two places empty, because no colour matches the glass behind them.
// Updates via WindowServer CALayer/CATextLayer with zero Metal command buffer submissions so
// Apple Silicon's Metal driver reclaims its ~176 MB private GPU heap while music plays calmly.
#import <AppKit/AppKit.h>
#import <QuartzCore/QuartzCore.h>
#include <math.h>
#include <mach/mach_time.h>
#include <stdint.h>

extern void bloodson_wake_ring(void);

@interface BloodsonClockView : NSView
@end

@implementation BloodsonClockView
- (BOOL)isFlipped { return YES; }
- (NSView *)hitTest:(NSPoint)point { (void)point; return nil; }
- (BOOL)isAccessibilityElement { return NO; }
- (NSArray *)accessibilityChildren { return @[]; }
@end

typedef struct {
    float bx, by, bw, bh;
    float tx, ty, tw, th;
    uint32_t align_right;
    uint32_t lead_rgb, track_rgb, soft_rgb, edge_rgb;
    uint64_t anchor_ms;
    uint64_t anchor_ns;
    uint64_t total_s;
    uint64_t last_sec;
    bool armed;
} ClockState;

static ClockState clk;
static BloodsonClockView *clk_view;
static CALayer *bar_box;
static CALayer *rest_layer;
static CALayer *done_layer;
static CALayer *thumb_layer;
static CALayer *txt_box;
static CATextLayer *txt_layer;
static dispatch_source_t clk_timer;
static id resize_start_obs;
static id resize_end_obs;
static id occlude_obs;
static id lock_obs;
static id unlock_obs;
static bool screen_locked;
static bool lock_checked;

static NSWindow *main_bloodson_window(void);
static void start_clock_timer(uint64_t elapsed_ms);
static void stop_clock_timer(void);

static bool is_screen_locked(void) {
    if (!lock_checked) {
        lock_checked = true;
        CFDictionaryRef dict = CGSessionCopyCurrentDictionary();
        if (dict) {
            CFBooleanRef v = (CFBooleanRef)CFDictionaryGetValue(dict, CFSTR("CGSSessionScreenIsLocked"));
            if (v && CFGetTypeID(v) == CFBooleanGetTypeID()) screen_locked = CFBooleanGetValue(v);
            CFRelease(dict);
        }
    }
    return screen_locked;
}

static bool is_window_occluded(void) {
    if (is_screen_locked()) return true;
    NSWindow *win = main_bloodson_window();
    if (!win) return false;
    return (win.occlusionState & NSWindowOcclusionStateVisible) == 0;
}

static void stop_clock_timer(void) {
    if (clk_timer) {
        dispatch_source_cancel(clk_timer);
        clk_timer = nil;
    }
}

static uint64_t monotonic_ns(void) {
    static mach_timebase_info_data_t tb;
    if (tb.denom == 0) mach_timebase_info(&tb);
    return (mach_absolute_time() * tb.numer) / tb.denom;
}

static CGColorRef rgb_color(uint32_t rgb, CGFloat alpha) {
    CGFloat r = (CGFloat)((rgb >> 16) & 0xFFu) / 255.0;
    CGFloat g = (CGFloat)((rgb >> 8) & 0xFFu) / 255.0;
    CGFloat b = (CGFloat)(rgb & 0xFFu) / 255.0;
    return [NSColor colorWithSRGBRed:r green:g blue:b alpha:alpha].CGColor;
}

static NSString *format_clock(uint64_t sec) {
    if (sec >= 3600u) {
        return [NSString stringWithFormat:@"%llu:%02llu:%02llu",
            (unsigned long long)(sec / 3600u),
            (unsigned long long)((sec / 60u) % 60u),
            (unsigned long long)(sec % 60u)];
    }
    return [NSString stringWithFormat:@"%llu:%02llu",
        (unsigned long long)(sec / 60u),
        (unsigned long long)(sec % 60u)];
}

static uint64_t current_elapsed_ms(void) {
    if (!clk.armed) return 0;
    uint64_t now = monotonic_ns();
    uint64_t delta_ms = now > clk.anchor_ns ? (now - clk.anchor_ns) / 1000000uLL : 0uLL;
    uint64_t cur = clk.anchor_ms + delta_ms;
    uint64_t max_ms = clk.total_s * 1000uLL;
    return (max_ms > 0 && cur > max_ms) ? max_ms : cur;
}

// Puts everything in place for this moment. Also for a covered window, or it would come back with the slider of the page before.
static void render_clock(void) {
    if (!clk.armed || !clk_view || clk.total_s == 0) return;
    uint64_t cur_ms = current_elapsed_ms();
    uint64_t sec = cur_ms / 1000uLL;
    double ratio = (double)cur_ms / ((double)clk.total_s * 1000.0);
    if (ratio < 0.0) ratio = 0.0;
    if (ratio > 1.0) ratio = 1.0;

    CGFloat thumb = 14.0;
    CGFloat run = (CGFloat)clk.bw - thumb;
    if (run < 0.0) run = 0.0;
    CGFloat fill_w = run * (CGFloat)ratio;
    CGFloat track_y = ((CGFloat)clk.bh - 4.0) * 0.5;
    CGFloat thumb_y = ((CGFloat)clk.bh - thumb) * 0.5;

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    bar_box.frame = CGRectMake(clk.bx, clk.by, clk.bw, clk.bh);
    rest_layer.frame = CGRectMake(7.0, track_y, run, 4.0);
    rest_layer.backgroundColor = rgb_color(clk.track_rgb, 0.45);
    done_layer.frame = CGRectMake(7.0, track_y, fill_w, 4.0);
    done_layer.backgroundColor = rgb_color(clk.lead_rgb, 1.0);
    thumb_layer.frame = CGRectMake(fill_w, thumb_y, thumb, thumb);
    thumb_layer.borderColor = rgb_color(clk.edge_rgb, 0.5);

    CGFloat box_w = clk.align_right ? (clk.tw > 42.0f ? clk.tw : 42.0f) : (clk.tw > 58.0f ? clk.tw : 58.0f);
    CGFloat box_x = clk.align_right ? (clk.tx + clk.tw - box_w) : clk.tx;
    txt_box.frame = CGRectMake(box_x - 1.0, clk.ty - 1.0, box_w + 2.0, clk.th + 2.0);
    txt_layer.frame = CGRectMake(1.0, 1.0, box_w, clk.th);
    txt_layer.foregroundColor = rgb_color(clk.soft_rgb, 1.0);
    txt_layer.alignmentMode = clk.align_right ? kCAAlignmentRight : kCAAlignmentLeft;
    if (sec != clk.last_sec) {
        clk.last_sec = sec;
        txt_layer.string = format_clock(sec);
        // The same words at another place or side are not drawn again by themselves.
        [txt_layer setNeedsDisplay];
    }
    [CATransaction commit];

    if (sec >= clk.total_s) {
        bloodson_wake_ring();
    }
}

static void start_clock_timer(uint64_t elapsed_ms) {
    if (clk_timer || is_window_occluded()) return;
    clk_timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
    uint64_t rem_ms = 1000uLL - (elapsed_ms % 1000uLL);
    dispatch_source_set_timer(clk_timer,
        dispatch_time(DISPATCH_TIME_NOW, (int64_t)(rem_ms * NSEC_PER_MSEC)),
        1000uLL * NSEC_PER_MSEC,
        50uLL * NSEC_PER_MSEC);
    dispatch_source_set_event_handler(clk_timer, ^{
        if (is_window_occluded()) { stop_clock_timer(); return; }
        render_clock();
    });
    dispatch_resume(clk_timer);
}

static void sync_occlusion_state(void) {
    if (is_window_occluded()) {
        stop_clock_timer();
    } else if (clk.armed && clk_view && !clk_view.hidden) {
        clk.last_sec = UINT64_MAX;
        render_clock();
        start_clock_timer(current_elapsed_ms());
    }
    bloodson_wake_ring();
}

static void install_occlusion_observers(void) {
    if (!occlude_obs) {
        occlude_obs = [[NSNotificationCenter defaultCenter]
            addObserverForName:NSWindowDidChangeOcclusionStateNotification object:nil queue:[NSOperationQueue mainQueue]
            usingBlock:^(NSNotification *n) { (void)n; sync_occlusion_state(); }];
    }
    if (!lock_obs) {
        lock_obs = [[NSDistributedNotificationCenter defaultCenter]
            addObserverForName:@"com.apple.screenIsLocked" object:nil queue:[NSOperationQueue mainQueue]
            usingBlock:^(NSNotification *n) { (void)n; screen_locked = true; lock_checked = true; sync_occlusion_state(); }];
        unlock_obs = [[NSDistributedNotificationCenter defaultCenter]
            addObserverForName:@"com.apple.screenIsUnlocked" object:nil queue:[NSOperationQueue mainQueue]
            usingBlock:^(NSNotification *n) { (void)n; screen_locked = false; lock_checked = true; sync_occlusion_state(); }];
    }
}

void bloodson_clock_hide(void) {
    clk.armed = false;
    clk.last_sec = UINT64_MAX;
    stop_clock_timer();
    if (clk_view) {
        clk_view.hidden = YES;
    }
}

static NSWindow *main_bloodson_window(void) {
    for (NSWindow *w in NSApp.windows) {
        if ((w.styleMask & NSWindowStyleMaskTitled) && [w.title isEqualToString:@"Bloodson"]) return w;
    }
    return nil;
}

static bool ensure_view(void) {
    NSWindow *win = main_bloodson_window();
    if (!win || !win.contentView) return false;
    NSView *root = win.contentView;
    if (clk_view && clk_view.superview != root) {
        [clk_view removeFromSuperview];
        clk_view = nil;
    }
    if (!clk_view) {
        clk_view = [[BloodsonClockView alloc] initWithFrame:root.bounds];
        clk_view.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
        clk_view.wantsLayer = YES;
        clk_view.layer.masksToBounds = YES;
        clk_view.hidden = YES;

        bar_box = [CALayer layer];
        rest_layer = [CALayer layer];
        rest_layer.cornerRadius = 2.0;
        done_layer = [CALayer layer];
        done_layer.cornerRadius = 2.0;
        thumb_layer = [CALayer layer];
        thumb_layer.cornerRadius = 7.0;
        thumb_layer.backgroundColor = [NSColor whiteColor].CGColor;
        thumb_layer.borderWidth = 1.0;
        thumb_layer.shadowColor = [NSColor blackColor].CGColor;
        thumb_layer.shadowRadius = 3.0;
        thumb_layer.shadowOffset = CGSizeMake(0.0, 1.0);
        thumb_layer.shadowOpacity = 0.2f;
        [bar_box addSublayer:rest_layer];
        [bar_box addSublayer:done_layer];
        [bar_box addSublayer:thumb_layer];

        txt_box = [CALayer layer];
        txt_layer = [CATextLayer layer];
        NSFont *font = [NSFont monospacedDigitSystemFontOfSize:12.0 weight:NSFontWeightMedium];
        txt_layer.font = (__bridge CFTypeRef)font;
        txt_layer.fontSize = 12.0;
        txt_layer.wrapped = NO;
        // macOS would fade from one second to the next, and show both.
        txt_layer.actions = @{@"contents": [NSNull null]};
        [txt_box addSublayer:txt_layer];

        [clk_view.layer addSublayer:bar_box];
        [clk_view.layer addSublayer:txt_box];
        [root addSubview:clk_view positioned:NSWindowAbove relativeTo:nil];

        if (!resize_start_obs) {
            resize_start_obs = [[NSNotificationCenter defaultCenter]
                addObserverForName:NSWindowWillStartLiveResizeNotification object:nil queue:[NSOperationQueue mainQueue]
                usingBlock:^(NSNotification *n) { (void)n; bloodson_clock_hide(); }];
            resize_end_obs = [[NSNotificationCenter defaultCenter]
                addObserverForName:NSWindowDidEndLiveResizeNotification object:nil queue:[NSOperationQueue mainQueue]
                usingBlock:^(NSNotification *n) { (void)n; bloodson_wake_ring(); }];
        }
    }
    CGFloat sc = win.backingScaleFactor > 0.0 ? win.backingScaleFactor : 2.0;
    if (txt_layer.contentsScale != sc) txt_layer.contentsScale = sc;
    return true;
}

uint32_t bloodson_clock_arm(
    float bx, float by, float bw, float bh,
    float tx, float ty, float tw, float th,
    uint32_t align_right,
    uint32_t lead_rgb, uint32_t track_rgb, uint32_t soft_rgb, uint32_t edge_rgb,
    uint64_t elapsed_ms, uint64_t total_s
) {
    @autoreleasepool {
        if (total_s == 0 || bw <= 14.0f || bh <= 0.0f || th <= 0.0f) {
            bloodson_clock_hide();
            return 0;
        }
        if (!ensure_view()) {
            bloodson_clock_hide();
            return 0;
        }
        bool same = clk.armed
            && fabsf(clk.bx - bx) < 0.5f && fabsf(clk.by - by) < 0.5f
            && fabsf(clk.bw - bw) < 0.5f && fabsf(clk.bh - bh) < 0.5f
            && fabsf(clk.tx - tx) < 0.5f && fabsf(clk.ty - ty) < 0.5f
            && clk.align_right == align_right
            && clk.lead_rgb == lead_rgb
            && clk.track_rgb == track_rgb && clk.soft_rgb == soft_rgb
            && clk.total_s == total_s;

        uint64_t cur = current_elapsed_ms();
        bool drift_small = same && (cur >= elapsed_ms ? (cur - elapsed_ms < 1500uLL) : (elapsed_ms - cur < 1500uLL));
        if (drift_small && !clk_view.hidden && (clk_timer || is_window_occluded())) {
            return 1;
        }

        clk.bx = bx; clk.by = by; clk.bw = bw; clk.bh = bh;
        clk.tx = tx; clk.ty = ty; clk.tw = tw; clk.th = th;
        clk.align_right = align_right;
        clk.lead_rgb = lead_rgb; clk.track_rgb = track_rgb;
        clk.soft_rgb = soft_rgb; clk.edge_rgb = edge_rgb;
        clk.anchor_ms = elapsed_ms;
        clk.anchor_ns = monotonic_ns();
        clk.total_s = total_s;
        clk.last_sec = UINT64_MAX;
        clk.armed = true;

        clk_view.hidden = NO;
        // A timer that runs keeps the beat of the position before.
        stop_clock_timer();
        render_clock();
        start_clock_timer(elapsed_ms);
        return 1;
    }
}

uint64_t bloodson_clock_elapsed_ms(void) {
    return current_elapsed_ms();
}

uint32_t bloodson_clock_occluded(void) {
    return is_window_occluded() ? 1u : 0u;
}

void bloodson_clock_tune_window(void) {
    install_occlusion_observers();
    NSWindow *win = main_bloodson_window();
    if (!win || !win.contentView) return;
    for (NSView *sub in win.contentView.subviews) {
        if ([sub.layer isKindOfClass:[CAMetalLayer class]]) {
            CAMetalLayer *ml = (CAMetalLayer *)sub.layer;
            if (ml.maximumDrawableCount > 2) ml.maximumDrawableCount = 2;
        }
    }
}
