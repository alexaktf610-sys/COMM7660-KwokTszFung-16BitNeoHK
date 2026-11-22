"""Hanging shop signs for the ruin street, drawn as pixel art.

The facades in the reference are covered in Chinese signs — 永興餐廳, 鴻發士多 — and they are
what makes the street read as Hong Kong rather than generic apocalypse. Godot's default font
has no CJK glyphs, so the text is baked into textures here instead: rendered small with a
system CJK face, thresholded, then scaled up by whole pixels so it matches the voxel look.

Run from product-godot/:  python3 scripts/build_signs.py
"""

from __future__ import annotations

import pathlib

from PIL import Image, ImageDraw, ImageFont

OUT = pathlib.Path("assets")
FONT = "/System/Library/Fonts/STHeiti Medium.ttc"

# (file, characters, panel colour, ink colour, border)
SIGNS = [
    ("sign_restaurant.png", "永興餐廳", (232, 226, 210), (38, 74, 58), (150, 42, 36)),
    ("sign_store.png", "鴻發士多", (236, 231, 216), (156, 40, 34), (156, 40, 34)),
    ("sign_noodle.png", "雲吞麵家", (226, 214, 186), (34, 40, 44), (120, 96, 60)),
    ("sign_pharmacy.png", "藥行", (222, 230, 220), (34, 62, 96), (60, 90, 120)),
]


def glyph_row(text: str, height: int) -> Image.Image:
    """The text as 1-px ink on transparent, at the target cap height."""
    font = ImageFont.truetype(FONT, height)
    w = int(font.getlength(text)) + 8
    img = Image.new("L", (w, height + 10), 0)
    d = ImageDraw.Draw(img)
    d.text((4, 2), text, font=font, fill=255)
    # threshold: antialiased edges would turn to mud once doubled
    return img.point(lambda v: 255 if v > 110 else 0)


def build(name: str, text: str, panel, ink, border) -> None:
    # drawn at half scale, then doubled, so the pixels are square and chunky
    small_h = 34
    ink_mask = glyph_row(text, small_h)
    pad_x, pad_y = 6, 5
    w = ink_mask.width + pad_x * 2
    h = ink_mask.height + pad_y * 2

    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, w - 1, h - 1], fill=panel + (255,))
    d.rectangle([0, 0, w - 1, h - 1], outline=border + (255,), width=1)
    d.rectangle([1, 1, w - 2, h - 2], outline=(0, 0, 0, 60), width=1)
    # colour layer, masked by the glyphs: pasting the mask itself paints white
    img.paste(Image.new("RGBA", ink_mask.size, ink + (255,)), (pad_x, pad_y), ink_mask)

    # weathering: rust streaks and missing paint, deterministic so rebuilds match
    seed = 7
    for i in range(26):
        seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF
        x = seed % w
        seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF
        y = seed % h
        r = 1 + (seed % 2)
        tone = (92, 74, 52, 90) if i % 3 else (40, 44, 40, 70)
        d.ellipse([x - r, y - r, x + r, y + r], fill=tone)

    # a dead fluorescent tube along the top and a rusted bracket at the bottom
    d.rectangle([2, 1, w - 3, 2], fill=(190, 190, 178, 120))
    d.rectangle([w // 2 - 3, h - 2, w // 2 + 3, h - 1], fill=(70, 58, 44, 255))

    big = img.resize((w * 2, h * 2), Image.NEAREST)
    big.save(OUT / name)
    print(name, big.size)


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    for spec in SIGNS:
        build(*spec)
