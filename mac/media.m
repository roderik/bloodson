// Registers the app as the Mac's music player: Control Center, media keys and other apps see what
// plays and can ask it to pause. Everything here runs on the main thread.
#import <AppKit/AppKit.h>
#import <MediaPlayer/MediaPlayer.h>
#include <stdint.h>

enum { WAITING = 16 };
static uint32_t waiting[WAITING];
static uint32_t waiting_n;
static double seek_to;
static MPMediaItemArtwork *cover;

void bloodson_menubar_text(NSString *text, BOOL on);
extern void bloodson_wake_ring(void);

static MPRemoteCommandHandlerStatus ask(uint32_t what) {
    if (waiting_n == WAITING) return MPRemoteCommandHandlerStatusCommandFailed;
    waiting[waiting_n++] = what;
    // Wakes the event-driven window loop immediately.
    bloodson_wake_ring();
    NSEvent *wake = [NSEvent otherEventWithType:NSEventTypeApplicationDefined location:NSZeroPoint modifierFlags:0 timestamp:0 windowNumber:0 context:nil subtype:0 data1:0 data2:0];
    if (wake) [NSApp postEvent:wake atStart:NO];
    return MPRemoteCommandHandlerStatusSuccess;
}

void bloodson_media_ask(uint32_t what) { (void)ask(what); }

static void hook_up(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        MPRemoteCommandCenter *c = [MPRemoteCommandCenter sharedCommandCenter];
        [c.playCommand addTargetWithHandler:^(MPRemoteCommandEvent *e) { (void)e; return ask(1); }];
        [c.pauseCommand addTargetWithHandler:^(MPRemoteCommandEvent *e) { (void)e; return ask(2); }];
        [c.stopCommand addTargetWithHandler:^(MPRemoteCommandEvent *e) { (void)e; return ask(2); }];
        [c.togglePlayPauseCommand addTargetWithHandler:^(MPRemoteCommandEvent *e) { (void)e; return ask(3); }];
        [c.nextTrackCommand addTargetWithHandler:^(MPRemoteCommandEvent *e) { (void)e; return ask(4); }];
        [c.previousTrackCommand addTargetWithHandler:^(MPRemoteCommandEvent *e) { (void)e; return ask(5); }];
        [c.changePlaybackPositionCommand addTargetWithHandler:^(MPRemoteCommandEvent *e) {
            seek_to = ((MPChangePlaybackPositionCommandEvent *)e).positionTime;
            return ask(6);
        }];
    });
}

static NSString *words(const uint8_t *p, uint64_t n) {
    return [[NSString alloc] initWithBytes:p length:n encoding:NSUTF8StringEncoding] ?: @"";
}

// state: 0 nothing to show, 1 playing, 2 paused. Times are in seconds; a length of 0 means live.
void bloodson_media_show(const uint8_t *title, uint64_t title_n, const uint8_t *artist, uint64_t artist_n,
                         const uint8_t *album, uint64_t album_n, uint64_t length, uint64_t at, uint32_t state) {
    @autoreleasepool {
        MPNowPlayingInfoCenter *c = [MPNowPlayingInfoCenter defaultCenter];
        NSString *name = words(title, title_n), *who = words(artist, artist_n);
        bloodson_menubar_text(state == 0 ? @"" : who.length > 0 ? [NSString stringWithFormat:@"%@ – %@", name, who] : name, state == 1);
        if (state == 0) {
            c.nowPlayingInfo = nil;
            c.playbackState = MPNowPlayingPlaybackStateStopped;
            return;
        }
        hook_up();
        NSMutableDictionary *info = [@{
            MPMediaItemPropertyTitle: words(title, title_n),
            MPMediaItemPropertyArtist: words(artist, artist_n),
            MPMediaItemPropertyAlbumTitle: words(album, album_n),
            MPNowPlayingInfoPropertyMediaType: @(MPNowPlayingInfoMediaTypeAudio),
            MPNowPlayingInfoPropertyElapsedPlaybackTime: @((double)at),
            MPNowPlayingInfoPropertyPlaybackRate: @(state == 1 ? 1.0 : 0.0),
        } mutableCopy];
        if (length > 0) info[MPMediaItemPropertyPlaybackDuration] = @((double)length);
        else info[MPNowPlayingInfoPropertyIsLiveStream] = @YES;
        if (cover) info[MPMediaItemPropertyArtwork] = cover;
        c.nowPlayingInfo = info;
        c.playbackState = state == 1 ? MPNowPlayingPlaybackStatePlaying : MPNowPlayingPlaybackStatePaused;
    }
}

// The cover as RGBA rows, `side` pixels square; no bytes clears it. Shown with the next update.
// Downsampled to at most 256 px so Control Center does not hold an unnecessary multi-megabyte bitmap.
void bloodson_media_cover(const uint8_t *rgba, uint64_t n, uint64_t side) {
    @autoreleasepool {
        cover = nil;
        if (n == 0 || n != side * side * 4) return;
        uint64_t dst_side = side > 256u ? 256u : side;
        NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:(NSInteger)dst_side pixelsHigh:(NSInteger)dst_side
            bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:(NSInteger)dst_side * 4 bitsPerPixel:32];
        if (!rep) return;
        if (dst_side == side) {
            memcpy(rep.bitmapData, rgba, n);
        } else {
            uint8_t *dst = rep.bitmapData;
            for (uint64_t y = 0; y < dst_side; y++) {
                uint64_t sy = (y * side) / dst_side;
                const uint8_t *row = rgba + sy * side * 4u;
                uint8_t *out = dst + y * dst_side * 4u;
                for (uint64_t x = 0; x < dst_side; x++) {
                    uint64_t sx = (x * side) / dst_side;
                    memcpy(out + x * 4u, row + sx * 4u, 4u);
                }
            }
        }
        NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize((CGFloat)dst_side, (CGFloat)dst_side)];
        [image addRepresentation:rep];
        // The system calls this block on a thread of its own.
        cover = [[MPMediaItemArtwork alloc] initWithBoundsSize:image.size requestHandler:^NSImage *(CGSize size) { (void)size; return image; }];
    }
}

// The oldest request, or 0: 1 play, 2 pause, 3 switch, 4 next, 5 previous, 6 go to a position,
// 7 mini player, 8 window, 9 quit.
uint32_t bloodson_media_take(void) {
    if (waiting_n == 0) return 0;
    uint32_t first = waiting[0];
    waiting_n--;
    memmove(waiting, waiting + 1, waiting_n * sizeof waiting[0]);
    return first;
}

// The position that request 6 names, in seconds.
uint64_t bloodson_media_position(void) { return seek_to > 0 ? (uint64_t)seek_to : 0; }
