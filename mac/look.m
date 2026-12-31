// Reports how macOS is set to look, so that the window can follow it. Read on the main thread.
#import <AppKit/AppKit.h>
#include <stdint.h>

// Bit 0: dark. Bit 1: reduce motion. Bit 2: reduce transparency. Bit 3: increase contrast.
uint32_t bloodson_look(void) {
    @autoreleasepool {
        NSAppearanceName name = [[NSApplication sharedApplication].effectiveAppearance
            bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]];
        NSWorkspace *ws = [NSWorkspace sharedWorkspace];
        uint32_t out = 0;
        if ([name isEqualToString:NSAppearanceNameDarkAqua]) out |= 1u;
        if (ws.accessibilityDisplayShouldReduceMotion) out |= 2u;
        if (ws.accessibilityDisplayShouldReduceTransparency) out |= 4u;
        if (ws.accessibilityDisplayShouldIncreaseContrast) out |= 8u;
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
    [NSApplication sharedApplication].appearance = [NSAppearance appearanceNamed:how == 2 ? NSAppearanceNameDarkAqua : NSAppearanceNameAqua];
}

// For the updater of the other systems; macOS starts programs with `open`.
int64_t bloodson_quiet(const uint8_t *line, uint64_t n, const uint8_t *out, uint64_t out_n, uint64_t ms) { (void)line; (void)n; (void)out; (void)out_n; (void)ms; return -1; }
uint32_t bloodson_start(const uint8_t *path, uint64_t n) { (void)path; (void)n; return 0; }
