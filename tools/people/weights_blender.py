## Blender (background): the reference bodies from tools/people/export_bodies.gd, parented to a Mixamo skeleton
## (rig.gd joints) with Automatic Weights (bone heat), as an artist would in Blender. Writes Blender's weights
## (four largest per vertex, normalised) for tools/people/test_weights.gd, and renders each body bent at the knees,
## elbows and shoulders (front and side) to check the deformation by eye.
##   Blender -b --factory-startup --python tools/people/weights_blender.py -- <ref dir> [--renders <png dir>]
## Godot is Y-up with the person facing -Z; in Blender (Z-up) the person faces +Y: (x, y, z) -> (x, -z, y).
import bpy
import json
import math
import os
import sys
from mathutils import Vector, Matrix

args = sys.argv[sys.argv.index("--") + 1:]
ref = args[0]
renders = args[args.index("--renders") + 1] if "--renders" in args else ""
# Builds as person.gd scales the whole body (width, height, depth).
SCALE = {"classic": (1.0, 1.0, 0.99), "narrow": (0.91, 1.0, 0.99), "broad": (1.16, 1.0, 1.1), "slim": (0.84, 1.0, 0.99),
    "sweater": (1.0, 1.0, 0.99), "short": (1.0, 0.92, 0.99), "tall": (0.91, 1.075, 0.99)}
# Leg parts (body_weights.gd regions: thigh / shin R = 7 / 8, L = 9 / 10) and each leg's bones (rig.gd order).
LEG_BONES = {7: (18, 19, 20, 21), 8: (18, 19, 20, 21), 9: (14, 15, 16, 17), 10: (14, 15, 16, 17)}


# Bone heat fails on small meshes (it has fixed tolerances): the bodies are built 10x larger, as is common
# practice before Automatic Weights. Weights do not depend on the scale.
K = 10.0


def to_b(p, s):
    return Vector((p[0] * s[0] * K, -p[2] * s[2] * K, p[1] * s[1] * K))


rig = json.load(open(os.path.join(ref, "rig.json")))
# Bone names in Blender without "Left" / "Right": Blender reads those as mirror pairs and, with them, Automatic
# Weights gave each thigh the other thigh's bone. The bones are named by index instead (same order as rig.gd).
NAMES = {b["name"]: "b%02d_%s" % (i, b["name"].replace("mixamorig_", "").replace("Left", "L").replace("Right", "R")) for i, b in enumerate(rig["bones"])}


def bn(b):
    return NAMES[b["name"]]
