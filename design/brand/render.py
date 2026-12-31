"""Render the Bloodson artwork from the three outlined SVGs and a procedural LP."""

from io import BytesIO
from pathlib import Path
from subprocess import check_output

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parent
DOCS = HERE.parents[1] / "docs"
DARK, LIGHT = (13, 17, 23), (255, 255, 255)


def artwork(name, width, color):
    src = (HERE / f"{name}.svg").read_text().replace("<svg ", f'<svg fill="{color}" ')
    png = check_output(["rsvg-convert", "-w", str(width)], input=src.encode())
    return Image.open(BytesIO(png)).convert("RGBA")


def bell(x):
    return np.exp(-x * x)


def pressing(x, y, light, grooves, random):
    """Distances in LP space. The outer edge is at 350 and the paper at 151."""
    r = np.hypot(x, y)
    a = np.arctan2(y, x)
    u = r - 350
    rim = np.cos(a - 0.24)
    # Light spilled through the edge on dark paper. Soft directional shadow on white.
    if light:
        amount = (0.18 * bell((np.hypot(x + 15, y - 14) - 342) / 32)
                  + 0.12 * bell(u / 6))
        bg = [255 - amount * c for c in (202, 243, 232)]
    else:
        amount = (0.18 + 0.82 * rim ** 6) * (0.49 * bell(u / 104) + 0.27 * bell(u / 23))
        bg = [c + amount * k for c, k in zip(DARK, (171, -11, 10))]

    # Each band has its own groove spacing. Radial modulation breaks up the reflections.
    cuts = [173, 207, 242, 273, 316, 340]
    groove = np.zeros_like(r)
    for i, pos in enumerate(cuts[:-1]):
        phase = (r - pos) * (2.19 + 0.37 * np.sin(i * 4.2)) + 0.24 * np.sin(a * 5)
        grain = np.interp(r - pos, np.arange(grooves.shape[1]) * 0.57, grooves[i]).astype(np.float32)
        track = (0.54 + 0.29 * np.sin(phase) + 0.12 * np.sin(phase * 2.1)) * grain
        groove = np.where((r > pos + 1.45) & (r < cuts[i + 1] - 1.45), 0.16 + track, groove)
    for pos in cuts:
        groove += 0.55 * bell((r - pos - 0.95) / 0.36)
    groove += 0.22 * bell((r - 161 - 1.8 * np.sin(a)) / 0.49)

    # Soft-box reflections in the vinyl, plus a red strip light grazing it from the left.
    def strip(angle, spread):
        return bell(np.sin(a - angle) / spread)

    white = (0.63 * strip(0.68, 0.28) + 0.33 * strip(0.85, 0.085)
             + 0.68 * strip(-0.94, 0.26) + 0.28 * strip(-1.16, 0.115))
    red = (0.88 * strip(0.20, 0.32) + 0.33 * strip(0.29, 0.09)
           + 0.48 * strip(-0.21, 0.16))
    shine = (8 + 116 * white) * (0.24 + 0.95 * groove)
    crimson = (192 * red + 28 * bell(u / 35)) * (0.35 + 1.19 * groove)
    edge = (150 * bell((u + 1.2) / 0.58) + 65 * bell((u + 3.6) / 1.45)
            + 54 * bell((u + 6) / 0.37)) * (0.38 + red + white)
    body = [9 + shine + crimson + edge, 8 + shine * .97 + crimson * .042 + edge * .31,
            14 + shine * 1.04 + crimson * .11 + edge * .35]

    # Two pressed rings, a small spindle hole and the printed paper label.
    key = (-0.6 * x - 0.8 * y) / 151
    tint = 0.5 + 0.5 * key
    grain = random.standard_normal(r.shape, dtype=np.float32) * 2.4
    emboss = np.zeros_like(r)
    for pos, strength in [(145, 19), (58, 13), (54, 7)]:
        emboss += strength * (bell((r - pos - 0.84) / 0.75) - bell((r - pos) / 0.68))
    surface = grain + emboss * key * 1.8 - 48 * bell((r - 151) / 1.1)
    label = [134 + 144 * tint + surface, 3 + 80 * tint ** 3 + surface,
             29 + 40 * tint + surface]
    for i in range(3):
        ink = np.where(r < 151, label[i], body[i])
        ink = np.where(r < 4.55, DARK[i] + 150 * bell((r - 4.55) / 0.8), ink)
        body[i] = np.where(u < 0, ink, bg[i])
    return np.stack(body, axis=-1).clip(0, 255).round().astype(np.uint8)


def render(light=False, social=False):
    # Supersample the grooves at 4x for social and 2x for the large headers.
    z = 4
    h = 640 if social else 500
    cx, radius = (961, 266) if social else (1066, 350)
    tx, width = (96, 549) if social else (74, 582)
    frame = Image.new("RGB", (1280 * z, h * z), LIGHT if light else DARK)
    left = (cx - radius - 360) * z
    x = (np.arange(left, frame.width, dtype=np.float32) / z - cx) * 350 / radius
    y = (np.arange(frame.height, dtype=np.float32)[:, None] / z - h / 2) * 350 / radius
    # Use strips to bound peak memory. All rows share the same groove pattern.
    random = np.random.default_rng(33)
    grooves = random.random((5, 133))
    for row in range(0, frame.height, 128):
        pixels = pressing(x, y[row:row + 128], light, grooves, random)
        frame.paste(Image.fromarray(pixels), (left, row))

    # Limit moiré from browser downsampling, keeping the label and rim sharp.
    mask = Image.new("L", frame.size)
    rings = ImageDraw.Draw(mask)
    for r, fill in [(343, 255), (155, 0)]:
        rings.circle((cx * z, h * z // 2), r * radius * z / 350, fill=fill)
    frame.paste(frame.filter(ImageFilter.GaussianBlur(2.3)), mask=mask)

    logo = artwork("mark", round(182 * z * radius / 350), "#fff7ed")
    frame.paste(logo, (cx * z - logo.width // 2, h * z // 2 - round(273 * logo.width / 576)), logo)
    name = artwork("wordmark", width * z, "#18141b" if light else "#fffaf6")
    caption = artwork("caption", round(width * z * (0.95 if social else 0.91)),
                      "#51393d" if light else "#f1dedb")
    gap = round(width * z * 0.048)
    ty = (frame.height - name.height - gap - caption.height) // 2
    frame.paste(name, (tx * z, ty), name)
    frame.paste(caption, ((tx + 1) * z, ty + name.height + gap), caption)

    stem = "social" if social else "header-light" if light else "header-dark"
    size = (1280, 640) if social else (2560, 1000)
    png = frame.resize(size, Image.Resampling.LANCZOS)
    png.save(DOCS / f"{stem}.png", optimize=True)


if __name__ == "__main__":
    render(social=True)
    render()
    render(light=True)
