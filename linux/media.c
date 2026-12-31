// Shows what plays to the desktop and takes its requests, over MPRIS on the D-Bus session bus. The same
// functions as mac/media.m. libdbus is opened while running, so a system without it only lacks this.
// Everything here runs on the main thread; the bus wakes the window through `bloodson_wake_watch`.
#include <dlfcn.h>
#include <fcntl.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include "../png.h"

void bloodson_wake_watch(int fd, int on);
void bloodson_wake_ring(void);

// The parts of libdbus used here, as its documentation declares them.
typedef struct DBusConnection DBusConnection;
typedef struct DBusMessage DBusMessage;
// Larger than the library's own, which is opaque.
typedef union { void *align; uint64_t room[32]; } Iter;

#define BUS_CALLS(X) \
    X(DBusConnection *, bus_get_private, (int, void *)) \
    X(int, bus_request_name, (DBusConnection *, const char *, unsigned, void *)) \
    X(void, connection_set_exit_on_disconnect, (DBusConnection *, uint32_t)) \
    X(uint32_t, connection_get_unix_fd, (DBusConnection *, int *)) \
    X(uint32_t, connection_read_write, (DBusConnection *, int)) \
    X(DBusMessage *, connection_pop_message, (DBusConnection *)) \
    X(uint32_t, connection_send, (DBusConnection *, DBusMessage *, uint32_t *)) \
    X(void, connection_flush, (DBusConnection *)) \
    X(void, connection_close, (DBusConnection *)) \
    X(void, connection_unref, (DBusConnection *)) \
    X(DBusMessage *, message_new_signal, (const char *, const char *, const char *)) \
    X(DBusMessage *, message_new_method_return, (DBusMessage *)) \
    X(DBusMessage *, message_new_error, (DBusMessage *, const char *, const char *)) \
    X(void, message_unref, (DBusMessage *)) \
    X(int, message_get_type, (DBusMessage *)) \
    X(uint32_t, message_get_no_reply, (DBusMessage *)) \
    X(uint32_t, message_is_signal, (DBusMessage *, const char *, const char *)) \
    X(const char *, message_get_path, (DBusMessage *)) \
    X(const char *, message_get_interface, (DBusMessage *)) \
    X(const char *, message_get_member, (DBusMessage *)) \
    X(uint32_t, message_iter_init, (DBusMessage *, Iter *)) \
    X(uint32_t, message_iter_next, (Iter *)) \
    X(int, message_iter_get_arg_type, (Iter *)) \
    X(void, message_iter_get_basic, (Iter *, void *)) \
    X(void, message_iter_init_append, (DBusMessage *, Iter *)) \
    X(uint32_t, message_iter_append_basic, (Iter *, int, const void *)) \
    X(uint32_t, message_iter_open_container, (Iter *, int, const char *, Iter *)) \
    X(uint32_t, message_iter_close_container, (Iter *, Iter *)) \
    X(uint32_t, validate_utf8, (const char *, void *))

#define FIELD(ret, name, args) ret (*name) args;
static struct { BUS_CALLS(FIELD) } bus;

enum { SESSION = 0, METHOD_CALL = 1, DO_NOT_QUEUE = 4, NAME_IS_OURS = 1 };

static const char ROOT[] = "org.mpris.MediaPlayer2", PLAYER[] = "org.mpris.MediaPlayer2.Player";
static const char PROPERTIES[] = "org.freedesktop.DBus.Properties", PATH[] = "/org/mpris/MediaPlayer2";

enum { WAITING = 16 };
static uint32_t waiting[WAITING], waiting_n;
static uint64_t seek_to;

static DBusConnection *conn;
static int conn_fd = -1;
static char *title, *artist, *album;
static uint64_t length_s, at_ms, at_clock, track;
static uint32_t state;
static char art[512];
static unsigned art_n;

