"""Build four editable Bloodshot project timelines. All times are 60 fps frames."""

import argparse
import json
from pathlib import Path

from art import CORAL, CREAM, make
from PIL import Image
from score import TAPS, WISH, compose

OUT = [0.16, 1, 0.3, 1]
IN = [0.65, 0, 0.88, 0.32]
TRAVEL = [0.72, 0, 0.13, 1]
DARK = "#29171a"


def keys(*knots):
    return [
        dict(at=t, value=round(v, 6), **({"ease": "bezier", "bezier": e[0]} if e else {}))
        for t, v, *e in knots
    ]


def shift(value, offset):
    if isinstance(value, list):
        return [dict(k, value=k["value"] + offset) for k in value]
    return value + offset


def even(n):
    return max(2, round(n / 2) * 2)


class Cut:
    def __init__(self, folder, short, portrait=False, feed=False):
        self.feed = feed
        self.portrait = portrait
        self.folder, self.short = folder, short
        self.w = 1080 if short and not feed else 1920
        self.x = 492 if portrait else self.w // 2
        self.length = 1200 if short else 3600
        self.media, self.clips, self.markers = {}, [], {}
        self.name = "single" if short else "album"

    def shot(self, name, at, end, stock="glass"):
        self.markers[name] = at
        self.start, self.end = at, end
        self.pic(
            stock,
            0,
            self.w // 2,
            960 if self.portrait else 540,
            3160 if self.portrait else (self.w if not self.short or self.feed else 1800),
            zoom=keys((0, 1.13), (end - at, 1.01)),
        )

    def layer(self, src, z, x, y, w, h, a=None, b=None, zoom=1, rot=0, opacity=1, sx=None, sy=None, **extra):
        # Fit inside a neutral rect. The transform always locates its centre.
        if self.portrait and z:
            # Keep text clear of the share rail, post caption and navigation.
            y = shift(y, 324)
        w, h = even(w), even(h)
        factor = max(w / self.w, h / 1080, 1)
        if factor > 1:
            w, h = even(w / factor), even(h / factor)
            if isinstance(zoom, list):
                zoom = [dict(k, value=k["value"] * factor) for k in zoom]
            else:
                zoom *= factor
        t = {
            "tx": shift(x, -w / 2),
            "ty": shift(y, -h / 2),
            "rotation": rot,
            "opacity": opacity,
            "scale_x": zoom if sx is None else sx,
            "scale_y": zoom if sy is None else sy,
        }
        start = self.start if a is None else a
        duration = (self.end if b is None else b) - start
        self.clips.append(
            {
                "id": f"{src}.{len(self.clips)}",
                "track": z,
                "src": src,
                "at": start,
                "in": 0,
                "duration": duration,
                "rect": [0, 0, w, h],
                "transform": t,
                **extra,
            }
        )

    def pic(self, name, z, x, y, w, **kw):
        self.media[name] = name + ".png"
        with Image.open(self.folder / self.media[name]) as im:
            self.layer(name, z, x, y, w, w * im.height / im.width, **kw)

    def box(self, z, x, y, w, h, ink, r=0, **kw):
        src = f"panel{len(self.clips)}"
        self.media[src] = {"type": "solid", "color": ink, "radius": r}
        self.layer(src, z, x, y, w, h, **kw)

    def text(
        self, msg, z, x, y, size, ink=CREAM, weight="bold", width=None, align="center", spacing=-0.048, **kw
    ):
        src = f"line{len(self.clips)}"
        self.media[src] = {
            "type": "text",
            "text": msg,
            "size": size,
            "color": ink,
            "weight": weight,
            "align": align,
            "tracking_em": spacing,
        }
        self.layer(src, z, x, y, width or self.w, size * 1.65, **kw)

    def rise(self, msg, z, y, size, delay=0, **kw):
        self.text(
            msg,
            z,
            self.x,
            keys((0, y + 58, OUT), (32, y)),
            size,
            a=self.start + delay,
            opacity=keys((0, 0), (12, 1)),
            **kw,
        )

    def plate(self, name, marker, start, duration):
        self.start, self.end = start, start + duration
        self.markers[marker] = start
        self.media[name] = name + ".mov"
        self.clips.append(
            {
                "id": marker + "Plate",
                "src": name,
                "track": 0,
                "at": start,
                "in": 0,
                "duration": duration,
                "audio": False,
                "clock": "pictures",
            }
        )

    def title(self, end=False):
        square = self.short and not self.feed
        duration = 150 if end and self.short else (240 if end or square else 330)
        at = self.length - duration if end else 0
        if self.portrait:
            plate = "upend" if end else "up"
        elif square:
            plate = "single3d"
        else:
            plate = "finale" if end else "needle"
        self.plate(plate, "Release" if end else "Needle", at, duration)
        delay = (8 if self.short else 45) if end else (60 if square else 120)
        px = self.x if square else 532
        yy = (612 if end else 684) if square else (354 if end else 477)
        if self.portrait:
            yy = 736
        self.pic(
            "word",
            3,
            px,
            keys((0, yy + 80, OUT), (34, yy)),
            810 if self.portrait else (850 if square else 890),
            a=at + delay,
            opacity=keys((0, 0), (16, 1)),
        )

        def line(msg, y, size, offset, color=CREAM, weight="medium"):
            self.text(
                msg,
                5 + offset,
                px,
                keys((0, y + 40, OUT), (31, y)),
                size,
                color,
                weight,
                a=at + delay + offset,
                opacity=keys((0, 0), (13, 1)),
                width=1030,
                spacing=-0.032,
            )

        if self.feed:
            line("macOS    ·    Linux    ·    Windows", 515, 48, 15)
            line("Written in Blood.", 680, 68, 25, CORAL, "bold")
            line("Free and open source", 770, 42, 35)
        elif end:
            line(
                "macOS    ·    Linux    ·    Windows",
                885 if self.portrait else (765 if square else 515),
                48,
                15,
            )
            line(
                "vanderveer.be/bloodson",
                1010 if self.portrait else (885 if square else 697),
                58,
                30,
                CORAL,
                "semibold",
            )
            line(
                "Free and open source", 1095 if self.portrait else (962 if square else 770), 36, 38, "#e5cdca"
            )
        else:
            if self.portrait:
                line("A desktop remote", 930, 75, 14)
                line("for Sonos speakers", 1016, 75, 21)
            else:
                line("A desktop remote for Sonos speakers", 840 if square else 633, 54, 14)

    def sleeve(self):
        self.shot("Soundings", 330, 600)
        # Tile the sleeve, then fly backwards through exactly the same cover
        # position in the Now Playing screenshot.
        for i in range(16):
            row, col = divmod(i, 4)
            x, y = 960 + (col - 1.5) * 288, 540 + (row - 1.5) * 288
            self.pic(
                f"tile{col}",
                3 + i,
                x,
                keys((0, y + 1220, OUT), (32, y)),
                290,
                a=330 + 4 * i,
                b=424,
                rot=keys((0, 36, OUT), (30, 0)),
            )
        # Cover centre = (688,439) in the uncropped demo plate. At 2.15x
        # the four-by-four grid fills frame height before the pull-back.
        z = keys((0, 2.15), (20, 2.15, TRAVEL), (96, 0.91), (196, 0.875))
        self.pic(
            "now",
            2,
            keys((0, 1201), (20, 1201, TRAVEL), (96, 960), (196, 960)),
            keys((0, 779), (20, 779, TRAVEL), (96, 540), (196, 540)),
            1670,
            a=404,
            zoom=z,
            opacity=keys((0, 0), (20, 1)),
        )

    def queue(self):
        self.shot("Queue", 600, 960)
        self.rise("Move a track.", 3, 191, 116, b=750)
        self.rise("Undo a removal.", 3, 191, 116, delay=150)
        self.box(2, 960, 566, 1360, 476, "#211b22", 46)
        for i, (cover, title, artist) in enumerate(
            [
                ("cover0", "Low Tide Radio", "The Quiet Mile"),
                ("wire", "Copper Wire", "Halden"),
                ("cover1", "Eleven Bridges", "North & Pine"),
            ]
        ):
            yy = 422 + i * 144
            z = 5 + i * 6
            if i == 0:
                y = yy
            elif i == 1:
                y = keys(
                    (0, yy),
                    (54, yy, TRAVEL),
                    (88, yy + 144),
                    (165, yy + 144, TRAVEL),
                    (191, yy),
                    (255, yy, TRAVEL),
                    (277, yy + 144),
                )
            else:
                y = keys((0, yy), (45, yy, TRAVEL), (90, yy - 144))
            x = (
                keys(
                    (0, 960),
                    (45, 960, OUT),
                    (64, 1005, TRAVEL),
                    (90, 960),
                    (159, 960, IN),
                    (181, 2600),
                    (255, 2600, OUT),
                    (278, 960),
                )
                if i == 2
                else 960
            )
            if i == 2:
                self.box(z, x, y, 1304, 134, "#52252b", 22)
                for k in range(3):
                    self.box(z + k + 3, shift(x, 580), shift(y, k * 9 - 9), 34, 4, "#eddbd5", 2)
            self.pic(cover, z + 1, shift(x, -575), y, 100)
            self.text(
                title,
                z + 2,
                shift(x, -245),
                y,
                48,
                CORAL if i == 0 else CREAM,
                "medium",
                width=490,
                align="left",
                spacing=-0.024,
            )
            self.text(
                artist,
                z - 1 if i != 2 else 24,
                shift(x, 235),
                y,
                39,
                "#d3c4c9",
                "regular",
                width=420,
                align="left",
                spacing=-0.015,
            )
        self.pic(
            "arrow",
            32,
            keys((0, 1790, OUT), (43, 1567), (50, 1567, TRAVEL), (89, 1567, IN), (119, 1960)),
            keys((0, 950, OUT), (45, 753, TRAVEL), (90, 609, IN), (119, 770)),
            110,
            b=720,
        )
        self.keys("z", 840, 960, 920, 194)

    def keys(self, letter, at, end, y, w):
        for i, name in enumerate(["cmd", letter]):
            t = at + i * 7
            self.pic(
                name,
                30 + i,
                self.x + (i - 0.5) * w * 0.81,
                keys((0, y + 154, OUT), (14, y), (18, y + 13, OUT), (30, y)),
                w,
                a=t,
                b=end,
                zoom=keys((0, 0.89, OUT), (12, 1), (15, 0.91, OUT), (33, 1)),
            )

    def mini(self):
        self.shot("Mini", 960, 1200, "night")
        self.pic(
            "wax", 1, keys((0, 960, OUT), (87, 1510), (240, 1610)), 540, 1180, rot=keys((0, -27), (240, 35))
        )
        self.pic(
            "label",
            2,
            keys((0, 960, OUT), (87, 1510), (240, 1610)),
            540,
            432,
            rot=keys((0, -215), (240, 320)),
        )
        self.pic(
            "mini",
            4,
            keys((0, 960, OUT), (70, 731), (240, 705)),
            keys((0, 550, OUT), (70, 585)),
            1460,
            zoom=keys((0, 2.1, OUT), (64, 1.01), (240, 0.98)),
        )
        self.text("Go mini on Mac.", 5, 715, 231, 97, a=983, opacity=keys((0, 0), (20, 1)))

    def command(self):
        sq = self.short and not self.feed
        t = 240 if self.short else 1320
        if not self.short:
            self.shot("Shortcut", 1200, t, "night")
            self.rise("Type what should play.", 4, 280, 108)
            self.keys("k", 1215, t, 630, 434)
            self.text("Ctrl K on Linux and Windows", 5, 960, 913, 44, "#dbc6c4", "medium")
        self.shot("Command", t, t + 240)
        if sq:
            self.rise("Type what to play.", 4, 256, 89)
        else:
            for i, (word, x) in enumerate([("Favorite.", 536), ("Room.", 986), ("Volume.", 1397)]):
                self.text(
                    word,
                    12 + i,
                    x,
                    keys((0, 256, OUT), (23, 207)),
                    96,
                    ink=CORAL if i == 2 else CREAM,
                    a=t + [0, 47, 90][i],
                    opacity=keys((0, 0), (9, 1)),
                )
        scale = 1.09 if self.portrait else (1.18 if sq else 2.02)
        cy = 565
        self.pic("command", 5, self.x, cy, 944 * scale)
        # Hide the demo results until the request is complete.
        self.box(6, self.x, cy + 39 * scale, 769 * scale, 123 * scale, "#333135", 18, b=t + 110)
        left = self.x - 359 * scale
        for i, tap in enumerate(TAPS):
            end = TAPS[i + 1] if i + 1 < len(TAPS) else 240
            self.text(
                WISH[: i + 1],
                7,
                left + 320 * scale,
                cy - 61 * scale,
                round((33 if sq else 29) * scale),
                CREAM,
                "regular",
                width=640 * scale,
                align="left",
                spacing=-0.01,
                a=t + tap,
                b=t + end,
            )
        self.pic(
            "arrow",
            9,
            keys((0, self.w + 100, TRAVEL), (47, self.x + 63), (73, self.x + 63)),
            keys((0, 900, TRAVEL), (47, cy + 47)),
            100 if sq else 131,
            a=t + 118,
            zoom=keys((0, 1), (43, 1), (47, 0.85, OUT), (58, 1)),
        )
        if self.feed:
            self.text("⌘ K on Mac    ·    Ctrl K on Linux and Windows", 11, 960, 904, 50, CREAM, "medium")
        elif self.portrait:
            self.keys("k", t, t + 240, 982, 247)
        elif sq:
            self.text("⌘ K   /   Ctrl K", 11, 540, 837, 48, CREAM, "medium")

    def rings(self):
        self.shot("Harbor", 1560, 1680, "night")
        # The Harbor Jazz cover grows out from the favorite, then its
        # concentric grooves become two synchronized playheads.
        self.pic(
            "jazz",
            1,
            keys((0, 890, TRAVEL), (62, 790), (120, 650)),
            keys((0, 550, TRAVEL), (62, 810), (120, 960)),
            800,
            zoom=keys((0, 0.55, OUT), (30, 0.95, TRAVEL), (98, 4.3), (120, 5.1)),
            rot=keys((0, -15), (120, 25)),
        )
        self.shot("Together", 1680, 1920, "night")
        self.rise("One song.", 39, 182, 103, b=1770)
        self.rise("Two rooms.", 39, 182, 103, delay=90)
        for j, name in enumerate(["Living room", "Kitchen"]):
            x = 960 + (j - 0.5) * 733
            cx = keys((0, 960), (63, 960, TRAVEL), (105, x), (240, x + (j - 0.5) * 42))
            zoom = keys((0, 2.2, OUT), (52, 1), (62, 1, TRAVEL), (105, 0.88), (240, 0.91))
            self.pic("wax", 34 + 2 * j, cx, 551, 594, rot=keys((0, 0), (240, 38)), zoom=zoom)
            self.pic("pressing", 35 + 2 * j, cx, 551, 225, zoom=zoom, rot=keys((0, -36), (240, 36)))
            self.text(
                name, 12 + j, x, 922, 62, CREAM, "semibold", a=1770 + 6 * j, opacity=keys((0, 0), (22, 1))
            )
            for k in range(4):
                self.box(
                    24 + 4 * j + k,
                    x + (j - 0.5) * k * 4,
                    551,
                    550,
                    550,
                    "#ff786d",
                    275,
                    a=1785 + 30 * k,
                    b=1815 + 30 * k,
                    zoom=keys((0, 0.9, OUT), (30, 1.23)),
                    opacity=keys((0, 0.105), (30, 0)),
                )

    def levels(self):
        sq = self.short and not self.feed
        t = 480 if self.short else 1920
        duration = 180 if self.short else 240
        self.shot("Volumes", t, t + duration)
        self.rise("Room by room." if sq else "Set each volume.", 3, 243, 91 if sq else 110)
        # Spacing is intentional in the square re-layout. Each slider
        # travels on a different beat with its own numbered readout.
        if self.portrait:
            for j in range(2):
                x = self.x + (j - 0.5) * 390
                self.pic("wax", 26 + j * 2, x, 1050, 355, rot=keys((0, -15), (240, 42)))
                self.pic("pressing", 27 + j * 2, x, 1050, 135)
        w = 850 if self.portrait else (960 if sq else 1560)
        self.box(4, self.x, 592, w, 412, "#29252d", 38)
        for j, (name, start, end) in enumerate([("Living room", 22, 38), ("Kitchen", 42, 26)]):
            y = 508 + j * 166
            z = 6 + j * 7
            left = self.x - w / 2 + (300 if sq else 418)
            width = w - (444 if sq else 610)
            self.text(
                name,
                z,
                self.x - w / 2 + (152 if sq else 218),
                y,
                38 if sq else 52,
                CREAM,
                "medium",
                width=264 if sq else 346,
                align="left",
                spacing=-0.025,
            )
            self.box(z + 1, left + width / 2, y, width, 12, "#83747c", 6)
            begin = 30 + j * 60
            a, b = width * start / 100, width * end / 100

            def travel(u, v, begin=begin):
                return keys((0, u), (begin, u, [1 / 3, 2 / 3, 2 / 3, 1]), (begin + 40, v))

            self.box(
                z + 2,
                travel(left + a / 2, left + b / 2),
                y,
                width,
                12,
                CORAL,
                6,
                sx=travel(a / width, b / width),
            )
            self.box(z + 3, travel(left + a, left + b), y, 40, 40, "#fffdf8", 20)
            for k in range(17):
                f = begin + round(40 * (1 - (1 - (k - 0.5) / 16) ** 0.5)) if k else 0
                stop = begin + round(40 * (1 - (1 - (k + 0.5) / 16) ** 0.5)) if k < 16 else duration
                if stop > f:
                    self.text(
                        str(start + (1 - 2 * j) * k),
                        z + 4,
                        self.x + w / 2 - (76 if sq else 100),
                        y,
                        45 if sq else 56,
                        CREAM,
                        "medium",
                        width=100,
                        a=t + f,
                        b=t + stop,
                    )
        self.box(24, self.x, 592, w - 80, 2, "#51474f")

    def scenes(self):
        self.shot("Dinner", 2160, 2400, "dawn")
        self.rise("Dinner in one click.", 3, 211, 110, ink=DARK)
        for j in range(3):
            y = 437 + j * 164
            self.pic(
                f"scene{j}",
                5 + j,
                960,
                keys((0, y + 170, OUT), (42, y)),
                1650,
                a=2160 + j * 8,
                zoom=keys((0, 1), (54, 1), (60, 0.96, OUT), (77, 1)) if not j else 1,
            )
        self.pic(
            "arrow",
            11,
            keys((0, 1810, OUT), (59, 1577)),
            keys((0, 901, OUT), (59, 477)),
            112,
            zoom=keys((0, 1), (56, 1), (60, 0.83, OUT), (69, 1)),
        )
        self.text(
            "Scenes remember rooms, volumes and music.",
            12,
            960,
            929,
            50,
            DARK,
            "medium",
            a=2232,
            opacity=keys((0, 0), (23, 1)),
        )

    def comparison(self, metric):
        # Display the README measurements directly, with app uptimes on the
        # memory slide. Convert CPU seconds to milliseconds for phone screens.
        narrow = self.short and not self.feed
        index = ["CPU", "Memory", "Disk"].index(metric)
        duration = 150 if self.short else 240
        t = (660 if self.short else 2400) + index * duration
        self.shot(metric, t, t + duration, "night")
        headline, values, fraction = {
            "CPU": ("CPU time in 30 seconds", ("26 ms", "84 ms"), 26 / 84),
            "Memory": ("Memory in use", ("93 MB", "1.8 GB"), 93 / 1800),
            "Disk": ("Size on disk", ("3.0 MB", "130 MB"), 3 / 130),
        }[metric]
        width = (820 if self.portrait else 900) if narrow else 1400
        left = self.x - width / 2
        self.rise(headline, 3, 178, 74 if narrow else 114)
        self.text("Same Mac. Same music.", 4, self.x, 302, 45 if narrow else 55, CREAM, "medium")
        self.text("M5 Max   ·   macOS 27.3", 5, self.x, 940, 39 if narrow else 46, "#ebd7d4", "medium")
        for i, (name, ink) in enumerate([("Bloodson 0.1", CORAL), ("Sonos 17.2.5", CREAM)]):
            y = 478 + i * 220
            z = 8 + i * 5
            ratio = fraction if i == 0 else 1
            value = values[i]
            if metric == "Memory":
                uptime = "Open 5 min" if i == 0 else "Open 14 d 20 h"
                if narrow:
                    self.text(
                        uptime, z + 4, left + 240, y + 138, 38, CREAM, "medium", width=480, align="left"
                    )
                else:
                    self.text(uptime, z + 4, self.x, y, 52, CREAM, "medium", width=490)
            label = 260 if narrow else 370
            self.text(
                name, z, left + label, y, 53 if narrow else 67, ink, "semibold", width=2 * label, align="left"
            )
            self.text(
                value, z + 1, left + width - 170, y, 72 if narrow else 94, ink, width=340, align="right"
            )
            self.box(z + 2, self.x, y + 86, width, 27, "#544249", 12)
            # All values share a zero baseline. The second row sets the unit scale.
            size = width * ratio
            self.box(
                z + 3,
                keys((0, left, OUT), (32, left + size / 2)),
                y + 86,
                width,
                27,
                ink,
                12,
                sx=keys((0, 0.0001, OUT), (32, ratio)),
                a=t + 8 + i * 8,
            )

    def coda(self):
        if self.feed:
            self.plate("bridge", "Levels", 960, 90)
        elif self.short:
            self.plate("upmacro" if self.portrait else "macro", "Levels", 960, 90)
        else:
            self.plate("bridge", "Levels", 3120, 240)
            self.rise("Written in Blood.", 2, 915, 77, delay=66)
        self.title(True)

    def opening_demo(self):
        self.plate("quick", "Needle", 0, 120)
        self.pic("word", 3, 513, keys((0, 555, OUT), (26, 461)), 845, a=65, opacity=keys((0, 0), (12, 1)))
        self.text(
            "A native desktop remote", 5, 513, 616, 62, CREAM, "medium", a=71, opacity=keys((0, 0), (12, 1))
        )
        self.text("for Sonos speakers", 6, 513, 688, 62, CREAM, "medium", a=75, opacity=keys((0, 0), (12, 1)))
        self.shot("NowPlaying", 120, 240)
        self.pic(
            "now",
            2,
            keys((0, 1140, OUT), (51, 960), (120, 960)),
            keys((0, 690, OUT), (51, 540)),
            1670,
            zoom=keys((0, 1.55, OUT), (54, 0.93), (120, 0.88)),
        )

    def build(self):
        if self.feed:
            self.opening_demo()
        else:
            self.title()
        if not self.short:
            self.sleeve()
            self.queue()
            self.mini()
        self.command()
        if not self.short:
            self.rings()
        self.levels()
        if not self.short:
            self.scenes()
        self.comparison("CPU")
        self.comparison("Memory")
        if not self.short:
            self.comparison("Disk")
        self.coda()
        for i, name in enumerate(["keys", "kit", "foley"]):
            self.media[name] = f"{self.name}/{name}.wav"
            self.clips.append(
                {
                    "id": name,
                    "src": name,
                    "track": 50 + i,
                    "at": 0,
                    "in": 0,
                    "duration": self.length,
                    "video": False,
                }
            )
        project = {
            "version": 1,
            "rate": "60",
            "size": [self.w, 1920 if self.portrait else 1080],
            "media": self.media,
            "markers": self.markers,
            "clips": self.clips,
            "shutter_deg": 155,
            "shutter_samples": 6,
        }
        version = "portrait" if self.portrait else ("feed" if self.feed else self.name)
        (self.folder / f"{version}.json").write_text(json.dumps(project, indent=2) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("folder", type=Path)
    parser.add_argument(
        "--reuse", action="store_true", help="reuse previously prepared image and sound files"
    )
    args = parser.parse_args()
    args.folder.mkdir(parents=True, exist_ok=True)
    if not args.reuse:
        make(args.folder)
    for square in (False, True):
        cut = Cut(args.folder, square)
        if not args.reuse:
            (args.folder / cut.name).mkdir(exist_ok=True)
            compose(args.folder / cut.name, square)
        cut.build()
    Cut(args.folder, True, portrait=True).build()
    Cut(args.folder, True, feed=True).build()
