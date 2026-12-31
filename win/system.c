// What the window asks of Windows. The same functions as mac/look.m and mac/media.m.
#define COBJMACROS
#include <windows.h>
#include <objbase.h>
#include <mmdeviceapi.h>
#include <audioclient.h>
#include <shellapi.h>
#include <wincrypt.h>
#include <stdint.h>
#include <string.h>

static uint32_t posed;

// Bit 0: dark. Bit 1: reduce motion. Bit 2: solid surfaces, always. Bit 3: increase contrast.
uint32_t bloodson_look(void) {
    static uint32_t kept;
    static ULONGLONG next_ms;
    if (posed) return (posed == 2 ? 1u : 0u) | 4u;
    ULONGLONG now = GetTickCount64();
    if (next_ms != 0 && now < next_ms) return kept;
    next_ms = now + 10000ULL;
    uint32_t out = 4u;
    DWORD light = 1, size = sizeof light;
    if (RegGetValueW(HKEY_CURRENT_USER, L"Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize", L"AppsUseLightTheme",
                     RRF_RT_REG_DWORD, NULL, &light, &size) == ERROR_SUCCESS && light == 0) out |= 1u;
    BOOL moves = TRUE;
    if (SystemParametersInfoW(SPI_GETCLIENTAREAANIMATION, 0, &moves, 0) && !moves) out |= 2u;
    HIGHCONTRASTW hc = { .cbSize = sizeof hc };
    if (SystemParametersInfoW(SPI_GETHIGHCONTRAST, sizeof hc, &hc, 0) && (hc.dwFlags & HCF_HIGHCONTRASTON)) out |= 8u;
    kept = out;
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
uint32_t bloodson_pic_decode(const uint8_t *src, uint64_t src_n, uint32_t side, uint8_t *dst, uint64_t dst_cap) {
    (void)src; (void)src_n; (void)side; (void)dst; (void)dst_cap; return 0;
}
uint64_t bloodson_net_send(const uint8_t *m, uint64_t mn, const uint8_t *u, uint64_t un, const uint8_t *h, uint64_t hn,
    const uint8_t *b, uint64_t bn, uint64_t t, uint64_t mx, uint32_t *st, uint64_t *len) {
    (void)m; (void)mn; (void)u; (void)un; (void)h; (void)hn; (void)b; (void)bn; (void)t; (void)mx;
    if (st) *st = 0; if (len) *len = 0; return 0;
}
uint32_t bloodson_net_tell(const uint8_t *u, uint64_t un, const uint8_t *n, uint64_t nn, const uint8_t *m, uint64_t mn, const uint8_t *k, uint64_t kn, const uint8_t *b, uint64_t bn) {
    (void)u; (void)un; (void)n; (void)nn; (void)m; (void)mn; (void)k; (void)kn; (void)b; (void)bn;
    return 0;
}
void bloodson_net_take(uint64_t h, uint8_t *dst, uint64_t n) { (void)h; (void)dst; (void)n; }
int32_t bloodson_wake_open(void) { return -1; }
void bloodson_wake_ring(void) {}
void bloodson_wake_drain(void) {}
uint32_t bloodson_clock_arm(float bx, float by, float bw, float bh, float tx, float ty, float tw, float th,
    uint32_t ar, uint32_t bg, uint32_t ld, uint32_t tr, uint32_t sf, uint32_t ed, uint64_t em, uint64_t ts) {
    (void)bx; (void)by; (void)bw; (void)bh; (void)tx; (void)ty; (void)tw; (void)th;
    (void)ar; (void)bg; (void)ld; (void)tr; (void)sf; (void)ed; (void)em; (void)ts; return 0;
}
void bloodson_clock_hide(void) {}
uint64_t bloodson_clock_elapsed_ms(void) { return 0; }
void bloodson_clock_tune_window(void) {}
uint32_t bloodson_clock_occluded(void) { return 0; }

static int wide(const uint8_t *p, uint64_t n, wchar_t *to, int room) {
    int got = MultiByteToWideChar(CP_UTF8, 0, (const char *)p, (int)n, to, room - 1);
    if (got <= 0) return 0;
    to[got] = 0;
    return 1;
}

// Runs a command line without a console window. Its output goes to the file `out`.
int64_t bloodson_quiet(const uint8_t *line, uint64_t n, const uint8_t *out, uint64_t out_n, uint64_t ms) {
    wchar_t text[8192], file[2048];
    if (!wide(line, n, text, 8192) || !wide(out, out_n, file, 2048)) return -1;
    SECURITY_ATTRIBUTES keep = {sizeof keep, 0, TRUE};
    HANDLE to = CreateFileW(file, GENERIC_WRITE, FILE_SHARE_READ, &keep, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0);
    if (to == INVALID_HANDLE_VALUE) return -1;
    STARTUPINFOW how = {sizeof how};
    how.dwFlags = STARTF_USESTDHANDLES;
    how.hStdOutput = to;
    how.hStdError = to;
    PROCESS_INFORMATION it;
    int64_t code = -1;
    if (CreateProcessW(0, text, 0, 0, TRUE, CREATE_NO_WINDOW, 0, 0, &how, &it)) {
        DWORD end = 1;
        if (WaitForSingleObject(it.hProcess, (DWORD)ms) == WAIT_OBJECT_0 && GetExitCodeProcess(it.hProcess, &end)) code = end;
        else TerminateProcess(it.hProcess, 1);
        CloseHandle(it.hThread);
        CloseHandle(it.hProcess);
    }
    CloseHandle(to);
    return code;
}

uint32_t bloodson_start(const uint8_t *path, uint64_t n) {
    wchar_t file[2048];
    if (!wide(path, n, file, 2048)) return 0;
    STARTUPINFOW how = {sizeof how};
    PROCESS_INFORMATION it;
    if (!CreateProcessW(file, 0, 0, 0, FALSE, 0, 0, 0, &how, &it)) return 0;
    CloseHandle(it.hThread);
    CloseHandle(it.hProcess);
    return 1;
}

// Opens a web page in the browser.
uint32_t bloodson_browse(const uint8_t *url, uint64_t n) {
    wchar_t page[4097];
    if (n < 9 || n > 4000 || memcmp(url, "https://", 8) || !wide(url, n, page, 4097)) return 0;
    return (INT_PTR)ShellExecuteW(NULL, L"open", page, NULL, NULL, SW_SHOWNORMAL) > 32;
}

// Sign-ins of music services, in a file that the system encrypts for this account.
uint32_t bloodson_vault_keep(const uint8_t *file, uint64_t fn, const uint8_t *secret, uint64_t n) {
    wchar_t path[2048], fresh[2052];
    if (fn == 0 || n > 65536 || !wide(file, fn, path, 2048)) return 0;
    if (n == 0) return DeleteFileW(path) || GetLastError() == ERROR_FILE_NOT_FOUND || GetLastError() == ERROR_PATH_NOT_FOUND;
    lstrcpyW(fresh, path);
    lstrcatW(fresh, L".new");
    DATA_BLOB plain = {(DWORD)n, (BYTE *)secret}, locked = {0};
    if (!CryptProtectData(&plain, L"Bloodson", NULL, NULL, NULL, CRYPTPROTECT_UI_FORBIDDEN, &locked)) return 0;
    DWORD done = 0;
    BOOL ok = FALSE;
    HANDLE f = CreateFileW(fresh, GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    if (f != INVALID_HANDLE_VALUE) {
        ok = WriteFile(f, locked.pbData, locked.cbData, &done, NULL) && done == locked.cbData;
        ok = CloseHandle(f) && ok;
        ok = ok && MoveFileExW(fresh, path, MOVEFILE_REPLACE_EXISTING);
        if (!ok) DeleteFileW(fresh);
    }
    LocalFree(locked.pbData);
    return ok ? 1 : 0;
}

uint64_t bloodson_vault_read(const uint8_t *file, uint64_t fn, uint8_t *out, uint64_t room) {
    wchar_t path[2048];
    if (fn == 0 || !wide(file, fn, path, 2048)) return UINT64_MAX;
    HANDLE f = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
    if (f == INVALID_HANDLE_VALUE) return GetLastError() == ERROR_FILE_NOT_FOUND || GetLastError() == ERROR_PATH_NOT_FOUND ? 0 : UINT64_MAX;
    static BYTE raw[131072];
    DWORD n = 0;
    BOOL ok = ReadFile(f, raw, sizeof raw, &n, NULL);
    CloseHandle(f);
    DATA_BLOB locked = {n, raw}, plain = {0};
    if (!ok || !CryptUnprotectData(&locked, NULL, NULL, NULL, NULL, CRYPTPROTECT_UI_FORBIDDEN, &plain)) return UINT64_MAX;
    uint64_t len = plain.cbData <= room ? plain.cbData : UINT64_MAX;
    if (len != UINT64_MAX) memcpy(out, plain.pbData, plain.cbData);
    SecureZeroMemory(plain.pbData, plain.cbData);
    LocalFree(plain.pbData);
    return len;
}

// What this computer plays, recorded from the default output.
static const GUID ID_ENUM = {0xBCDE0395, 0xE52F, 0x467C, {0x8E, 0x3D, 0xC4, 0x57, 0x92, 0x91, 0x69, 0x2E}};
static const GUID ID_IENUM = {0xA95664D2, 0x9614, 0x4F35, {0xA7, 0x46, 0xDE, 0x8D, 0xB6, 0x36, 0x17, 0xE6}};
static const GUID ID_CLIENT = {0x1CB9AD4C, 0xDBFA, 0x4C32, {0xB1, 0x78, 0xC2, 0xF5, 0x68, 0xA7, 0x03, 0xB2}};
static const GUID ID_CAPTURE = {0xC8ADBD64, 0xE71E, 0x48A0, {0xA4, 0xDE, 0x18, 0x5C, 0x39, 0x5C, 0xD3, 0x17}};
static IAudioClient *sound_client;
static IAudioCaptureClient *sound_capture;
static uint32_t sound_rate, sound_channels;
static double sound_tone = -1;

void bloodson_sound_close(void) {
    if (sound_client) IAudioClient_Stop(sound_client);
    if (sound_capture) IAudioCaptureClient_Release(sound_capture);
    if (sound_client) IAudioClient_Release(sound_client);
    sound_capture = NULL;
    sound_client = NULL;
    sound_tone = -1;
}

uint32_t bloodson_sound_open(uint32_t test) {
    bloodson_sound_close();
    if (test) { sound_tone = 0; return sound_rate = 48000; }
    CoInitializeEx(NULL, COINIT_MULTITHREADED);
    IMMDeviceEnumerator *all = NULL;
    IMMDevice *out = NULL;
    WAVEFORMATEX *form = NULL;
    BOOL ok = SUCCEEDED(CoCreateInstance(&ID_ENUM, NULL, CLSCTX_ALL, &ID_IENUM, (void **)&all))
        && SUCCEEDED(IMMDeviceEnumerator_GetDefaultAudioEndpoint(all, eRender, eConsole, &out))
        && SUCCEEDED(IMMDevice_Activate(out, &ID_CLIENT, CLSCTX_ALL, NULL, (void **)&sound_client))
        && SUCCEEDED(IAudioClient_GetMixFormat(sound_client, &form)) && form->wBitsPerSample == 32 && form->nChannels > 0;
    if (ok) {
        // Shared outputs mix in 32-bit floats. Windows itself brings them to 48000 a second.
        form->nSamplesPerSec = 48000;
        form->nAvgBytesPerSec = 48000 * form->nBlockAlign;
        sound_rate = 48000;
        sound_channels = form->nChannels;
        ok = SUCCEEDED(IAudioClient_Initialize(sound_client, AUDCLNT_SHAREMODE_SHARED, AUDCLNT_STREAMFLAGS_LOOPBACK | AUDCLNT_STREAMFLAGS_AUTOCONVERTPCM | AUDCLNT_STREAMFLAGS_SRC_DEFAULT_QUALITY, 2000000, 0, form, NULL))
            && SUCCEEDED(IAudioClient_GetService(sound_client, &ID_CAPTURE, (void **)&sound_capture)) && SUCCEEDED(IAudioClient_Start(sound_client));
    }
    if (form) CoTaskMemFree(form);
    if (out) IMMDevice_Release(out);
    if (all) IMMDeviceEnumerator_Release(all);
    if (!ok) { bloodson_sound_close(); return 0; }
    return sound_rate;
}

static int16_t sound_step(float x) { return (int16_t)((x > 1 ? 1 : x < -1 ? -1 : x) * 32767); }

uint64_t bloodson_sound_read(uint8_t *out, uint64_t room, uint64_t ms) {
    uint64_t n = 0;
    if (sound_tone >= 0) {
        Sleep((DWORD)ms);
        for (; n < 48 * ms && (n + 1) * 4 <= room; n++) {
            double at = sound_tone - (long)sound_tone, v = (at < 0.5 ? 4 * at - 1 : 3 - 4 * at) * 2000;
            int16_t both[2] = {(int16_t)v, (int16_t)v};
            memcpy(out + n * 4, both, 4);
            sound_tone += 220.0 / 48000;
        }
        return n * 4;
    }
    if (!sound_capture) return 0;
    UINT32 next = 0;
    // Nothing arrives while nothing plays.
    for (uint64_t i = 0; i < ms / 5 + 1 && SUCCEEDED(IAudioCaptureClient_GetNextPacketSize(sound_capture, &next)) && next == 0; i++) Sleep(5);
    while (next > 0 && (n + next) * 4 <= room) {
        BYTE *data;
        UINT32 frames;
        DWORD flags;
        if (IAudioCaptureClient_GetBuffer(sound_capture, &data, &frames, &flags, NULL, NULL) != S_OK) break;
        const float *x = (const float *)data;
        for (UINT32 i = 0; i < frames; i++) {
            const float *f = x + i * sound_channels;
            int16_t both[2] = {0, 0};
            if (!(flags & AUDCLNT_BUFFERFLAGS_SILENT)) { both[0] = sound_step(f[0]); both[1] = sound_step(f[sound_channels > 1 ? 1 : 0]); }
            memcpy(out + (n + i) * 4, both, 4);
        }
        n += frames;
        IAudioCaptureClient_ReleaseBuffer(sound_capture, frames);
        if (FAILED(IAudioCaptureClient_GetNextPacketSize(sound_capture, &next))) break;
    }
    return n * 4;
}
