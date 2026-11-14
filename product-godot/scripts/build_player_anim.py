"""Build the player sheet from the three dedicated animation sheets.

Supersedes build_player_sheet.py, which mined one stride band out of a pose sheet. The
dedicated sheets give a walk, a run and a jump as drawn, so nothing has to be inferred.

Sources (in assets/source/): walk.png, run.png, jump.png. Each is a checkerboard-baked PNG —
transparency is *drawn* as a 153/204 grey checker, with a soft drop shadow baked on top of it —
so there is no alpha channel to read. The background is keyed out by colour, and the shadow
goes with it: a semi-transparent black over either grey lands in a narrow desaturated band the
character's own colours never occupy (her boots are darker, her shirt is saturated).

Layout as measured on the sheets:

    walk  9 frames x 4 facings      run  8 frames x 4 facings      jump  5 frames x 4 facings

Row order in every sheet is back / left profile / front / right profile. The two profiles are
mirrors of each other, which is how they are identified rather than assumed.

Output: one sheet, 8 columns (N NE E SE S SW W NW) by 23 rows (48x64 each):

    rows  0- 8   walk (9)
    rows  9-16   run (8)
    rows 17-21   jump (5)
    row     22   idle — the walk's first frame: legs together, arms down, pack on

Diagonals take their side's profile. One scale for the whole sheet, so she cannot change size
between gaits.

Usage: python3 scripts/build_player_anim.py [out.png]
"""

import sys
from collections import Counter

from PIL import Image, ImageChops

OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/player.png"

SOURCES = {
    "walk": "assets/source/walk.png",
    "run": "assets/source/run.png",
    "jump": "assets/source/jump.png",
}

OUT_W, OUT_H = 48, 64
HEADINGS = 8
COLUMN_FACING = ["back", "right", "right", "right", "front", "left", "left", "left"]

BG_TOLERANCE = 8
SHADOW_SAT = 12
SHADOW_MIN, SHADOW_MAX = 95, 215


def key_background(im):
    """Checkerboard and drop shadow to alpha."""
    im = im.convert("RGBA")
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, _ = px[x, y]
            sat = max(r, g, b) - min(r, g, b)
            v = max(r, g, b)
            checker = sat <= 6 and (abs(r - 153) <= BG_TOLERANCE or abs(r - 204) <= BG_TOLERANCE)
            shadow = sat <= SHADOW_SAT and SHADOW_MIN <= v <= SHADOW_MAX
            if checker or shadow:
                px[x, y] = (r, g, b, 0)
    return im


def bands(counts, threshold=2, min_len=20):
    out = []
    start = None
    for i, v in enumerate(counts):
        if v >= threshold and start is None:
            start = i
        elif v < threshold and start is not None:
            if i - start >= min_len:
                out.append((start, i - 1))
            start = None
    if start is not None and len(counts) - start >= min_len:
        out.append((start, len(counts) - 1))
    return out


def frames_of(im):
    """Four rows of drawings, top to bottom, each row left to right."""
    a = im.split()[3]
    w, h = im.size
    cols = [sum(1 for y in range(h) if a.getpixel((x, y)) > 8) for x in range(w)]
    rows = [sum(1 for x in range(w) if a.getpixel((x, y)) > 8) for y in range(h)]
    grid = []
    for (y0, y1) in bands(rows):
        sub = im.crop((0, y0, w, y1 + 1))
        sa = sub.split()[3]
        colcounts = [sum(1 for y in range(sub.height) if sa.getpixel((x, y)) > 8) for x in range(w)]
        row_frames = []
        for (x0, x1) in bands(colcounts):
            cell = sub.crop((x0, 0, x1 + 1, sub.height))
            bbox = cell.getbbox()
            if bbox:
                row_frames.append(cell.crop(bbox))
        grid.append(row_frames)
    return grid


def mirror_gap(a, b):
    """Difference between one drawing and another flipped, normalised to a common size."""
    ba, bb = a.getbbox(), b.getbbox()
    a2 = a.crop(ba).resize((32, 48), Image.LANCZOS)
    b2 = b.crop(bb).transpose(Image.FLIP_LEFT_RIGHT).resize((32, 48), Image.LANCZOS)
    return sum(ImageChops.difference(a2, b2).convert("L").histogram()[16:])


