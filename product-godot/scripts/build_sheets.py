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
        "walk": (8, 9),      # base row, frames
        # A dedicated run sheet: 8 columns of directions by 8 rows of frames, so unlike the
        # walk block every heading has its own drawing here, diagonals included.
        "run_sheet": "/Users/alexkwok/Desktop/Neo16/character-spritesheet-haspack-run.png",
        "run": (38, 8),
        "idle": (12, 0),     # base row, column
    },
    "nopack": {
        "src": "/Users/alexkwok/Desktop/Neo16/character-spritesheet-nopack.png",
        "out": "assets/player_nopack.png",
        "walk": (8, 9),
        "run": (38, 8),
        "idle": (12, 0),
    },
}

# Each block is four rows deep: base+0 faces away, base+1 faces left, base+2 faces the
# camera, base+3 is the exact mirror of base+1 and so faces right. The sheets carry no
# diagonal art, so the four diagonals borrow the profile that faces the same way — that is
# what keeps eight headings from turning her the wrong way round.
DIR_OFFSET = {0: 0, 1: 3, 2: 3, 3: 3, 4: 2, 5: 1, 6: 1, 7: 1}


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


def idle_from_image(path):
    """Four arms-down poses from the supplied strip, one per row, keyed and fitted."""
    from collections import deque
    im = Image.open(path).convert("RGBA")
    px = im.load()
    w, h = im.size
    bg = px[0, 0][:3]

    def is_bg(c, tol=10):
        return abs(c[0] - bg[0]) <= tol and abs(c[1] - bg[1]) <= tol and abs(c[2] - bg[2]) <= tol

    seen = [[False] * w for _ in range(h)]
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if is_bg(px[x, y][:3]):
                seen[y][x] = True
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if is_bg(px[x, y][:3]):
                seen[y][x] = True
                q.append((x, y))
    while q:
        x, y = q.popleft()
        r, g, b, _ = px[x, y]
        px[x, y] = (r, g, b, 0)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h and not seen[ny][nx] and is_bg(px[nx, ny][:3]):
                seen[ny][nx] = True
                q.append((nx, ny))
    bbox = im.split()[3].getbbox()
    colw = (bbox[2] - bbox[0]) / 2.0      # two figures side by side per band
    rowh = (bbox[3] - bbox[1]) / 4.0
    poses = []
    for r in range(4):
        cell = im.crop((bbox[0], int(bbox[1] + r * rowh), bbox[0] + int(colw),
                        int(bbox[1] + (r + 1) * rowh)))
        cb = cell.split()[3].getbbox()
        if cb is None:
            poses.append(None)
            continue
        art = cell.crop(cb)
        sc = TARGET_H / art.size[1]
        art = art.resize((max(1, round(art.size[0] * sc)), TARGET_H), Image.LANCZOS)
        f = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
        f.alpha_composite(art, ((CW - art.size[0]) // 2, CH - TARGET_H - 1))
        poses.append(f)
    return poses


# back, three-quarter, front, the other three-quarter
IDLE_POSE = {0: 0, 1: 1, 2: 3, 3: 3, 4: 2, 5: 1, 6: 1, 7: 0}


def put(out, im, col, row, src_col, src_row):
    f = fig_cell(im, src_col, src_row)
    if f:
        out.alpha_composite(f, (col * CW, row * CH))


def _despeckle(img, min_size=14):
    """Remove small light-grey/white blobs left behind by the key."""
    from collections import deque
    a = np.array(img)
    h, w = a.shape[0], a.shape[1]
    r, g, b, al = a[:, :, 0].astype(int), a[:, :, 1].astype(int), a[:, :, 2].astype(int), a[:, :, 3]
    light = (al > 0) & (np.abs(r - g) < 26) & (np.abs(g - b) < 26) & (r > 150)
    seen = np.zeros((h, w), dtype=bool)
    for y in range(h):
        for x in range(w):
            if not light[y, x] or seen[y, x]:
                continue
            comp = []
            q = deque([(x, y)])
            seen[y, x] = True
            while q:
                cx, cy = q.popleft()
                comp.append((cx, cy))
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = cx + dx, cy + dy
                    if 0 <= nx < w and 0 <= ny < h and light[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        q.append((nx, ny))
            if len(comp) < min_size:
                for cx, cy in comp:
                    a[cy, cx] = (0, 0, 0, 0)
    return Image.fromarray(a)


def run_cells(path):
    """Directions x frames from the dedicated run sheet.

    That sheet is not on the 64 px grid the others use: it is eight direction columns of
    about 96 px by four frame rows of about 128 px, so the bands are found from the pixels
    rather than assumed. Its backdrop is white and each figure sits on a grey drop shadow,
    both of which are removed: a shadow renders as a grey blob sliding under her feet.
    """
    from collections import deque
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    rgb = np.array(im.convert("RGB")).astype(int)
    blank = (np.abs(rgb - 255).sum(axis=2) < 40)

    def bands(flags):
        out, start = [], None
        for i, v in enumerate(flags):
            if v and start is None:
                start = i
            if not v and start is not None:
                out.append((start, i - 1))
                start = None
        if start is not None:
            out.append((start, len(flags) - 1))
        return out

    col_bands = bands((~blank).any(axis=0))
    row_bands = bands((~blank).any(axis=1))

    # key the white and the shadow: flood from the border through "grey and light" pixels
    grey = (np.abs(rgb[:, :, 0] - rgb[:, :, 1]) < 14) & (np.abs(rgb[:, :, 1] - rgb[:, :, 2]) < 14) \
        & (rgb[:, :, 0] > 105) & (rgb[:, :, 0] < 225)
    kill = np.zeros((h, w), dtype=bool)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if blank[y, x] or grey[y, x]:
                kill[y, x] = True
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if blank[y, x] or grey[y, x]:
                kill[y, x] = True
                q.append((x, y))
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h and not kill[ny, nx] and (blank[ny, nx] or grey[ny, nx]):
                kill[ny, nx] = True
                q.append((nx, ny))
    # The shadow sits *inside* the silhouette (the legs arch over it), so the border flood
    # never reaches it. Grey with no colour cast is the shadow; her jeans are blue-grey and
    # her boots and outline are darker, so neither is caught.
    # the shadow measures around (108, 108, 114): flat, mid-value, barely blue. Her jeans are
    # darker than this and her skin is warmer, so the band is narrow on purpose
    shadow_grey = (np.abs(rgb[:, :, 0] - rgb[:, :, 1]) <= 6) & (np.abs(rgb[:, :, 1] - rgb[:, :, 2]) <= 12) \
        & (rgb[:, :, 0] >= 95) & (rgb[:, :, 0] <= 140)
    cut = np.array(im)
    cut[kill] = (0, 0, 0, 0)
    cut[shadow_grey] = (0, 0, 0, 0)
    clean = Image.fromarray(cut)

    cells = []
    for (x0, x1) in col_bands[:8]:
        frames = []
        for (y0, y1) in row_bands[:4]:
            cell = clean.crop((x0, y0, x1 + 1, y1 + 1))
            bb = cell.split()[3].getbbox()
            if bb is None:
                frames.append(None)
                continue
            art = cell.crop(bb)
            # the flood key leaves a light fringe around the outline, plus crumbs of the
            # shadow: drop any small light-grey blob that is not part of the body
            art = _despeckle(art)
            sc = TARGET_H / art.size[1]
            art = art.resize((max(1, round(art.size[0] * sc)), TARGET_H), Image.LANCZOS)
            frame = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
            frame.alpha_composite(art, ((CW - art.size[0]) // 2, CH - TARGET_H - 1))
            frames.append(frame)
        cells.append(frames)
    return cells


def build(key, spec):
    im = Image.open(spec["src"]).convert("RGBA")
    out = Image.new("RGBA", (CW * 8, CH * 23), (0, 0, 0, 0))
    walk_row, walk_frames = spec["walk"]
    run_row, run_frames = spec["run"]
    idle_row, idle_col = spec["idle"]

    run = run_cells(spec["run_sheet"]) if spec.get("run_sheet") else None
    for col, off in DIR_OFFSET.items():
        for f in range(9):
            put(out, im, col, f, min(f, walk_frames - 1), walk_row + off)
        if run:
            n_run = len(run[col])
            # the sheet carries four frames per direction, so the eight run rows are the
            # cycle played twice; main.gd's RUN_FRAMES says four, which is what it reads
            for f in range(8):
                fr = run[col][f % n_run]
                if fr is not None:
                    out.alpha_composite(fr, (col * CW, (9 + f) * CH))
            for i in range(5):
                fr = run[col][min(i, n_run - 1)]
                if fr is not None:
                    out.alpha_composite(fr, (col * CW, (17 + i) * CH))
        else:
            for f in range(8):
                put(out, im, col, 9 + f, min(f, run_frames - 1), run_row + off)
            for i in range(5):
                put(out, im, col, 17 + i, min(3 + i, run_frames - 1), run_row + off)
        put(out, im, col, 22, idle_col, idle_row + off)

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
