// Shows what plays in Windows' own player controls and takes media keys, through
// SystemMediaTransportControls. The same functions as mac/media.m. The interfaces come from the headers of the
// Windows SDK; the ids below are copied from the same headers, which only declare them for C.
#define COBJMACROS
#include <windows.h>
#include <objidl.h>
#include <roapi.h>
#include <winstring.h>
#include <shcore.h>
#include <windows.media.h>
#include <windows.storage.streams.h>
#include <systemmediatransportcontrolsinterop.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include "../png.h"

void bloodson_wake_ring(void);

typedef __x_ABI_CWindows_CMedia_CISystemMediaTransportControls Controls;
typedef __x_ABI_CWindows_CMedia_CISystemMediaTransportControls2 Controls2;
typedef __x_ABI_CWindows_CMedia_CISystemMediaTransportControlsDisplayUpdater Updater;
typedef __x_ABI_CWindows_CMedia_CISystemMediaTransportControlsTimelineProperties Timeline;
typedef __x_ABI_CWindows_CMedia_CIMusicDisplayProperties Music;
typedef __x_ABI_CWindows_CMedia_CIMusicDisplayProperties2 Music2;
typedef __x_ABI_CWindows_CStorage_CStreams_CIRandomAccessStream Stream;
typedef __x_ABI_CWindows_CStorage_CStreams_CIRandomAccessStreamReference Picture;
typedef __x_ABI_CWindows_CStorage_CStreams_CIRandomAccessStreamReferenceStatics Pictures;
typedef __x_ABI_CWindows_CFoundation_CTimeSpan Span;
typedef __FITypedEventHandler_2_Windows__CMedia__CSystemMediaTransportControls_Windows__CMedia__CSystemMediaTransportControlsButtonPressedEventArgs OnButton;
typedef __FITypedEventHandler_2_Windows__CMedia__CSystemMediaTransportControls_Windows__CMedia__CSystemMediaTransportControlsButtonPressedEventArgsVtbl OnButtonTable;
typedef __FITypedEventHandler_2_Windows__CMedia__CSystemMediaTransportControls_Windows__CMedia__CPlaybackPositionChangeRequestedEventArgs OnPlace;
typedef __FITypedEventHandler_2_Windows__CMedia__CSystemMediaTransportControls_Windows__CMedia__CPlaybackPositionChangeRequestedEventArgsVtbl OnPlaceTable;

static const IID id_unknown = {0x00000000, 0x0000, 0x0000, {0xC0, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x46}};
static const IID id_agile = {0x94ea2b94, 0xe9cc, 0x49e0, {0xc0, 0xff, 0xee, 0x64, 0xca, 0x8f, 0x5b, 0x90}};
static const IID id_stream = {0x0000000c, 0x0000, 0x0000, {0xC0, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x46}};
static const IID id_interop = {0xddb0472d, 0xc911, 0x4a1f, {0x86, 0xd9, 0xdc, 0x3d, 0x71, 0xa9, 0x5f, 0x5a}};
static const IID id_controls = {0x99fa3ff4, 0x1742, 0x42a6, {0x90, 0x2e, 0x08, 0x7d, 0x41, 0xf9, 0x65, 0xec}};
static const IID id_controls2 = {0xea98d2f6, 0x7f3c, 0x4af2, {0xa5, 0x86, 0x72, 0x88, 0x98, 0x08, 0xef, 0xb1}};
static const IID id_timeline = {0x5125316a, 0xc3a2, 0x475b, {0x85, 0x07, 0x93, 0x53, 0x4d, 0xc8, 0x8f, 0x15}};
static const IID id_music2 = {0x00368462, 0x97d3, 0x44b9, {0xb0, 0x0f, 0x00, 0x8a, 0xfc, 0xef, 0xaf, 0x18}};
static const IID id_random = {0x905a0fe1, 0xbc53, 0x11df, {0x8c, 0x49, 0x00, 0x1e, 0x4f, 0xc6, 0x86, 0xda}};
static const IID id_pictures = {0x857309dc, 0x3fbf, 0x4e7d, {0x98, 0x6f, 0xef, 0x3b, 0x1a, 0x07, 0xa9, 0x64}};
static const IID id_on_button = {0x0557e996, 0x7b23, 0x5bae, {0xaa, 0x81, 0xea, 0x0d, 0x67, 0x11, 0x43, 0xa4}};
static const IID id_on_place = {0x44e34f15, 0xbdc0, 0x50a7, {0xac, 0xe4, 0x39, 0xe9, 0x1f, 0xb7, 0x53, 0xf1}};