static uint64_t clock_ms(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (uint64_t)t.tv_sec * 1000 + (uint64_t)t.tv_nsec / 1000000;
}

static int64_t position_us(void) {
    uint64_t ms = at_ms + (state == 1 ? clock_ms() - at_clock : 0);
    if (length_s > 0 && ms > length_s * 1000) ms = length_s * 1000;
    return (int64_t)ms * 1000;
}

static bool ask(uint32_t what) {
    if (waiting_n == WAITING) return false;
    waiting[waiting_n++] = what;
    return true;
}

static void drop_cover(void) { if (art[0]) unlink(art); art[0] = 0; }

static void leave(void) {
    if (!conn) return;
    bloodson_wake_watch(conn_fd, 0);
    bus.connection_close(conn);
    bus.connection_unref(conn);
    conn = NULL;
}

static bool join(void) {
    static bool tried;
    if (conn || tried) return conn != NULL;
    tried = true;
    // Without a bus the library would start one of its own.
    if (!getenv("DBUS_SESSION_BUS_ADDRESS")) {
        const char *run = getenv("XDG_RUNTIME_DIR");
        char socket[512];
        if (!run || snprintf(socket, sizeof socket, "%s/bus", run) >= (int)sizeof socket || access(socket, F_OK) != 0) return false;
    }
    void *lib = dlopen("libdbus-1.so.3", RTLD_NOW | RTLD_LOCAL);
    if (!lib) return false;
#define LOAD(ret, name, args) if (!(bus.name = (ret (*) args)dlsym(lib, "dbus_" #name))) return false;
    BUS_CALLS(LOAD)
    if (!(conn = bus.bus_get_private(SESSION, NULL))) return false;
    bus.connection_set_exit_on_disconnect(conn, 0);
    if (!bus.connection_get_unix_fd(conn, &conn_fd)) { conn_fd = -1; leave(); return false; }
    if (bus.bus_request_name(conn, "org.mpris.MediaPlayer2.bloodson", DO_NOT_QUEUE, NULL) != NAME_IS_OURS) {
        // A second window has a name of its own.
        char name[80];
        snprintf(name, sizeof name, "org.mpris.MediaPlayer2.bloodson.instance%d", (int)getpid());
        if (bus.bus_request_name(conn, name, DO_NOT_QUEUE, NULL) != NAME_IS_OURS) { leave(); return false; }
    }
    atexit(drop_cover);
    bloodson_wake_watch(conn_fd, 1);
    // What came in while the name was asked for waits in the library, where the window does not see it.
    bloodson_wake_ring();
    return true;
}

// Values

static void variant(Iter *to, const char *type, const void *value) {
    Iter in;
    bus.message_iter_open_container(to, 'v', type, &in);
    bus.message_iter_append_basic(&in, type[0], value);
    bus.message_iter_close_container(to, &in);
}
static void text(Iter *to, const char *value) { variant(to, "s", &value); }
static void flag(Iter *to, uint32_t value) { variant(to, "b", &value); }
static void number(Iter *to, double value) { variant(to, "d", &value); }

static void list(Iter *to, const char *only) {
    Iter in, all;
    bus.message_iter_open_container(to, 'v', "as", &in);
    bus.message_iter_open_container(&in, 'a', "s", &all);
    if (only) bus.message_iter_append_basic(&all, 's', &only);
    bus.message_iter_close_container(&in, &all);
    bus.message_iter_close_container(to, &in);
}

static void track_path(char *to, size_t room) { snprintf(to, room, "/org/bloodson/track/%llu", (unsigned long long)track); }

// Opens an entry of a dictionary; `close_entry` ends it.
static void entry(Iter *all, Iter *one, const char *key) {
    bus.message_iter_open_container(all, 'e', NULL, one);
    bus.message_iter_append_basic(one, 's', &key);
}
static void close_entry(Iter *all, Iter *one) { bus.message_iter_close_container(all, one); }

