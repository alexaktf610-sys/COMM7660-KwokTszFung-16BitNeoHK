#!/usr/bin/env python3
"""Build the two player atlases the game draws from.

The game wants 8 headings x 23 rows of 48x64:
  rows 0-8   walk (nine frames)
  rows 9-16  run  (eight frames)
  rows 17-21 jump (five frames)
  row  22    idle

The generated source sheets are a 13-wide grid whose rows are grouped by animation and
whose columns are frames, so each block is described here by hand:

  haspack   character-spritesheet-haspack.png   walk rows 8-11 (9 frames), idle rows 12-15
  nopack    character-spritesheet-nopack.png    walk rows 16-19 (8 frames), idle rows 24-27

Row pairs in these sheets are exact horizontal mirrors (the right-facing profile is the
left-facing one flipped), so the heading table below only names four readings and mirrors
the rest.

The run is not a separate block in either sheet: it is the walk cycle reselected for the
widest stride, which is what makes a sprint read as a sprint rather than a fast walk, plus
a faster cadence in main.gd (RUN_CYCLE).
"""
from PIL import Image
import numpy as np
import sys

CELL = 64
CW, CH, TARGET_H = 48, 64, 53

# heading index -> source row. 0=N (away), 2=E (right), 4=S (front), 6=W (left)
SPECS = {
    "haspack": {
        "src": "/Users/alexkwok/Desktop/Neo16/character-spritesheet-haspack.png",
        "out": "assets/player.png",
        "walk_rows": {0: 8, 1: 9, 2: 11, 3: 11, 4: 10, 5: 9, 6: 9, 7: 8},
        "walk_frames": 9,
        "idle_rows": {0: 12, 1: 13, 2: 15, 3: 15, 4: 14, 5: 13, 6: 13, 7: 12},
    },
    "nopack": {
        "src": "/Users/alexkwok/Desktop/Neo16/character-spritesheet-nopack.png",
        "out": "assets/player_nopack.png",
        "walk_rows": {0: 16, 1: 17, 2: 19, 3: 19, 4: 18, 5: 17, 6: 17, 7: 16},
        "walk_frames": 8,
        "idle_rows": {0: 24, 1: 25, 2: 26, 3: 26, 4: 27, 5: 25, 6: 25, 7: 24},
    },
}


def fig_cell(im, c, r):
    """One source cell, cropped to the figure, scaled to TARGET_H, feet on the cell floor."""
    cell = im.crop((c * CELL, r * CELL, (c + 1) * CELL, (r + 1) * CELL))
    bb = cell.split()[3].getbbox()
    if bb is None:
        return None
    art = cell.crop(bb)
    sc = TARGET_H / art.size[1]
    w = max(1, round(art.size[0] * sc))
    if w > CW:
        sc = CW / art.size[0]
        w = CW
    art = art.resize((w, max(1, round(art.size[1] * sc))), Image.LANCZOS)
    frame = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
    frame.alpha_composite(art, ((CW - w) // 2, CH - art.size[1] - 1))
    return frame


def stride(im, c, r):
    """How far apart the legs are: the width of the opaque span in the lower third."""
    alpha = np.array(im.crop((c * CELL, r * CELL, (c + 1) * CELL, (r + 1) * CELL)).split()[-1])
    lower = alpha[int(CELL * 0.62):, :]
    cols = np.where((lower > 40).any(axis=0))[0]
    return 0 if len(cols) == 0 else int(cols[-1] - cols[0])


def widest_frames(im, row, n_frames, want, anchor_rows):
    """The `want` frames of this row with the widest leg spread, kept in cycle order."""
    scored = sorted(range(n_frames - 1), key=lambda c: stride(im, c, row), reverse=True)
    pick = sorted(scored[:want])
    return pick if len(pick) == want else list(range(want))


def build(key, spec):
    im = Image.open(spec["src"]).convert("RGBA")
    out = Image.new("RGBA", (CW * 8, CH * 23), (0, 0, 0, 0))

    def put(col, row, c, r):
        f = fig_cell(im, c, r)
        if f:
            out.alpha_composite(f, (col * CW, row * CH))

    n_walk = spec["walk_frames"]
    for col, srow in spec["walk_rows"].items():
        for f in range(9):
            put(col, f, f if f < n_walk else n_walk - 1, srow)
        # the sprint: the widest-stride frames of the same cycle, so it is not a carbon
        # copy of the walk at a different speed
        for i, f in enumerate(widest_frames(im, srow, n_walk, 8, spec["walk_rows"].values())):
            put(col, 9 + i, f, srow)
        for i in range(5):
            put(col, 17 + i, min(3 + i, n_walk - 1), srow)
    for col, srow in spec["idle_rows"].items():
        put(col, 22, 0, srow)

    out.save(spec["out"])
    heights = []
    a = np.array(out.split()[-1])
    for r in range(23):
        for c in range(8):
            cell = a[r * CH:(r + 1) * CH, c * CW:(c + 1) * CW]
            ys = np.where((cell > 60).any(axis=1))[0]
            if len(ys):
                heights.append(ys[-1] - ys[0] + 1)
    heights.sort()
    print("%-8s -> %s  median figure height %d" % (key, spec["out"], heights[len(heights) // 2]))


if __name__ == "__main__":
    for k in (sys.argv[1:] or SPECS.keys()):
        build(k, SPECS[k])
