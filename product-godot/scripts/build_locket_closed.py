"""The world locket, closed.

The prop used assets/relic.png, which is the case standing open with the print of the family
inside — so the reveal happened at arm's length before she had even picked it up. This builds the
same object shut: gold case, seam across the middle, hinge and bail, no picture.

Run from product-godot/:  python3 scripts/build_locket_closed.py
"""

from __future__ import annotations

import pathlib

from PIL import Image, ImageDraw

OUT = pathlib.Path("assets/relic_closed.png")
S = 128

GOLD = (196, 158, 74)
GOLD_LIT = (226, 192, 108)
GOLD_DARK = (126, 96, 40)
EDGE = (58, 42, 18)


def main() -> None:
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # bail and loop, the part that hangs
    d.ellipse([52, 2, 76, 26], outline=EDGE, width=3)
    d.ellipse([56, 6, 72, 22], outline=GOLD, width=3)
    d.rectangle([58, 24, 70, 30], fill=GOLD_DARK, outline=EDGE)

    # the case: a squat oval, drawn as a rounded rectangle with a heavy border
    case = [22, 30, 106, 122]
    d.rounded_rectangle(case, radius=16, fill=GOLD, outline=EDGE, width=3)
    d.rounded_rectangle([27, 35, 101, 117], radius=13, outline=GOLD_LIT, width=3)

    # the seam: two halves shut, and the hinge on the left edge
    d.line([26, 76, 102, 76], fill=GOLD_DARK, width=3)
    d.line([26, 80, 102, 80], fill=GOLD_LIT, width=2)
    d.rectangle([20, 66, 28, 90], fill=GOLD_DARK, outline=EDGE)
    d.rectangle([100, 66, 108, 90], fill=GOLD_DARK, outline=EDGE)

    # wear: a few scratches, so it does not read as a fresh ring box
    for x0, y0, x1, y1 in [(34, 46, 58, 50), (60, 96, 92, 100), (40, 60, 52, 62)]:
        d.line([x0, y0, x1, y1], fill=(168, 132, 62), width=1)

    img.save(OUT)
    print(OUT.name, img.size)


if __name__ == "__main__":
    main()
