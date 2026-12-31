// Opens a web page in the browser.
#import <AppKit/AppKit.h>
#include <stdint.h>

uint32_t bloodson_browse(const uint8_t *url, uint64_t n) {
    @autoreleasepool {
        NSString *text = [[NSString alloc] initWithBytes:url length:n encoding:NSUTF8StringEncoding];
        NSURL *page = text ? [NSURL URLWithString:text] : nil;
        if (![page.scheme isEqualToString:@"https"]) return 0;
        return [[NSWorkspace sharedWorkspace] openURL:page];
    }
}
