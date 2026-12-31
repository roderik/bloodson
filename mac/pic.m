// Decodes and scales album artwork with macOS ImageIO directly into a caller-owned RGBA buffer.
#import <CoreGraphics/CoreGraphics.h>
#import <ImageIO/ImageIO.h>
#include <stdint.h>
#include <string.h>

// Decodes `src` (`src_n` bytes) into `dst` (`dst_n` bytes) as a `side` x `side` sRGB RGBA8888 square.
// Returns 1 on success, 0 when the bytes are not a valid image or `dst_n` is too small.
uint32_t bloodson_pic_decode(const uint8_t *src, uint64_t src_n, uint32_t side, uint8_t *dst, uint64_t dst_n) {
    if (!src || src_n == 0 || !dst || side == 0 || side > 4096) return 0;
    uint64_t need = (uint64_t)side * (uint64_t)side * 4u;
    if (dst_n < need) return 0;

    CFDataRef data = CFDataCreateWithBytesNoCopy(kCFAllocatorDefault, src, (CFIndex)src_n, kCFAllocatorNull);
    if (!data) return 0;

    CFTypeRef src_keys[1] = { kCGImageSourceShouldCache };
    CFTypeRef src_vals[1] = { kCFBooleanFalse };
    CFDictionaryRef src_opts = CFDictionaryCreate(kCFAllocatorDefault, src_keys, src_vals, 1,
        &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    CGImageSourceRef isrc = CGImageSourceCreateWithData(data, src_opts);
    if (src_opts) CFRelease(src_opts);
    CFRelease(data);
    if (!isrc) return 0;

    int32_t max_px = (int32_t)side;
    CFNumberRef max_num = CFNumberCreate(kCFAllocatorDefault, kCFNumberSInt32Type, &max_px);
    CFTypeRef thumb_keys[4] = {
        kCGImageSourceCreateThumbnailFromImageAlways,
        kCGImageSourceCreateThumbnailWithTransform,
        kCGImageSourceThumbnailMaxPixelSize,
        kCGImageSourceShouldCacheImmediately,
    };
    CFTypeRef thumb_vals[4] = { kCFBooleanTrue, kCFBooleanTrue, max_num, kCFBooleanFalse };
    CFDictionaryRef thumb_opts = CFDictionaryCreate(kCFAllocatorDefault, thumb_keys, thumb_vals, 4,
        &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    CGImageRef img = CGImageSourceCreateThumbnailAtIndex(isrc, 0, thumb_opts);
    if (thumb_opts) CFRelease(thumb_opts);
    if (max_num) CFRelease(max_num);
    CFRelease(isrc);
    if (!img) return 0;

    CGColorSpaceRef cs = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    if (!cs) { CGImageRelease(img); return 0; }
    memset(dst, 0, (size_t)need);
    CGContextRef ctx = CGBitmapContextCreate(dst, side, side, 8, (size_t)side * 4u, cs,
        kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(cs);
    if (!ctx) { CGImageRelease(img); return 0; }

    CGContextSetInterpolationQuality(ctx, kCGInterpolationHigh);
    CGContextDrawImage(ctx, CGRectMake(0, 0, (CGFloat)side, (CGFloat)side), img);
    CGContextRelease(ctx);
    CGImageRelease(img);
    return 1;
}
