"""Paint seven cyclic textile samples and project the actual meshes as editor icons."""

from pathlib import Path
import math, struct, zlib, random
from array import array
from PIL import Image, ImageDraw
from styles import INVENTORY

out = Path("assets/wardrobe2")
atlas = Image.new("RGB", (224, 32))
rng = random.Random(24860)
for j in range(7):
    for y in range(32):
        for x in range(32):
            noise = rng.uniform(-1, 1)
            yarn = math.cos(2 * math.pi * (x / 4 + y / 8))
            knit = math.cos(2 * math.pi * (x / 6.4 + abs(y % 8 - 4) / 8))
            val = [
                0.79 + 0.12 * yarn + 0.06 * noise,
                0.8 + 0.16 * knit,
                0.81 + 0.14 * noise,
                0.89 + 0.04 * math.cos(x * math.pi / 2),
                0.73 + 0.1 * noise + 0.1 * math.cos((x + y) * math.pi / 8),
                0.8 + 0.09 * (-1) ** (x // 2 + y // 2),
                0.90 + 0.048 * yarn,
            ][j]
            atlas.putpixel((32 * j + x, y), tuple([int(255 * min(1, val))] * 3))
atlas.save(out / "textiles.png")
sheet = Image.new("RGBA", (768, 64 * ((sum(map(len, INVENTORY.values())) + 11) // 12)))
palette = [
    "#b28a6b",
    "#52382f",
    "#5c8d81",
    "#b09c77",
    "#6c81a2",
    "#9a745c",
    "#a07280",
    "#393943",
    "#e1d8bc",
    "#8f805d",
    "#9d675d",
    "#aeb9a7",
    "#5b4d45",
    "#e5d8c8",
]


def floats(data):
    a = array("f")
    a.frombytes(data)
    return a


for index, (group, id) in enumerate((g, i) for g, items in INVENTORY.items() for i in items):
    asset = out / (group + "-" + id + ".wmesh")
    if group == "hair" and (out / ("kit-" + id + ".wmesh")).exists():
        asset = out / ("kit-" + id + ".wmesh")
    data = zlib.decompress(asset.read_bytes()[4:])
    n, count = struct.unpack_from("<II", data)
    p = floats(data[8 : 8 + 12 * n])
    codes = data[8 + 24 * n : 8 + 28 * n]
    o = 8 + 48 * n
    idx = struct.unpack_from("<" + "I" * count, data, o)
    xy = [
        (
            p[i] * 0.914 + p[i + 2] * 0.406,
            -p[i + 1] + 0.075 * (p[i + 2] * 0.914 - p[i] * 0.406),
            p[i + 2] * 0.914 - p[i] * 0.406,
        )
        for i in range(0, len(p), 3)
    ]
    lo, hi, top, bot = (
        min(a[0] for a in xy),
        max(a[0] for a in xy),
        min(a[1] for a in xy),
        max(a[1] for a in xy),
    )
    scale = 112 / max(hi - lo, bot - top, 0.001)
    preview = Image.new("RGBA", (128, 128))
    pen = ImageDraw.Draw(preview)
    for t in sorted(zip(idx[::3], idx[1::3], idx[2::3]), key=lambda t: -sum(xy[i][2] for i in t)):
        pts = [xy[i] for i in t]
        slot = codes[t[0] * 4]
        norm = struct.unpack_from("<fff", data, 8 + 12 * n + 12 * t[0])
        light = 0.80 + 0.18 * norm[1] - 0.18 * norm[2] - 0.10 * norm[0]
        if slot >= 39:  # hair fades, bleached tips and stubble draw as hair
            slot = 1
        h = palette[min(slot, len(palette) - 1)].lstrip("#")
        c = tuple(min(255, int(int(h[k : k + 2], 16) * light)) for k in (0, 2, 4))
        pen.polygon(
            [(64 + (x - (lo + hi) / 2) * scale, 64 + (y - (top + bot) / 2) * scale) for x, y, z in pts],
            fill=c + (255,),
        )
    sheet.paste(preview.resize((64, 64), Image.Resampling.LANCZOS), (index % 12 * 64, index // 12 * 64))
sheet.save(out / "thumbnails.png")
