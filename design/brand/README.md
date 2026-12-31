# Bloodson artwork

Run from the repository root with Python 3, NumPy, Pillow 10.4+ and librsvg’s
`rsvg-convert` on your path.

```sh
python3 design/brand/render.py
```

This replaces `docs/header-dark.png` and `docs/header-light.png` (2560 × 1000)
and `docs/social.png` (1280 × 640). The social layout keeps the type and label
inside an 80 px inset. Check it at 400 px wide and keep it below 1 MB.

Edit the lighting, grooves and label in `pressing()` and the layout in `render()`.
The spindle sits in the gap in the middle bar of `mark.svg`, taken from
[Levels](../icon/explore/levels.svg). The wordmark is original lettering.
The caption “A desktop remote for Sonos” is outlined Inter 4.001, weight 535,
optical size 24 (The Inter Project Authors, [SIL OFL 1.1](https://openfontlicense.org/)).
Rendering needs no installed fonts.
