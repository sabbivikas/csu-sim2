"""Scalp radius table measured from the six head meshes, so hair roots sit on the skull.

python3 tools/hair3d/scalp.py  (writes tools/hair3d/scalp.json)
Directions: theta from +Y (top), phi round the head with phi = -90 degrees at the face (-Z).
"""

import json
import math
import struct
import zlib
from array import array
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CENTER = (0.0, 1.655, 0.0)
T_STEPS, P_STEPS = 37, 48  # 5 degree rows to 180 degrees, 7.5 degree columns


def measure(faces=("oval", "round", "angular", "narrow", "square", "heart")):
    pts = []
    for face in faces:
        data = zlib.decompress((ROOT / f"assets/wardrobe2/face-{face}.wface").read_bytes()[4:])
        n, _ = struct.unpack_from("<II", data, 0)
        pos = array("f")
        pos.frombytes(data[8 : 8 + 12 * n])
        for x, y, z in zip(pos[::3], pos[1::3], pos[2::3]):
            v = (x - CENTER[0], y - CENTER[1], z - CENTER[2])
            length = math.sqrt(v[0] ** 2 + v[1] ** 2 + v[2] ** 2)
            if length > 1e-6:
                pts.append((v[0] / length, v[1] / length, v[2] / length, length))
    table = []
    for j in range(T_STEPS):
        t = math.radians(5 * j)
        row = []
        for i in range(P_STEPS):
            p = math.tau * i / P_STEPS
            d = (math.sin(t) * math.cos(p), math.cos(t), math.sin(t) * math.sin(p))
            best = 0.0
            for x, y, z, length in pts:
                if x * d[0] + y * d[1] + z * d[2] > 0.994 and length > best:
                    best = length
            row.append(round(best, 4))
        table.append(row)
    # Fill gaps (open neck) from the row above and smooth one step round each row.
    for _ in range(4):
        for j in range(T_STEPS):
            for i in range(P_STEPS):
                if table[j][i] == 0:
                    near = [table[j][(i - 1) % P_STEPS], table[j][(i + 1) % P_STEPS]]
                    near += [table[j - 1][i]] if j else []
                    near += [table[j + 1][i]] if j + 1 < T_STEPS else []
                    near = [v for v in near if v]
                    table[j][i] = sum(near) / len(near) if near else 0
    for j in range(T_STEPS):
        for i in range(P_STEPS):
            if table[j][i] == 0:
                table[j][i] = table[j - 1][i] if j else 0.11
    smooth = []
    for j in range(T_STEPS):
        row = table[j]
        smooth.append([round(max(row[i], (row[i - 1] + 2 * row[i] + row[(i + 1) % P_STEPS]) / 4), 4) for i in range(P_STEPS)])
    return smooth


if __name__ == "__main__":
    # Widest skull above the brow; the median face at the temples and nape so the
    # hairline lies on the skin instead of standing off narrower faces.
    widest = measure()
    each = [measure((f,)) for f in ("oval", "round", "angular", "narrow", "square", "heart")]
    median = [[sorted(t[j][i] for t in each)[2] for i in range(P_STEPS)] for j in range(T_STEPS)]
    # Narrowest: skin-tight cuts sit inside every face below the crown; skin shows through the fade instead.
    narrowest = [[min(t[j][i] for t in each) for i in range(P_STEPS)] for j in range(T_STEPS)]
    (Path(__file__).parent / "scalp.json").write_text(json.dumps({"widest": widest, "median": median, "narrowest": narrowest}) + "\n")
    print("scalp table written")
