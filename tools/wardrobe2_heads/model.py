"""Build original head meshes and the reduced crowd meshes in Blender.

blender -b --factory-startup --python tools/wardrobe2_heads/model.py
Coordinates are metres. Blender's Z-up uses (x, -depth, height).
"""

from pathlib import Path
import json
from math import cos, exp, sin, sqrt, tau

import bpy

ROOT = Path(__file__).resolve().parents[2]
HEADS = {
    "oval": (.078, 1.0, .110),
    "round": (.086, .945, .116),
    "angular": (.096, 1.02, .109),
    "narrow": (.074, 1.07, .102),
    "square": (.094, .99, .113),
    "heart": (.070, 1.0, .115),
}
# Height, half-width, forward profile, back profile.
PROFILE = [
    (1.531, .037, .034, .046), (1.548, .055, .060, .058),
    (1.566, .074, .079, .072), (1.592, .090, .086, .089),
    (1.620, .104, .090, .101), (1.649, .109, .089, .105),
    (1.674, .110, .092, .106), (1.701, .106, .088, .101),
    (1.729, .093, .074, .085), (1.750, .073, .053, .065),
    (1.766, .043, .024, .036), (1.776, .002, -.004, .006),
]

def bell(value, center, spread):
    return exp(-((value - center) / spread) ** 2)

def row(y, face):
    jaw, length, width = HEADS[face]
    for a, b in zip(PROFILE, PROFILE[1:]):
        if y <= b[0]:
            t = (y - a[0]) / (b[0] - a[0])
            rx, front, back = [a[i] + (b[i] - a[i]) * t for i in (1, 2, 3)]
            rx *= width / .110
            rx += (jaw - .078) * bell(y, 1.571, .035)
            return max(rx, .002), front, back, 1.54 + (y - 1.54) * length
    raise ValueError(y)

