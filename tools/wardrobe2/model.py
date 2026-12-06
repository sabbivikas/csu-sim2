"""Run blender -b -P tools/wardrobe2/model.py from the project root."""

import bpy, struct, zlib, json, sys, re
from array import array
from pathlib import Path
from mathutils import Vector

root = Path.cwd()
sys.path.insert(0, str(root / "tools/wardrobe2"))
from styles import INVENTORY
from blender_material import Materials, frame_library
from kit_source import levels as kit_levels
from tailor import Pattern, top, bottom, footwear, hair, headwear, accessory, detail
import modern

out = root / "assets/wardrobe2"
src = root / "tools/wardrobe2/library"
rig = (root / "scripts/people/rig.gd").read_text()
names = re.findall(r'"(mixamorig_\w+)"', rig.split("const BONES :=")[1].split("const N :=")[0])
parents = json.loads(rig.split("const PARENT := ")[1].split("\n")[0])
coords = [
    tuple(map(float, s.split(",")))
    for s in re.findall(r"Vector3\(([^)]+)\)", rig.split("const POS :=")[1].split("## Where")[0])
]


def blender(p):
    return (p[0], -p[2], p[1])


def smooth(a, b, x):
    k = min(1, max(0, (x - a) / (b - a)))
    return k * k * (3 - 2 * k)


def chain(x, joints, bones):
    w = {}
    prev = 1
    for i, b in enumerate(bones):
        v = smooth(*joints[i], x) if i < len(joints) else 0
        if prev - v > 0:
            w[b] = prev - v
        prev = v
    return w


def weights(reg, p, waist=False):
    x, y, z = p
    if waist:
        # The waistband stays on the pelvis when both thighs rise. Blend the
        # lower seat to each thigh so trousers retain their volume in a floor sit.
        thigh = .60 * (1 - smooth(.82, .975, y))
        right = smooth(-.10, .10, x)
        return {0: 1 - thigh, 14: thigh * (1 - right), 18: thigh * right}
    if reg == 2:
        drape = (1 - smooth(1.44, 1.565, y)) * 0.90
        return {5: 1 - drape, 4: drape * 0.40, 3: drape * 0.60}
    if reg == 11 and y < 0.72:
        side = smooth(-0.05, 0.05, x)
        knee = 1 - smooth(0.44, 0.58, y)
        return {14: (1 - side) * (1 - knee), 15: (1 - side) * knee, 18: side * (1 - knee), 19: side * knee}
    if reg in (3, 5):
        b = 10 if reg == 3 else 6
        return chain(-y, [(-1.545, -1.325), (-1.234, -1.066), (-0.969, -0.871)], [b, b + 1, b + 2, b + 3])
    if reg in (7, 9):
        b = 18 if reg == 7 else 14
        w = chain(-y, [(-0.58, -0.44), (-0.205, -0.025)], [b, b + 1, b + 2])
        toe = w.get(b + 2, 0) * smooth(-0.185, -0.035, -0.22 - z)
        if toe:
            w[b + 3] = toe
            w[b + 2] -= toe
        return w
    w = chain(
        y, [(0.848, 1.232), (1.082, 1.318), (1.17, 1.47), (1.334, 1.586), (1.433, 1.627)], [0, 1, 2, 3, 4, 5]
    )
    thigh = 1 - smooth(0.88, 1.13, y)
    if reg != 11:
        thigh *= (
            1
            - 0.48 * smooth(0, 0.1, z) * smooth(0.72, 0.86, y)
            - 0.43 * smooth(0, 0.08, -z) * smooth(0.84, 0.92, y)
        )
    side = smooth(-(0.05 if reg == 11 else 0.12), (0.05 if reg == 11 else 0.12), x)
    shoulder = 0.68 * smooth(1.20, 1.42, y) * (1 - smooth(1.41, 1.59, y))
    for b in w:
        w[b] *= max(0, 1 - thigh - shoulder)
    w[14] = thigh * (1 - side)
    w[18] = thigh * side
    arm = smooth(0.17, 0.25, abs(x))
    w[6] = shoulder * (1 - side) * (1 - arm)
    w[10] = shoulder * side * (1 - arm)
    w[11 if x > 0 else 7] = shoulder * arm
    return w


bpy.ops.wm.read_factory_settings(use_empty=True)
arm = bpy.data.armatures.new("Mixamo bind pose")
rigobj = bpy.data.objects.new("CSU • 22 joint fit rig", arm)
bpy.context.collection.objects.link(rigobj)
bpy.context.view_layer.objects.active = rigobj
rigobj.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
for i, name in enumerate(names):
    b = arm.edit_bones.new(name)
    b.head = blender(coords[i])
    kids = [k for k, parent in enumerate(parents) if parent == i]
    b.tail = blender(coords[kids[0]]) if kids else b.head + Vector((0, 0, 0.045))
    if parents[i] >= 0:
        b.parent = arm.edit_bones[parents[i]]
