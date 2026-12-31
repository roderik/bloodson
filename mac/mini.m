// The menu bar item and the window handling of the mini player. Everything runs on the main thread.
#import <AppKit/AppKit.h>
#import <QuartzCore/QuartzCore.h>
#include <stdint.h>

// Leaves a request for the window; see bloodson_media_take. 7 mini player, 8 window, 9 quit.
void bloodson_media_ask(uint32_t what);

@interface BloodsonMenu : NSObject <NSMenuDelegate>
@end

static NSStatusItem *item;
static BloodsonMenu *owner;
static NSString *playing;
static BOOL is_on;
static BOOL pagesEnabled;

@implementation BloodsonMenu
- (BOOL)validateMenuItem:(NSMenuItem *)sender {
    return sender.tag < 20 || pagesEnabled;
}
- (void)pick:(NSMenuItem *)sender {
    if (sender.tag == 8) [NSApp activateIgnoringOtherApps:YES];
    bloodson_media_ask((uint32_t)sender.tag);
}
- (void)add:(NSString *)title tag:(NSInteger)tag to:(NSMenu *)menu {
    NSMenuItem *m = [menu addItemWithTitle:title action:@selector(pick:) keyEquivalent:@""];
    m.target = self;
    m.tag = tag;
}
- (void)menuNeedsUpdate:(NSMenu *)menu {
    [menu removeAllItems];
    if (playing.length > 0) {
        [menu addItemWithTitle:playing action:nil keyEquivalent:@""].enabled = NO;
        [self add:is_on ? @"Pause" : @"Play" tag:3 to:menu];
        [self add:@"Next" tag:4 to:menu];
        [self add:@"Previous" tag:5 to:menu];
        [menu addItem:[NSMenuItem separatorItem]];
    }
    [self add:@"Mini Player" tag:7 to:menu];
    [self add:@"Show Bloodson" tag:8 to:menu];
    [menu addItem:[NSMenuItem separatorItem]];
    [self add:@"Quit Bloodson" tag:9 to:menu];
}
@end

// The Levels mark as a template, so that the menu bar gives it its colour.
static NSImage *mark(void) {
    NSImage *image = [NSImage imageWithSize:NSMakeSize(18, 18) flipped:YES drawingHandler:^BOOL(NSRect r) {
        (void)r;
        static const double lines[8][3] = {{3, 3, 15}, {6, 3, 15}, {9, 3, 7}, {9, 11, 15}, {12, 4, 6}, {12, 11.5, 14}, {15, 5, 5.1}, {15, 12, 13}};
        NSBezierPath *p = [NSBezierPath bezierPath];
        for (int i = 0; i < 8; i++) {
            [p moveToPoint:NSMakePoint(lines[i][0], lines[i][1])];
            [p lineToPoint:NSMakePoint(lines[i][0], lines[i][2])];
        }
        p.lineWidth = 2;
        p.lineCapStyle = NSLineCapStyleRound;
        [NSColor.blackColor setStroke];
        [p stroke];
        return YES;
    }];
    image.template = YES;
    image.accessibilityDescription = @"Bloodson";
    return image;
}

// The bars while this Mac's own sound plays on the speakers, or the mark again for nothing.
void bloodson_menubar_levels(const float *five) {
    if (!item) return;
    if (!five) { item.button.image = mark(); return; }
    struct { float at[5]; } v;
    memcpy(&v, five, sizeof v);
    NSImage *image = [NSImage imageWithSize:NSMakeSize(18, 18) flipped:YES drawingHandler:^BOOL(NSRect r) {
        (void)r;
        [NSColor.blackColor setFill];
        for (int i = 0; i < 5; i++) {
            double h = 2 + 12 * v.at[i];
            [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(2 + 3 * i, 16 - h, 2, h) xRadius:1 yRadius:1] fill];
        }
        return YES;
    }];
    image.template = YES;
    image.accessibilityDescription = @"Bloodson";
    item.button.image = image;
}

void bloodson_menubar(uint32_t on) {
    @autoreleasepool {
        if (!on) {
            if (item) [[NSStatusBar systemStatusBar] removeStatusItem:item];
            item = nil;
            return;
        }
        if (item) return;
        owner = owner ?: [BloodsonMenu new];
        item = [[NSStatusBar systemStatusBar] statusItemWithLength:NSSquareStatusItemLength];
        item.button.image = mark();
        NSMenu *menu = [NSMenu new];
        menu.autoenablesItems = NO;
        menu.delegate = owner;
        item.menu = menu;
    }
}

