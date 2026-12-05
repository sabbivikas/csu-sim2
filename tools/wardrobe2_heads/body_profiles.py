"""Bake MPFB shoulder and hip breadths relative to stature for eight independent builds."""

import random
import bpy
from mathutils import Vector
from bl_ext.blender_org.mpfb.services.humanservice import HumanService
from bl_ext.blender_org.mpfb.services.randomizationservice import RandomizationService
from bl_ext.blender_org.mpfb.services.targetservice import TargetService


def relative_breadth(macro):
    human = HumanService.create_human(mask_helpers=False, macro_detail_dict=macro)
    evaluated = human.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = evaluated.to_mesh()

    def joint(name):
        index = human.vertex_groups["joint-" + name].index
        points = [v.co for v in mesh.vertices if any(g.group == index for g in v.groups)]
        return sum(points, Vector()) / len(points)

    height = (joint("head-2") - joint("ground")).length
    widths = [(joint("l-" + j) - joint("r-" + j)).length / height
              for j in ["shoulder", "upper-leg"]]
    evaluated.to_mesh_clear()
    bpy.data.objects.remove(human, do_unlink=True)
    return widths


neutral = TargetService.get_default_macro_info_dict()
base = relative_breadth(neutral)
for seed in range(8):
    macro = RandomizationService.randomize_macro_info_dict(
        RandomizationService.get_default_phenotype_spec(), random.Random(9238 + seed))
    for key in ["age", "race"]:
        macro[key] = neutral[key]
    widths = relative_breadth(macro)
    print("BUILD", [round(max(-0.05, min(0.05, 0.45 * (w / b - 1))), 5)
                    for w, b in zip(widths, base)])