def label_rows(grid):
    """Identify which source row is which facing, from the drawings themselves."""
    best = None
    for i in range(len(grid)):
        for j in range(i + 1, len(grid)):
            gap = mirror_gap(grid[i][0], grid[j][0])
            if best is None or gap < best[0]:
                best = (gap, i, j)
    gap, pi, pj = best
    labels = {pi: "left", pj: "right"}
    rest = [r for r in range(len(grid)) if r not in (pi, pj)]
    # On every sheet here the profile pair is rows 1 and 3, so the rows above and below it
    # are back and front in that order. State it, do not guess silently.
    if (pi, pj) == (1, 3):
        labels[0] = "back"
        labels[2] = "front"
    elif rest:
        labels[rest[0]] = "back"
        labels[rest[1]] = "front"
    print("   profiles rows %d/%d (mirror gap %d) -> %s" % (pi, pj, gap, labels))
    return labels


def main():
    sections = {}
    for name, path in SOURCES.items():
        im = key_background(Image.open(path))
        grid = frames_of(im)
        counts = [len(r) for r in grid]
        print("%s: %d rows, frames %s" % (name, len(grid), counts))
        if len(grid) != 4 or min(counts) < 3:
            raise SystemExit("%s: unexpected grid (%d rows, %s frames)" % (name, len(grid), counts))
        labels = label_rows(grid)
        sections[name] = {labels[i]: grid[i] for i in range(4)}

    walk_n = min(len(v) for v in sections["walk"].values())
    run_n = min(len(v) for v in sections["run"].values())
    jump_n = min(len(v) for v in sections["jump"].values())
    print("cycle lengths: walk %d, run %d, jump %d" % (walk_n, run_n, jump_n))

    def cycle(name, n):
        return {f: sections[name][f][:n] for f in ("back", "left", "front", "right")}

    walk, run, jump = cycle("walk", walk_n), cycle("run", run_n), cycle("jump", jump_n)

    rows = []
    for i in range(walk_n):
        rows.append({f: walk[f][i] for f in walk})
    for i in range(run_n):
        rows.append({f: run[f][i] for f in run})
    for i in range(jump_n):
        rows.append({f: jump[f][i] for f in jump})
    rows.append({f: walk[f][0] for f in walk})   # idle

    everything = [img for r in rows for img in r.values()]
    scale = min((OUT_W - 1) / max(i.width for i in everything),
                (OUT_H - 2) / max(i.height for i in everything))
    print("frames %d rows -> sheet %dx%d, scale %.3f"
          % (len(rows), OUT_W * HEADINGS, OUT_H * len(rows), scale))

    sheet = Image.new("RGBA", (OUT_W * HEADINGS, OUT_H * len(rows)), (0, 0, 0, 0))
    for col, facing in enumerate(COLUMN_FACING):
        for row, drawings in enumerate(rows):
            img = drawings[facing]
            w = max(1, round(img.width * scale))
            h = max(1, round(img.height * scale))
            sub = img.resize((w, h), Image.LANCZOS)
            x = col * OUT_W + (OUT_W - w) // 2
            y = row * OUT_H + (OUT_H - 1 - h)
            sheet.alpha_composite(sub, (x, y))

    sheet.save(OUT)
    print("wrote %s %s" % (OUT, sheet.size))
    print("layout: walk 0-%d, run %d-%d, jump %d-%d, idle %d"
          % (walk_n - 1, walk_n, walk_n + run_n - 1,
             walk_n + run_n, walk_n + run_n + jump_n - 1, len(rows) - 1))

    alpha = sheet.split()[3]
    empty = [(r, c) for r in range(len(rows)) for c in range(HEADINGS)
             if not alpha.crop((c * OUT_W, r * OUT_H, (c + 1) * OUT_W, (r + 1) * OUT_H)).getbbox()]
    print("empty cells:", empty if empty else "none")


if __name__ == "__main__":
    main()