bpy.ops.object.mode_set(mode="OBJECT")
rigobj.select_set(False)
materials = Materials(out / "textiles.png")
stats = {}


def packed(fmt, vals):
    return array(fmt, vals).tobytes()


adapted = {p.stem[4:]: INVENTORY["hair"][p.stem[4:]] + " · adapted" for p in sorted(out.glob("kit-*.wmesh"))}
for group, items in {**INVENTORY, "kit": adapted}.items():
    coll = bpy.data.collections.new(group.title())
    bpy.context.scene.collection.children.link(coll)
    for id, title in items.items():
        key = group + "-" + id
        source_levels = kit_levels(out / (key + ".wmesh")) if group == "kit" else None
        payload = b""
        stats[key] = []
        for lod in range(2):
            m = Pattern(bool(lod))
            m.family = group
            if source_levels is not None:
                m = source_levels[lod]
            elif group in ("top", "bottom", "shoes", "hat") and id in getattr(modern, "NEW_" + group.upper(), ()):
                getattr(modern, {"top": "top", "bottom": "bottom", "shoes": "footwear", "hat": "headwear"}[group])(m, id)
            elif group in ("top", "bottom", "shoes", "hat", "hair"):
                {"top": top, "bottom": bottom, "shoes": footwear, "hat": headwear, "hair": hair}[group](m, id)
            elif group in ("bag", "audio", "neckwear", "hatclip") or (group, id) == ("wrist", "rings"):
                accessory(m, group, id)
            else:
                detail(m, group, id)
            mesh = bpy.data.meshes.new(key + str(lod))
            mesh.from_pydata([blender(p) for p in m.points], [], m.faces)
            mesh.update()
            mesh.calc_loop_triangles()
            n = len(m.points)
            indices = [i for tri in mesh.loop_triangles for i in reversed(tri.vertices)]
            codes = m.codes
            for channel, name in enumerate(("slot", "region", "textile", "spring")):
                attribute = mesh.attributes.new("wardrobe_" + name, "INT", "POINT")
                attribute.data.foreach_set("value", [code[channel] for code in codes])
            joints = []
            values = []
            for p, code in zip(m.points, codes):
                pairs = sorted(weights(code[1], p, group == "bottom" and code[1] == 0).items(), key=lambda pair: -pair[1])[:4]
                total = sum(v for b, v in pairs)
                while len(pairs) < 4:
                    pairs.append((0, 0))
                joints.extend(b for b, v in pairs)
                values.extend(v / total for b, v in pairs)
            payload += struct.pack("<II", n, len(indices))
            payload += packed("f", (v for p in m.points for v in p))
            if getattr(m, "normals", None):
                payload += packed("f", (v for nrm in m.normals for v in nrm))
            else:
                payload += packed(
                    "f", (v for pt in mesh.vertices for v in (pt.normal.x, pt.normal.z, -pt.normal.y))
                )
            payload += bytes(q for c in codes for q in c)
            payload += bytes(joints) + packed("f", values) + packed("i", indices)
            stats[key].append(len(indices) // 3)
            obj = bpy.data.objects.new(title + (" · distance" if lod else ""), mesh)
            coll.objects.link(obj)
            local_materials = {}
            for face in mesh.polygons:
                slot, _, grain, _ = codes[face.vertices[0]]
                if slot >= 14:  # hair-to-skin fades and bleached tips edit as hair
                    slot = 1
                if slot == 1:  # hair grain carries cards and plait/twist/loc kinds, not a fibre
                    grain = 0
                if (slot, grain) not in local_materials:
                    local_materials[(slot, grain)] = len(mesh.materials)
                    mesh.materials.append(materials.get(slot, grain))
                face.material_index = local_materials[(slot, grain)]
                face.use_smooth = True
            uv = mesh.uv_layers.new(name="Pattern grain")
            for loop in mesh.loops:
                x, y, z = m.points[loop.vertex_index]
                uv.data[loop.index].uv = ((x + z * 0.64) * 6, y * 6)
            groups = [obj.vertex_groups.new(name=name) for name in names]
            for i in range(n):
                for j in range(4):
                    if values[i * 4 + j]:
                        groups[joints[i * 4 + j]].add([i], values[i * 4 + j], "REPLACE")
            mod = obj.modifiers.new("Mixamo fit", "ARMATURE")
            mod.object = rigobj
            obj.parent = rigobj
            obj["wardrobe_id"] = key
            obj["lod"] = lod
            obj.hide_set(
                bool(lod) or key not in ("top-graphic", "bottom-baggy", "shoes-runner", "bag-crossbody")
            )
        (out / (key + ".wmesh")).write_bytes(struct.pack("<I", len(payload)) + zlib.compress(payload, 9))
rigobj.hide_set(True)
frame_library()
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(src / "Campus wardrobe.blend"), compress=True)
(root / "tools/wardrobe2/statistics.json").write_text(json.dumps(stats, indent=1) + "\n")
