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

# Radius, turns, silhouette radius, coil count and length. Short crops expose the temples.
coils = {
    "coily": (0.010, 1.29, 0.014, 67, 0.029),
    "curly": (0.017, 1.07, 0.014, 45, 0.047),
    "afro": (0.011, 1.48, 0.042, 92, 0.033),
    "taper": (0.013, 1.26, 0.012, 48, 0.031),
    "tips": (0.013, 1.22, 0.018, 54, 0.036),
    "crop": (0.013, 0.82, 0.008, 44, 0.029),
}
for cut in coils:
    cuts[cut] = ("BuzzedFemale", 1, 1)


def ringlets(cut):
    radius, turns, volume, count, drop = coils[cut]
    points, faces = [], []
    golden = math.pi * (3 - math.sqrt(5))
    for j in range(count):
        azimuth = j * golden
        front = max(0, -math.sin(azimuth))
        side = 0.98 if cut in ("crop", "taper") else 1.84
        theta = (side - 0.37 * front) * math.sqrt((j + 0.5) / count)
        axis = Vector(
            (
                math.sin(theta) * math.cos(azimuth),
                math.cos(theta),
                math.sin(theta) * math.sin(azimuth),
            )
        )
        tangent = Vector((-math.sin(azimuth), 0, math.cos(azimuth)))
        across = axis.cross(tangent).normalized()
        root = Vector(
            (
                axis.x * (0.097 + volume),
                1.658 + axis.y * (0.115 + volume),
                0.001 + axis.z * (0.103 + volume),
            )
        )
        spine = []
        for k in range(16):
            u = k / 15
            a = j * 0.61 + math.tau * turns * u
            spine.append(
                root
                + axis * (0.008 + 0.015 * math.sin(u * math.pi))
                + radius * (math.cos(a) * tangent + math.sin(a) * across)
                - Vector((0, drop * u, 0))
            )
        start = len(points)
        for k, center in enumerate(spine):
            direction = (spine[min(k + 1, 15)] - spine[max(k - 1, 0)]).normalized()
            a = direction.cross(tangent).normalized()
            b = direction.cross(a).normalized()
            thickness = (0.008 if cut == "afro" else 0.006) * (1 - 0.67 * (k / 15) ** 2)
            for wall in range(6):
                angle = math.tau * wall / 6
                points.append(
                    center + thickness * (a * math.cos(angle) + b * math.sin(angle))
                )
                if k:
                    i = start + 6 * (k - 1) + wall
                    adjacent = start + 6 * (k - 1) + (wall + 1) % 6
                    faces.append((i, adjacent, adjacent + 6, i + 6))
    mesh = bpy.data.meshes.new("Layered ringlets")
    mesh.from_pydata(points, [], faces)
    mesh.update()
    obj = bpy.data.objects.new("Ringlets", mesh)
    bpy.context.collection.objects.link(obj)
    return obj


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
    if cut in coils:
        curls = ringlets(cut)
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        curls.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.join()
    assert all(
        abs(v.co.x) < 0.27 and 1.18 < v.co.y < 1.98 and abs(v.co.z) < 0.27
        for v in mesh.vertices
    ), cut
    data = bytearray()
    for near in (True, False):
        mesh.calc_loop_triangles()
        triangles = len(mesh.loop_triangles)
        modifier = obj.modifiers.new("Silhouette budget", "DECIMATE")
        modifier.ratio = min(1, (3600 if near else 280) / max(1, triangles))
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
            data.extend(bytes((8 if blonde else 1, 2, 0, 3)))
        data.extend(bytes([5, 0, 0, 0]) * n)
        data.extend(array("f", [1, 0, 0, 0]).tobytes() * n)
        data.extend(idx.tobytes())
        evaluated.to_mesh_clear()
        obj.modifiers.remove(modifier)
    out = root / "assets" / "wardrobe2" / ("kit-" + cut + ".wmesh")
    out.write_bytes(struct.pack("<I", len(data)) + zlib.compress(data, 9))
