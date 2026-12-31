// What the window asks of Windows. The same functions as mac/look.m and mac/media.m.
#include <windows.h>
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
