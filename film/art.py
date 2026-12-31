"""Produce reusable transparent artwork from Bloodson's site, icon and demo plates."""

import subprocess
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
CREAM = "#fff4e7"
CORAL = "#ff8279"


def rounded(im, radius):
    mask = Image.new("L", im.size)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, im.width - 1, im.height - 1), radius, 255)
    im.putalpha(mask)
    return im


def shadow(im, margin=84, dy=16, blur=24, opacity=0.45):
    out = Image.new("RGBA", (im.width + margin * 2, im.height + margin * 2))
    out.paste(
        (0, 0, 0, round(255 * opacity)),
        (margin, margin + dy, margin + im.width, margin + dy + im.height),
        im.getchannel("A"),
    )
    out = out.filter(ImageFilter.GaussianBlur(blur))
    out.alpha_composite(im, (margin, margin))
    return out


def mark(size):
    im = Image.new("RGBA", (size, size))
    d = ImageDraw.Draw(im)
    for x, a, b in [
        (224, 230, 794),
        (346, 230, 794),
        (468, 230, 481),
        (468, 525, 794),
        (590, 259, 446),
        (590, 548, 765),
        (712, 314, 402),
        (712, 590, 724),
    ]:
        d.rounded_rectangle(
            tuple(round(v * size / 1024) for v in (x, a, x + 88, b)),
            round(44 * size / 1024),
            CREAM if x < 590 else "#ffd1be",
        )
    return im


