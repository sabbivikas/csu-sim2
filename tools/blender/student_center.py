"""Student Center: three levels with a Euclid Avenue entrance and a curved glazed front."""
import math, os, sys
import bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model, footprint, offset, edges

ring, height = footprint(353119400)
m = Model('student-center', {
    'brick': (0.62, 0.43, 0.34), 'granite': (0.60, 0.60, 0.59),
    'aluminum': (0.78, 0.79, 0.79), 'glass_blue': (0.14, 0.23, 0.29),
    'frame': (0.40, 0.43, 0.45), 'roof': (0.37, 0.38, 0.39),
})
def entrance_letters(text, origin, face, mid, height, depth, max_width):
    font = bpy.data.curves.new('entrance lettering', 'FONT')
    font.body = text
    font.align_x = 'CENTER'
    label = bpy.data.objects.new('entrance lettering', font)
    bpy.context.scene.collection.objects.link(label)
    evaluated = label.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = evaluated.to_mesh()
    mesh.calc_loop_triangles()
    xs = [v.co.x for v in mesh.vertices]
    scale = max_width / (max(xs) - min(xs))
    first = len(m.V)
    for vertex in mesh.vertices:
        m.V.append(m.wall_point(origin, face, mid + vertex.co.x * scale, depth, height + vertex.co.y * scale))
    for tri in mesh.loop_triangles:
        m.F.append(tuple(first + i for i in tri.vertices))
        m.M.append(m.idx['frame'])
    evaluated.to_mesh_clear()
    bpy.data.objects.remove(label, do_unlink=True)
    bpy.data.curves.remove(font)


# The curved Euclid frontage follows the mapped facets. The precise door bay is inferred.
walls = edges(ring)
entry = min((s for s in walls if s[2] >= 12),
            key=lambda s: s[0][1] + s[1][0][1] * s[2] / 2)
m.prism(ring, 0, height, 'brick', top_mat='roof')
for side in walls:
    origin, face, width = side
    if width < 1: continue
    is_front = origin[1] + face[0][1] * width / 2 < -38 and face[1][1] < -0.15
    if is_front:
        m.panel(origin, face, 0, width, 0, height, 'aluminum', d=0.045)
        for lo, hi in ((0.28, 4.1), (5.5, 8.6), (10.7, 13.5)):
            m.curtain(origin, face, 0.12, width - 0.12, lo, hi,
                      'glass_blue', 'frame', du=2.2, dz=3.8, d=0.12)
    elif width >= 5:
        m.bays(origin, face, width, 0, height, max(1, round(width / 3.7)), 3,
               glass='glass_blue', win_w=2.2, win_h=2.4, sill=1.0)
    if side == entry:
        mid = width / 2
        # The real canopy names the university and building; left off (no university wordmarks in this game).
        entrance_letters('2121', origin, face, mid, 2.92, 0.31, 1.0)
        m.rib(origin, face, mid - 5, mid + 5, 3.9, 4.35, 2.8, 'granite')
        for u in (mid - 4.5, mid + 4.5):
            m.rib(origin, face, u - 0.25, u + 0.25, 0, 3.9, 1.6, 'granite')
        m.curtain(origin, face, mid - 3.1, mid + 3.1, 0.03, 2.7,
                  'glass_blue', 'aluminum', du=1.55, dz=2.7, d=0.28)
m.prism(offset(ring, 0.32), height, height + 0.25, 'aluminum', bottom=True, top_mat='roof')
# Figure 4.1 shows the upper silver-clad volume projecting over the glazed
# corner at the entrance. Its radii and setback are estimated from the photo.
upper = [(-9.5 + 25.0 * math.cos(i * math.tau / 48),
          -43.0 + 28.0 * math.sin(i * math.tau / 48)) for i in range(48)]
m.prism(upper, 10.1, height + 2.3, 'aluminum', bottom=True, top_mat='roof')
for origin, face, width in edges(upper):
    for lo, hi in ((10.35, 11.15), (13.8, 14.75)):
        m.panel(origin, face, 0.04, width - 0.04, lo, hi, 'glass_blue', d=0.035)
m.finish()
