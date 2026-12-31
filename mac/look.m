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
