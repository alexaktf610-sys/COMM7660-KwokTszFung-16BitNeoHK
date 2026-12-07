"""Generate the 16-Bit Neo HK app icon.

Drawn on a 32x32 grid and blown up x32 with nearest-neighbour, so what ships is genuinely the
same pixels a player sees at 32 px in the Dock.

Design: a rounded-square card holding the poster's own sunset (violet -> coral -> orange), with
the city as a flat black silhouette against it. The silhouette gives the icon an outline on any
desktop; the sunset carries the colour. Windows and one neon sign are the only bright details,
because at 32 px nothing smaller than 1 grid unit survives.
"""
from PIL import Image, ImageDraw
import os, subprocess, shutil

OUT = os.path.expanduser("~/projects/COMM7660-KwokTszFung-16BitNEoHK/product-godot/assets/icon")
os.makedirs(OUT, exist_ok=True)

N = 32
SUNSET = [(46, 28, 62), (86, 40, 66), (134, 54, 66), (178, 78, 62), (214, 108, 66), (236, 146, 84)]
SIL = (8, 7, 12)
WIN = (255, 216, 156)
WIN_DIM = (206, 150, 96)
NEON = (255, 92, 64)
DISC = (255, 236, 200)

img = Image.new("RGBA", (N, N), (0, 0, 0, 0))
px = img.load()

# sunset background, quantised per row
for y in range(N):
    t = y / (N - 1)
    seg = min(int(t * (len(SUNSET) - 1)), len(SUNSET) - 2)
    lt = t * (len(SUNSET) - 1) - seg
    c = tuple(int(SUNSET[seg][i] + (SUNSET[seg + 1][i] - SUNSET[seg][i]) * lt) for i in range(3))
    for x in range(N):
        px[x, y] = c + (255,)

# no disc: the horizon glow in the gradient is the light source, and a disc at this size
# either vanishes behind a tower or reads as a cloud

def tower(x0, x1, top, windows, antenna=False):
    for y in range(top, 30):
        for x in range(x0, x1 + 1):
            px[x, y] = SIL + (255,)
    if antenna:
        for y in range(top - 4, top):
            px[(x0 + x1) // 2, y] = SIL + (255,)
    for (wx, wy, hot) in windows:
        if x0 <= wx <= x1 and top < wy < 30:
            px[wx, wy] = (WIN if hot else WIN_DIM) + (255,)

# back to front, left to right
tower(1, 5, 17, [(2, 21, True), (4, 24, False)])
tower(7, 11, 12, [(8, 15, True), (10, 16, False), (9, 20, True)], antenna=True)
tower(13, 16, 20, [(14, 23, False), (15, 26, True)])
tower(18, 22, 15, [(19, 18, True), (21, 19, False), (20, 23, True)])
tower(24, 28, 9, [(25, 12, False), (27, 13, True), (26, 17, True)], antenna=True)
tower(29, 30, 21, [(29, 25, True)])

# neon sign on the tall block: a horizontal bar with a stub below it
for x in range(19, 22):
    px[x, 16] = NEON + (255,)
px[20, 17] = NEON + (255,)

# street: the bottom two rows stay solid silhouette, with a kerb of reflected light
for y in range(30, N):
    for x in range(N):
        px[x, y] = SIL + (255,)

# corners: the art stays on the 32-grid, but the card edge is drawn per size at 4x and
# downsampled, so it is smooth everywhere. Chunky art with a staircase corner reads as a mistake.
def render(size: int) -> Image.Image:
    art = img.resize((size, size), Image.NEAREST)
    SS = 4
    m = Image.new("L", (size * SS, size * SS), 0)
    ImageDraw.Draw(m).rounded_rectangle(
        [0, 0, size * SS - 1, size * SS - 1], radius=int(size * 0.176 * SS), fill=255
    )
    art.putalpha(m.resize((size, size), Image.LANCZOS))
    return art

big = render(1024)
big.save(f"{OUT}/icon-1024.png")
render(256).save(f"{OUT}/icon.png")

sizes = [(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]
big.save(f"{OUT}/icon.ico", sizes=sizes)

iconset = f"{OUT}/icon.iconset"
shutil.rmtree(iconset, ignore_errors=True)
os.makedirs(iconset)
for base in (16, 32, 128, 256, 512):
    render(base).save(f"{iconset}/icon_{base}x{base}.png")
    render(base * 2).save(f"{iconset}/icon_{base}x{base}@2x.png")
subprocess.run(["iconutil", "-c", "icns", iconset, "-o", f"{OUT}/icon.icns"], check=True)
shutil.rmtree(iconset, ignore_errors=True)

# a Dock-sized preview, so the 32 px case can actually be looked at
render(32).resize((256, 256), Image.NEAREST).save("/tmp/icon-at-32.png")
for f in ["icon-1024.png", "icon.png", "icon.ico", "icon.icns"]:
    print(f"{f:16} {os.path.getsize(f'{OUT}/{f}'):>8} bytes")
