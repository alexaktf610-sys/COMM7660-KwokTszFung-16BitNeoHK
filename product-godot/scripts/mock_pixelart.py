"""A concept frame: what this build could look like at high-fidelity pixel-art fidelity.

Not a screenshot — a mockup composed from the project's own art (the character atlas, the shop
signs, the can icon) so the proposal is about style, not about a different game. Everything is
drawn at 480x270 and scaled up by whole pixels to 1920x1080, which is what makes it read as
pixel art rather than a blurry photograph.

Run:  python3 scripts/mock_pixelart.py
"""

from __future__ import annotations

import math
import pathlib
import random

from PIL import Image, ImageDraw, ImageFont

W, H = 480, 270
SCALE = 4
ROOT = pathlib.Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"
OUT = pathlib.Path.home() / "Pictures/neo16/pixel-art-revamp.png"

# the palette: cold night outside, warm fire inside
SKY_TOP = (10, 14, 26)
SKY_LOW = (26, 40, 56)
HAZE = (58, 74, 88)
BLOCK = (18, 24, 34)
BLOCK_LIT = (30, 40, 52)
WIN = (247, 214, 138)
WIN_DIM = (120, 120, 96)
NEON_R = (226, 78, 96)
NEON_C = (86, 196, 208)
DECK = (96, 108, 100)
DECK_DARK = (62, 72, 68)
FIRE = (255, 168, 70)
EMBER = (255, 214, 120)