def bulge(x, y, front, feature):
    socket = bell(abs(x), .043, .024) * bell(y, 1.653, .016)
    cheek = bell(abs(x), .066, .032) * bell(y, 1.621, .029)
    ridge = bell(x, 0, .010 + (feature % 4) * .0015) * bell(y, 1.638, .026)
    tip = bell(x, 0, .014 + (feature % 3) * .002) * bell(y, 1.624 + (feature // 4) * .003, .011)
    base = bell(abs(x), .014, .009) * bell(y, 1.619, .009)
    mouth = bell(x, 0, .046) * bell(y, 1.586, .017)
    return front * (-.009 * socket + .009 * cheek + .024 * ridge + .026 * tip + .009 * base + .006 * mouth)

def surface(x, y, face, feature, relief=.0):
    rx, f, _, real_y = row(y, face)
    forward = sqrt(max(.0, 1 - (x / rx) ** 2))
    return (x, real_y, f * forward + bulge(x, y, forward, feature) + relief)

def patch(verts, faces, slots, points, triangles, slot):
    start = len(verts)
    verts.extend(points)
    faces.extend(tuple(start + i for i in f) for f in triangles)
    slots.extend([slot] * len(triangles))

def ribbon(verts, faces, slots, face, feature, x0, y0, width, arch, thickness, relief, slot):
    steps = 8
    pts, polys = [], []
    for i in range(steps + 1):
        t = i / steps * 2 - 1
        x = x0 + t * width
        edge = sqrt(max(.005, 1 - t * t))
        for side in (-1, 1):
            y = y0 + arch * edge + side * thickness * edge
            pts.append(surface(x, y, face, feature, relief + .003 * edge))
        if i:
            a = 2 * (i - 1)
            polys.extend([(a, a + 2, a + 3), (a, a + 3, a + 1)])
    patch(verts, faces, slots, pts, polys, slot)

def ellipse(verts, faces, slots, face, feature, x0, y0, width, height, relief, slot, steps=14):
    points = [surface(x0, y0, face, feature, relief + .004)]
    for i in range(steps):
        a = i * tau / steps
        points.append(surface(x0 + width * cos(a), y0 + height * sin(a), face, feature, relief))
    patch(verts, faces, slots, points, [(0, 1 + i, 1 + (i + 1) % steps) for i in range(steps)], slot)

def geometry(face, feature, lod):
    count, levels = [(22, 18), (14, 12), (8, 7)][lod]
    verts, faces, slots = [], [], []
    for i in range(levels):
        y = PROFILE[0][0] + (PROFILE[-1][0] - PROFILE[0][0]) * i / (levels - 1)
        rx, f, b, real_y = row(y, face)
        for j in range(count):
            a = tau * j / count
            x = rx * cos(a)
            forward = sin(a)
            d = (f if forward > 0 else b) * forward
            verts.append((x, real_y, d + bulge(x, y, max(0, forward), feature)))
        if i:
            for j in range(count):
                a = (i - 1) * count + j
                b = (i - 1) * count + (j + 1) % count
                faces.extend([(a, a + count, b + count), (a, b + count, b)])
    faces.extend((0, i, i + 1) for i in range(1, count - 1))
    a = (levels - 1) * count
    faces.extend((a, a + i + 1, a + i) for i in range(1, count - 1))
    slots.extend([0] * len(faces))
    if lod < 2:
        for side in (-1, 1):
            x = side * (.041 + .002 * (feature % 3))
            h = .0055 + .0012 * (feature % 3)
            ellipse(verts, faces, slots, face, feature, x, 1.653, .022, h, .003, 8, 14 if lod == 0 else 8)
            ellipse(verts, faces, slots, face, feature, x, 1.653, .0070, .0061, .0075, 12, 12 if lod == 0 else 6)
            if lod == 0:
                ellipse(verts, faces, slots, face, feature, x, 1.653, .0038, .0038, .011, 7, 10)
            ribbon(verts, faces, slots, face, feature, x, 1.672, .023, .004, .0015 + .0003 * (feature % 4), .001, 1)
        lip = .027 + .002 * (feature % 3)
        ribbon(verts, faces, slots, face, feature, 0, 1.585, lip, .002, .0038, .001, 10)
        ribbon(verts, faces, slots, face, feature, 0, 1.583, lip * .97, .001, .00085, .004, 7)
    return verts, faces, slots

def blender_object(name, model, materials):
    verts, faces, slots = model
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([(x, -z, y) for x, y, z in verts], [], faces)
    for mat in materials:
        mesh.materials.append(mat)
    for poly, slot in zip(mesh.polygons, slots):
        poly.material_index = slot
        poly.use_smooth = True
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj

def encode(obj):
    mesh = obj.data
    mesh.calc_loop_triangles()
    return [list(map(lambda n: round(n * 10000), (v.co.x, v.co.z, -v.co.y))) for v in mesh.vertices], [
        [*tri.vertices, tri.material_index] for tri in mesh.loop_triangles
    ]

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
colors = {0:(.51,.25,.13),1:(.07,.04,.027),7:(.032,.021,.019),8:(.9,.84,.78),10:(.54,.22,.17),12:(.23,.36,.27)}
materials = []
for i in range(13):
    m = bpy.data.materials.new(f"Palette {i}")
    m.diffuse_color = (*colors.get(i, (.5,.5,.5)), 1)
    materials.append(m)

entries = []
for face_index, face in enumerate(HEADS):
    levels = []
    for lod in range(3):
        obj = blender_object(f"{face} LOD {lod}", geometry(face, face_index, lod), materials)
        levels.append(encode(obj))
        obj.location.x = face_index * .32
        obj.location.y = lod * .32
    entries.append(levels)
bpy.ops.wm.save_as_mainfile(compress=True, filepath=str(ROOT / "tools/wardrobe2_heads/original_heads.blend"))

# GDScript constants keep Godot's standard resource export and one decode per process.
encoded = json.dumps([levels[2] for levels in entries], separators=(",", ":"))
path = ROOT / "scripts/wardrobe2_heads/models.gd"
path.write_text('extends RefCounted\n## Generated by tools/wardrobe2_heads/model.py. Coordinates are tenths of a millimetre.\nconst DATA: Array = ' + encoded + '\n')