// Windows calls the handlers on threads of its own, so the requests are kept behind a lock.
enum { WAITING = 16 };
static SRWLOCK lock = SRWLOCK_INIT;
static uint32_t waiting[WAITING], waiting_n;
static uint64_t seek_to;

static Controls *controls;
static Controls2 *controls2;
static Updater *updater;
static Picture *cover;

static void ask(uint32_t what, uint64_t place) {
    AcquireSRWLockExclusive(&lock);
    if (waiting_n < WAITING) {
        waiting[waiting_n++] = what;
        if (what == 6) seek_to = place;
    }
    ReleaseSRWLockExclusive(&lock);
    bloodson_wake_ring();
}

// The two handlers live as long as the program, so counting references does nothing. They say that they
// may be called on any thread; otherwise Windows would look for a way to pass each call to the main one.
static HRESULT same(void *self, REFIID wanted, const IID *own, void **out) {
    if (!out) return E_POINTER;
    if (IsEqualGUID(wanted, &id_unknown) || IsEqualGUID(wanted, &id_agile) || IsEqualGUID(wanted, own)) { *out = self; return S_OK; }
    *out = NULL;
    return E_NOINTERFACE;
}

static HRESULT STDMETHODCALLTYPE button_query(OnButton *self, REFIID id, void **out) { return same(self, id, &id_on_button, out); }
static ULONG STDMETHODCALLTYPE button_count(OnButton *self) { (void)self; return 1; }
static HRESULT STDMETHODCALLTYPE button_pressed(OnButton *self, Controls *from, __x_ABI_CWindows_CMedia_CISystemMediaTransportControlsButtonPressedEventArgs *what) {
    (void)self; (void)from;
    enum __x_ABI_CWindows_CMedia_CSystemMediaTransportControlsButton button;
    if (!what || FAILED(what->lpVtbl->get_Button(what, &button))) return S_OK;
    switch (button) {
        case SystemMediaTransportControlsButton_Play: ask(1, 0); break;
        case SystemMediaTransportControlsButton_Pause:
        case SystemMediaTransportControlsButton_Stop: ask(2, 0); break;
        case SystemMediaTransportControlsButton_Next: ask(4, 0); break;
        case SystemMediaTransportControlsButton_Previous: ask(5, 0); break;
        default: break;
    }
    return S_OK;
}
static OnButtonTable button_table = {.QueryInterface = button_query, .AddRef = button_count, .Release = button_count, .Invoke = button_pressed};
static OnButton on_button = {&button_table};

static HRESULT STDMETHODCALLTYPE place_query(OnPlace *self, REFIID id, void **out) { return same(self, id, &id_on_place, out); }
static ULONG STDMETHODCALLTYPE place_count(OnPlace *self) { (void)self; return 1; }
static HRESULT STDMETHODCALLTYPE place_asked(OnPlace *self, Controls *from, __x_ABI_CWindows_CMedia_CIPlaybackPositionChangeRequestedEventArgs *what) {
    (void)self; (void)from;
    Span to = {0};
    if (what && SUCCEEDED(what->lpVtbl->get_RequestedPlaybackPosition(what, &to))) ask(6, to.Duration > 0 ? (uint64_t)to.Duration / 10000000u : 0);
    return S_OK;
}
static OnPlaceTable place_table = {.QueryInterface = place_query, .AddRef = place_count, .Release = place_count, .Invoke = place_asked};
static OnPlace on_place = {&place_table};

static HRESULT factory(const wchar_t *name, const IID *id, void **out) {
    HSTRING text = NULL;
    HRESULT r = WindowsCreateString(name, (UINT32)wcslen(name), &text);
    if (SUCCEEDED(r)) r = RoGetActivationFactory(text, id, out);
    WindowsDeleteString(text);
    return r;
}

