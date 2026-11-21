#!/usr/bin/env python3
"""Build assets/player_sleep.png: the seated pose with a face from the head sheet.

The seated pose came from a screenshot (black backdrop), so it is keyed off, cropped,
scaled to the game's figure height and sat on the cell floor. Its head was drawn in an
older style than the walk/run atlases, so only the *face* is transplanted: the skin box
of a three-quarter head from character-spritesheet-head.png is pasted into the seated
figure's own face box. Replacing the whole head instead leaves the old ponytail hanging
beside the new hair, which reads as two heads.

Inputs live outside the repo (the art is not ours to keep); override them with argv:
    python3 scripts/build_sleep_sprite.py <sit-pose.png> <head-sheet.png>
"""
from PIL import Image
import sys

SIT = "/Users/alexkwok/Desktop/Neo16/sit-pose.png"
HEADS = "/Users/alexkwok/Desktop/Neo16/character-spritesheet-head.png"
OUT = "assets/player_sleep.png"

CELL = 64
CW, CH = 48, 64
FIGURE_H = 42

# The head to mask on, in the 64 px grid of character-spritesheet-head.png: row 19 holds the
# front-facing heads with the side-swept fringe, which is the one the reference screenshot
# shows. Column 3 was picked by matching that screenshot against every cell of the sheet.
HEAD_CELL = (3, 19)
FACE_SRC = (24, 22, 39, 35)     # the skin box inside that 64 px cell
FACE_DST = (15, 13, 17, 30)     # w, h, x, y inside the 48 x 64 game cell
FACE_ERASE = (9, 25, 35, 40)    # the pose's own face comes out; its neck below 40 stays


def cut_figure(path):
    """The seated figure, black backdrop keyed off, scaled and sat on the cell floor."""
    from collections import deque
    im = Image.open(path).convert("RGBA")
    px = im.load()
    w, h = im.size
    bg = px[0, 0][:3]

    # key the sampled corner, not "near black": these screenshots come on a dark grey
    # backdrop that varies with each capture, and a black-only key left the whole square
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
    art = im.crop(im.split()[3].getbbox())
    sc = FIGURE_H / art.size[1]
    art = art.resize((max(1, round(art.size[0] * sc)), FIGURE_H), Image.LANCZOS)
    frame = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
    frame.alpha_composite(art, ((CW - art.size[0]) // 2, CH - art.size[1] - 1))
    return frame


def main():
    global SIT, HEADS
    if len(sys.argv) > 2:
        SIT, HEADS = sys.argv[1], sys.argv[2]
    frame = cut_figure(SIT)

    # Only the face is masked, not the whole head. Replacing the head outright kept failing in
    # one of three ways: the pose's own face showed under the new one, its ponytail stood
    # beside the new hair like a second head, or the neck came away with the old head and she
    # read as beheaded. Keeping her hair, neck and shoulders and swapping just the face avoids
    # all three, and the face boxes happen to be the same size in both drawings.
    if "--no-head" not in sys.argv:
        px = frame.load()

        def is_face(p):
            r, g, b, a = p
            if a < 60:
                return False
            skin = r > 180 and g > 135 and (r - g) > 6
            white = min(r, g, b) > 225
            lip = r > 110 and g < 85 and b < 60
            return skin or white or lip

        for y in range(FACE_ERASE[1], FACE_ERASE[3]):
            for x in range(FACE_ERASE[0], FACE_ERASE[2]):
                if is_face(px[x, y]):
                    px[x, y] = (0, 0, 0, 0)
        heads = Image.open(HEADS).convert("RGBA")
        c, r = HEAD_CELL
        cell = heads.crop((c * CELL, r * CELL, (c + 1) * CELL, (r + 1) * CELL))
        face = cell.crop(FACE_SRC)
        frame.alpha_composite(face.resize((FACE_DST[0], FACE_DST[1]), Image.LANCZOS),
            (FACE_DST[2], FACE_DST[3]))
    frame.save(OUT)
    print("wrote %s (%dx%d)" % (OUT, frame.size[0], frame.size[1]))


if __name__ == "__main__":
    main()
