#!/usr/bin/env python3
"""Build the player sheet from the 12-pose reference image.

The reference is a 6x2 grid: front, front-with-pack, two three-quarters, two profiles and
several back views of one character — black braided hair, tan field shirt, pack with chest
straps, olive cargo trousers, brown boots, gloves, canteen. That is real eight-direction
art, so the game sheet is assembled from it rather than drawn or recoloured.

    grid (row-major), and the direction each cell feeds:
        r0c0 front      -> S      r1c5 front-3/4   -> SE
        r0c3 profile L   -> W      r1c3 profile R    -> E
        r0c4 back       -> N      r1c1 back-3/4 R   -> NE
        r1c1 back-3/4 L  -> NW     r0c2 front-3/4 L  -> SW

Each direction is one pose, so the three walk frames come from shifting the lower body by a
pixel either way — at 48x64 that reads as a step, and it is honest about what the source
can and cannot provide (one pose per direction, not a cycle).

    python3 scripts/sheet_from_reference.py [--write]
"""
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
REF = Path.home() / "Downloads" / "Gemini_Generated_Image_jlvauhjlvauhjlva.jpeg"
OUT = ROOT / "build" / "art"
FW, FH = 48, 64
COLS, ROWS = 6, 2

# (row, col) per direction, in the order the game indexes headings 0..7: N NE E SE S SW W NW
PICKS = {
    0: (0, 4),   # N  back
    1: (1, 1),   # NE back three-quarter
    2: (1, 3),   # E  profile right
    3: (1, 5),   # SE front three-quarter
    4: (0, 0),   # S  front
    5: (0, 2),   # SW front three-quarter (mirrored below)
    6: (0, 3),   # W  profile left
    7: (0, 5),   # NW back three-quarter
}


def is_background(px):
    r, g, b = px[:3]
    # the sheet sits on a light grey checker grid
    return abs(r - g) < 12 and abs(g - b) < 12 and r > 150


def cut(cell):
    """Trim to the character and make the grid transparent."""
    out = cell.convert("RGBA")
    w, h = out.size
    px = out.load()
    for y in range(h):
        for x in range(w):
            if is_background(px[x, y]):
                px[x, y] = (0, 0, 0, 0)
    bbox = out.getbbox()
    return out.crop(bbox) if bbox else None


def fit(sprite, height=FH - 2):
    """Scale to the sprite height, keeping the aspect, nearest-neighbour to stay crisp."""
    w, h = sprite.size
    scale = height / h
    return sprite.resize((max(1, int(w * scale)), height), Image.LANCZOS)


def step(sprite, dx):
    """One walk phase: shift the lower body a pixel, which at this size reads as a step."""
    w, h = sprite.size
    out = sprite.copy()
    cut_y = int(h * 0.55)
    lower = sprite.crop((0, cut_y, w, h))
    out.paste((0, 0, 0, 0), (0, cut_y, w, h))
    out.paste(lower, (dx, cut_y))
    return out


def shade_and_outline(im, factor=0.86, col=(0x0a, 0x0b, 0x0e, 255)):
    """Pull the sprite down to night values and give it a silhouette edge.

    The sprite is unshaded, so it shows at its raw brightness against a very dark alley: the
    pale shirt reads as a white blob at ten metres. Two passes fix both ends of that — a
    slight value reduction for the overall brightness, and a one-pixel dark edge so the
    shape survives against the paving.
    """
    out = im.copy()
    px = out.load()
    w, h = out.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a:
                px[x, y] = (int(r * factor), int(g * factor), int(b * factor), a)
    src = out.copy().load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] > 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 180:
                    px[x, y] = col
                    break
    return out


def main() -> int:
    ref = Image.open(REF).convert("RGB")
    cw, ch = ref.size[0] // COLS, ref.size[1] // ROWS
    cells = {}
    for r in range(ROWS):
        for c in range(COLS):
            cells[(r, c)] = cut(ref.crop((c * cw, r * ch, (c + 1) * cw, (r + 1) * ch)))

    sheet = Image.new("RGBA", (FW * 8, FH * 3), (0, 0, 0, 0))
    for heading in range(8):
        key = PICKS[heading]
        sprite = cells.get(key)
        if sprite is None:
            print("missing cell", key)
            continue
        sprite = fit(sprite)
        if heading == 5:
            sprite = sprite.transpose(Image.FLIP_LEFT_RIGHT)   # the other front three-quarter
        for phase, dx in enumerate((-1, 0, 1)):
            frame = step(sprite, dx) if phase != 1 else sprite
            x = heading * FW + (FW - sprite.size[0]) // 2
            sheet.paste(frame, (x, FH - 1 - frame.size[1]), frame)

    # a second pass over the composed sheet: stray grid pixels survive the per-cell cut as
    # isolated grey specks above the heads, which at 3x read as dirt on the sprite
    px = sheet.load()
    for y in range(sheet.size[1]):
        for x in range(sheet.size[0]):
            r, g, b, a = px[x, y]
            if a and abs(r - g) < 14 and abs(g - b) < 14 and r > 140:
                px[x, y] = (0, 0, 0, 0)

    sheet = shade_and_outline(sheet)

    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / "player.png"
    sheet.save(path)
    if "--write" in sys.argv:
        sheet.save(ROOT / "assets" / "player.png")
        print("wrote", ROOT / "assets" / "player.png")
    print("sheet", path)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
