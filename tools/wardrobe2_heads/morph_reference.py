"""Map MPFB's randomized core mesh to a common eye line and interocular distance."""

import random
import bpy
from mathutils import Vector
from mathutils.kdtree import KDTree
from bl_ext.blender_org.mpfb.services.humanservice import HumanService
from bl_ext.blender_org.mpfb.services.randomizationservice import RandomizationService
from bl_ext.blender_org.mpfb.services.targetservice import TargetService


def reference(macro):
    human = HumanService.create_human(mask_helpers=False, macro_detail_dict=macro)
    groups = {g.name: g.index for g in human.vertex_groups}
    evaluated = human.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = evaluated.to_mesh()

    def vertices(group):
        index = groups[group]
        return [v for v in mesh.vertices if any(g.group == index for g in v.groups)]

    def center(group):
        points = vertices(group)
        return sum((v.co for v in points), Vector()) / len(points)

    left, right = center("joint-l-eye"), center("joint-r-eye")
    origin = (left + right) / 2
    scale = 0.077 / (left - right).length
    points = {v.index: (v.co - origin) * scale for v in vertices("body")}
    evaluated.to_mesh_clear()
    bpy.data.objects.remove(human, do_unlink=True)
    return points


def field(seed):
    neutral = TargetService.get_default_macro_info_dict()
    generated = RandomizationService.randomize_macro_info_dict(
        RandomizationService.get_default_phenotype_spec(), random.Random(seed)
    )
    generated["age"] = neutral["age"]
    generated["race"] = neutral["race"]
    original, varied = reference(neutral), reference(generated)
    keys = [i for i, p in original.items() if -0.14 < p.z < 0.14 and abs(p.x) < 0.14]
    tree = KDTree(len(keys))
    for i in keys:
        tree.insert(original[i], i)
    tree.balance()

    def offset(x, y, z):
        # Rotate between the MPFB face plane and the Godot bind frame.
        query = Vector((-x, z + 0.084, y - 1.653))
        result, total = Vector(), 0
        for _, i, distance in tree.find_n(query, 6):
            weight = 1 / (0.002 + distance) ** 2
            result += (varied[i] - original[i]) * weight
            total += weight
        result /= total
        return Vector((-result.x, result.z, result.y)) * 0.72

    return offset
