#!/usr/bin/env python3
"""Draw the character: 8 directions x 3 walk frames, 48x64, from the reference design.

Why drawn rather than recoloured: the reference differs from the old sheet in *shape* — long
centre-parted hair, an open collared shirt, cargo trousers, a pack with chest straps. A hue
transfer over the old silhouette cannot produce those, which is what three attempts proved.

This is a paper-doll renderer: every frame is composed from the same parts at the same
proportions, so the 24 frames are consistent by construction instead of by luck. Parts:

    head + hair mass (direction-dependent)   long hair, centre part
    neck, torso (shirt), collar V            khaki, lightest garment
    pack straps (vertical on the chest, X on the back)
    belt                                     brown leather
    arms (swing opposite the legs)
    legs (three walk phases)                 olive cargo trousers
    boots                                    brown leather

Values, darkest to lightest: hair, boots, strap, trousers, skin, shirt. That ladder is what
makes a 45-pixel figure readable in a dark alley, and it is the thing both recolour attempts
destroyed.

    python3 scripts/draw_player.py            # write build/art/player.png + previews
    python3 scripts/draw_player.py --write    # also replace assets/player.png
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "build" / "art"
FW, FH = 48, 64

# ramps: shadow, mid, light
HAIR = [(0x0b, 0x0d, 0x12), (0x16, 0x1a, 0x22), (0x27, 0x2d, 0x3a)]
SKIN = [(0x7d, 0x52, 0x35), (0xb0, 0x7a, 0x50), (0xd0, 0x9c, 0x6e)]
SHIRT = [(0x3f, 0x3b, 0x2c), (0x6f, 0x69, 0x52), (0x9c, 0x94, 0x78)]
STRAP = [(0x1b, 0x15, 0x10), (0x2c, 0x22, 0x18), (0x3b, 0x2e, 0x21)]
BELT = [(0x24, 0x18, 0x11), (0x40, 0x2c, 0x1d), (0x58, 0x3f, 0x2a)]
PANTS = [(0x27, 0x30, 0x18), (0x41, 0x4f, 0x26), (0x5b, 0x6b, 0x34)]
BOOTS = [(0x1e, 0x15, 0x0e), (0x35, 0x25, 0x18), (0x4d, 0x37, 0x23)]


def px(d, x, y, ramp, k):
    d.point((x, y), fill=ramp[k])


def rect(d, x0, y0, x1, y1, ramp, k=1):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            px(d, x, y, ramp, k)


def vshade(d, x0, y0, x1, y1, ramp):
    """Vertical cylinder shading: light on the left edge, dark on the right."""
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            t = (x - x0) / max(1, (x1 - x0))
            k = 2 if t < 0.22 else (0 if t > 0.80 else 1)
            px(d, x, y, ramp, k)


# direction -> (facing, side sign) where facing is one of front, back, left, right
# and the three-quarters reuse a side with the features shifted by `shift` pixels
DIRS = [
    ("S", "front", 0),
    ("SW", "front", -2),
    ("W", "left", 0),
    ("NW", "back", -2),
    ("N", "back", 0),
    ("NE", "back", 2),
    ("E", "right", 0),
    ("SE", "front", 2),
]


def draw_frame(direction, phase):
    """One frame. Proportions matter more than detail at this size: a head that is too
    small over a torso that is too long reads as a mannequin no matter the palette."""
    facing, shift = direction
    d = ImageDraw.Draw(_canvas)
    cx = 24 + shift // 2

    # ── legs: narrow, with a knee break, and three walk phases ───────────────
    step = [(-1, 1), (0, 0), (1, -1)][phase]
    for side, dx in ((-1, step[0]), (1, step[1])):
        # 4 wide with a 5 px gap: at 48 px a narrower gap reads as one trouser leg with a seam
        x0 = cx - 7 + (0 if side < 0 else 10) + dx
        x1 = x0 + 3
        vshade(d, x0, 39, x1, 46, PANTS)                 # thigh
        kx = x0 + (1 if side < 0 else 0)
        vshade(d, kx, 47, kx + 3, 55, PANTS)             # shin, offset at the knee
        rect(d, kx, 56, kx + 3, 60, BOOTS, 1)
        rect(d, kx, 60, kx + 3, 61, BOOTS, 0)
        px(d, kx + (3 if side > 0 else 0), 59, BOOTS, 1)  # toe

    # ── body: shoulders wider than the waist, which is what stops it reading boxy
    width_top = 15 if facing in ("front", "back") else 9
    width_mid = 11 if facing in ("front", "back") else 8
    shoulders = (cx - width_top // 2, cx + width_top // 2)
    waist = (cx - width_mid // 2, cx + width_mid // 2)

    rect(d, shoulders[0] + 1, 18, shoulders[1] - 1, 19, SHIRT, 2)     # lit shoulder line
    for y in range(20, 28):
        t = (y - 20) / 8.0
        x0 = int(shoulders[0] + (waist[0] - shoulders[0]) * t)
        x1 = int(shoulders[1] + (waist[1] - shoulders[1]) * t)
        vshade(d, x0, y, x1, y, SHIRT)
    vshade(d, waist[0], 28, waist[1], 33, SHIRT)
    rect(d, waist[0] - 1, 34, waist[1] + 1, 36, BELT, 1)                # belt
    rect(d, waist[0] - 1, 34, waist[1] + 1, 34, BELT, 2)
    vshade(d, waist[0] - 1, 37, waist[1] + 1, 39, PANTS)                # hips

    # ── pack straps: thin verticals at the chest, a pack and cross on the back
    if facing == "front":
        rect(d, cx - 4, 19, cx - 3, 33, STRAP, 1)
        rect(d, cx + 4, 19, cx + 4, 33, STRAP, 1)
        rect(d, cx - 2, 18, cx + 2, 19, STRAP, 0)                       # collar opening
        rect(d, cx - 1, 20, cx + 1, 24, SKIN, 0)                        # throat in shadow
        px(d, cx, 25, SKIN, 1)
    elif facing == "back":
        # the pack sits on the back, narrow enough that the shirt still frames it —
        # a full-width slab turns the back view into a black board
        rect(d, cx - 4, 24, cx + 4, 31, STRAP, 1)
        rect(d, cx - 4, 24, cx + 4, 25, STRAP, 2)
        rect(d, cx - 3, 32, cx + 3, 33, STRAP, 0)
        rect(d, cx - 6, 24, cx - 5, 32, SHIRT, 1)                       # shirt either side
        rect(d, cx + 5, 24, cx + 6, 32, SHIRT, 1)
        for i in range(7):                                              # cross straps
            px(d, cx - 5 + i, 26 + i // 3, STRAP, 2)
            px(d, cx + 5 - i, 26 + i // 3, STRAP, 2)
    else:
        s = -1 if facing == "left" else 1
        rect(d, cx - s * 4, 19, cx - s * 3, 32, STRAP, 1)               # one strap visible

    # ── arms: from the shoulder, three wide, swinging opposite the legs
    swing = [2, 0, -2][phase]
    for side in (-1, 1):
        ax = cx + side * (width_top // 2 + 1)
        top = 20 + (swing if side < 0 else -swing)
        vshade(d, ax, top, ax + 2, top + 12, SHIRT)
        rect(d, ax, top + 13, ax + 2, top + 15, SKIN, 1)                 # hand
        px(d, ax + 1, top + 15, SKIN, 0)

    # ── head: 13 wide, 12 tall, with long centre-parted hair framing it
    hy0, hy1 = 5, 16
    if facing == "front":
        vshade(d, cx - 7, hy0, cx + 7, hy0 + 7, HAIR)                    # crown
        rect(d, cx - 7, hy0 + 7, cx - 4, 31, HAIR, 1)                    # left lock
        rect(d, cx + 4, hy0 + 7, cx + 7, 31, HAIR, 1)                    # right lock
        rect(d, cx - 4, hy0 + 6, cx + 4, hy1, SKIN, 1)                   # face
        rect(d, cx - 4, hy0 + 6, cx + 4, hy0 + 7, HAIR, 1)               # fringe
        px(d, cx, hy0 + 6, HAIR, 0)                                      # centre part
        px(d, cx - 2, hy0 + 9, SKIN, 0)                                  # eyes
        px(d, cx + 2, hy0 + 9, SKIN, 0)
        rect(d, cx - 1, hy1 - 2, cx + 1, hy1, SKIN, 2)                   # jaw light
    elif facing == "back":
        vshade(d, cx - 7, hy0, cx + 7, hy0 + 8, HAIR)
        rect(d, cx - 7, hy0 + 8, cx + 7, 23, HAIR, 1)                    # hair to the nape
        rect(d, cx - 4, hy0 + 1, cx + 4, hy0 + 2, HAIR, 2)               # crown catch-light
    else:
        s = -1 if facing == "left" else 1
        vshade(d, cx - 6, hy0, cx + 6, hy1, HAIR)
        rect(d, cx - s * 5, hy1, cx - s * 2, 32, HAIR, 1)                # lock behind
        rect(d, cx + s * 1, hy0 + 4, cx + s * 5, hy1 - 1, SKIN, 1)       # profile
        px(d, cx + s * 4, hy0 + 8, SKIN, 0)                              # eye
        px(d, cx + s * 5, hy0 + 10, SKIN, 2)                             # nose/cheek
        rect(d, cx - s * 2, hy0 + 1, cx + s * 4, hy0 + 2, HAIR, 2)


def outline(im, col=(0x08, 0x09, 0x0c, 255)):
    """A one-pixel silhouette edge. Without it a 45-pixel figure dissolves into the alley;
    with it the shape reads even when the light is behind her."""
    out = im.copy()
    w, h = im.size
    src = im.load()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] > 0:
                continue
            near = False
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 200:
                    near = True
                    break
            if near:
                dst[x, y] = col
    return out


def build_sheet():
    global _canvas
    sheet = Image.new("RGBA", (FW * 8, FH * 3), (0, 0, 0, 0))
    for phase in range(3):
        for i, (_, facing, shift) in enumerate(DIRS):
            _canvas = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
            draw_frame((facing, shift), phase)
            sheet.paste(outline(_canvas), (i * FW, phase * FH))
    return sheet


def main() -> int:
    OUT.mkdir(parents=True, exist_ok=True)
    sheet = build_sheet()
    path = OUT / "player.png"
    sheet.save(path)
    if "--write" in sys.argv:
        sheet.save(ROOT / "assets" / "player.png")
        print("wrote", ROOT / "assets" / "player.png")
    print("art", path)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