static void metadata(Iter *to) {
    Iter in, all, one;
    bus.message_iter_open_container(to, 'v', "a{sv}", &in);
    bus.message_iter_open_container(&in, 'a', "{sv}", &all);
    if (state != 0) {
        char path[64];
        const char *id = path;
        track_path(path, sizeof path);
        entry(&all, &one, "mpris:trackid"); variant(&one, "o", &id); close_entry(&all, &one);
        entry(&all, &one, "xesam:title"); text(&one, title ? title : ""); close_entry(&all, &one);
        if (artist && *artist) { entry(&all, &one, "xesam:artist"); list(&one, artist); close_entry(&all, &one); }
        if (album && *album) { entry(&all, &one, "xesam:album"); text(&one, album); close_entry(&all, &one); }
        if (length_s > 0) {
            int64_t us = (int64_t)length_s * 1000000;
            entry(&all, &one, "mpris:length"); variant(&one, "x", &us); close_entry(&all, &one);
        }
        if (art[0]) {
            char url[sizeof art + 8];
            snprintf(url, sizeof url, "file://%s", art);
            entry(&all, &one, "mpris:artUrl"); text(&one, url); close_entry(&all, &one);
        }
    }
    bus.message_iter_close_container(&in, &all);
    bus.message_iter_close_container(to, &in);
}

// The names of what each interface tells. The first `CHANGING` of the player are sent when they change.
enum { CHANGING = 7 };
static const char *const root_names[] = {"CanQuit", "CanRaise", "HasTrackList", "Identity", "DesktopEntry", "SupportedUriSchemes", "SupportedMimeTypes", NULL};
static const char *const player_names[] = {"PlaybackStatus", "Metadata", "CanSeek", "CanPlay", "CanPause", "CanGoNext", "CanGoPrevious",
    "CanControl", "Position", "Rate", "MinimumRate", "MaximumRate", "Volume", NULL};

static const char *const *names_of(const char *iface) {
    return !strcmp(iface, ROOT) ? root_names : !strcmp(iface, PLAYER) ? player_names : NULL;
}

static bool known(const char *iface, const char *name) {
    const char *const *n = names_of(iface);
    for (; n && *n; n++) if (!strcmp(*n, name)) return true;
    return false;
}

static void value(Iter *to, const char *name) {
    if (!strcmp(name, "Identity")) text(to, "Bloodson");
    else if (!strcmp(name, "DesktopEntry")) text(to, "bloodson");
    else if (!strncmp(name, "Supported", 9)) list(to, NULL);
    else if (!strcmp(name, "PlaybackStatus")) text(to, state == 1 ? "Playing" : state == 2 ? "Paused" : "Stopped");
    else if (!strcmp(name, "Metadata")) metadata(to);
    else if (!strcmp(name, "Position")) { int64_t us = position_us(); variant(to, "x", &us); }
    // The volume belongs to the speakers and is not passed on.
    else if (strstr(name, "Rate") || !strcmp(name, "Volume")) number(to, 1.0);
    else if (!strcmp(name, "CanSeek")) flag(to, state != 0 && length_s > 0);
    else if (!strcmp(name, "CanControl") || !strcmp(name, "CanQuit")) flag(to, 1);
    else if (!strcmp(name, "CanRaise") || !strcmp(name, "HasTrackList")) flag(to, 0);
    else flag(to, state != 0);
}

static void values(Iter *to, const char *const *names, int most) {
    Iter all, one;
    bus.message_iter_open_container(to, 'a', "{sv}", &all);
    for (int i = 0; names[i] && i < most; i++) { entry(&all, &one, names[i]); value(&one, names[i]); close_entry(&all, &one); }
    bus.message_iter_close_container(to, &all);
}

// Requests

