"""The opening instruction card: which keys do what.

Drawn as pixel art rather than built from Control nodes, for the same reason the dream bubble is
— the engine's default font is smooth and antialiased, and smooth text inside a chunky HUD looks
pasted on. Here the glyphs are rasterised small, thresholded to ink-or-nothing, and doubled by
whole pixels, so they carry the same grid as the rest of the art.

Run from product-godot/:  python3 scripts/build_controls_hint.py
"""

from __future__ import annotations

import pathlib

from PIL import Image, ImageDraw, ImageFont

OUT = pathlib.Path("assets/controls_hint.png")
FONT = "/System/Library/Fonts/Menlo.ttc"   # the bold face is index 1 of the collection

W, H = 392, 178           # drawn at this size, then doubled
BG = (20, 19, 13, 242)
EDGE = (240, 138, 30, 255)
INK = (250, 248, 238, 255)
DIM = (206, 200, 184, 255)
CAP = (221, 217, 204, 255)
CAP_EDGE = (24, 23, 20, 255)
GLYPH = (20, 19, 16, 255)
BROWN = (150, 98, 46, 255)
BROWN_DARK = (84, 52, 22, 255)


def pix(d: ImageDraw.ImageDraw, text: str, x: int, y: int, size: int, colour=INK) -> int:
    """Stamped pixel glyphs at (x, y). Returns the width used, so callers can centre."""
    font = ImageFont.truetype(FONT, size, index=1)
    w = int(font.getlength(text)) + 2
    strip = Image.new("L", (w + 2, size + 8), 0)
    ImageDraw.Draw(strip).text((1, 1), text, font=font, fill=255)
    # 95, not 128: a lower threshold keeps the thin strokes of S and M instead of eating them
    strip = strip.point(lambda v: 255 if v > 95 else 0)
    d.bitmap((x, y), strip.point(lambda v: 255 if v > 0 else 0), fill=colour)
    return w