static HRESULT fresh(const wchar_t *name, const IID *id, void **out) {
    HSTRING text = NULL;
    IInspectable *it = NULL;
    HRESULT r = WindowsCreateString(name, (UINT32)wcslen(name), &text);
    if (SUCCEEDED(r)) r = RoActivateInstance(text, &it);
    WindowsDeleteString(text);
    if (FAILED(r)) return r;
    r = it->lpVtbl->QueryInterface(it, id, out);
    it->lpVtbl->Release(it);
    return r;
}

static BOOL CALLBACK main_window(HWND w, LPARAM to) {
    if (!IsWindowVisible(w) || GetWindow(w, GW_OWNER)) return TRUE;
    *(HWND *)to = w;
    return FALSE;
}

static void hook_up(void) {
    static BOOL tried;
    if (tried) return;
    HWND window = NULL;
    EnumThreadWindows(GetCurrentThreadId(), main_window, (LPARAM)&window);
    // The window may not be there yet; the next update tries again.
    if (!window) return;
    tried = TRUE;
    // The toolkit has set this thread up already in most cases, which is as good.
    (void)RoInitialize(RO_INIT_SINGLETHREADED);
    ISystemMediaTransportControlsInterop *interop = NULL;
    if (FAILED(factory(L"Windows.Media.SystemMediaTransportControls", &id_interop, (void **)&interop))) return;
    HRESULT r = interop->lpVtbl->GetForWindow(interop, window, &id_controls, (void **)&controls);
    interop->lpVtbl->Release(interop);
    if (FAILED(r) || !controls) { controls = NULL; return; }
    EventRegistrationToken token;
    if (FAILED(controls->lpVtbl->get_DisplayUpdater(controls, &updater)) || FAILED(controls->lpVtbl->add_ButtonPressed(controls, &on_button, &token))) {
        if (updater) updater->lpVtbl->Release(updater);
        controls->lpVtbl->Release(controls);
        updater = NULL;
        controls = NULL;
        return;
    }
    controls->lpVtbl->put_IsPlayEnabled(controls, TRUE);
    controls->lpVtbl->put_IsPauseEnabled(controls, TRUE);
    controls->lpVtbl->put_IsStopEnabled(controls, TRUE);
    controls->lpVtbl->put_IsNextEnabled(controls, TRUE);
    controls->lpVtbl->put_IsPreviousEnabled(controls, TRUE);
    if (SUCCEEDED(controls->lpVtbl->QueryInterface(controls, &id_controls2, (void **)&controls2)))
        controls2->lpVtbl->add_PlaybackPositionChangeRequested(controls2, &on_place, &token);
    else controls2 = NULL;
}

// UTF-8 as the kind of text these interfaces take. NULL is the empty text.
static HSTRING words(const uint8_t *p, uint64_t n) {
    HSTRING out = NULL;
    if (n == 0 || n > 65536) return NULL;
    int len = MultiByteToWideChar(CP_UTF8, 0, (const char *)p, (int)n, NULL, 0);
    wchar_t *w = len > 0 ? malloc((size_t)len * sizeof *w) : NULL;
    if (!w) return NULL;
    MultiByteToWideChar(CP_UTF8, 0, (const char *)p, (int)n, w, len);
    if (FAILED(WindowsCreateString(w, (UINT32)len, &out))) out = NULL;
    free(w);
    return out;
}

static void show_time(uint64_t length, uint64_t at) {
    Timeline *t = NULL;
    if (!controls2 || FAILED(fresh(L"Windows.Media.SystemMediaTransportControlsTimelineProperties", &id_timeline, (void **)&t))) return;
    // In steps of 100 nanoseconds. Live radio has no end and cannot be moved in.
    const Span zero = {0}, end = {(INT64)length * 10000000}, here = {(INT64)(at < length ? at : length) * 10000000};
    t->lpVtbl->put_StartTime(t, zero);
    t->lpVtbl->put_MinSeekTime(t, zero);
    t->lpVtbl->put_EndTime(t, end);
    t->lpVtbl->put_MaxSeekTime(t, end);
    t->lpVtbl->put_Position(t, here);
    controls2->lpVtbl->UpdateTimelineProperties(controls2, t);
    t->lpVtbl->Release(t);
}