static const char ABOUT[] =
    "<!DOCTYPE node PUBLIC \"-//freedesktop//DTD D-BUS Object Introspection 1.0//EN\" \"http://www.freedesktop.org/standards/dbus/1.0/introspect.dtd\">"
    "<node><interface name='org.freedesktop.DBus.Introspectable'><method name='Introspect'><arg type='s' direction='out'/></method></interface>"
    "<interface name='org.freedesktop.DBus.Properties'>"
    "<method name='Get'><arg type='s' direction='in'/><arg type='s' direction='in'/><arg type='v' direction='out'/></method>"
    "<method name='GetAll'><arg type='s' direction='in'/><arg type='a{sv}' direction='out'/></method>"
    "<method name='Set'><arg type='s' direction='in'/><arg type='s' direction='in'/><arg type='v' direction='in'/></method>"
    "<signal name='PropertiesChanged'><arg type='s'/><arg type='a{sv}'/><arg type='as'/></signal></interface>"
    "<interface name='org.mpris.MediaPlayer2'><method name='Raise'/><method name='Quit'/>"
    "<property name='CanQuit' type='b' access='read'/><property name='CanRaise' type='b' access='read'/><property name='HasTrackList' type='b' access='read'/>"
    "<property name='Identity' type='s' access='read'/><property name='DesktopEntry' type='s' access='read'/>"
    "<property name='SupportedUriSchemes' type='as' access='read'/><property name='SupportedMimeTypes' type='as' access='read'/></interface>"
    "<interface name='org.mpris.MediaPlayer2.Player'><method name='Next'/><method name='Previous'/><method name='Pause'/><method name='PlayPause'/>"
    "<method name='Stop'/><method name='Play'/><method name='Seek'><arg name='Offset' type='x' direction='in'/></method>"
    "<method name='SetPosition'><arg name='TrackId' type='o' direction='in'/><arg name='Position' type='x' direction='in'/></method>"
    "<method name='OpenUri'><arg name='Uri' type='s' direction='in'/></method><signal name='Seeked'><arg name='Position' type='x'/></signal>"
    "<property name='PlaybackStatus' type='s' access='read'/><property name='Rate' type='d' access='read'/><property name='MinimumRate' type='d' access='read'/>"
    "<property name='MaximumRate' type='d' access='read'/><property name='Volume' type='d' access='read'/><property name='Position' type='x' access='read'/>"
    "<property name='Metadata' type='a{sv}' access='read'/><property name='CanGoNext' type='b' access='read'/><property name='CanGoPrevious' type='b' access='read'/>"
    "<property name='CanPlay' type='b' access='read'/><property name='CanPause' type='b' access='read'/><property name='CanSeek' type='b' access='read'/>"
    "<property name='CanControl' type='b' access='read'/></interface></node>";

// Reads the next argument when it has the type asked for.
static bool arg(Iter *from, bool *more, int type, void *to) {
    if (!*more || bus.message_iter_get_arg_type(from) != type) return false;
    bus.message_iter_get_basic(from, to);
    *more = bus.message_iter_next(from);
    return true;
}

static void go_to(int64_t us) {
    seek_to = us > 0 ? (uint64_t)us / 1000000 : 0;
    ask(6);
}

// Carries out a player method. False when there is no such method.
static bool obey(const char *name, Iter *from, bool more, bool *wrong) {
    int64_t us;
    const char *id;
    char now[64];
    if (!strcmp(name, "Play")) ask(1);
    else if (!strcmp(name, "Pause") || !strcmp(name, "Stop")) ask(2);
    else if (!strcmp(name, "PlayPause")) ask(3);
    else if (!strcmp(name, "Next")) ask(4);
    else if (!strcmp(name, "Previous")) ask(5);
    else if (!strcmp(name, "Seek")) {
        if (!arg(from, &more, 'x', &us)) { *wrong = true; return true; }
        if (state == 0 || length_s == 0) return true;
        const int64_t end = (int64_t)length_s * 1000000, here = position_us();
        // Past the end means the next track. Compared this way round, so that no sum overflows.
        if (us > end - here) ask(4);
        else go_to(us < -here ? 0 : here + us);
    } else if (!strcmp(name, "SetPosition")) {
        if (!arg(from, &more, 'o', &id) || !arg(from, &more, 'x', &us)) { *wrong = true; return true; }
        track_path(now, sizeof now);
        // Meant for a track that is over, or outside this one: ignored, as MPRIS asks.
        if (state != 0 && !strcmp(id, now) && us >= 0 && us <= (int64_t)length_s * 1000000) go_to(us);
    } else return false;
    return true;
}