def cap_key(d: ImageDraw.ImageDraw, x: int, y: int, w: int, h: int, label: str, size: int) -> None:
    """A key cap: drop shadow, light face, dark rim, and the key's own label on it."""
    d.rectangle([x, y + 2, x + w - 1, y + h + 1], fill=(110, 108, 98, 255))
    d.rectangle([x, y, x + w - 1, y + h - 1], fill=CAP)
    d.rectangle([x, y, x + w - 1, y + h - 1], outline=CAP_EDGE, width=1)
    d.rectangle([x + 1, y + 1, x + w - 2, y + h - 2], outline=(180, 176, 164, 255))
    if label:
        # measure with the font, never by drawing at (0, 0): that left the label stamped in the
        # card's top-left corner behind the border
        tw = int(ImageFont.truetype(FONT, size, index=1).getlength(label)) + 2
        pix(d, label, x + (w - tw) // 2, y + (h - size) // 2, size, GLYPH)


def arrow_cap(d: ImageDraw.ImageDraw, x: int, y: int, side: int, facing: str) -> None:
    cap_key(d, x, y, side, side, "", 8)     # the cap, then the glyph over it
    c = side // 2
    a = side // 4
    t = max(2, side // 9)
    cx, cy = x + c, y + c
    if facing == "up":
        d.polygon([(cx, cy - a), (cx - a, cy + a // 2), (cx + a, cy + a // 2)], fill=GLYPH)
        d.rectangle([cx - t // 2, cy, cx + t // 2, cy + a], fill=GLYPH)
    elif facing == "left":
        d.polygon([(cx - a, cy), (cx + a // 2, cy - a), (cx + a // 2, cy + a)], fill=GLYPH)
        d.rectangle([cx, cy - t // 2, cx + a, cy + t // 2], fill=GLYPH)
    elif facing == "right":
        d.polygon([(cx + a, cy), (cx - a // 2, cy - a), (cx - a // 2, cy + a)], fill=GLYPH)
        d.rectangle([cx - a, cy - t // 2, cx, cy + t // 2], fill=GLYPH)
    elif facing == "down":
        d.polygon([(cx, cy + a), (cx - a, cy - a // 2), (cx + a, cy - a // 2)], fill=GLYPH)
        d.rectangle([cx - t // 2, cy - a, cx + t // 2, cy], fill=GLYPH)


def page_two() -> None:
    """The status bars, one row each: swatch, name, what moves it."""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, W - 1, H - 1], fill=BG, outline=EDGE, width=2)
    d.rectangle([3, 3, W - 4, H - 4], outline=(74, 56, 28, 255))

    pix(d, "WHAT THE BARS MEAN", 16, 12, 17)

    bars = [
        ("HEALTH", (196, 62, 54), "FALLS COST BLOOD"),
        ("STAMINA", (214, 176, 74), "SPENT BY RUNNING"),
        ("THIRST", (86, 150, 186), "DRINK FROM THE BAG"),
        ("ENERGY", (128, 176, 106), "REST AT A FIRE"),
    ]
    ry = 44
    for name, colour, what in bars:
        # the swatch is the bar's own colour, so the row is recognisable without reading it
        d.rectangle([16, ry + 2, 40, ry + 12], fill=colour)
        d.rectangle([16, ry + 2, 40, ry + 12], outline=(12, 11, 9, 255))
        pix(d, name, 50, ry - 1, 12)
        pix(d, what, 150, ry, 11, DIM)
        ry += 26

    bx, by, bs = 340, 134, 30
    d.rectangle([bx, by + 2, bx + bs, by + bs + 2], fill=BROWN_DARK)
    d.rectangle([bx, by, bx + bs, by + bs], fill=BROWN)
    d.rectangle([bx, by, bx + bs, by + bs], outline=(46, 28, 12, 255), width=1)
    d.rectangle([bx + 2, by + 2, bx + bs - 2, by + bs - 2], outline=(184, 126, 66, 255))
    d.line([(bx + 7, by + 16), (bx + 13, by + 23), (bx + 24, by + 8)], fill=(252, 248, 236, 255), width=3)

    out = OUT.with_name("controls_hint2.png")
    img.resize((W * 2, H * 2), Image.NEAREST).save(out)
    print(out.name, (W * 2, H * 2))


def main() -> None:
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    d.rectangle([0, 0, W - 1, H - 1], fill=BG, outline=EDGE, width=2)
    d.rectangle([3, 3, W - 4, H - 4], outline=(74, 56, 28, 255))

    # white on near-black, one size up, so it survives being read at a glance
    pix(d, "USE THE ARROW KEYS", 16, 12, 17)
    pix(d, "TO MOVE HER", 16, 35, 17)

    # the arrow cluster, left
    side = 28
    gx, gy = 56, 108
    arrow_cap(d, gx, gy - side - 5, side, "up")
    arrow_cap(d, gx - side - 5, gy, side, "left")
    arrow_cap(d, gx, gy, side, "down")
    arrow_cap(d, gx + side + 5, gy, side, "right")

    # everything else, right, one row each: cap with the key, what it does beside it
    rows = [
        ("SPACE", 66, "JUMP"),
        ("SHIFT", 56, "SPRINT"),
        ("M", 26, "MUTE"),
        ("F", 26, "TAKE"),
    ]
    ry = 64
    for key, kw, label in rows:
        cap_key(d, 176, ry, kw, 22, key, 11)
        pix(d, label, 176 + kw + 10, ry + 5, 13, DIM)
        ry += 26

    # the confirm button, in the same brown as the level's timber
    bx, by, bs = 340, 134, 30
    d.rectangle([bx, by + 2, bx + bs, by + bs + 2], fill=BROWN_DARK)
    d.rectangle([bx, by, bx + bs, by + bs], fill=BROWN)
    d.rectangle([bx, by, bx + bs, by + bs], outline=(46, 28, 12, 255), width=1)
    d.rectangle([bx + 2, by + 2, bx + bs - 2, by + bs - 2], outline=(184, 126, 66, 255))
    d.line([(bx + 7, by + 16), (bx + 13, by + 23), (bx + 24, by + 8)], fill=(252, 248, 236, 255), width=3)

    img.resize((W * 2, H * 2), Image.NEAREST).save(OUT)
    print(OUT.name, (W * 2, H * 2))


if __name__ == "__main__":
    main()
    page_two()
