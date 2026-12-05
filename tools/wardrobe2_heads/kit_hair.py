"""Fit the free Standard hairstyles to the campus skull, preserving their layered topology."""

from pathlib import Path
from array import array
import bpy
import math
import struct
import sys
import zlib
from mathutils import Matrix, Vector

source = Path(sys.argv[sys.argv.index("--") + 1])
root = Path(__file__).resolve().parents[2]
# Stock forms support distinct layered cuts. Length below the ears and temple width are in bind space.
cuts = {
    "long": ("Long", 1.25, 1.00),
    "bob": ("Long", 0.62, 1.02),
    "butterfly": ("Long", 1.12, 1.09),
    "wolf": ("Long", 0.87, 1.10),
    "flow": ("SimpleParted", 1.15, 1.02),
    "curtain": ("SimpleParted", 0.92, 1.08),
    "space": ("Buns", 0.99, 1.00),
    "buzz": ("BuzzedFemale", 1.0, 0.99),
}

sys.path.insert(0, str(Path(__file__).resolve().parent))
from locks import CURLS, LAYERS, clumps
for cut in CURLS:
    cuts[cut] = ("BuzzedFemale", 1, 1)


def pack(rows):
    return array("f", (v for row in rows for v in row)).tobytes()


for cut, (style, length, width) in cuts.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    path = next(
        p for p in source.rglob("Hair_" + style + ".gltf") if "Origin at 0" in str(p)
    )
    bpy.ops.import_scene.gltf(filepath=str(path))
    obj = next(obj for obj in bpy.context.scene.objects if obj.type == "MESH")
    mesh = obj.data
    mesh.transform(obj.matrix_world)
    obj.matrix_world = Matrix.Identity(4)
    highest = max(v.co.z for v in mesh.vertices)
    # Some unisex cuts were exported from the taller head.
    lift = max(0, highest - (1.88 if style == "Buns" else 1.807))
    for v in mesh.vertices:
        x, back, y = v.co
        y -= lift
        y += min(0, y - 1.68) * (length - 1)
        x *= 1.16 * width
        if cut == "butterfly" or cut == "wolf":
            x += 0.004 * math.sin(y * 65 + back * 23) * min(1, abs(x) * 12)
        v.co = Vector((-x, y, back - 0.017))
    mesh.update()
    assert all(
        abs(v.co.x) < 0.27 and 1.18 < v.co.y < 1.98 and abs(v.co.z) < 0.27
        for v in mesh.vertices
    ), cut
    data = bytearray()
    for near in (True, False):
        if cut in CURLS or cut in LAYERS:
            points, faces, card_uv = clumps(cut, not near)
            mesh = bpy.data.meshes.new(cut)
            mesh.from_pydata(points, [], faces)
            mesh.update()
            uv = mesh.attributes.new("flyaway", "INT", "POINT")
            for i, code in card_uv.items():
                uv.data[i].value = code
            # Recalculate connected shell orientation before baking normals.
            import bmesh
            bm = bmesh.new()
            bm.from_mesh(mesh)
            bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
            bm.to_mesh(mesh)
            bm.free()
            obj.data = mesh
        mesh.calc_loop_triangles()
        triangles = len(mesh.loop_triangles)
        modifier = obj.modifiers.new("Silhouette budget", "DECIMATE")
        modifier.ratio = 1 if cut in CURLS or cut in LAYERS else min(1, (3600 if near else 280) / max(1, triangles))
        evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
        m = evaluated.to_mesh()
        m.calc_loop_triangles()
        n = len(m.vertices)
        idx = array("I", (i for t in m.loop_triangles for i in reversed(t.vertices)))
        data.extend(struct.pack("<II", n, len(idx)))
        data.extend(pack(v.co for v in m.vertices))
        data.extend(pack(v.normal for v in m.vertices))
        for v in m.vertices:
            blonde = (
                cut == "tips"
                and v.co.y > 1.778
                and math.sin(v.co.x * 89 + v.co.z * 68) > -0.2
            )
            card = m.attributes.get("flyaway")
            code = card.data[v.index].value if card else 0
            data.extend(bytes((8 if blonde and not code else 1, 2, code, 3)))
        data.extend(bytes([5, 0, 0, 0]) * n)
        data.extend(array("f", [1, 0, 0, 0]).tobytes() * n)
        data.extend(idx.tobytes())
        evaluated.to_mesh_clear()
        obj.modifiers.remove(modifier)
    out = root / "assets" / "wardrobe2" / ("kit-" + cut + ".wmesh")
    out.write_bytes(struct.pack("<I", len(data)) + zlib.compress(data, 9))
