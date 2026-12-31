// What the window asks of Windows. The same functions as mac/look.m and mac/media.m.
#include <windows.h>
#include <stdint.h>

static uint32_t posed;

// Bit 0: dark. Bit 1: reduce motion. Bit 2: solid surfaces, always. Bit 3: increase contrast.
uint32_t bloodson_look(void) {
    if (posed) return (posed == 2 ? 1u : 0u) | 4u;
    uint32_t out = 4u;
    DWORD light = 1, size = sizeof light;
    if (RegGetValueW(HKEY_CURRENT_USER, L"Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize", L"AppsUseLightTheme",
                     RRF_RT_REG_DWORD, NULL, &light, &size) == ERROR_SUCCESS && light == 0) out |= 1u;
    BOOL moves = TRUE;
    if (SystemParametersInfoW(SPI_GETCLIENTAREAANIMATION, 0, &moves, 0) && !moves) out |= 2u;
    HIGHCONTRASTW hc = { .cbSize = sizeof hc };
    if (SystemParametersInfoW(SPI_GETHIGHCONTRAST, sizeof hc, &hc, 0) && (hc.dwFlags & HCF_HIGHCONTRASTON)) out |= 8u;
    return out;
}

uint32_t bloodson_region(void) {
    wchar_t code[8];
    if (GetUserDefaultGeoName(code, 8) != 3) return 0;
    if (code[0] < L'A' || code[0] > L'Z' || code[1] < L'A' || code[1] > L'Z') return 0;
    return ((uint32_t)code[0] << 8) | (uint32_t)code[1];
}

void bloodson_pose(uint32_t how) { posed = how; }

// The system's player controls are not connected yet.
void bloodson_media_show(const uint8_t *a, uint64_t an, const uint8_t *b, uint64_t bn, const uint8_t *c, uint64_t cn, uint64_t length, uint64_t at, uint32_t state) {
    (void)a; (void)an; (void)b; (void)bn; (void)c; (void)cn; (void)length; (void)at; (void)state;
}
void bloodson_media_cover(const uint8_t *rgba, uint64_t n, uint64_t side) { (void)rgba; (void)n; (void)side; }
uint32_t bloodson_media_take(void) { return 0; }
uint64_t bloodson_media_position(void) { return 0; }

// The menu bar item and the mini player exist on a Mac only.
void bloodson_menubar(uint32_t on) { (void)on; }
void bloodson_mini(void) {}
