// Records what this Mac plays, for the speakers. The Mac itself is silent meanwhile. macOS asks the person first.
#import <AppKit/AppKit.h>
#import <CoreAudio/AudioHardwareTapping.h>
#import <CoreAudio/CATapDescription.h>
#import <CoreAudio/CoreAudio.h>
#include <math.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdlib.h>

void bloodson_menubar_levels(const float *five);

// One writer (the audio thread) and one reader. Two channels of 16 bits, allocated only while casting.
enum { RING = 1 << 16, COLUMNS = 5, LAG = 16 };
static int16_t (*ring)[2];
static _Atomic uint64_t wrote, took;
static dispatch_semaphore_t more;
static AudioObjectID tap, device;
static AudioDeviceIOProcID proc;
static uint32_t rate_in, skip;
static double tone_at;
static bool tone;

// Five band filters, whose loudness moves the bars in the menu bar.
static struct { double b, a1, a2, x1, x2, y1, y2, sum; } band[COLUMNS];
static uint32_t counted;
static float past[LAG][COLUMNS];
static _Atomic uint32_t past_at;
static dispatch_source_t painter;

static void tune(double rate) {
    static const double at[COLUMNS] = {80, 250, 800, 2500, 7000};
    memset(band, 0, sizeof band);
    memset(past, 0, sizeof past);
    counted = 0;
    for (int i = 0; i < COLUMNS; i++) {
        double w = 2 * M_PI * at[i] / rate, alpha = sin(w) / 2, a0 = 1 + alpha;
        band[i].b = alpha / a0;
        band[i].a1 = -2 * cos(w) / a0;
        band[i].a2 = (1 - alpha) / a0;
    }
}

static void put(double l, double r) {
    if (!ring) return;
    uint64_t w = atomic_load_explicit(&wrote, memory_order_relaxed);
    if (w - atomic_load_explicit(&took, memory_order_acquire) < RING) {
        ring[w % RING][0] = (int16_t)(fmax(-1, fmin(1, l)) * 32767);
        ring[w % RING][1] = (int16_t)(fmax(-1, fmin(1, r)) * 32767);
        atomic_store_explicit(&wrote, w + 1, memory_order_release);
    }
    double x = (l + r) / 2;
    for (int i = 0; i < COLUMNS; i++) {
        double y = band[i].b * (x - band[i].x2) - band[i].a1 * band[i].y1 - band[i].a2 * band[i].y2;
        band[i].x2 = band[i].x1; band[i].x1 = x;
        band[i].y2 = band[i].y1; band[i].y1 = y;
        band[i].sum += y * y;
    }
    if (++counted < rate_in / skip / 20) return;
    uint32_t n = atomic_load_explicit(&past_at, memory_order_relaxed);
    for (int i = 0; i < COLUMNS; i++) {
        double db = 10 * log10(band[i].sum / counted + 1e-9);
        past[n % LAG][i] = (float)fmax(0, fmin(1, (db + 55) / 45));
        band[i].sum = 0;
    }
    counted = 0;
    atomic_store_explicit(&past_at, n + 1, memory_order_release);
}

static OSStatus heard(AudioObjectID d, const AudioTimeStamp *now, const AudioBufferList *in, const AudioTimeStamp *t, AudioBufferList *out, const AudioTimeStamp *o, void *ctx) {
    (void)d; (void)now; (void)t; (void)out; (void)o; (void)ctx;
    if (in->mNumberBuffers == 0 || !in->mBuffers[0].mData) return 0;
    const AudioBuffer *a = &in->mBuffers[0];
    uint32_t ch = a->mNumberChannels ? a->mNumberChannels : 1;
    const float *l = a->mData, *r = ch > 1 ? l + 1 : in->mNumberBuffers > 1 && in->mBuffers[1].mData ? in->mBuffers[1].mData : l;
    uint32_t frames = a->mDataByteSize / (4 * ch);
    // Rates the players do not take are halved until they do, with the mean of the samples.
    for (uint32_t i = 0; i + skip <= frames; i += skip) {
        double x = 0, y = 0;
        for (uint32_t k = 0; k < skip; k++) { x += l[(i + k) * ch]; y += r[(i + k) * ch]; }
        put(x / skip, y / skip);
    }
    dispatch_semaphore_signal(more);
    return 0;
}