static void answer(DBusMessage *m) {
    const char *path = bus.message_get_path(m), *iface = bus.message_get_interface(m), *name = bus.message_get_member(m);
    const char *error = NULL;
    DBusMessage *reply = NULL;
    Iter from, to;
    bool more = bus.message_iter_init(m, &from), wrong = false;
    if (!iface) iface = "";
    if (!name) name = "";
    if (!strcmp(iface, "org.freedesktop.DBus.Peer") && !strcmp(name, "Ping")) {}
    else if (!strcmp(iface, "org.freedesktop.DBus.Introspectable") && !strcmp(name, "Introspect")) {
        const char *about = path && !strcmp(path, PATH) ? ABOUT : "<node/>";
        if ((reply = bus.message_new_method_return(m))) { bus.message_iter_init_append(reply, &to); bus.message_iter_append_basic(&to, 's', &about); }
    } else if (!path || strcmp(path, PATH)) error = "org.freedesktop.DBus.Error.UnknownObject";
    else if (!strcmp(iface, PROPERTIES)) {
        const char *of, *what;
        if (!arg(&from, &more, 's', &of)) wrong = true;
        else if (!strcmp(name, "GetAll")) {
            if (!names_of(of)) error = "org.freedesktop.DBus.Error.UnknownInterface";
            else if ((reply = bus.message_new_method_return(m))) { bus.message_iter_init_append(reply, &to); values(&to, names_of(of), 99); }
        } else if (!arg(&from, &more, 's', &what)) wrong = true;
        else if (!known(of, what)) error = "org.freedesktop.DBus.Error.UnknownProperty";
        else if (!strcmp(name, "Get")) { if ((reply = bus.message_new_method_return(m))) { bus.message_iter_init_append(reply, &to); value(&to, what); } }
        else if (!strcmp(name, "Set")) error = "org.freedesktop.DBus.Error.PropertyReadOnly";
        else error = "org.freedesktop.DBus.Error.UnknownMethod";
    } else if (!strcmp(iface, ROOT) && !strcmp(name, "Quit")) ask(9);
    else if (!strcmp(iface, ROOT) && !strcmp(name, "Raise")) {}
    else if ((*iface && strcmp(iface, PLAYER)) || !obey(name, &from, more, &wrong)) error = "org.freedesktop.DBus.Error.UnknownMethod";
    if (wrong) error = "org.freedesktop.DBus.Error.InvalidArgs";
    if (!bus.message_get_no_reply(m)) {
        if (!reply) reply = error ? bus.message_new_error(m, error, "Bloodson does not offer this.") : bus.message_new_method_return(m);
        if (reply) bus.connection_send(conn, reply, NULL);
    }
    if (reply) bus.message_unref(reply);
}

static void listen(void) {
    if (!conn) return;
    bool gone = !bus.connection_read_write(conn, 0), sent = false;
    for (DBusMessage *m; (m = bus.connection_pop_message(conn));) {
        if (bus.message_is_signal(m, "org.freedesktop.DBus.Local", "Disconnected")) gone = true;
        else if (!gone && bus.message_get_type(m) == METHOD_CALL) { answer(m); sent = true; }
        bus.message_unref(m);
    }
    // A closed connection counts as ready to read for ever, which would keep the window awake.
    if (gone) leave();
    else if (sent) bus.connection_flush(conn);
}

