"""Rebuild the game streams from the editable Blender library in its rest pose.

blender -b 'tools/wardrobe2/library/Campus wardrobe.blend' -P tools/wardrobe2/export_blend.py -- assets/wardrobe2
"""

import re
import struct
import sys
import zlib
from array import array
from pathlib import Path

import bpy

target = Path(sys.argv[sys.argv.index("--") + 1])
target.mkdir(parents=True, exist_ok=True)
rig_source = Path("scripts/people/rig.gd").read_text().split("const BONES :=")[1].split("const N :=")[0]
joints = {name: i for i, name in enumerate(re.findall(r'"(mixamorig_\w+)"', rig_source))}


def pack_vectors(points):
    return array("f", (v for x, y, z in points for v in (x, z, -y))).tobytes()


def surface(obj):
    mesh = obj.data
    mesh.calc_loop_triangles()
    rest = obj.parent.matrix_world.inverted() @ obj.matrix_world
    normal = rest.to_3x3().inverted().transposed()
    indices = array("I", (v for tri in mesh.loop_triangles for v in reversed(tri.vertices)))
    streams = [
        struct.pack("<II", len(mesh.vertices), len(indices)),
        pack_vectors(rest @ v.co for v in mesh.vertices),
        pack_vectors((normal @ v.normal).normalized() for v in mesh.vertices),
    ]
    channels = [mesh.attributes["wardrobe_" + k].data for k in ("slot", "region", "textile", "spring")]
    codes = bytes(c[v.index].value for v in mesh.vertices for c in channels)
    bones = bytearray()
    weights = array("f")
    for vertex in mesh.vertices:
        pairs = [
            (joints[obj.vertex_groups[g.group].name], g.weight)
            for g in vertex.groups
            if obj.vertex_groups[g.group].name in joints and g.weight > 0
        ]
        pairs.sort(key=lambda p: -p[1])
        pairs = pairs[:4]
        total = sum(weight for _, weight in pairs)
        if not total:
            raise ValueError(f"Unweighted vertex {vertex.index} in {obj.name}")
        pairs += [(0, 0)] * (4 - len(pairs))
        bones.extend(bone for bone, _ in pairs)
        weights.extend(weight / total for _, weight in pairs)
    return b"".join([*streams, codes, bones, weights.tobytes(), indices.tobytes()])


pieces = {}
for obj in bpy.context.scene.objects:
    if "wardrobe_id" in obj:
        pieces.setdefault(obj["wardrobe_id"], {})[obj["lod"]] = obj
for key, levels in pieces.items():
    payload = surface(levels[0]) + surface(levels[1])
    (target / (key + ".wmesh")).write_bytes(struct.pack("<I", len(payload)) + zlib.compress(payload, 9))
print(f"Exported {len(pieces)} skinned, two-LOD pieces")