out = {}
for fn in sorted(os.listdir(ref)):
    if not fn.startswith("body_") or not fn.endswith(".json"):
        continue
    name = fn[5:-5]
    s = SCALE.get(name, (1, 1, 1))
    body = json.load(open(os.path.join(ref, fn)))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    me = bpy.data.meshes.new(name)
    verts = [to_b(p, s) for p in body["pos_t"]]           # bound in the T-pose (export_bodies.gd)
    idx = body["idx"]
    faces = [(idx[i], idx[i + 1], idx[i + 2]) for i in range(0, len(idx), 3)]
    me.from_pydata(verts, [], faces)
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    ad = bpy.data.armatures.new("rig")
    arm = bpy.data.objects.new("rig", ad)
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    ebs = []
    for b in rig["bones"]:
        eb = ad.edit_bones.new(bn(b))
        eb.head = to_b(b["head_t"], s)
        eb.tail = to_b(b["tail_t"], s)
        ebs.append(eb)
    for i, b in enumerate(rig["bones"]):
        if b["parent"] >= 0:
            ebs[i].parent = ebs[b["parent"]]
    bpy.ops.object.mode_set(mode='OBJECT')
    # Our bodies are many small closed shells that overlap (sleeves over arms, shins inside thighs, hair over the
    # head); bone heat on such a soup gives bones to far-away shells (a thigh got the other thigh's bone). As is usual
    # for such meshes: bind a watertight proxy (a voxel remesh of the body, 1.2 cm voxels) with Automatic Weights and
    # transfer its weights to the real mesh (Data Transfer, nearest face, interpolated).
    proxy = ob.copy()
    proxy.data = ob.data.copy()
    proxy.name = name + "_proxy"
    bpy.context.collection.objects.link(proxy)
    rm = proxy.modifiers.new("remesh", 'REMESH')
    rm.mode = 'VOXEL'
    rm.voxel_size = 0.012 * K
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active = proxy
    proxy.select_set(True)
    bpy.ops.object.modifier_apply(modifier="remesh")
    bpy.ops.object.select_all(action='DESELECT')
    proxy.select_set(True)
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.parent_set(type='ARMATURE_AUTO')
    for g in proxy.vertex_groups:
        ob.vertex_groups.new(name=g.name)
    dt = ob.modifiers.new("transfer", 'DATA_TRANSFER')
    dt.object = proxy
    dt.use_vert_data = True
    dt.data_types_verts = {'VGROUP_WEIGHTS'}
    dt.vert_mapping = 'POLYINTERP_NEAREST'
    dt.layers_vgroup_select_src = 'ALL'
    dt.layers_vgroup_select_dst = 'NAME'
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.modifier_apply(modifier="transfer")
    bpy.data.objects.remove(proxy, do_unlink=True)
    am = ob.modifiers.new("rig", 'ARMATURE')
    am.object = arm
    ob.parent = arm
    names = [bn(b) for b in rig["bones"]]
    gi = {g.index: names.index(g.name) for g in ob.vertex_groups if g.name in names}
    bw = []
    unweighted = 0
    for v in me.vertices:
        ws = sorted(((g.weight, gi[g.group]) for g in v.groups if g.group in gi and g.weight > 1e-4), reverse=True)[:4]
        t = sum(w for w, _ in ws)
        if t <= 0:
            unweighted += 1
            bw.append([])
            continue
        bw.append([[b, w / t] for w, b in ws])
    if os.environ.get("WDEBUG") and name == "classic":
        for vi in [350, 436]:
            v = me.vertices[vi]
            print("DBG", vi, tuple(round(c, 3) for c in v.co), [(ob.vertex_groups[g.group].name, round(g.weight, 2)) for g in v.groups])
        for b in ad.bones:
            if "UpLeg" in b.name:
                print("DBG bone", b.name, tuple(round(c, 3) for c in b.head_local), tuple(round(c, 3) for c in b.tail_local))
    out[name] = {"weights": bw, "unweighted": unweighted}
    print("WEIGHTS", name, len(bw), "unweighted", unweighted)
    # Blender's own answer for the legs: each leg vertex's largest weight on its own leg's bones, and how much of
    # it (if any) goes to the hips / spine or to the other leg.
    n_leg = off_main = 0
    stray = []
    for reg, ws in zip(body["region"], bw):
        if reg not in LEG_BONES or not ws:
            continue
        n_leg += 1
        own = LEG_BONES[reg]
        if ws[0][0] not in own:
            off_main += 1
        stray.append(sum(w for b, w in ws if b not in own))
    stray.sort()
    print("LEGS %s: %d leg vertices, largest weight off their own leg: %d; weight off their own leg: mean %.3f, "
          "99th percentile %.3f, max %.3f" % (name, n_leg, off_main, sum(stray) / max(1, len(stray)),
          stray[int(len(stray) * 0.99)] if stray else 0, stray[-1] if stray else 0))
    if renders:
        os.makedirs(renders, exist_ok=True)
        # Back to our rest (arms down): the mesh's vertices and the bones' rest; the weights stay with the vertices.
        for v, p in zip(me.vertices, body["pos"]):
            v.co = to_b(p, s)
        bpy.context.view_layer.objects.active = arm
        bpy.ops.object.mode_set(mode='EDIT')
        for b in rig["bones"]:
            eb = ad.edit_bones[bn(b)]
            eb.head = to_b(b["head"], s)
            eb.tail = to_b(b["tail"], s)
        bpy.ops.object.mode_set(mode='OBJECT')
        pb = arm.pose.bones

        def turn_n(name, axis, deg):
            turn(bn({"name": name}), axis, deg)

        def turn(bn, axis, deg):
            # rotate bone bn by deg about an armature-space axis (person: +X right, +Y forward, +Z up)
            p = pb[bn]
            p.rotation_mode = 'QUATERNION'
            m3 = p.bone.matrix_local.to_3x3()
            r = Matrix.Rotation(math.radians(deg), 3, Vector(axis))
            p.rotation_quaternion = (m3.inverted() @ r @ m3).to_quaternion()
        turn_n("mixamorig_LeftUpLeg", (1, 0, 0), 70)       # left thigh forward
        turn_n("mixamorig_LeftLeg", (1, 0, 0), -100)       # left knee bent
        turn_n("mixamorig_RightUpLeg", (1, 0, 0), -20)     # right thigh back
        turn_n("mixamorig_RightLeg", (1, 0, 0), -45)
        turn_n("mixamorig_RightForeArm", (1, 0, 0), 110)   # right elbow bent, forearm forward
        turn_n("mixamorig_RightArm", (1, 0, 0), 30)
        turn_n("mixamorig_LeftArm", (0, 1, 0), 80)         # left arm raised out to the side
        turn_n("mixamorig_LeftForeArm", (0, 1, 0), 30)
        bpy.context.view_layer.update()
        mat = bpy.data.materials.new("m")
        mat.diffuse_color = (0.8, 0.75, 0.7, 1)
        me.materials.append(mat)
        sc = bpy.context.scene
        sc.render.engine = 'BLENDER_WORKBENCH'
        sc.display.shading.light = 'STUDIO'
        sc.display.shading.show_cavity = False
        sc.render.resolution_x = 480
        sc.render.resolution_y = 640
        sc.world = bpy.data.worlds.new("w")
        cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
        sc.collection.objects.link(cam)
        sc.camera = cam
        cam.data.lens = 50
        cam.data.clip_end = 500
        for view, loc, r in [("front", (0, 42, 9.5), (math.radians(90), 0, math.radians(180))),
                             ("side", (42, 0, 9.5), (math.radians(90), 0, math.radians(90)))]:
            cam.location = loc
            cam.rotation_euler = r
            sc.render.filepath = os.path.join(renders, "bend_%s_%s.png" % (name, view))
            bpy.ops.render.render(write_still=True)
json.dump(out, open(os.path.join(ref, "blender_weights.json"), "w"))
print("WROTE", os.path.join(ref, "blender_weights.json"))
