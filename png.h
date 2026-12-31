// Writes a cover as a PNG file, for the players' controls of Linux and Windows. It is not compressed:
// the system reads it once, from memory.
#pragma once
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

// Covers are made no larger than this, like on a Mac.
enum { BLOODSON_PNG_SIDE = 256 };

static uint32_t png_crc(const uint8_t *p, size_t n) {
    uint32_t c = 0xFFFFFFFFu;
    for (size_t i = 0; i < n; i++) {
        c ^= p[i];
        for (int k = 0; k < 8; k++) c = (c >> 1) ^ (0xEDB88320u & (0u - (c & 1u)));
    }
    return ~c;
}

static uint8_t *png_u32(uint8_t *p, uint32_t v) {
    p[0] = (uint8_t)(v >> 24); p[1] = (uint8_t)(v >> 16); p[2] = (uint8_t)(v >> 8); p[3] = (uint8_t)v;
    return p + 4;
}

// Starts a chunk at `p` and returns where its bytes go; `png_end` closes it there.
static uint8_t *png_begin(uint8_t *p, const char *kind) { memcpy(p + 4, kind, 4); return p + 8; }
static uint8_t *png_end(uint8_t *start, uint8_t *end) {
    png_u32(start, (uint32_t)(end - start - 8));
    return png_u32(end, png_crc(start + 4, (size_t)(end - start - 4)));
}

// The picture of `side` by `side` RGBA pixels as a PNG that the caller frees, or NULL.
static uint8_t *bloodson_png(const uint8_t *rgba, uint64_t n, uint64_t side, size_t *size) {
    if (side == 0 || side > 8192 || n != side * side * 4) return NULL;
    const size_t to = side > BLOODSON_PNG_SIDE ? BLOODSON_PNG_SIDE : (size_t)side;
    const size_t row = 1 + to * 4, raw = row * to, blocks = (raw + 65534) / 65535;
    uint8_t *out = malloc(8 + 25 + 12 + 2 + blocks * 5 + raw + 4 + 12);
    uint8_t *plain = malloc(raw);
    if (!out || !plain) { free(out); free(plain); return NULL; }
    for (size_t y = 0; y < to; y++) {
        uint8_t *line = plain + y * row;
        const uint8_t *from = rgba + (y * side / to) * side * 4;
        *line++ = 0;
        for (size_t x = 0; x < to; x++) memcpy(line + x * 4, from + (x * side / to) * 4, 4);
    }
    static const uint8_t head[8] = {0x89, 'P', 'N', 'G', '\r', '\n', 0x1A, '\n'};
    memcpy(out, head, sizeof head);
    uint8_t *chunk = out + sizeof head, *p = png_begin(chunk, "IHDR");
    p = png_u32(png_u32(p, (uint32_t)to), (uint32_t)to);
    memcpy(p, (const uint8_t[]){8, 6, 0, 0, 0}, 5);
    chunk = png_end(chunk, p + 5);
    p = png_begin(chunk, "IDAT");
    *p++ = 0x78; *p++ = 0x01;
    for (size_t at = 0; at < raw;) {
        const size_t part = raw - at > 65535 ? 65535 : raw - at;
        *p++ = at + part == raw;
        *p++ = (uint8_t)part; *p++ = (uint8_t)(part >> 8);
        *p++ = (uint8_t)~part; *p++ = (uint8_t)(~part >> 8);
        memcpy(p, plain + at, part);
        p += part;
        at += part;
    }
    uint32_t a = 1, b = 0;
    for (size_t i = 0; i < raw; i++) { a = (a + plain[i]) % 65521; b = (b + a) % 65521; }
    chunk = png_end(chunk, png_u32(p, b << 16 | a));
    chunk = png_end(chunk, png_begin(chunk, "IEND"));
    free(plain);
    *size = (size_t)(chunk - out);
    return out;
}
