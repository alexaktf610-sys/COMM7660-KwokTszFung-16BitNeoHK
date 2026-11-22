"""Item art for the new floor-1 loot.

Two images per item: the sprite that stands in the world, and the icon the bag shows. The world
sprite is cut down to roughly one can's proportions so the pixel_size in main.gd stays sane; the
icon is squared at 64 px, because the bag draws every icon in the same box.

Sources live outside the repo (~/Desktop/Neo16/item) — this script is the record of what was
cropped from where.

Run from product-godot/:  python3 scripts/build_item_art.py
"""

from __future__ import annotations

import pathlib

from PIL import Image

SRC = pathlib.Path("/Users/alexkwok/Desktop/Neo16/item")
DOWNLOADS = pathlib.Path("/Users/alexkwok/Downloads")
OUT = pathlib.Path("assets")

# the two comparison sheets: a 4x4 icon sheet, and OLD/NEW rows of five
TREASURE = SRC / "Treasure Icons 2" / "treasure1.png"
TEXTURE = SRC / "Texture1.jpeg"


def key_out(img: Image.Image, colour: tuple[int, int, int], tol: int = 26) -> Image.Image:
    """Make a flat backdrop transparent. Screenshots and JPEG sheets arrive on one."""
    img = img.convert("RGBA")
    px = img.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if abs(r - colour[0]) <= tol and abs(g - colour[1]) <= tol and abs(b - colour[2]) <= tol:
                px[x, y] = (r, g, b, 0)
    return img


def square(img: Image.Image, size: int = 64) -> Image.Image:
    """Fit on the long side, centred, transparent padding."""
    img = img.convert("RGBA").copy()
    img.thumbnail((size, size), Image.NEAREST)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste(img, ((size - img.width) // 2, (size - img.height) // 2), img)
    return out


def save(img: Image.Image, name: str) -> None:
    img.save(OUT / name)
    print(name, img.size)


def main() -> None:
    OUT.mkdir(exist_ok=True)

    # ── canned food: the two variants, sprite and icon ─────────────────────
    for tag, src, icon_src in [
        ("beans", SRC / "canned_large/Canned_Beans_large.png", SRC / "canned_small/Canned_Beans_small.png"),
        ("fish", SRC / "canned_large/Canned_Fish_large.png", SRC / "canned_small/Canned_Fish_small.png"),
    ]:
        save(Image.open(src).convert("RGBA"), f"prop_{tag}.png")
        save(Image.open(icon_src).convert("RGBA"), f"icon_{tag}.png")

    # ── the water bottle ──────────────────────────────────────────────────
    bottle = Image.open(DOWNLOADS / "Water Bottle.png").convert("RGBA")
    save(bottle, "prop_bottle.png")
    save(square(bottle, 64), "icon_bottle.png")

    # ── wood: a stick from the 4x4 sheet, the bundle for the icon ──────────
    sheet = Image.open(TREASURE).convert("RGBA")
    save(sheet.crop((0, 0, 32, 32)), "prop_stick.png")
    wood = key_out(Image.open(SRC / "wood.jpeg"), (26, 26, 46), 18)
    save(square(wood, 64), "icon_wood.png")

    # ── metal: the crumpled scrap from the NEW row, the render for the icon ─
    tex = Image.open(TEXTURE).convert("RGBA")
    scrap = tex.crop((312, 168, 400, 246))          # 4th icon, NEW row
    save(key_out(scrap, (150, 148, 142), 30), "prop_scrap.png")
    save(square(Image.open(SRC / "Gemini_Generated_Image_2p0ha62p0ha62p0h.jpeg"), 64), "icon_scrap.png")


if __name__ == "__main__":
    main()