static void tell(void) {
    Iter to, none;
    const char *iface = PLAYER;
    DBusMessage *m = bus.message_new_signal(PATH, PROPERTIES, "PropertiesChanged");
    if (m) {
        bus.message_iter_init_append(m, &to);
        bus.message_iter_append_basic(&to, 's', &iface);
        values(&to, player_names, CHANGING);
        bus.message_iter_open_container(&to, 'a', "s", &none);
        bus.message_iter_close_container(&to, &none);
        bus.connection_send(conn, m, NULL);
        bus.message_unref(m);
    }
    if (state != 0 && (m = bus.message_new_signal(PATH, PLAYER, "Seeked"))) {
        int64_t us = position_us();
        bus.message_iter_init_append(m, &to);
        bus.message_iter_append_basic(&to, 'x', &us);
        bus.connection_send(conn, m, NULL);
        bus.message_unref(m);
    }
    bus.connection_flush(conn);
}

// The library ends the program over text that is not UTF-8, so such text is left out.
static bool keep(char **to, const uint8_t *p, uint64_t n) {
    char *fresh = malloc(n + 1);
    if (!fresh) return false;
    if (n > 0) memcpy(fresh, p, n);
    fresh[n] = 0;
    if (!bus.validate_utf8(fresh, NULL)) fresh[0] = 0;
    bool changed = !*to || strcmp(*to, fresh);
    free(*to);
    *to = fresh;
    return changed;
}

// state: 0 nothing to show, 1 playing, 2 paused. Times are in seconds; a length of 0 means live.
void bloodson_media_show(const uint8_t *t, uint64_t tn, const uint8_t *a, uint64_t an, const uint8_t *b, uint64_t bn, uint64_t length, uint64_t at, uint32_t how) {
    if ((how == 0 && !conn) || !join()) return;
    bool other = keep(&title, t, tn);
    other = keep(&artist, a, an) || other;
    other = keep(&album, b, bn) || other;
    if (other) track++;
    length_s = length;
    at_ms = at * 1000;
    at_clock = clock_ms();
    state = how;
    tell();
}

// The cover as RGBA rows, `side` pixels square; no bytes clears it. Shown with the next update. The
// desktop reads it from a file, which lies in the folder that the system empties at sign-out.
void bloodson_media_cover(const uint8_t *rgba, uint64_t n, uint64_t side) {
    drop_cover();
    if (n == 0 || !join()) return;
    const char *run = getenv("XDG_RUNTIME_DIR");
    // The path goes into an address as it is.
    if (!run || run[0] != '/' || run[strspn(run, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789/._-")]) return;
    size_t size = 0;
    uint8_t *png = bloodson_png(rgba, n, side, &size);
    if (!png) return;
    // A name of its own for each cover, because desktops remember pictures by their address.
    if (snprintf(art, sizeof art, "%s/bloodson-cover-%d-%u.png", run, (int)getpid(), ++art_n) >= (int)sizeof art) art[0] = 0;
    int fd = art[0] ? open(art, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, 0600) : -1;
    size_t done = 0;
    for (ssize_t w; fd >= 0 && done < size && (w = write(fd, png + done, size - done)) > 0;) done += (size_t)w;
    free(png);
    if (fd < 0) { art[0] = 0; return; }
    close(fd);
    if (done < size) drop_cover();
}

// The oldest request, or 0: 1 play, 2 pause, 3 switch, 4 next, 5 previous, 6 go to a position, 9 quit.
uint32_t bloodson_media_take(void) {
    if (waiting_n == 0) listen();
    if (waiting_n == 0) return 0;
    uint32_t first = waiting[0];
    waiting_n--;
    memmove(waiting, waiting + 1, waiting_n * sizeof waiting[0]);
    return first;
}

// The position that request 6 names, in seconds.
uint64_t bloodson_media_position(void) { return seek_to; }
