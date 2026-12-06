"""Write every hairstyle as a two-LOD kit stream (assets/wardrobe2/kit-<id>.wmesh).

python3 tools/hair3d/bake.py [ids...]
Same layout as the wardrobe2 streams: positions, normals, (slot, region, card, spring) codes,
four joints and weights per vertex and indices. Every vertex is bound to the head; BodyMesh
re-weights hair below the nape to the upper body and the spring channel sways long ends.
"""

import json
import struct
import sys
import zlib
from array import array
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import grow  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
HEAD = 5


def level(m):
    n = len(m.points)
    out = bytearray(struct.pack("<II", n, 3 * len(m.tris)))
    out += array("f", (v for p in m.points for v in p)).tobytes()
    out += array("f", (v for p in m.normals for v in p)).tobytes()
    out += bytes(b for slot, card in m.codes for b in (slot, 2, card, 3))
    out += bytes([HEAD, 0, 0, 0]) * n
    out += array("f", [1, 0, 0, 0]).tobytes() * n
    out += array("I", (i for a, b, c in m.tris for i in (c, b, a))).tobytes()
    return bytes(out)


def bake(ids):
    stats = {}
    for id in ids:
        near, far = grow.build(id, False), grow.build(id, True)
        data = level(near) + level(far)
        path = ROOT / "assets/wardrobe2" / f"kit-{id}.wmesh"
        path.write_bytes(struct.pack("<I", len(data)) + zlib.compress(data, 9))
        stats[id] = [len(near.tris), len(far.tris), path.stat().st_size]
    return stats


if __name__ == "__main__":
    sys.path.insert(0, str(ROOT / "tools/wardrobe2"))
    from styles import INVENTORY

    ids = sys.argv[1:] or list(INVENTORY["hair"])
    stats = bake(ids)
    for id, (near, far, size) in stats.items():
        print(f"{id:11s} near {near:5d}  far {far:4d}  {size // 1024:3d} KB")
    if not sys.argv[1:]:
        (Path(__file__).parent / "statistics.json").write_text(json.dumps(stats, indent=1) + "\n")
