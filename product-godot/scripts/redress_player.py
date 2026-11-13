#!/usr/bin/env python3
"""Re-dress the character sheet to the survivor in the reference image.

First attempt: each horizontal band replaced with a three-stop ramp. It looked acceptable in
the sheet and read as a pale smudge in the alley, because that throws away the original's
luminance — the jacket-vs-shirt contrast, the fold shading, the outline separation. At
48x64 the *value* structure IS the character; hue is decoration.

This version keeps every pixel's own value and changes only hue and saturation, per garment:

    new_hsv = (target_hue, target_saturation, original_value * scale)

Shading, dithering and silhouette are untouched; only the outfit changes. The torso is still
split into shirt / jacket / strap, but by the *original's* luminance rather than by a flat
ramp — that is what keeps the chest readable three pixels wide.

    python3 scripts/redress_player.py            # preview only
    python3 scripts/redress_player.py --write    # apply to assets/player.png

Run it against the ORIGINAL sheet, never against its own output, or the hue shifts compound.
"""
import colorsys
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "player.png"
PREVIEW = Path("/Users/alexkwok/.hermes/cache/scratch/player-redressed.png")

# hue degrees, saturation, value multiplier — read off the reference image
# Value multipliers are set for the *scene*, not for the sheet. The sprite is unshaded, so
# the texture's raw values show, and she spends a lot of her time inside additive light
# shafts: a light khaki (#b0a58c) plus a shaft renders as white, while the original olive
# (#605f46) plus the same shaft stays green. Measured A/B in the alley, same position:
#   original  jacket peak 0.38 -> reads olive
#   khaki     jacket peak 0.69 -> reads white
# So every garment is pulled down to roughly the original's ceiling while keeping its hue.
GARMENT = {
    # hue, saturation, value multiplier. The ladder is deliberate and copied from the
    # original art, which reads because of it: dark hair, light shirt, mid trousers, dark
    # boots. Flat darkening destroyed that ladder and made her a mud silhouette, so the
    # multipliers keep roughly the original's spacing while only the hues change.
    "hair":     (222, 0.20, 0.85),   # blue-black
    "skin":     ( 27, 0.42, 1.00),
    "shirt":    ( 44, 0.18, 1.06),   # khaki, the lightest garment
    "jacket":   ( 40, 0.26, 0.86),   # khaki-olive over it
    "strap":    ( 28, 0.34, 0.58),   # collar, pack straps, shadow under the chin
    "belt":     ( 26, 0.46, 0.70),
    "trousers": ( 80, 0.30, 0.80),   # olive drab, mid value
    "boots":    ( 24, 0.46, 0.70),
}


def value(r, g, b):
    return max(r, g, b) / 255.0


def garment_for(y, v):
    """Which garment a pixel belongs to, from its band and its own luminance."""
    if y < 18:
        return "hair" if v < 0.34 else "skin"
    if y < 34:
        if v < 0.20:
            return "strap"
        if v > 0.62:
            return "shirt"
        return "jacket"
    if y < 40:
        return "belt"
    if y < 52:
        return "trousers"
    return "boots"


def redress(px, y):
    r, g, b, a = px
    if a < 24:
        return px
    v = value(r, g, b)
    if v <= 0.001:
        return px
    h, s, mult = GARMENT[garment_for(y, v)]
    nr, ng, nb = colorsys.hsv_to_rgb(h / 360.0, s, min(1.0, v * mult))
    return (int(nr * 255), int(ng * 255), int(nb * 255), a)


def main() -> int:
    im = Image.open(SRC).convert("RGBA")
    out = Image.new("RGBA", im.size)
    for y in range(im.size[1]):
        for x in range(im.size[0]):
            out.putpixel((x, y), redress(im.getpixel((x, y)), y % 64))

    if "--write" in sys.argv:
        out.save(SRC)
        print("wrote", SRC)
    out.save(PREVIEW)
    print("preview", PREVIEW)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