void bloodson_sound_close(void) {
    if (painter) { dispatch_source_cancel(painter); painter = nil; dispatch_async(dispatch_get_main_queue(), ^{ bloodson_menubar_levels(NULL); }); }
    if (device && proc) { AudioDeviceStop(device, proc); AudioDeviceDestroyIOProcID(device, proc); }
    if (device) AudioHardwareDestroyAggregateDevice(device);
    if (tap) AudioHardwareDestroyProcessTap(tap);
    device = tap = 0;
    proc = NULL;
    tone = false;
    free(ring);
    ring = NULL;
}

// Returns samples a second, or 0 when nothing can be recorded. `test` makes a quiet tone instead.
uint32_t bloodson_sound_open(uint32_t test) {
    @autoreleasepool {
        bloodson_sound_close();
        ring = (int16_t (*)[2])calloc(RING, sizeof *ring);
        if (!ring) return 0;
        if (!more) more = dispatch_semaphore_create(0);
        atomic_store(&wrote, 0);
        atomic_store(&took, 0);
        skip = 1;
        rate_in = 48000;
        if (test) {
            tone = true;
            tone_at = 0;
            tune(rate_in);
        } else {
            CATapDescription *what = [[CATapDescription alloc] initStereoGlobalTapButExcludeProcesses:@[]];
            what.name = @"Bloodson";
            what.privateTap = YES;
            what.muteBehavior = CATapMutedWhenTapped;
            if (AudioHardwareCreateProcessTap(what, &tap) != noErr) { tap = 0; return 0; }
            AudioStreamBasicDescription form = {0};
            UInt32 size = sizeof form;
            AudioObjectPropertyAddress ask = {kAudioTapPropertyFormat, kAudioObjectPropertyScopeGlobal, kAudioObjectPropertyElementMain};
            if (AudioObjectGetPropertyData(tap, &ask, 0, NULL, &size, &form) != noErr || form.mSampleRate < 8000 || form.mBitsPerChannel != 32) { bloodson_sound_close(); return 0; }
            rate_in = (uint32_t)form.mSampleRate;
            while (rate_in / skip > 48000) skip *= 2;
            tune((double)rate_in / skip);
            NSDictionary *box = @{
                @kAudioAggregateDeviceNameKey: @"Bloodson", @kAudioAggregateDeviceUIDKey: [NSUUID UUID].UUIDString, @kAudioAggregateDeviceIsPrivateKey: @YES, @kAudioAggregateDeviceTapAutoStartKey: @YES,
                @kAudioAggregateDeviceTapListKey: @[@{@kAudioSubTapUIDKey: what.UUID.UUIDString, @kAudioSubTapDriftCompensationKey: @YES}]
            };
            if (AudioHardwareCreateAggregateDevice((__bridge CFDictionaryRef)box, &device) != noErr) { device = 0; bloodson_sound_close(); return 0; }
            if (AudioDeviceCreateIOProcID(device, heard, NULL, &proc) != noErr || AudioDeviceStart(device, proc) != noErr) { bloodson_sound_close(); return 0; }
        }
        atomic_store(&past_at, 0);
        painter = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
        dispatch_source_set_timer(painter, DISPATCH_TIME_NOW, NSEC_PER_SEC / 20, NSEC_PER_SEC / 100);
        dispatch_source_set_event_handler(painter, ^{
            // The players are about half a second behind, so the bars are too.
            uint32_t n = atomic_load_explicit(&past_at, memory_order_acquire);
            if (n > 11) bloodson_menubar_levels(past[(n - 12) % LAG]);
        });
        dispatch_resume(painter);
        return rate_in / skip;
    }
}

// Waits up to `ms` for sound and returns the bytes put in `out`.
uint64_t bloodson_sound_read(uint8_t *out, uint64_t room, uint64_t ms) {
    if (!ring) return 0;
    if (tone) {
        [NSThread sleepForTimeInterval:(double)ms / 1000];
        for (uint64_t i = 0; i < rate_in * ms / 1000; i++) { double v = 0.06 * sin(tone_at); tone_at += 2 * M_PI * 220 / rate_in; put(v, v); }
    } else if (atomic_load(&wrote) == atomic_load(&took)) dispatch_semaphore_wait(more, dispatch_time(DISPATCH_TIME_NOW, (int64_t)(ms * NSEC_PER_MSEC)));
    uint64_t t = atomic_load_explicit(&took, memory_order_relaxed), w = atomic_load_explicit(&wrote, memory_order_acquire), n = 0;
    while (t < w && (n + 1) * 4 <= room) { memcpy(out + n * 4, ring[t % RING], 4); t++; n++; }
    atomic_store_explicit(&took, t, memory_order_release);
    return n * 4;
}