// state: 0 nothing to show, 1 playing, 2 paused. Times are in seconds; a length of 0 means live.
void bloodson_media_show(const uint8_t *title, uint64_t title_n, const uint8_t *artist, uint64_t artist_n,
                         const uint8_t *album, uint64_t album_n, uint64_t length, uint64_t at, uint32_t state) {
    if (state != 0) hook_up();
    if (!controls) return;
    if (state == 0) {
        updater->lpVtbl->ClearAll(updater);
        updater->lpVtbl->Update(updater);
        controls->lpVtbl->put_PlaybackStatus(controls, MediaPlaybackStatus_Stopped);
        controls->lpVtbl->put_IsEnabled(controls, FALSE);
        return;
    }
    controls->lpVtbl->put_IsEnabled(controls, TRUE);
    updater->lpVtbl->put_Type(updater, MediaPlaybackType_Music);
    Music *music = NULL;
    if (SUCCEEDED(updater->lpVtbl->get_MusicProperties(updater, &music)) && music) {
        HSTRING name = words(title, title_n), who = words(artist, artist_n), on = words(album, album_n);
        music->lpVtbl->put_Title(music, name);
        music->lpVtbl->put_Artist(music, who);
        Music2 *more = NULL;
        if (SUCCEEDED(music->lpVtbl->QueryInterface(music, &id_music2, (void **)&more))) {
            more->lpVtbl->put_AlbumTitle(more, on);
            more->lpVtbl->Release(more);
        }
        WindowsDeleteString(name);
        WindowsDeleteString(who);
        WindowsDeleteString(on);
        music->lpVtbl->Release(music);
    }
    updater->lpVtbl->put_Thumbnail(updater, cover);
    updater->lpVtbl->Update(updater);
    controls->lpVtbl->put_PlaybackStatus(controls, state == 1 ? MediaPlaybackStatus_Playing : MediaPlaybackStatus_Paused);
    show_time(length, at);
}

// The cover as RGBA rows, `side` pixels square; no bytes clears it. Shown with the next update.
void bloodson_media_cover(const uint8_t *rgba, uint64_t n, uint64_t side) {
    if (cover) cover->lpVtbl->Release(cover);
    cover = NULL;
    size_t size = 0;
    uint8_t *png = bloodson_png(rgba, n, side, &size);
    if (!png) return;
    (void)RoInitialize(RO_INIT_SINGLETHREADED);
    Stream *memory = NULL;
    IStream *pen = NULL;
    Pictures *pictures = NULL;
    ULONG done = 0;
    if (SUCCEEDED(fresh(L"Windows.Storage.Streams.InMemoryRandomAccessStream", &id_random, (void **)&memory))
        && SUCCEEDED(CreateStreamOverRandomAccessStream((IUnknown *)memory, &id_stream, (void **)&pen))
        && SUCCEEDED(pen->lpVtbl->Write(pen, png, (ULONG)size, &done)) && done == size
        && SUCCEEDED(pen->lpVtbl->Commit(pen, STGC_DEFAULT))
        && SUCCEEDED(memory->lpVtbl->Seek(memory, 0))
        && SUCCEEDED(factory(L"Windows.Storage.Streams.RandomAccessStreamReference", &id_pictures, (void **)&pictures))
        && FAILED(pictures->lpVtbl->CreateFromStream(pictures, memory, &cover))) cover = NULL;
    if (pictures) pictures->lpVtbl->Release(pictures);
    if (pen) pen->lpVtbl->Release(pen);
    if (memory) memory->lpVtbl->Release(memory);
    free(png);
}

// The oldest request, or 0: 1 play, 2 pause, 4 next, 5 previous, 6 go to a position.
uint32_t bloodson_media_take(void) {
    AcquireSRWLockExclusive(&lock);
    uint32_t first = waiting_n > 0 ? waiting[0] : 0;
    if (waiting_n > 0) {
        waiting_n--;
        memmove(waiting, waiting + 1, waiting_n * sizeof waiting[0]);
    }
    ReleaseSRWLockExclusive(&lock);
    return first;
}

// The position that request 6 names, in seconds.
uint64_t bloodson_media_position(void) {
    AcquireSRWLockShared(&lock);
    uint64_t at = seek_to;
    ReleaseSRWLockShared(&lock);
    return at;
}