// What the menu names as playing.
void bloodson_menubar_text(NSString *text, BOOL on) {
    playing = text.length > 44 ? [[text substringToIndex:[text rangeOfComposedCharacterSequenceAtIndex:43].location] stringByAppendingString:@"…"] : text;
    is_on = on;
}

// The mini player has no title bar: its cover and its words move it. The button at the top right does not.
static BOOL is_mini(NSWindow *w) {
    return [w isKindOfClass:[NSPanel class]] && !(w.styleMask & NSWindowStyleMaskTitled) && [w.title isEqualToString:@"Bloodson mini player"];
}

void bloodson_mini(void) {
    for (NSWindow *w in NSApp.windows) {
        if (!is_mini(w)) continue;
        w.opaque = NO;
        w.backgroundColor = NSColor.clearColor;
        w.contentView.wantsLayer = YES;
        w.contentView.layer.cornerRadius = 16;
        w.contentView.layer.cornerCurve = kCACornerCurveContinuous;
        w.contentView.layer.masksToBounds = YES;
        w.hasShadow = YES;
        [w invalidateShadow];
    }
    static id watcher;
    if (watcher) return;
    watcher = [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskLeftMouseDown handler:^NSEvent *(NSEvent *e) {
        NSWindow *w = e.window;
        if (!is_mini(w)) return e;
        NSPoint at = e.locationInWindow;
        double top = w.frame.size.height - at.y;
        if (at.x > 164 && (top > 76 || at.x > w.frame.size.width - 46)) return e;
        [w performWindowDragWithEvent:e];
        return nil;
    }];
}

// Extend the toolkit's menu bar in place. AppKit sends actions through the same
// queue and wakeup as media keys. No second application delegate or run loop.
static NSMenuItem *commandItem(NSString *title, NSString *key, NSUInteger flags, NSInteger tag) {
    NSMenuItem *entry = [[NSMenuItem alloc] initWithTitle:title action:@selector(pick:) keyEquivalent:key];
    entry.keyEquivalentModifierMask = flags;
    entry.target = owner;
    entry.tag = tag;
    return entry;
}

void bloodson_menus(uint32_t state) {
    static NSMenu *controls;
    NSMenu *bar = NSApp.mainMenu;
    if (!bar) return;
    if (!controls) {
        owner = owner ?: [BloodsonMenu new];
        NSMenu *view = nil;
        for (NSMenuItem *entry in bar.itemArray) {
            if ([entry.submenu.title isEqualToString:@"View"]) { view = entry.submenu; break; }
        }
        if (!view) return;
        NSMenuItem *top = [bar insertItemWithTitle:@"Controls" action:nil keyEquivalent:@""
                                           atIndex:[bar indexOfItemWithSubmenu:view]];
        controls = [[NSMenu alloc] initWithTitle:@"Controls"];
        top.submenu = controls;
        controls.autoenablesItems = NO;
        [controls addItem:commandItem(@"Play or Pause", @" ", 0, 3)];
        [controls addItem:commandItem(@"Next", @"\uF703", NSEventModifierFlagCommand, 4)];
        [controls addItem:commandItem(@"Previous", @"\uF702", NSEventModifierFlagCommand, 5)];
        [controls addItem:NSMenuItem.separatorItem];
        [controls addItem:commandItem(@"Volume Up", @"\uF700", NSEventModifierFlagCommand, 10)];
        [controls addItem:commandItem(@"Volume Down", @"\uF701", NSEventModifierFlagCommand, 11)];
        [controls addItem:commandItem(@"Mute or Unmute", @"m", NSEventModifierFlagCommand | NSEventModifierFlagShift, 12)];

        NSArray *titles = @[@"Now Playing", @"Queue", @"Favorites", @"Playlists", @"Library",
                            @"Rooms", @"Scenes", @"Alarms", @"Services", @"Search", @"Settings"];
        [view insertItem:NSMenuItem.separatorItem atIndex:0];
        for (NSUInteger i = 0; i < titles.count; i++) {
            NSString *key = i < 9 ? @(i + 1).stringValue : (i == 9 ? @"f" : @",");
            NSMenuItem *entry = commandItem(titles[i], key, NSEventModifierFlagCommand, 20 + i);
            [view insertItem:entry atIndex:i];
        }
    }
    for (NSMenuItem *entry in controls.itemArray) entry.enabled = state == 2;
    // The system validates View (including its Full Screen command) itself.
    pagesEnabled = state != 0;
}
