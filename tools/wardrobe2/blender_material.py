"""Artist-facing materials for the editable source library."""

import bpy
from mathutils import Euler
from math import radians

FIBRES = ["Denim", "Knit", "Fleece", "Nylon", "Leather", "Canvas", "Cotton"]
DYES = [
    "Skin",
    "Hair",
    "Shell",
    "Facing",
    "Trouser",
    "Upper",
    "Headwear",
    "Hardware",
    "Contrast",
    "Bag",
    "Lip",
    "Badge",
    "Iris",
    "Sole",
]
COLOURS = [
    (0.66, 0.40, 0.26),
    (0.13, 0.075, 0.04),
    (0.13, 0.32, 0.28),
    (0.16, 0.21, 0.18),
    (0.15, 0.25, 0.40),
    (0.52, 0.37, 0.28),
    (0.36, 0.21, 0.33),
    (0.055, 0.055, 0.07),
    (0.83, 0.80, 0.71),
    (0.35, 0.29, 0.20),
    (0.5, 0.2, 0.2),
    (0.71, 0.70, 0.58),
    (0.18, 0.09, 0.05),
    (0.84, 0.80, 0.70),
]


class Materials:
    def __init__(self, path):
        self.image = bpy.data.images.load(str(path))
        self.image.colorspace_settings.name = "Non-Color"
        self.image.pack()
        self.bank = {}

    def get(self, slot, grain):
        key = slot, grain
        if key in self.bank:
            return self.bank[key]
        mat = bpy.data.materials.new(f"{DYES[slot]} · {FIBRES[grain]}")
        mat.diffuse_color = (*COLOURS[slot], 1)
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        link = mat.node_tree.links.new
        bsdf = nodes.get("Principled BSDF")
        bsdf.inputs["Base Color"].default_value = mat.diffuse_color
        bsdf.inputs["Roughness"].default_value = [0.80, 0.92, 0.95, 0.42, 0.48, 0.87, 0.81][grain]
        if slot not in (0, 1):
            bsdf.inputs["Sheen Weight"].default_value = [0.20, 0.42, 0.55, 0.08, 0.04, 0.13, 0.20][grain]
            uv = nodes.new("ShaderNodeTexCoord")
            tile = nodes.new("ShaderNodeVectorMath")
            tile.operation = "FRACTION"
            link(uv.outputs["UV"], tile.inputs[0])
            place = nodes.new("ShaderNodeVectorMath")
            place.operation = "MULTIPLY_ADD"
            link(tile.outputs[0], place.inputs[0])
            place.inputs[1].default_value = (31 / 224, 31 / 32, 1)
            place.inputs[2].default_value = ((grain * 32 + 0.5) / 224, 0.5 / 32, 0)
            weave = nodes.new("ShaderNodeTexImage")
            weave.image = self.image
            link(place.outputs[0], weave.inputs[0])
            tint = nodes.new("ShaderNodeMixRGB")
            tint.blend_type = "MULTIPLY"
            tint.inputs[0].default_value = 0.68
            tint.inputs[1].default_value = mat.diffuse_color
            link(weave.outputs[0], tint.inputs[2])
            link(tint.outputs[0], bsdf.inputs["Base Color"])
            bump = nodes.new("ShaderNodeBump")
            bump.inputs["Distance"].default_value = 0.0008
            bump.inputs["Strength"].default_value = 0.20
            link(weave.outputs[0], bump.inputs["Height"])
            link(bump.outputs[0], bsdf.inputs["Normal"])
        self.bank[key] = mat
        return mat


def frame_library():
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            space = area.spaces.active
            space.shading.color_type = "MATERIAL"
            space.region_3d.view_rotation = Euler((radians(84), 0, radians(168))).to_quaternion()
            space.region_3d.view_distance = 2.65
            space.region_3d.view_location = (0, 0, 0.95)
