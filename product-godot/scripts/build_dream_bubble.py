#!/usr/bin/env python3
"""Draw assets/dream_bubble.png: the pixel-art thought cloud.

Everything is drawn at 1/3 scale and then blown up by whole pixels with NEAREST, which is
what makes it read as pixel art: the outline is one pixel at drawing scale, so it lands as a
3 px stroke in the texture, and the glyphs are 3x3 blocks rather than smoothed text.

Shape follows the reference: a lumpy cloud with a heavy outline, two lines of uppercase text
inside it, and three shrinking circles trailing down to the lower left toward her head.
"""
from PIL import Image, ImageDraw, ImageFont
import numpy as np

SCALE = 2                      # upscaled by this; 2 keeps each texel on-screen big

LINES = ["MAMA...", "I MISSED YOU..."]

# --- draw at 1/3 scale ------------------------------------------------------------------
# Menlo Bold, rasterised small and thresholded: a real monospace face, metrically like the
# reference, and its bold weight means no multi-stamp thickening (which fused the glyphs at
# this size into unreadable blobs).
try:
    font = ImageFont.truetype("/System/Library/Fonts/Menlo.ttc", 17, index=1)
except Exception:
    font = ImageFont.load_default()
probe = ImageDraw.Draw(Image.new("RGBA", (8, 8)))
w = h = 0
for line in LINES:
    box = probe.textbbox((0, 0), line, font=font)
    w = max(w, box[2] - box[0])
    h = max(h, box[3] - box[1])
line_h = h + 6
pad_l, pad_t = 30, 20          # text inset inside the cloud
M = 4                           # transparent margin, so the outline has an edge to sit on
W = w + pad_l * 2 + M * 2 + 10
H = line_h * len(LINES) + pad_t * 2 + 34 + M * 2

img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(img)

# cloud: overlapping discs, wide and low, with a flat underside between the lobes
# cloud body: a band of lobes that stays inside the margin, so nothing is clipped
top = M + H * 0.16
band_h = H * 0.56
r0 = band_h * 0.34
lobes = [(W*0.20, top + band_h*0.30, r0*0.95), (W*0.36, top + band_h*0.12, r0),
         (W*0.54, top + band_h*0.06, r0), (W*0.72, top + band_h*0.14, r0*0.95),
         (W*0.86, top + band_h*0.40, r0*0.80), (W*0.12, top + band_h*0.46, r0*0.75),
         (W*0.32, top + band_h*0.70, r0*0.85), (W*0.56, top + band_h*0.74, r0*0.85),
         (W*0.78, top + band_h*0.68, r0*0.75)]
for cx, cy, r in lobes:
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(255, 255, 255, 255))
# A solid patch behind the words only — exactly the text box plus a margin. A full-width
# rectangle showed up as straight edges at the left and right, because the lobes never reach
# the canvas border at that height.
text_h = line_h * len(LINES)
text_y = int(top + band_h * 0.5 - text_h * 0.5) + 1
d.rectangle([pad_l + M - 7, text_y - 5, pad_l + M + w + 7, text_y + text_h + 4],
            fill=(255, 255, 255, 255))

# the three trailing circles, shrinking as they run down to her head
# three circles in a diagonal run down to her head, each smaller than the last, drawn in
# whole pixels so they stay round at 3x
cloud_bottom = top + band_h * 0.78
for cx, cy, r in ((W * 0.26, cloud_bottom + 5, 6.0),
                  (W * 0.19, cloud_bottom + 13, 4.5),
                  (W * 0.13, cloud_bottom + 19, 3.0)):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(255, 255, 255, 255))

# Text goes down as a thresholded mask, not straight onto the cloud: Pillow's bundled face
# renders with antialiasing, and grey coverage at 6 px becomes mush once the pixels are
# tripled. Threshold first, so every glyph pixel is solid ink or nothing.
txt = Image.new("L", (W, H), 0)
td = ImageDraw.Draw(txt)
for i, line in enumerate(LINES):
    td.text((pad_l + M, text_y + i * line_h), line, font=font, fill=255)
ink = np.array(txt) > 110
ta = np.array(img)
ta[ink] = (0, 0, 0, 255)
img = Image.fromarray(ta)
d = ImageDraw.Draw(img)

# A heavy outline, drawn as a band straddling the silhouette edge: dilate the shape by N and
# subtract the erosion by N, and what is left is a stroke of width 2N centred on the edge.
# One pixel (the old version) all but vanished once the sprite was drawn at world scale.
STROKE = 2


def _shift(m, dx, dy):
    out = np.zeros_like(m)
    sy = slice(max(0, dy), m.shape[0] + min(0, dy))
    sx = slice(max(0, dx), m.shape[1] + min(0, dx))
    ty = slice(max(0, -dy), m.shape[0] + min(0, -dy))
    tx = slice(max(0, -dx), m.shape[1] + min(0, -dx))
    out[ty, tx] = m[sy, sx]
    return out


a = np.array(img)
op = a[:, :, 3] > 0
white = a[:, :, 0] > 200
dil = op.copy()
ero = op.copy()
for n in range(1, STROKE + 1):
    d = np.zeros_like(op)
    e = np.ones_like(op)
    for dx, dy in ((n, 0), (-n, 0), (0, n), (0, -n), (n, n), (-n, -n), (n, -n), (-n, n)):
        d |= _shift(op, dx, dy)
    for dx, dy in ((n, 0), (-n, 0), (0, n), (0, -n), (n, n), (-n, -n), (n, -n), (-n, n)):
        e &= _shift(op, dx, dy)
    dil |= d
    ero &= e
rim = dil & ~ero
out = a.copy()
out[rim] = (0, 0, 0, 255)

small = Image.fromarray(out)
big = small.resize((small.size[0] * SCALE, small.size[1] * SCALE), Image.NEAREST)
big.save("assets/dream_bubble.png")
print("wrote assets/dream_bubble.png %dx%d  pixel_size %.4f" % (big.size[0], big.size[1], 2.3 / big.size[0]))
