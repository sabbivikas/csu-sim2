## Blender (background): import a Mixamo FBX, drop every mesh, export the armature and its one take again
## (no key simplification, no leaf bones), so assets/anim_src/ holds animation only (tools/anim/bake.gd reads it).
##   Blender -b --factory-startup --python tools/anim/blender_strip.py -- "<Mixamo download>.fbx" assets/anim_src/<name>.fbx
import bpy
import sys

src, dst = sys.argv[sys.argv.index("--") + 1:][:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=src)
for o in list(bpy.data.objects):
    if o.type != 'ARMATURE':
        bpy.data.objects.remove(o, do_unlink=True)
arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
act = arm.animation_data.action
bpy.context.scene.frame_start = int(act.frame_range[0])
bpy.context.scene.frame_end = int(act.frame_range[1])
# Exported with no action assigned and every bone at rest, so the bones' own transforms in the file are the
# T-pose (without a skinned mesh there is no bind pose, and readers take the rest from those); the take is
# written from bpy.data.actions (bake_anim_use_all_actions).
arm.animation_data.action = None
for pb in arm.pose.bones:
    pb.location = (0, 0, 0)
    pb.rotation_quaternion = (1, 0, 0, 0)
    pb.rotation_euler = (0, 0, 0)
    pb.scale = (1, 1, 1)
for a in list(bpy.data.actions):
    if a != act:
        bpy.data.actions.remove(a)
act.use_fake_user = True
arm.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.export_scene.fbx(filepath=dst, use_selection=True, object_types={'ARMATURE'}, add_leaf_bones=False,
    bake_anim=True, bake_anim_use_all_actions=True, bake_anim_use_nla_strips=False, bake_anim_force_startend_keying=True,
    bake_anim_simplify_factor=0.0, bake_anim_step=1.0, armature_nodetype='NULL', use_armature_deform_only=False)
print("STRIPPED", dst, tuple(act.frame_range))
