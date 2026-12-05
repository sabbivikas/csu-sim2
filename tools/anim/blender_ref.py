## Blender (background): the Mixamo originals as reference strips, 12 frames a second, side view following the Hips
## (stick figure: a cylinder per bone), for comparing with tools/anim/rig_strips.gd's sheets of our rig.
##   Blender -b --factory-startup --python tools/anim/blender_ref.py -- <out dir> name=file[@first-last] ...
## e.g. walk=unarmed-walk-forward start_stop=start-walking+stop-walking (clips joined left to right, a row each).
import bpy
import math
import os
import sys

import numpy as np
from mathutils import Matrix, Vector

FPS = 12
W, H = 210, 320              # one frame (the Godot sheets use 210 x 320)
SRC = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "assets", "anim_src")

args = sys.argv[sys.argv.index("--") + 1:]
out_dir = args[0]
os.makedirs(out_dir, exist_ok=True)


def setup_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_WORKBENCH'
    sc.display.shading.light = 'STUDIO'
    sc.display.shading.color_type = 'OBJECT'
    sc.render.resolution_x = W
    sc.render.resolution_y = H
    sc.render.film_transparent = False
    sc.world = bpy.data.worlds.new("w")
    sc.world.color = (0.62, 0.74, 0.86)
    sc.display.shading.background_type = 'WORLD'
    bpy.ops.mesh.primitive_plane_add(size=400)
    bpy.context.object.color = (0.85, 0.82, 0.75, 1)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.lens_unit = 'FOV'
    cam.data.sensor_fit = 'VERTICAL'
    cam.data.angle = math.radians(34)             # vertical, as Godot's fov
    sc.collection.objects.link(cam)
    sc.camera = cam
    return sc, cam


def load(name):
    bpy.ops.import_scene.fbx(filepath=os.path.join(SRC, name + ".fbx"))
    arm = [o for o in bpy.context.scene.objects if o.type == 'ARMATURE'][-1]
    for o in list(bpy.context.scene.objects):
        if o.type == 'MESH' and o.parent == arm:
            bpy.data.objects.remove(o, do_unlink=True)
    arm.data.pose_position = 'REST'
    bpy.context.view_layer.update()
    for b in arm.data.bones:
        if b.name.endswith("_end") or any(k in b.name for k in ("Thumb", "Index", "Middle", "Ring", "Pinky")):
            continue
        ln = b.length
        r = 0.05 if ("Spine" in b.name or b.name.endswith("Hips")) else 0.025
        bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=r / arm.scale[0], depth=ln)
        c = bpy.context.object
        c.color = (0.85, 0.3, 0.25, 1) if "Left" in b.name else ((0.25, 0.45, 0.85, 1) if "Right" in b.name else (0.9, 0.9, 0.9, 1))
        m = arm.matrix_world @ b.matrix_local @ Matrix.Translation((0, ln / 2, 0)) @ Matrix.Rotation(math.radians(90), 4, 'X')
        c.parent = arm
        c.parent_type = 'BONE'
        c.parent_bone = b.name
        c.matrix_world = m
    arm.data.pose_position = 'POSE'
    act = arm.animation_data.action
    return arm, act


def render_clip(sc, cam, name, rng):
    arm, act = load(name)
    f0, f1 = act.frame_range
    if rng:
        f0, f1 = rng
    src_fps = sc.render.fps / sc.render.fps_base
    frames = []
    n = int((f1 - f0) / src_fps * FPS) + 1
    hips = arm.pose.bones[[b.name for b in arm.pose.bones if b.name.endswith("Hips")][0]]
    for i in range(n):
        f = f0 + i * src_fps / FPS
        sc.frame_set(int(f), subframe=f - int(f))
        hp = arm.matrix_world @ hips.head
        cam.location = Vector((hp.x - 4.2, hp.y, 0.35 + 0.9))
        cam.rotation_euler = (math.radians(90), 0, math.radians(-90))
        sc.render.filepath = os.path.join(out_dir, "_tmp.png")
        bpy.ops.render.render(write_still=True)
        img = bpy.data.images.load(sc.render.filepath)
        px = np.array(img.pixels[:], dtype=np.float32).reshape(H, W, 4)
        bpy.data.images.remove(img)
        frames.append(px)
    for o in list(sc.objects):
        if o.type != 'CAMERA' and not o.name.startswith("Plane"):
            bpy.data.objects.remove(o, do_unlink=True)
    return frames


def sheet(rows, path):
    cols = FPS
    blocks = []
    for frames in rows:
        for k in range(0, len(frames), cols):
            part = frames[k:k + cols]
            row = np.ones((H, W * cols, 4), dtype=np.float32)
            for j, f in enumerate(part):
                row[:, j * W:(j + 1) * W] = f
            blocks.append(row)
    full = np.concatenate(blocks[::-1], axis=0)       # Blender images are bottom-up
    img = bpy.data.images.new("sheet", W * cols, full.shape[0], alpha=True)
    img.pixels = full.ravel()
    img.filepath_raw = path
    img.file_format = 'PNG'
    img.save()


for spec in args[1:]:
    key, files = spec.split("=")
    sc, cam = setup_scene()
    rows = []
    for fname in files.split("+"):
        rng = None
        if "@" in fname:
            fname, r = fname.split("@")
            rng = tuple(float(x) for x in r.split("-"))
        rows.append(render_clip(sc, cam, fname, rng))
    sheet(rows, os.path.join(out_dir, key + ".png"))
    print("ref sheet", key, [len(r) for r in rows])
tmp = os.path.join(out_dir, "_tmp.png")
if os.path.exists(tmp):
    os.remove(tmp)
