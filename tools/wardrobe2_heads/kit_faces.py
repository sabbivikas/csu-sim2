"""Blender background script. Pass extracted free Standard folder after --."""

from pathlib import Path
import bpy
import bmesh
import numpy as np
import math
import struct
import sys
import zlib
from mathutils import Vector

root = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).parent))
from morph_reference import field

source = Path(sys.argv[sys.argv.index("--") + 1])
names = ["oval", "round", "angular", "narrow", "square", "heart"]
# Temple width, cheek prominence, jaw width, nose projection, mouth width.
profiles = [
    (1, 0.02, 0.99, 1, 1),
    (1.03, 0.12, 1.13, 0.78, 0.92),
    (0.97, 0.14, 0.97, 1.14, 1.12),
    (0.93, -0.05, 0.89, 1.22, 0.91),
    (1, 0.02, 1.19, 0.95, 1.07),
    (1.04, 0.09, 0.78, 0.88, 1.13),
]


def bell(value, width):
    return math.exp(-((value / width) ** 2))


def sculpt(point, male, profile):
    x, back, up = point
    y = (up - (0.044 if male else 0) - 1.655) * 0.99 + 1.653
    z = -back
    temple, cheek, jaw, nose, mouth = profile
    width = (
        temple
        + cheek * bell(y - 1.633, 0.030)
        + (jaw - temple) * bell(y - 1.571, 0.038)
    )
    x *= width * 1.13
    if z > 0.025:
        z += (nose - 1) * 0.044 * bell(x, 0.022) * bell(y - 1.623, 0.023)
        x *= 1 + (mouth - 1) * bell(x, 0.033) * bell(y - 1.59, 0.014)
    p = Vector((-x, y, -z - 0.018))
    delta = variation(*p)
    p += delta * min(1.0, max(0.0, (y - 1.523) / 0.045))
    # Extend only the neck below the jaw. A shirt collar supplies the shoulders.
    if p.y < 1.555:
        blend = min(1.0, (1.555 - p.y) / 0.038)
        p.x *= 1 - blend * 0.32
        p.z *= 1 - blend * 0.22
    return p


def geometry(male, profile, near):
    positions, normals, slots, indices, shades = [], [], [], [], []
    for obj in imported:
        if obj.type != "MESH" or obj.name in {"Cube", "Human"}:
            continue
        orig = obj.data
        mesh = orig.copy()
        bm = bmesh.new()
        bm.from_mesh(mesh)
        cutoff = 1.505 + (0.044 if male else 0)
        matrix = obj.matrix_world
        bmesh.ops.delete(
            bm,
            geom=[v for v in bm.verts if (matrix @ v.co).z < cutoff],
            context="VERTS",
        )
        bm.to_mesh(mesh)
        bm.free()
        mesh.transform(matrix)
        brow = "brow" in obj.name.lower()
        eye = obj.name.lower().startswith("eyes")
        for vertex in mesh.vertices:
            vertex.co = sculpt(vertex.co, male, profile)
        mesh.update()
        working = bpy.data.objects.new("Bake", mesh)
        bpy.context.collection.objects.link(working)
        if not near and not eye:
            mod = working.modifiers.new("Distance", "DECIMATE")
            mod.ratio = 0.18
        deps = bpy.context.evaluated_depsgraph_get()
        evaluated = working.evaluated_get(deps)
        m = evaluated.to_mesh()
        m.calc_loop_triangles()
        base = len(positions)
        sampled = {}
        if not (brow or eye) and len(orig.materials):
            mat = orig.materials[0]
            tex = next(
                n.image
                for n in mat.node_tree.nodes
                if n.type == "TEX_IMAGE" and n.image.colorspace_settings.name == "sRGB"
            )
            w, h = tex.size
            pixels = np.empty(w * h * 4, dtype=np.float32)
            tex.pixels.foreach_get(pixels)
            rgba = pixels.reshape((h, w, 4))
            for loop in m.loops:
                uv = m.uv_layers.active.data[loop.index].uv
                sampled[loop.vertex_index] = rgba[
                    int(uv.y * h) % h, int(uv.x * w) % w, :3
                ]
            cheeks = [
                sampled[v.index]
                for v in m.vertices
                if 0.039 < abs(v.co.x) < 0.063
                and 1.61 < v.co.y < 1.645
                and v.co.z < -0.062
            ]
            reference = (
                np.median(cheeks, axis=0)
                if cheeks
                else np.median(list(sampled.values()), axis=0)
            )
        for v in m.vertices:
            x, y, z = v.co
            positions.append(tuple(v.co))
            normals.append(tuple(v.normal))
            lip = False
            shade = 1.0
            if v.index in sampled:
                color = sampled[v.index] / np.maximum(reference, 0.015)
                shade = float(np.clip(0.50 + 0.50 * color[1], 0.55, 1.22))
                lip = (
                    z < -0.065
                    and abs(x) < 0.038
                    and 1.57 < y < 1.599
                    and color[0] > 1.18 * color[1]
                )
            shades.append(round(shade * 160))
            slots.append(1 if brow else 8 if eye else 10 if lip else 0)
        for tri in m.loop_triangles:
            a, b, c = tri.vertices
            indices.extend([a + base, c + base, b + base])
        if eye:
            # Small curved iris and pupil discs sit against the front of each eyeball.
            for sign in [-1, 1]:
                eye_points = [v.co.copy() for v in m.vertices if sign * v.co.x > 0]
                tip = min(eye_points, key=lambda p: p.z)
                for radius, slot, offset in [(0.007, 12, 0.0008), (0.0034, 7, 0.0011)]:
                    start = len(positions)
                    for i in range(17):
                        angle = i * math.tau / 16
                        dx, dy = (
                            (0, 0)
                            if i == 16
                            else (radius * math.cos(angle), radius * math.sin(angle))
                        )
                        positions.append(
                            (
                                tip.x + dx,
                                tip.y + dy,
                                tip.z - offset + 0.00025 * (i != 16),
                            )
                        )
                        normals.append((0, 0, -1))
                        slots.append(slot)
                        shades.append(160)
                    for i in range(16):
                        indices.extend([start + 16, start + i, start + (i + 1) % 16])
        evaluated.to_mesh_clear()
        bpy.data.objects.remove(working, do_unlink=True)
        bpy.data.meshes.remove(mesh)
    return positions, normals, slots, indices, shades


for i, name in enumerate(names):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    variation = field(4521 + i)
    male = i in (2, 3, 4)
    filename = "Superhero_" + ("Male" if male else "Female") + "_FullBody.gltf"
    bpy.ops.import_scene.gltf(filepath=str(next(source.rglob(filename))))
    imported = list(bpy.context.selected_objects)
    output = bytearray()
    for near in [True, False]:
        pos, nrm, slots, idx, shades = geometry(male, profiles[i], near)
        output.extend(struct.pack("<II", len(pos), len(idx)))
        for rows in [pos, nrm]:
            for row in rows:
                output.extend(struct.pack("<fff", *row))
        output.extend(bytes(slots))
        output.extend(bytes(shades))
        for index in idx:
            output.extend(struct.pack("<I", index))
    dest = root / "assets" / "wardrobe2" / ("face-" + name + ".wface")
    dest.write_bytes(struct.pack("<I", len(output)) + zlib.compress(output, 9))