def record(folder):
    # A lathe-cut surface. Keep reflections in camera space while the label spins.
    size = 2200
    y, x = np.mgrid[-size // 2 : size // 2, -size // 2 : size // 2].astype("f") / (size / 2)
    r, a = np.hypot(x, y), np.arctan2(y, x)
    rng = np.random.default_rng(12)
    grooves = np.sin(2 * np.pi * (r * 205 + 0.11 * np.sin(r * 274)) + a)
    grooves += rng.uniform(-0.55, 0.55, 4096)[(r * 1820).astype(int)]
    grooves *= (r > 0.414) & (r < 0.976)
    white = np.exp(-14 * np.sin(a + 1.07) ** 2) + 0.34 * np.exp(-88 * np.sin(a - 1.15) ** 2)
    red = np.exp(-13 * np.sin(a - 0.29) ** 2) + 0.21 * np.exp(-58 * np.sin(a - 0.64) ** 2)
    rim = np.exp(-(((r - 0.994) / 0.002) ** 2))
    value = (1 + 0.24 * grooves + 0.065 * np.cos(84 * r)) * (1 - 0.45 * ((r * 15 % 2) < 0.055))
    img = np.stack(
        [
            (b + white * w + red * c) * value + rim * h
            for b, w, c, h in [(17, 80, 174, 113), (16, 75, 4, 62), (24, 85, 16, 57)]
        ],
        axis=2,
    )
    for v in [0.378, 0.395, 0.41, 0.979, 0.989]:
        img[abs(r - v) < 0.0013] *= 1.75
    img += rng.standard_normal(r.shape)[:, :, None] * 1.55
    plate = Image.fromarray(np.clip(img, 0, 255).astype("uint8"))
    plate.putalpha(Image.fromarray((np.clip((1 - r) * 1100, 0, 1) * 255).astype("uint8")))
    plate.save(folder / "wax.png")
    size = 1080
    y, x = np.mgrid[-540:540, -540:540].astype("f") / 540
    r = np.hypot(x, y)
    t = np.clip(0.48 - 0.42 * y - 0.24 * x, 0, 1)
    ink = np.stack([132 + 123 * t, 3 + 56 * t**3, 31 + 39 * t**2], axis=2)
    ink += rng.normal(0, 2.3, t.shape)[:, :, None]
    ink[abs(r - 0.943) < 0.002] *= 1.31
    ink[abs(r - 0.951) < 0.003] *= 0.67
    label = rounded(Image.fromarray(np.clip(ink, 0, 255).astype("uint8")), 540)
    emblem = mark(1310)
    label.alpha_composite(emblem, (-115, -115))
    label.save(folder / "label.png")


def backdrop(folder, name, colors):
    y, x = np.mgrid[0:1440, 0:2304].astype("f")
    x /= 2304
    y /= 1440
    rgb = np.zeros((*x.shape, 3), "f")
    for cx, cy, width, tint in colors:
        weight = np.exp(-((x - cx) ** 2 + ((y - cy) * 0.8) ** 2) / width**2)
        rgb += weight[:, :, None] * np.array(tint)
    rgb += np.random.default_rng(123).normal(0, 1.35, x.shape)[:, :, None]
    Image.fromarray(np.clip(rgb, 0, 255).astype("uint8")).save(folder / (name + ".png"))


def keycap(text):
    w = 460
    im = Image.new("RGBA", (w, w))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((1, 2, 458, 458), 93, "#6d5d5b", "#fff5e7", 3)
    for i in range(38):
        c = 130 + i * 3
        d.rounded_rectangle((3, 40 - i, 456, 454 - i), 90, (c, c - 11, c - 16))
    d.rounded_rectangle((4, 2, 455, 410), 87, "#f8eee5", "#fffaf7", 7)
    font = ImageFont.truetype("/System/Library/Fonts/HelveticaNeue.ttc", 217, 10)
    if text == "⌘":
        font = ImageFont.truetype("/System/Library/Fonts/Apple Symbols.ttf", 268)
    l, t, r, b = d.textbbox((0, 0), text, font=font)
    d.text(((460 - l - r) / 2, (414 - t - b) / 2), text, "#2c1d22", font)
    return shadow(im, 96, 24, 28, 0.7)


def make(folder):
    prepare_tour(folder)
    record(folder)
    backdrop(
        folder,
        "night",
        [(0.5, 0.5, 2, (13, 14, 19)), (0.82, 0.5, 0.32, (115, 0, 16)), (0.32, 0.95, 0.44, (14, 2, 4))],
    )
    backdrop(
        folder,
        "glass",
        [
            (0.5, 0.5, 2, (28, 20, 35)),
            (0.33, 0.42, 0.38, (78, 29, 47)),
            (0.83, 0.65, 0.24, (195, 58, 32)),
            (0.72, 0, 0.35, (28, 20, 62)),
            (0, 1, 0.3, (142, 17, 23)),
        ],
    )
    backdrop(
        folder,
        "dawn",
        [
            (0.5, 0.5, 2, (241, 202, 175)),
            (0.3, 0.28, 0.48, (54, 71, 76)),
            (1, 1, 0.48, (39, -95, -78)),
            (0, 0.95, 0.3, (26, -20, -26)),
        ],
    )

    def screen(name):
        return Image.open(ROOT / "docs" / f"{name}.png").convert("RGBA")

    def save(name, im):
        im.save(folder / f"{name}.png")

    # Use the actual outlines from the site, recolored for the dark stock.
    subprocess.run(
        ["rsvg-convert", "-w", "1816", ROOT / "site/wordmark.svg", "-o", folder / "word.png"], check=True
    )
    alpha = Image.open(folder / "word.png").getchannel("A")
    word = Image.new("RGBA", alpha.size, CREAM)
    word.putalpha(alpha)
    save("word", word)
    save("now", shadow(rounded(screen("now-dark").crop((49, 49, 1551, 1051)), 25)))
    save("mini", shadow(rounded(screen("mini").crop((48, 48, 920, 376)), 32)))
    cmd = screen("command-dark").crop((412, 204, 1188, 414))
    ImageDraw.Draw(cmd).rectangle((16, 25, 465, 64), "#333135")
    save("command", shadow(rounded(cmd, 20)))
    scene = screen("scenes-light")
    for j in range(3):
        y = 153 + 125 * j
        save(f"scene{j}", shadow(rounded(scene.crop((378, y, 1516, y + 108)), 16), 54, 9, 14, 0.16))
    for label, glyph in [("cmd", "⌘"), ("k", "K"), ("z", "Z")]:
        save(label, keycap(glyph))
    # Demo queue covers, enlarged from the geometric rules in demo.blood.
    for i, (base, colors) in enumerate(
        [("#f1d7c3", ["#b32b29", "#441117", "#fff4e5"]), ("#161f3a", ["#eda73e", "#585acd", "#eee8e4"])]
    ):
        a = Image.new("RGB", (1200, 1200), base)
        for j in range(4):
            tile = Image.new("RGB", (300, 300), base)
            ImageDraw.Draw(tile).pieslice((-285, -285, 285, 285), 0, 90, colors[j % 3])
            for k in range(4):
                a.paste(tile, (j * 300, k * 300))
        save(f"cover{i}", rounded(a, 36))
    y, x = np.mgrid[0:1000, 0:1000] / 1000
    r = np.hypot(x - 0.60, y - 0.36)
    col = np.array([(247, 198, 133), (242, 84, 45), (18, 52, 59), (255, 241, 207)], "uint8")
    save("pressing", rounded(Image.fromarray(col[(np.hypot(x - 0.5, y - 0.5) * 14).astype(int) % 4]), 500))
    col = np.array([(61, 64, 91), (242, 204, 143), (224, 122, 95), (129, 178, 154)], "uint8")
    save(
        "wire", rounded(Image.fromarray(col[np.where(r < 0.17, 3, ((x * 1.4 + y) * 7).astype(int) % 3)]), 70)
    )
    cursor = Image.new("RGBA", (160, 200))
    ImageDraw.Draw(cursor).polygon(
        [(18, 15), (18, 162), (53, 128), (79, 184), (104, 173), (78, 119), (133, 119)],
        "#101010",
        "#ffffff",
        7,
    )
    save("arrow", shadow(cursor, 36, 7, 8, 0.55))


def prepare_tour(folder):
    """Crop app controls without any of the computer's desktop or window chrome."""

    def panel(name, src, box, radius=18):
        source = ROOT / ("docs" if src.startswith("docs/") else "film/demo") / (src.split("/")[-1] + ".png")
        im = Image.open(source).convert("RGBA").crop(box)
        shadow(rounded(im, radius), 44, 10, 14).save(folder / f"{name}.png")

    panel("artist", "artist-dark", (216, 59, 931, 331))
    panel("albumPage", "album-light", (216, 54, 885, 312))
    panel("quiet", "limit-light", (341, 169, 739, 551))
    panel("history", "history-dark", (236, 74, 1056, 308), 12)
    panel("week", "history-dark", (236, 74, 534, 308), 12)
    panel("transport", "now-dark", (226, 475, 682, 708))
    panel("portraitPlayer", "now-dark", (233, 50, 681, 701))
    panel("find", "docs/search-dark", (351, 136, 1482, 530), 27)
    panel("radio", "docs/search-dark", (991, 133, 1472, 481))
    panel("service", "services-dark", (215, 405, 1072, 638))
    panel("keep", "keep-light", (340, 175, 740, 545))
    panel("speaker", "speaker-dark", (341, 182, 739, 538))
    panel("pair", "docs/group-dark", (508, 312, 1092, 788), 23)
    panel("eq", "docs/sound-light", (536, 136, 1064, 966), 22)
    panel("alarm", "docs/alarm-dark", (495, 186, 1105, 912), 23)
    panel("rooms", "rooms-light", (215, 59, 1074, 258))
    # The recorded demo used an earlier description. Use only the controls
    # below it, and title this shot with the current action.
    panel("announce", "announce-dark", (341, 289, 739, 524))

    font = ImageFont.truetype("/System/Library/Fonts/Menlo.ttc", 63)
    for name, code in {
        "cli": "$ bloodson sleep 30",
        "cast": "$ bloodson cast",
        "server": "$ bloodson mcp",
        "call": 'sleep  {"minutes": 30}',
    }.items():
        im = Image.new("RGBA", (int(font.getlength(code)) + 12, 100))
        ImageDraw.Draw(im).text((4, 50), code, anchor="lm", fill=CREAM, font=font)
        im.save(folder / (name + ".png"))


def readme_poster():
    """Show a play affordance on GitHub, where the poster is a plain link."""
    docs = ROOT / "docs"
    im = Image.open(docs / "bloodson-film.jpg").convert("RGB")
    badge = Image.new("RGBA", (820, 200))
    draw = ImageDraw.Draw(badge)
    draw.rounded_rectangle((4, 4, 816, 196), radius=96, fill="#a52221", outline=CREAM, width=7)
    draw.polygon([(82, 62), (82, 138), (144, 100)], fill=CREAM)
    font = ImageFont.truetype("/System/Library/Fonts/HelveticaNeue.ttc", 71, 1)
    draw.text((464, 98), "Watch film · 1:00", anchor="mm", fill=CREAM, font=font)
    badge = badge.resize((410, 100), Image.Resampling.LANCZOS)
    im.paste(badge, (im.width - badge.width - 66, im.height - 128), badge)
    im.save(docs / "bloodson-watch.jpg", quality=94, optimize=True)


if __name__ == "__main__":
    readme_poster()
