"""Capture six close views from the saved Blender meshes, with the source material colours."""

from pathlib import Path

import bpy
from mathutils import Vector

out = Path.cwd() / "shots/wardrobe2/details"
out.mkdir(parents=True, exist_ok=True)
scene = bpy.context.scene
scene.render.engine = "BLENDER_WORKBENCH"
scene.render.resolution_x = 480
scene.render.resolution_y = 420
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.view_settings.view_transform = "Standard"
shading = scene.display.shading
shading.light = "STUDIO"
shading.color_type = "MATERIAL"
shading.show_shadows = True
shading.show_cavity = True
shading.cavity_type = "WORLD"
shading.background_type = "WORLD"
scene.world = bpy.data.worlds.new("Stone paper")
scene.world.color = (0.17, 0.19, 0.20)
camera = bpy.data.objects.new("Seam close-up", bpy.data.cameras.new("Detail camera"))
scene.collection.objects.link(camera)
scene.camera = camera
camera.data.type = "ORTHO"
models = {o["wardrobe_id"]: o for o in scene.objects if "wardrobe_id" in o and o["lod"] == 0}
for obj in scene.objects:
    if obj.type == "MESH":
        obj.hide_render = True
for key, angle in [
    ("top-puffer", (0.5, 1, 0.22)),
    ("top-hoodie", (-0.42, 1, 0.13)),
    ("bottom-cargo", (0.8, 1, 0.09)),
    ("hair-boxbraids", (1, -0.55, 0.2)),
    ("shoes-slides", (0.85, 1, 0.80)),
    ("audio-headphones", (-0.74, 1, 0.12)),
]:
    obj = models[key]
    points = [obj.matrix_world @ Vector(v) for v in obj.bound_box]
    center = sum(points, Vector()) / 8
    camera.rotation_euler = (-Vector(angle)).to_track_quat("-Z", "Y").to_euler()
    camera.location = center + Vector(angle).normalized() * 3
    basis = camera.rotation_euler.to_matrix().transposed()
    # Frame actual vertices. The bounding box includes empty corners around diagonal straps.
    projected = [basis @ (obj.matrix_world @ v.co - center) for v in obj.data.vertices]
    lo_x, hi_x = min(p.x for p in projected), max(p.x for p in projected)
    lo_y, hi_y = min(p.y for p in projected), max(p.y for p in projected)
    camera.location += basis.transposed() @ Vector(((hi_x + lo_x) / 2, (hi_y + lo_y) / 2, 0))
    camera.data.ortho_scale = 1.12 * max(hi_x - lo_x, (hi_y - lo_y) * 480 / 420)
    obj.hide_set(False)
    obj.hide_render = False
    scene.render.filepath = str(out / (key + ".png"))
    bpy.ops.render.render(write_still=True)
    obj.hide_render = True