def font(size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype("/System/Library/Fonts/Menlo.ttc", size, index=1)


def text(d: ImageDraw.ImageDraw, s: str, x: int, y: int, size: int, col) -> int:
    """Pixel text: drawn small, thresholded, so no antialiasing survives."""
    f = font(size)
    w = int(f.getlength(s)) + 4
    strip = Image.new("L", (w, size + 8), 0)
    ImageDraw.Draw(strip).text((2, 1), s, font=f, fill=255)
    strip = strip.point(lambda v: 255 if v > 96 else 0)
    d.bitmap((x, y), strip, fill=col)
    return w


def skyline(d: ImageDraw.ImageDraw) -> None:
    """Tenement blocks across the back, with lit windows and a couple of neon signs."""
    rnd = random.Random(7)
    x = -10
    while x < W + 10:
        w = rnd.choice([34, 42, 50, 58])
        h = rnd.randint(70, 150)
        top = H - 96 - h
        d.rectangle([x, top, x + w, H - 92], fill=BLOCK)
        d.rectangle([x, top, x + w, top + 2], fill=BLOCK_LIT)
        # window grid
        for wy in range(top + 8, H - 100, 9):
            for wx in range(x + 5, x + w - 6, 8):
                if rnd.random() < 0.42:
                    c = WIN if rnd.random() < 0.6 else WIN_DIM
                    d.rectangle([wx, wy, wx + 3, wy + 4], fill=c)
        # rooftop clutter
        if rnd.random() < 0.6:
            d.rectangle([x + 6, top - 6, x + 16, top], fill=BLOCK_LIT)
        # the odd neon strip
        if rnd.random() < 0.35:
            c = NEON_R if rnd.random() < 0.5 else NEON_C
            d.rectangle([x + 4, top + 14, x + 4 + w - 10, top + 17], fill=c)
        x += w + rnd.randint(1, 4)


def harbour(d: ImageDraw.ImageDraw) -> None:
    """Haze and water between the blocks and the deck."""
    for i in range(60):
        y = H - 96 - i
        a = i / 60.0
        col = (
            int(HAZE[0] * (1 - a) + SKY_LOW[0] * a),
            int(HAZE[1] * (1 - a) + SKY_LOW[1] * a),
            int(HAZE[2] * (1 - a) + SKY_LOW[2] * a),
        )
        d.line([(0, y), (W, y)], fill=col)
    # reflections
    rnd = random.Random(3)
    for _ in range(90):
        x = rnd.randint(0, W)
        y = H - 96 + rnd.randint(0, 14)
        d.line([(x, y), (x + rnd.randint(2, 6), y)], fill=(40, 56, 68))


def deck(d: ImageDraw.ImageDraw) -> None:
    """The roof she is standing on: pale slab, dark joints, a parapet in front."""
    top = H - 84
    d.rectangle([0, top, W, H], fill=DECK)
    for x in range(0, W, 26):
        d.line([(x, top), (x, H)], fill=DECK_DARK)
    for y in range(top + 10, H, 12):
        d.line([(0, y), (W, y)], fill=(84, 96, 90))
    # parapet
    d.rectangle([0, top - 8, W, top], fill=(74, 86, 80))
    d.rectangle([0, top - 8, W, top - 6], fill=(108, 120, 112))


def dither_light(img: Image.Image, cx: int, cy: int, radius: int, col, strength: float) -> None:
    """A dithered pool of light: pixel art does falloff with dots, not gradients."""
    px = img.load()
    bay = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
    for y in range(max(0, cy - radius), min(H, cy + radius // 2)):
        for x in range(max(0, cx - radius), min(W, cx + radius)):
            dx = (x - cx) / float(radius)
            dy = (y - cy) / float(radius * 0.55)
            d = math.hypot(dx, dy)
            if d >= 1.0:
                continue
            level = (1.0 - d) * strength
            if bay[y % 4][x % 4] / 16.0 > 1.0 - level:
                r, g, b = px[x, y]
                px[x, y] = (
                    min(255, int(r + (col[0] - r) * level)),
                    min(255, int(g + (col[1] - g) * level)),
                    min(255, int(b + (col[2] - b) * level)),
                )


def rooftop_props(d: ImageDraw.ImageDraw) -> None:
    """Water tank, laundry, an AC unit and a sagging cable — the things that make a roof a roof."""
    # water tank, right of the fire
    d.rectangle([392, H - 118, 428, H - 84], fill=(48, 56, 52))
    d.ellipse([392, H - 126, 428, H - 108], fill=(58, 68, 62))
    d.rectangle([392, H - 118, 428, H - 116], fill=(78, 88, 82))
    for x in range(394, 428, 8):
        d.line([(x, H - 116), (x, H - 84)], fill=(40, 46, 42))
    # AC box, left
    d.rectangle([54, H - 106, 86, H - 84], fill=(86, 96, 92))
    d.rectangle([56, H - 104, 84, H - 86], fill=(70, 80, 78))
    for x in range(58, 84, 4):
        d.line([(x, H - 100), (x, H - 90)], fill=(96, 106, 100))
    # laundry line and washing
    d.line([(96, H - 132), (250, H - 126)], fill=(196, 194, 186))
    for i, x in enumerate(range(110, 240, 26)):
        c = [(96, 118, 138), (128, 108, 88), (104, 126, 100)][i % 3]
        d.rectangle([x, H - 130, x + 14, H - 112], fill=c)
        d.line([(x + 7, H - 130), (x + 7, H - 126)], fill=(210, 208, 200))
    # a cable sagging across the frame
    for i in range(200):
        x = 40 + i * 2
        y = H - 150 + int(14 * math.sin(i / 200.0 * math.pi))
        d.line([(x, y), (x + 2, y + (1 if i % 9 == 0 else 0))], fill=(24, 26, 30))


def neon_sign(img: Image.Image, d: ImageDraw.ImageDraw) -> None:
    """The project's own 永興餐廳 plate, hung on a block, with its halo."""
    sign = Image.open(ASSETS / "sign_restaurant.png").convert("RGBA").resize((78, 27), Image.NEAREST)
    dither_light(img, 196, 104, 46, (255, 150, 120), 0.22)
    img.paste(sign, (157, 92), sign)


def fire(d: ImageDraw.ImageDraw) -> None:
    """Campfire: logs, flame tongues, a light pool on the deck, embers in the air."""
    cx, cy = 300, H - 76
    d.rectangle([cx - 16, cy - 4, cx + 16, cy + 2], fill=(40, 28, 20))
    d.rectangle([cx - 12, cy - 8, cx + 12, cy - 2], fill=(58, 38, 24))
    for i, (dx, h, w) in enumerate([(-6, 20, 8), (0, 30, 10), (6, 18, 7)]):
        for k in range(h):
            a = k / h
            half = max(1, int(w * (1 - a) * 0.5))
            col = (255, int(190 - 70 * a), int(90 - 70 * a))
            d.line([(cx + dx - half, cy - 6 - k), (cx + dx + half, cy - 6 - k)], fill=col)
    rnd = random.Random(11)
    for _ in range(26):
        x = cx + rnd.randint(-26, 26)
        y = cy - rnd.randint(24, 74)
        s = 1 if rnd.random() < 0.7 else 2
        d.rectangle([x, y, x + s, y + s], fill=EMBER)


def character(canvas: Image.Image) -> None:
    """Her, from the project's own atlas: idle frame, standing on the deck."""
    atlas = Image.open(ASSETS / "player.png").convert("RGBA")
    cw, ch = 48, 64
    frame = atlas.crop((0, 22 * ch, cw, 23 * ch))      # idle, heading N
    frame = frame.resize((int(cw * 0.8), int(ch * 0.8)), Image.NEAREST)
    # the mockup is RGB: paste the sprite with its own alpha as the mask
    canvas.paste(frame, (150, H - 84 - 46), frame)


def foreground(d: ImageDraw.ImageDraw) -> None:
    """Dark parapet and railing in front of the camera: one more plane, and it frames the shot."""
    d.rectangle([0, H - 22, 132, H - 16], fill=(30, 36, 40))
    for x in range(0, 132, 18):
        d.rectangle([x, H - 34, x + 3, H - 16], fill=(30, 36, 40))
    d.line([(0, H - 34), (132, H - 34)], fill=(38, 44, 48))


def hud(d: ImageDraw.ImageDraw) -> None:
    """The HUD as it would be drawn at this fidelity: objective, bars, contents strip."""
    text(d, "OBJECTIVE", 12, 8, 7, (180, 180, 168))
    d.rectangle([10, 18, 11, 26], fill=NEON_R)
    text(d, "LEAVE", 15, 17, 9, (238, 232, 214))

    # contents strip above the can
    px, py = 236, 150
    d.rectangle([px - 4, py - 4, px + 96, py + 20], fill=(22, 22, 16))
    d.rectangle([px - 4, py - 4, px + 96, py + 20], outline=(148, 84, 40))
    text(d, "CONTENTS", px, py - 2, 6, (200, 120, 80))
    d.rectangle([px, py + 7, px + 88, py + 17], fill=(120, 60, 44))
    text(d, "CANNED BEANS", px + 3, py + 8, 7, (240, 220, 200))

    # bars, bottom centre
    bx, by = 120, H - 16
    for i, (name, frac, col) in enumerate([
        ("HEALTH", 0.78, (140, 192, 106)),
        ("THIRST", 0.54, (240, 192, 74)),
        ("STAMINA", 0.92, (224, 85, 63)),
        ("ENERGY", 0.66, (140, 192, 106)),
    ]):
        x = bx + i * 88
        text(d, name, x, by - 12, 7, (196, 190, 176))
        d.rectangle([x, by, x + 78, by + 8], fill=(184, 184, 198))
        d.rectangle([x, by, x + 78, by + 8], outline=(20, 22, 26))
        d.rectangle([x + 1, by + 1, x + int(76 * frac), by + 7], fill=col)
        d.line([(x + 3, by + 2), (x + int(70 * frac), by + 2)], fill=(255, 255, 255))


def main() -> None:
    img = Image.new("RGB", (W, H), SKY_TOP)
    d = ImageDraw.Draw(img)
    for y in range(H - 96):
        a = y / float(H - 96)
        d.line([(0, y), (W, y)], fill=(
            int(SKY_TOP[0] * (1 - a) + SKY_LOW[0] * a),
            int(SKY_TOP[1] * (1 - a) + SKY_LOW[1] * a),
            int(SKY_TOP[2] * (1 - a) + SKY_LOW[2] * a),
        ))
    skyline(d)
    harbour(d)
    deck(d)
    rooftop_props(d)
    neon_sign(img, d)
    fire(d)
    dither_light(img, 300, H - 66, 120, (255, 168, 90), 0.30)
    character(img)
    foreground(d)
    hud(d)

    img = img.resize((W * SCALE, H * SCALE), Image.NEAREST)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT)
    print(OUT, img.size)


if __name__ == "__main__":
    main()
