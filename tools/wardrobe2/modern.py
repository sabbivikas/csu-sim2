"""Original 2026 campus pieces. Geometry is authored on the existing bind-space rig.

The base tailor builds the fitted panels; this module changes their silhouette and
adds real pockets, straps, seams, bands and hardware. No external model or image is
read here.
"""

from math import pi, sin, cos
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import tailor


def _remove_sleeves(m):
    keep = [i for i, code in enumerate(m.codes) if code[1] not in (3, 5)]
    remap = {old: new for new, old in enumerate(keep)}
    m.points = [m.points[i] for i in keep]
    m.codes = [m.codes[i] for i in keep]
    m.faces = [tuple(remap[i] for i in f) for f in m.faces if all(i in remap for i in f)]


def _front_surface(m):
    return BVHTree.FromPolygons([Vector(v) for v in m.points], m.faces)


def _sewn(surface, x, y, lift=.004):
    hit = surface.ray_cast(Vector((x, y, -.55)), Vector((0, 0, 1)), .7)[0]
    return (x, y, (hit.z if hit is not None else -.13) - lift)


def top(m, id):
    tailor.top(m, id)
    surface = _front_surface(m)
    if id in ("sweatervest", "vestpuffer"):
        _remove_sleeves(m)
        return
    if id == "croppedhoodie":
        # Raise only the torso hem; the arms keep their original skinning intervals.
        for i, (p, code) in enumerate(zip(m.points, m.codes)):
            if code[1] in (1, 11) and p[1] < 1.17:
                m.points[i] = (p[0], 1.075 + (p[1] - .94) * .42, p[2])
    elif id == "longtee":
        for i, (p, code) in enumerate(zip(m.points, m.codes)):
            if code[1] == 1 and p[1] < 1.17:
                t = max(0, min(1, (1.17 - p[1]) / .23))
                m.points[i] = (p[0] * (1 + .10 * t), p[1] - .19 * t, p[2] * (1 + .06 * t))
    surface = _front_surface(m)
    if id in ("rugby", "trackjacket", "windbreaker"):
        # Woven chest bands are narrow raised strips, not a printed logo.
        m.part(7 if id != "rugby" else 3, 1, 5)
        for y in ((1.25, 1.29) if id == "rugby" else (1.18,)):
            m.cord([_sewn(surface, -.15 + .30 * j / 16, y) for j in range(17)], .004, .010)
    if id in ("henley", "mockneck", "halfzip"):
        m.part(3, 1, 1)
        m.loft([(1.47, 0, .003, .077, .074), (1.50, 0, .003, .073, .070),
                (1.545 if id == "mockneck" else 1.518, 0, .003, .070, .067)], 24, 4)
        m.part(7, 1, 4)
        m.cord([_sewn(surface, 0, 1.32 + .16*j/8) for j in range(9)], .003, .005)
        if id == "henley" and not m.far:
            for y in (1.35, 1.40, 1.45):
                m.ell(0, y, _sewn(surface, 0, y)[2]-.004, .004, .004, .002, 4, 8)
    if id in ("chorecoat", "denimjacket", "windbreaker", "trackjacket"):
        for s in (-1, 1):
            m.part(2, 1, 3 if id == "denimjacket" else 5)
            points = [_sewn(surface, s*x, y) for x, y in
                      ((.042, 1.20), (.137, 1.20), (.137, 1.105), (.042, 1.105))]
            m.patch(points, .006)
            m.part(3, 1, 4)
            m.cord([_sewn(surface, s*(.045+.088*j/8), 1.195) for j in range(9)], .002)
    if id == "wraptop":
        m.part(3, 1, 5)
        m.cord([_sewn(surface, -.12+.23*v, 1.43-.24*v) for v in [j/14 for j in range(15)]], .004, .009)
    if id == "denimjacket" and not m.far:
        m.part(3, 1, 0)
        for s in (-1, 1):
            m.cord([_sewn(surface, s*.10, .94+.48*j/14) for j in range(15)], .0022)


def bottom(m, id):
    tailor.bottom(m, id)
    if id == "widelegcrop":
        for i, p in enumerate(m.points):
            if p[1] < .34:
                m.points[i] = (p[0], .27 + (p[1] - .097) * .28, p[2])
    if id == "barrel":
        for i, p in enumerate(m.points):
            if .20 < p[1] < .85:
                bell = sin(pi*(p[1]-.20)/.65)
                m.points[i] = (p[0]*(1+.16*bell), p[1], p[2]*(1+.07*bell))
    surface = _front_surface(m)
    for s in (-1, 1):
        reg = 7 if s == 1 else 9
        if id in ("carpenter", "parachute", "cargo"):
            m.part(4, reg, 5)
            x = s*.094
            m.patch([_sewn(surface, x+dx, y) for dx, y in
                     ((-.053,.64),(.053,.64),(.056,.50),(-.056,.50))], .008)
            m.part(3, reg, 4)
            m.cord([_sewn(surface, x-.052+.104*j/8, .632) for j in range(9)], .0025)
        if id == "carpenter" and not m.far:
            m.part(3, reg, 4)
            m.cord([_sewn(surface, s*.178, .37+.22*j/8) for j in range(9)], .004, .009)
        if id == "pleated":
            m.part(3, reg, 4)
            for dx in (-.025, .025):
                m.cord([_sewn(surface, s*.094+dx, .48+.43*j/12) for j in range(13)], .002)


NEW_TOP = ("halfzip", "trackjacket", "chorecoat", "denimjacket")
NEW_BOTTOM = ("parachute", "barrel", "pleated", "cargoskirt")
NEW_SHOES = ()
NEW_HAT = ()
