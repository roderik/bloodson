"""Build four editable Bloodshot project timelines. All times are 60 fps frames."""

import argparse
import itertools
import json
import wave
from functools import cache
from pathlib import Path

import numpy as np
from art import CORAL, CREAM, ROOT, make
from PIL import Image
from score import TAPS, WISH, compose

OUT = [0.16, 1, 0.3, 1]
IN = [0.65, 0, 0.88, 0.32]
TRAVEL = [0.72, 0, 0.13, 1]
DARK = "#29171a"


@cache
def benchmark(label):
    """Read the displayed values and relative bar lengths from the published table."""
    rows = (ROOT / "README.md").read_text().splitlines()
    row = next(line for line in rows if line.startswith(f"| {label} |"))
    values = [cell.replace("**", "").strip() for cell in row.split("|")[2:4]]
    scale = {"GB": 1000, "MB": 1, "s": 1000, "": 1}
    numbers = []
    for i, value in enumerate(values):
        amount, _, unit = value.partition(" ")
        numbers.append(float(amount) * scale[unit])
        if unit == "s":
            values[i] = f"{numbers[i]:g} ms"
    return values, numbers[0] / numbers[1]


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
        # Cut away mid-move so a shorter shot keeps its original camera speed.
        self.move = end - at
        if not self.short:
            if name in ("Playback", "Search", "Keep", "Group", "Announce", "Mini", "Agent"):
                self.move = 150
            elif name in ("Dinner", "CPU", "Memory", "Disk"):
                self.move = 180
            elif name == "Command":
                self.move = 240
        self.pic(
            stock,
            0,
            self.w // 2,
            960 if self.portrait else 540,
            3160 if self.portrait else (self.w if not self.short or self.feed else 1800),
            zoom=keys((0, 1.13), (self.move, 1.01)),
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
        duration = (180 if end else 150) if self.short else 240
        at = self.length - duration if end else 0
        if self.portrait:
            plate = "upend" if end else "up"
        elif square:
            plate = "single3d"
        else:
            plate = "finale" if end else "needle"
        self.plate(plate, "Release" if end else "Needle", at, duration)
        delay = (8 if self.short else 45) if end else 30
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

        if self.feed and end:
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

    def queue(self):
        t = 900
        self.shot("Queue", t, t + 240)
        self.rise("Drag one track or several.", 3, 191, 108, b=t + 120)
        self.text("Undo a removal.", 3, 828, 191, 110, a=t + 120, opacity=keys((0, 0), (12, 1)))
        self.box(26, 960, 910, 1360, 130, "#2a272b", 30)
        self.text("Keep playing", 27, 502, 910, 51, width=372, align="left")
        self.text("Apple Music tops up the queue.", 28, 1065, 910, 46, weight="medium", width=780)
        self.box(33, 1534, 910, 107, 63, CORAL, 31)
        self.box(34, keys((0, 1512), (28, 1512, OUT), (42, 1556)), 910, 49, 49, "#441416", 24)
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
                    (135, yy + 144, TRAVEL),
                    (159, yy),
                    (193, yy, TRAVEL),
                    (215, yy + 144),
                )
            else:
                y = keys((0, yy), (45, yy, TRAVEL), (90, yy - 144))
            x = (
                keys(
                    (0, 960),
                    (45, 960, OUT),
                    (64, 1005, TRAVEL),
                    (90, 960),
                    (125, 960, IN),
                    (153, 2600),
                    (193, 2600, OUT),
                    (215, 960),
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
            b=t + 120,
        )
        self.keys("z", t + 178, t + 240, 191, 177)

    def keys(self, letter, at, end, y, w):
        for i, name in enumerate(["cmd", letter]):
            t = at + i * 7
            self.pic(
                name,
                30 + i,
                1436 + (i - 0.5) * w * 0.81,
                keys((0, y + 154, OUT), (14, y), (18, y + 13, OUT), (30, y)),
                w,
                a=t,
                b=end,
                zoom=keys((0, 0.89, OUT), (12, 1), (15, 0.91, OUT), (33, 1)),
            )

    def mini(self):
        self.shot("Mini", 2220, 2340, "night")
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
        self.text("Go mini on Mac.", 5, 715, 231, 97, a=2230, opacity=keys((0, 0), (20, 1)))

    def command(self):
        t = 2340
        self.shot("Command", t, t + 180)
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
        scale = 2.02
        cy = 565
        self.pic("command", 5, self.x, cy, 944 * scale)
        # Hide the demo results until the request is complete.
        self.box(6, self.x, cy + 39 * scale, 769 * scale, 123 * scale, "#333135", 18, b=t + 110)
        left = self.x - 359 * scale
        for i, tap in enumerate(TAPS):
            end = TAPS[i + 1] if i + 1 < len(TAPS) else 180
            self.text(
                WISH[: i + 1],
                7,
                left + 320 * scale,
                cy - 61 * scale,
                round(29 * scale),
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
            131,
            a=t + 118,
            zoom=keys((0, 1), (43, 1), (47, 0.85, OUT), (58, 1)),
        )
        self.text("⌘ K on Mac    ·    Ctrl K on Linux and Windows", 11, 960, 904, 50, CREAM, "medium")

    def levels(self):
        t, duration = 1500, 120
        self.shot("Volumes", t, t + duration)
        self.rise("Set each volume.", 3, 243, 110)
        self.text("Or mute a single room.", 25, 960, 924, 57, CREAM, "medium")
        w = 1560
        self.box(4, self.x, 592, w, 412, "#29252d", 38)
        for j, (name, start, end) in enumerate([("Living room", 22, 38), ("Kitchen", 42, 26)]):
            y = 508 + j * 166
            z = 6 + j * 7
            left = self.x - w / 2 + 418
            width = w - 610
            self.text(
                name, z, self.x - w / 2 + 218, y, 52, CREAM, "medium", width=346, align="left", spacing=-0.025
            )
            self.box(z + 1, left + width / 2, y, width, 12, "#83747c", 6)
            begin = 22 + j * 45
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
                        self.x + w / 2 - 100,
                        y,
                        56,
                        CREAM,
                        "medium",
                        width=100,
                        a=t + f,
                        b=t + stop,
                    )
        self.box(24, self.x, 592, w - 80, 2, "#51474f")

    def scenes(self):
        self.shot("Dinner", 1980, 2100, "dawn")
        self.rise("Dinner in one click.", 3, 211, 110, ink=DARK)
        for j in range(3):
            y = 437 + j * 164
            self.pic(
                f"scene{j}",
                5 + j,
                960,
                keys((0, y + 170, OUT), (42, y)),
                1650,
                a=1980 + j * 8,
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
            a=2037,
            opacity=keys((0, 0), (23, 1)),
        )

    def comparison(self, metric):
        # Display the README measurements directly, with app uptimes on the
        # memory slide. Convert CPU seconds to milliseconds for phone screens.
        narrow = self.short and not self.feed
        index = ["CPU", "Memory", "Disk"].index(metric)
        duration = 150
        t = (720 if self.short else 2760) + index * duration
        self.shot(metric, t, t + duration, "night")
        headline, row = {
            "CPU": ("CPU time in 30 seconds", "Processor time in 30 s"),
            "Memory": ("Memory in use", "Memory"),
            "Disk": ("Size on disk", "Size on disk"),
        }[metric]
        values, fraction = benchmark(row)
        if metric == "Disk":
            threads, _ = benchmark("Threads")
        width = (820 if self.portrait else 900) if narrow else 1400
        left = self.x - width / 2
        self.rise(headline, 3, 178, 74 if narrow else 114)
        self.text("Same Mac. Same music.", 4, self.x, 302, 45 if narrow else 55, CREAM, "medium")
        note = "Screen locked   ·   Firewall on" if metric == "CPU" else "M5 Max   ·   macOS 27.3"
        self.text(note, 5, self.x, 940, 39 if narrow else 46, "#ebd7d4", "medium")
        for i, (name, ink) in enumerate([("Bloodson 0.1", CORAL), ("Sonos 17.2.5", CREAM)]):
            y = 478 + i * 220
            z = 8 + i * 5
            ratio = fraction if i == 0 else 1
            value = values[i]
            if metric == "Disk":
                self.text(f"{threads[i]} threads", z + 4, self.x, y, 55, CREAM, "medium", width=490)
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

    def spread(self, name, at, end, image, title, detail, width, reverse=False, light=False):
        # Keep the two columns on the same grid across the three pairs of
        # dialog shots. The camera changes sides on a phrase boundary.
        self.shot(name, at, end, "dawn" if light else "glass")
        x, tx = (485, 1370) if reverse else (1435, 538)
        sign = -1 if reverse else 1
        ink = DARK if light else CREAM
        self.pic(
            image,
            3,
            keys((0, x + 90 * sign, OUT), (33, x), (self.move, x - 18 * sign)),
            540,
            width,
            zoom=keys((0, 0.92, OUT), (34, 1), (self.move, 1.035)),
            b=at + 60 if image == "eq" else end,
        )
        if image == "eq":
            self.markers["Speaker"] = at + 60
            self.pic("speaker", 4, x, 540, 987, a=at + 60, zoom=keys((0, 0.94, OUT), (27, 1), (60, 1.02)))
        lines = title.split("|")
        for i, line in enumerate(lines):
            y = 460 + (i - (len(lines) - 1) / 2) * 116
            self.text(
                line,
                5 + i,
                tx,
                keys((0, y + 55, OUT), (25, y)),
                108,
                ink,
                width=956,
                a=at + i * 5,
                opacity=keys((0, 0), (9, 1)),
            )
        for i, line in enumerate(detail.split("|")):
            self.text(
                line,
                10 + i,
                tx,
                666 + i * 61,
                52,
                ink,
                "medium",
                width=955,
                a=at + 14,
                opacity=keys((0, 0), (13, 1)),
                spacing=-0.022,
            )

        # Point to the actual control in the cropped demo panel.
        targets = {
            "keep": (1325, 559, 64),
            "pair": (770, 812, 67),
            "eq": (1483, 377, 48),
            "alarm": (779, 921, 53),
            "announce": (1738, 719, 84),
            "quiet": (1715, 835, 72),
        }
        if image in targets:
            self.point(*targets[image], until=at + 60 if image == "eq" else None)

    def point(self, x, y, beat, *, until=None):
        t = self.start + beat
        self.pic(
            "arrow",
            32,
            keys((0, x + 205, OUT), (35, x + 27), (46, x + 27)),
            keys((0, y + 206, OUT), (35, y + 37)),
            119,
            a=t - 35,
            b=until,
            zoom=keys((0, 1), (29, 1), (35, 0.8, OUT), (46, 1)),
            opacity=keys((0, 0), (10, 1), (48, 1), (64, 0)),
        )
        self.box(
            31,
            x,
            y,
            91,
            91,
            CORAL,
            45,
            a=t,
            b=min(t + 24, until or self.end),
            zoom=keys((0, 0.42, OUT), (24, 1.62)),
            opacity=keys((0, 0.43), (24, 0)),
        )

    def closeup(self, name, at, end, image, title, subtitle, width=1660):
        narrow = self.short and not self.feed
        self.shot(name, at, end)
        if image == "rooms" and self.portrait:
            for j in range(2):
                x = self.x + (j - 0.5) * 387
                self.pic("wax", 11 + j * 2, x, 1170, 358, rot=keys((0, -15), (120, 29)))
                self.pic("pressing", 12 + j * 2, x, 1170, 139)
        self.rise(title, 3, 165 if image == "transport" else 198, 74 if narrow else 103)
        self.pic(
            image,
            5,
            self.x,
            keys((0, 661, OUT), (30, 560), (self.move, 545)),
            width,
            zoom=keys((0, 1.09, OUT), (35, 0.985), (self.move, 1.018)),
        )
        self.text(
            subtitle,
            6,
            self.x,
            907,
            43 if narrow else 55,
            CREAM,
            "medium",
            a=at + 11,
            opacity=keys((0, 0), (14, 1)),
            spacing=-0.021,
        )

        if image == "find":
            self.point(820, 425, 54)
        if image == "service":
            self.point(1548, 507, 51)
        if image == "rooms":
            if narrow:
                self.point(self.x + 340, 492, 61)
            else:
                self.point(1555, 454, 61)
        if image == "transport":
            # The cursor glides over pause, next and repeat on three beats.
            self.pic(
                "arrow",
                32,
                keys((0, 1502, OUT), (30, 993, TRAVEL), (60, 1123, TRAVEL), (90, 1259), (150, 1259)),
                keys((0, 882, OUT), (30, 715), (90, 709)),
                123,
                opacity=keys((0, 0), (12, 1), (112, 1), (135, 0)),
            )
            for i, x in enumerate([960, 1097, 1220]):
                t = at + 30 + i * 30
                self.box(
                    30,
                    x,
                    672,
                    125,
                    125,
                    CORAL,
                    62,
                    a=t,
                    b=t + 25,
                    opacity=keys((0, 0.4), (25, 0)),
                    zoom=keys((0, 0.7, OUT), (25, 1.34)),
                )

    def tour(self):
        self.intro()
        self.features()

    def intro(self):
        self.plate("quick", "Needle", 0, 120)
        self.pic("word", 3, 513, keys((0, 555, OUT), (26, 461)), 845, a=60, opacity=keys((0, 0), (10, 1)))
        self.text(
            "Control your Sonos speakers",
            5,
            513,
            635,
            59,
            CREAM,
            "medium",
            a=65,
            opacity=keys((0, 0), (8, 1)),
        )
        self.shot("NowPlaying", 120, 240)
        self.pic(
            "now",
            2,
            keys((0, 1140, OUT), (51, 960), (120, 960)),
            keys((0, 690, OUT), (51, 540)),
            1670,
            zoom=keys((0, 1.55, OUT), (54, 0.93), (120, 0.88)),
        )

    def lyrics(self, at, end):
        # Demo lines follow the seek cursor. On the click the third line
        # replaces the first in the highlighted row, as on Now Playing.
        narrow = self.portrait
        self.shot("Lyrics", at, end, "night")
        self.rise("Synced lyrics.", 2, 170, 84 if narrow else 109)
        w = 874 if narrow else 1580
        self.box(3, self.x, 534, w, 462, "#1e1c1f", 38)
        y = 422
        jump = 45 if narrow else 60
        self.box(4, self.x - w / 2 + 45, keys((0, y), (jump, y, OUT), (jump + 19, y + 218)), 9, 64, CORAL, 4)
        for i, label in enumerate(
            [
                "I tuned the dial to anywhere",
                "And heard you call the tide by name",
                "Low, low, the lamps are swimming home",
            ]
        ):
            self.text(
                label,
                6 + i,
                self.x + 24,
                y + 109 * i,
                43 if narrow else 70,
                "#fffafa",
                width=w - 106,
                align="left",
                spacing=-0.025,
                opacity=keys(
                    (0, 1 if i == 0 else 0.56),
                    (jump, 1 if i == 0 else 0.56),
                    (jump + 9, 1 if i == 2 else 0.56),
                ),
            )
        self.point(self.x + (152 if narrow else 288), y + 219, jump)
        self.rise("Click a line to jump there.", 10, 900, 55 if narrow else 65, 5, weight="medium")

    def catalog(self, at):
        # Match the Open album click to the incoming cover on the next beat.
        self.shot("Artist", at, at + (150 if self.short else 180))
        self.rise("From artist to album.", 2, 142, 101)
        self.text("Browse the Apple Music catalog.", 3, self.x, 951, 54, weight="medium")
        self.pic(
            "artist", 5, keys((0, 1050, OUT), (28, 960), (60, 960, TRAVEL), (85, -910)), 545, 1550, b=at + 85
        )
        self.point(531, 622, 52, until=at + 60)
        self.markers["Album"] = at + 60
        self.pic("albumPage", 7, keys((0, 2850, TRAVEL), (25, 960), (90, 942)), 545, 1550, a=at + 60)

    def history(self, at, end):
        self.shot("History", at, end)
        self.rise("Listening history.", 2, 156, 85 if self.short else 110)
        self.pic(
            "week" if self.short else "history",
            5,
            self.x,
            keys((0, 680, OUT), (32, 540), (self.move, 529)),
            785 if self.short else 1840,
            zoom=keys((0, 0.91, OUT), (34, 1), (self.move, 1.028)),
        )
        self.rise("Saved only on this computer.", 6, 925, 51 if self.short else 61, 8, weight="medium")

    def features(self):
        self.closeup(
            "Playback",
            240,
            360,
            "transport",
            "Play. Pause. Skip.",
            "Shuffle. Repeat. Use your media keys.",
            1300,
        )
        self.lyrics(360, 480)
        self.closeup(
            "Search",
            480,
            600,
            "find",
            "Find your next track.",
            "Apple Music, radio and your own library.",
            1570,
        )
        self.closeup(
            "Services",
            600,
            720,
            "service",
            "Add open music services.",
            "Search them from the same box.",
            1660,
        )
        self.catalog(720)
        self.queue()
        self.spread(
            "Keep",
            1140,
            1260,
            "keep",
            "Save a favorite.|Edit a playlist.",
            "Save radio stations, too.",
            973,
            light=True,
        )
        self.history(1260, 1380)
        self.spread(
            "Group", 1380, 1500, "pair", "Group your|rooms.", "Preview who joins and leaves.", 986, True
        )
        self.levels()
        self.spread(
            "Sound",
            1620,
            1740,
            "eq",
            "Tune each|speaker.",
            "EQ, crossfade and line-in.|Room names and status lights.",
            665,
            light=True,
        )
        self.spread(
            "QuietHours",
            1740,
            1860,
            "quiet",
            "Set quiet hours.",
            "Limit volume by room|while Bloodson runs.",
            960,
            light=True,
        )
        self.spread("Alarm", 1860, 1980, "alarm", "Set an alarm.", "Pick the room, time and days.", 846, True)
        self.scenes()
        self.spread(
            "Announce",
            2100,
            2220,
            "announce",
            "Announce|dinner.",
            "One room or the whole house.|The music keeps playing.",
            1070,
        )
        self.mini()
        self.command()
        self.automation()
        self.comparison("CPU")
        self.comparison("Memory")
        self.comparison("Disk")
        self.plate("bridge", "Levels", 3210, 150)
        self.rise("Written in Blood.", 2, 915, 77, delay=48)
        self.title(True)

    def spectrum(self):
        # Extract a 24-band meter from the film itself, including the attack
        # on the next downbeat. No microphone or system output capture.
        with wave.open(str(self.folder / "album/kit.wav"), "rb") as f:
            f.setpos(self.start * 800)
            samples = np.frombuffer(f.readframes(120 * 800), "<i2").reshape(-1, 2).mean(axis=1)
        for stem in ("keys", "foley"):
            with wave.open(str(self.folder / f"album/{stem}.wav"), "rb") as f:
                f.setpos(self.start * 800)
                samples += np.frombuffer(f.readframes(120 * 800), "<i2").reshape(-1, 2).mean(axis=1)
        spectrum = np.abs(np.fft.rfft(samples.reshape(40, 2400) * np.hanning(2400)))
        edges = np.geomspace(1, 560, 25).astype(int) + np.arange(25)
        for j, (a, b) in enumerate(itertools.pairwise(edges)):
            energy = np.sqrt(np.mean(spectrum[:, a:b] ** 2, axis=1))
            levels = np.clip((energy / max(1, energy.max())) ** 0.54, 0.08, 1)
            levels = np.convolve(np.pad(levels, 2, mode="edge"), [0.08, 0.22, 0.4, 0.22, 0.08], "valid")
            self.box(
                14 + j,
                362 + j * 52,
                697,
                29,
                112,
                CORAL if j < 16 else CREAM,
                14,
                sy=keys(*[(3 * k, float(v)) for k, v in enumerate(levels)]),
            )

    def automation(self):
        if self.short:
            narrow = not self.feed
            self.shot("Automation", 600, 720, "night")
            self.rise("Scripts and agents.", 2, 200, 77 if narrow else 108)
            self.box(3, self.x, 543, 880 if narrow else 1390, 362, "#242028", 37)
            self.pic("cli", 6, self.x, 476, 737 if narrow else 970)
            self.pic("server", 7, self.x, 612, 542 if narrow else 715, a=630, opacity=keys((0, 0), (11, 1)))
            self.text("CLI   /   MCP", 9, self.x, 849, 57, CORAL, "bold")
            return
        for i, (title, cmd, detail) in enumerate(
            [
                ("Play your computer’s sound.", "cast", "Use the CLI. Audio arrives about a second later."),
                ("Ask an agent for a sleep timer.", "server", ""),
            ]
        ):
            at = 2520 + i * 120
            self.shot("Agent" if i else "Terminal", at, at + 120, "night")
            self.rise(title, 2, 213, 99)
            self.box(3, 960, 565, 1500, 444, "#27242c", 38)
            for k, ink in enumerate([CORAL, "#efc167", "#75b477"]):
                self.box(5 + k, 293 + 40 * k, 427, 23, 23, ink, 11)
            self.pic(cmd, 10, 960, keys((0, 605, OUT), (24, 543)), 815 if i else 875)
            if not i:
                self.spectrum()
            if i:
                self.pic("call", 11, 960, 871, 875, a=at + 26, opacity=keys((0, 0), (14, 1)))
            else:
                self.text(
                    detail, 11, 960, 871, 64, CORAL, "semibold", a=at + 23, opacity=keys((0, 0), (12, 1))
                )

    def short_tour(self):
        narrow = not self.feed
        if narrow:
            self.title()
            self.shot("Playback", 150, 270)
            self.pic(
                "wax", 1, keys((0, self.x), (54, self.x + 312)), 514, 1000, rot=keys((0, -60), (120, 30))
            )
            self.pic(
                "portraitPlayer",
                2,
                self.x,
                526,
                842 if self.portrait else 680,
                zoom=keys((0, 1.14, OUT), (45, 1), (120, 0.96)),
            )
            self.closeup("Radio", 270, 390, "radio", "Search and play.", "Songs, albums and radio.", 825)
            if self.portrait:
                self.lyrics(390, 480)
            else:
                self.history(390, 480)
        else:
            self.intro()
            self.closeup(
                "Search",
                240,
                330,
                "find",
                "Search and play.",
                "Apple Music, radio and your own library.",
                1570,
            )
            self.catalog(330)
        self.closeup(
            "Group",
            480,
            600,
            "rooms",
            "Group your rooms.",
            "Set each volume or mute a room.",
            1000 if narrow else 1750,
        )
        self.automation()
        self.comparison("CPU")
        self.comparison("Memory")
        self.title(True)

    def build(self):
        if self.short:
            self.short_tour()
        else:
            self.tour()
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
