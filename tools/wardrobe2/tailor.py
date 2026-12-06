"""Blender pattern drafting in metre-scale Godot bind coordinates (+Y up, -Z front).
Closed and open profile sweeps, shaped gussets, turned edges and cord paths
are modelled separately so their materials and deformation zones stay editable.
"""

import math
from bisect import bisect_right
from math import sin, cos, pi, exp
from mathutils import Vector
from mathutils.bvhtree import BVHTree

TAU = 2 * pi


class Pattern:
    def __init__(self, distant=False):
        self.far = distant
        self.points, self.faces, self.codes = [], [], []
        self.material = 0
        self.slot = 2
        self.region = 1
        self.spring = 0

    def surface(self, rows, sides, point, closed=True, silhouette=False):
        if self.far:
            if sides >= 8:
                sides = 10 if silhouette else 6
            if rows >= 5:
                rows = 7 if silhouette else 4
        elif self.family in ("top", "bottom", "shoes"):
            sides = max(4, round(sides * 0.83))
            rows = max(2, round(rows * 0.90))
        base = len(self.points)
        cols = sides if closed else sides + 1
        for j in range(rows + 1):
            for i in range(cols):
                self.points.append(tuple(point(i / sides, j / rows)))
                self.codes.append((self.slot, self.region, self.material, self.spring))
        for j in range(rows):
            for i in range(sides):
                a = base + j * cols + i
                b = base + j * cols + (i + 1) % cols
                self.faces.append((a, a + cols, b + cols, b))

        return cols

    def loft(self, profile, n=32, steps=16, ripple=0, custom=None, even_height=False, underside=False):
        """Circumference profile of (height, centre x, centre z, width, depth)."""

        heights = [row[0] for row in profile]

        def point(u, v):
            level = v * (len(profile) - 1)
            if even_height:
                height = heights[0] + (heights[-1] - heights[0]) * v
                band = min(len(heights) - 2, max(0, bisect_right(heights, height) - 1))
                level = band + (height - heights[band]) / (heights[band + 1] - heights[band])
            j = min(int(level), len(profile) - 2)
            k = level - j
            y, x, z, w, d = [a + (b - a) * k for a, b in zip(profile[j], profile[j + 1])]
            a = TAU * u
            wave = ripple * (0.65 * sin(a * 7 + v * 4) + 0.35 * sin(a * 11 - v * 8)) * sin(pi * v)
            p = [x + (w + wave) * cos(a), y, z + (d + wave) * sin(a)]
            return custom(p, a, v) if custom else p

        first = len(self.points)
        cols = self.surface(steps, n, point, silhouette=self.family in ("top","bottom") and steps >= 12)
        if underside:
            # A separate seam preserves the side normals. The lining closes the
            # seat and the outsole behind the tread when the knees lift.
            rim = self.points[first:first + cols]
            start = len(self.points)
            self.points.extend(rim)
            self.codes.extend(self.codes[first:first + cols])
            center = len(self.points)
            self.points.append(tuple(sum(p[k] for p in rim) / cols for k in range(3)))
            self.codes.append(self.codes[first])
            for i in range(cols):
                self.faces.append((center, start + i, start + (i + 1) % cols))

    def cord(self, path, radius, width=None, sides=6):
        pts = [Vector(p) for p in path]

        def point(u, v):
            j = min(round(v * (len(pts) - 1)), len(pts) - 1)
            tangent = (pts[min(j + 1, len(pts) - 1)] - pts[max(j - 1, 0)]).normalized()
            normal = tangent.cross(Vector((0, 0, 1)))
            if normal.length < 0.001:
                normal = tangent.cross(Vector((1, 0, 0)))
            normal.normalize()
            side = tangent.cross(normal)
            r = radius(v) if callable(radius) else radius
            return pts[j] + normal * (width or r) * cos(TAU * u) + side * r * sin(TAU * u)

        if self.far and len(pts) > 5:
            pts = pts[:: max(1, len(pts) // 4)] + [pts[-1]]
            if pts[-1] == pts[-2]:
                pts.pop()
        self.surface(len(pts) - 1, 3 if self.far else sides, point)

    def ell(self, x, y, z, w, h, d, steps=10, n=24):
        self.surface(
            4 if self.far else steps,
            8 if self.far else n,
            lambda u, v: (
                x + w * cos(TAU * u) * sin(0.012 + v * (pi - 0.024)),
                y - h * cos(0.012 + v * (pi - 0.024)),
                z + d * sin(TAU * u) * sin(0.012 + v * (pi - 0.024)),
            ),
        )

    def patch(self, points, depth=0.003):
        # A convex sewn patch with a slightly raised facing and a rolled edge.
        c = Vector(tuple(sum(p[k] for p in points) / len(points) for k in range(3)))
        ring = [Vector(p) for p in points]
        if (ring[1] - ring[0]).cross(ring[2] - ring[0]).z > 0:
            ring.reverse()
        start = len(self.points)
        for scale, offset in [(1, 0), (0.95, depth), (0.01, depth * 1.25)]:
            for p in ring:
                q = c + (p - c) * scale
                q.z -= offset
                self.points.append(tuple(q))
                self.codes.append((self.slot, self.region, self.material, self.spring))
        for j in range(2):
            for i in range(len(ring)):
                a = start + j * len(ring) + i
                b = start + j * len(ring) + (i + 1) % len(ring)
                self.faces.append((a, b, b + len(ring), a + len(ring)))

    def part(self, slot, region=1, material=0, spring=0):
        self.slot, self.region, self.material, self.spring = slot, region, material, spring


def top(m, id):
    short = id in ("tee", "graphic", "polo", "dashiki", "sari", "slip", "wraptop")
    puff = id in ("puffer", "longpuffer", "vestpuffer")
    bomber = id in ("jacket", "varsity", "trackjacket", "windbreaker", "denimjacket")
    openfront = id in ("blazer", "shirt", "flannel", "jacket", "varsity", "gown", "trackjacket", "windbreaker", "chorecoat", "denimjacket")
    hood = id in ("hoodie", "coat", "longpuffer", "croppedhoodie")
    long = id in ("kameez", "kurta", "thobe", "aodai", "longcoat", "longpuffer", "gown", "sari", "slip", "longtee")
    hem = {
        "sari": 0.149,
        "slip": 0.54,
        "thobe": 0.159,
        "aodai": 0.34,
        "gown": 0.234,
        "kameez": 0.62,
        "kurta": 0.71,
        "puffer": 1.00,
        "jeogori": 1.14,
        "longpuffer": 0.51,
        "longcoat": 0.58,
        "coat": 0.78,
        "flannel": 0.85,
        "shirt": 0.89,
        "blazer": 0.86,
        "croppedhoodie": 1.075, "longtee": .75, "chorecoat": .82, "denimjacket": .93,
    }.get(id, 0.94)
    loose = 0.021 if puff or id in ("fleece", "hoodie", "sweater", "coat", "varsity", "croppedhoodie", "trackjacket", "windbreaker", "chorecoat", "denimjacket", "vestpuffer", "sweatervest") else 0.007
    fabric = (
        3
        if puff or id in ("coat", "jacket", "gown")
        else (
            1
            if id in ("sweater", "quarterzip", "jeogori", "mockneck", "sweatervest", "halfzip")
            else 2 if id in ("fleece", "hoodie", "varsity") else 4 if id == "blazer" else 6
        )
    )
    m.part(2, 11 if long else 1, fabric, 2 if long else 0)

    def panel(p, a, v):
        m.slot = 2
        # Sewn front and facings use the garment dye. Interpolating white
        # vertex slots across coarse LOD triangles produced jagged white bands.
        if id == "slip" or id == "aodai":
            p[0] *= 1 - 0.12 * exp(-(((p[1] - 1.09) / 0.12) ** 2))
            p[2] *= 1 - 0.07 * exp(-(((p[1] - 1.09) / 0.12) ** 2))
        if id == "jeogori":
            p[1] += 0.035 * (1 - v) * cos(a)
        if puff:
            b = 0.021 * (abs(sin(v * pi * (8 if id == "longpuffer" else 5))) ** 0.85)
            p[0] += b * cos(a)
            p[2] += b * sin(a)
        if long and p[1] < 0.94:
            p[0] *= 1 + 0.035 * cos(10 * a + 2 * v)
        if id in ("shirt", "flannel", "kurta", "kameez"):
            p[1] += 0.023 * cos(2 * a) * max(0, 1 - v * 6)
        return p

    hip = 0.214 if long else 0.176 + loose
    prof = [
        (hem, 0, 0, hip, 0.135 if long else 0.112 + loose),
        (hem + 0.018, 0, 0, hip + 0.002, 0.119 + loose),
        (max(hem + 0.03, 1.00), 0, 0.003, 0.181 + loose, 0.12 + loose),
        (1.17, 0, 0, 0.17 + loose, 0.119 + loose),
        (1.34, 0, 0, 0.19 + loose, 0.13 + loose),
        (1.425, 0, 0.002, 0.216, 0.117 + loose),
        (1.465, 0, 0.004, 0.18, 0.098),
        (1.485, 0, 0.004, 0.071, 0.068),
    ]
    m.loft(prof, 32 if puff else 40, 33 if puff else 21, 0.0045, panel, even_height=puff)
    surface = BVHTree.FromPolygons([Vector(v) for v in m.points], m.faces)
    for s in (-1, 1):
        arm = 3 if s == 1 else 5
        m.part(8 if id == "varsity" else 2, arm, fabric)
        end = 1.28 if short else 0.933
        x = s * 0.211
        sleeve = [
            (end, x, 0, 0.063 if short else 0.05, 0.065 if short else 0.05),
            (end + 0.035, x, 0.002, 0.067, 0.067),
            (end + 0.066, x, 0.004, 0.071 + loose * 0.3, 0.07 + loose * 0.3),
            (max(end + 0.07, 1.17), x, 0.003, 0.068 + loose * 0.5, 0.072 + loose * 0.5),
            (1.34, x, 0, 0.073 + loose * 0.4, 0.078),
            (1.415, x * 0.98, 0.002, 0.075, 0.079),
            (1.455, x * 0.93, 0.002, 0.058, 0.064),
            (1.459, x * 0.76, 0, 0.015, 0.023),
        ]

        def sleeve_folds(p, a, v):
            if puff:
                fullness = 0.014 * abs(sin(4 * pi * v)) ** 0.8 * sin(pi * v)
            else:
                fullness = 0.004 * sin(4 * pi * v + 1.8 * cos(a)) * exp(-5 * v)
            p[0] += fullness * cos(a)
            p[2] += fullness * sin(a)
            return p

        m.loft(sleeve, 20, 16 if puff else 13, 0.0035, sleeve_folds)
        m.part(3, arm, 1)
        m.loft(
            [
                (end - 0.004, x, 0, 0.052 if not short else 0.064, 0.052 if not short else 0.066),
                (end + 0.006, x, 0, 0.054 if not short else 0.065, 0.054 if not short else 0.067),
                (end + 0.032, x, 0, 0.059 if not short else 0.067, 0.059 if not short else 0.069),
            ],
            16,
            3,
        )
        m.part(0, arm, 0)
        if short:
            m.loft(
                [
                    (0.906, x, 0, 0.038, 0.038),
                    (1.075, x, 0, 0.05, 0.053),
                    (1.17, x, 0, 0.054, 0.056),
                    (1.30, x, 0, 0.055, 0.057),
                ],
                12,
                5,
            )
    m.part(3, 1, 1)
    collar = 0.054 if id in ("quarterzip", "fleece", "puffer", "thobe", "aodai", "halfzip", "vestpuffer") else 0.015
    m.loft(
        [
            (1.477, 0, 0.004, 0.079, 0.075),
            (1.488, 0, 0.005, 0.077, 0.074),
            (1.487 + collar, 0, 0.006, 0.07, 0.066),
        ],
        24,
        4,
    )
    if id in ("hoodie", "sweater", "jacket", "varsity", "jeogori", "croppedhoodie", "trackjacket", "windbreaker", "denimjacket", "sweatervest"):
        m.part(3, 1, 1)

        def rib_edge(p, a, v):
            out = Vector((cos(a), 0, sin(a)))
            hit = surface.ray_cast(out * 0.5 + Vector((0, max(hem + 0.001, p[1]), 0)), -out, 0.6)[0]
            if hit is not None:
                p[0], p[2] = hit.x + 0.003 * out.x, hit.z + 0.003 * out.z
            return p

        m.loft(
            [
                (hem - 0.004, 0, 0, hip + 0.001, 0.117 + loose),
                (hem + 0.008, 0, 0, hip + 0.004, 0.118 + loose),
                (hem + 0.043, 0, 0, hip + 0.003, 0.12 + loose),
            ],
            36,
            3,
            custom=rib_edge,
        )
    if hood:
        m.part(2, 1, fabric)
        m.loft(
            [
                (1.27, 0, 0.122, 0.038, 0.021),
                (1.32, 0, 0.125, 0.102, 0.036),
                (1.425, 0, 0.088, 0.135, 0.087),
                (1.50, 0, 0.035, 0.112, 0.10),
                (1.521, 0, 0.025, 0.081, 0.088),
            ],
            24,
            9,
            0.004,
        )
        for s in (-1, 1):
            m.part(8, 1, 6, 1)
            m.cord(
                [
                    (s * (0.053 + 0.008 * sin(v * pi)), 1.482 - v * 0.15, -0.092 - 0.078 * sin(v * pi / 2))
                    for v in [i / 9 for i in range(10)]
                ],
                0.0036,
            )
    details_start = len(m.points)
    depth = 0.124 + loose
    if openfront or puff or id in ("quarterzip", "fleece", "coat", "longcoat", "longpuffer", "halfzip"):
        stop = 1.29 if id == "quarterzip" else hem + 0.015
        m.part(7, 1, 4)
        m.cord(
            [
                (0, stop + (1.481 - stop) * v, -(depth + 0.004) * min(1, 0.5 + (1 - v) * 4))
                for v in [i / 16 for i in range(17)]
            ],
            0.003,
            0.006,
        )
        if openfront:
            for s in (-1, 1):
                m.part(3, 1, fabric)
                m.patch(
                    [
                        (s * 0.069, 1.485, -0.056),
                        (s * 0.115, 1.44, -0.101),
                        (s * 0.070, 1.374, -depth),
                        (s * 0.025, 1.426, -depth),
                    ]
                )
    if id in ("fleece", "flannel", "shirt", "jacket", "varsity", "blazer", "coat", "puffer", "chorecoat", "denimjacket"):
        for s in (-1, 1):
            high = id in ("flannel", "shirt", "fleece")
            y = 1.35 if high else max(hem + 0.13, 1.06)
            m.part(2, 1, fabric)
            m.patch(
                [
                    (s * 0.045, y, -depth),
                    (s * 0.12, y + 0.012, -depth * 0.84),
                    (s * 0.117, y - 0.076, -depth * 0.86),
                    (s * 0.077, y - 0.097, -depth * 0.97),
                    (s * 0.044, y - 0.079, -depth),
                ]
            )
            m.part(3, 1, fabric)
            m.cord(
                [
                    (s * 0.046, y - 0.005, -depth - 0.003),
                    (s * 0.080, y, -depth * 0.97 - 0.004),
                    (s * 0.12, y + 0.008, -depth * 0.85 - 0.003),
                ],
                0.0025,
            )
    if id == "hoodie":
        m.part(2, 1, 2)

        def pouch(u, v):
            x = (2 * u - 1) * (0.115 - 0.038 * v**1.5)
            y = 0.989 + 0.116 * v
            hit = surface.ray_cast(Vector((x, y, -0.5)), Vector((0, 0, 1)), 0.6)[0]
            z = hit.z if hit is not None else -0.14
            return (x, y, z - 0.005 - 0.013 * sin(pi * u) * sin(pi * v))

        # Outward facing front panel. Rolled diagonal entry seams follow its sides.
        m.surface(5, 10, pouch, False)
        for s in (-1, 1):
            m.part(3, 1, 1)
            m.cord([pouch(0 if s < 0 else 1, k / 6) for k in range(1, 7)], 0.0034)
    if id in ("graphic", "dashiki", "sari", "jeogori", "slip"):
        m.part(8 if id == "graphic" else 3, 1, 5)
        if id == "graphic":  # Original offset lake-wave print.
            for j in range(3):
                m.cord(
                    [
                        (
                            (i / 20 - 0.5) * 0.18,
                            1.34 - j * 0.018 + 0.014 * sin(i / 20 * TAU + j * 0.8),
                            -depth - 0.007 + 0.025 * ((i / 20 - 0.5) * 2) ** 2,
                        )
                        for i in range(21)
                    ],
                    0.0038,
                )
        elif id in ("sari", "jeogori", "slip"):
            m.patch(
                [
                    (-0.135, 1.446, -0.092),
                    (-0.087, 1.476, -0.071),
                    (0.15, 1.196, -0.105),
                    (0.117, 1.155, -0.119),
                ]
            )
        else:
            for s in (-1, 1):
                m.cord(
                    [(s * 0.066, 1.468, -0.087), (s * 0.058, 1.398, -depth), (0, 1.323, -depth - 0.007)],
                    0.005,
                )

    # Relax pocket facings, embroidery and closures onto the actual sewn body.
    # Rays travel in bind space so the offsets survive the shared skin weights.
    for i in range(details_start, len(m.points)):
        x, y, z = m.points[i]
        if z >= -0.04:
            continue
        hit = surface.ray_cast(Vector((x, y, -0.50)), Vector((0, 0, 1)), 0.6)[0]
        if hit is not None:
            _, ny, nz = m.points[i]
            clearance = 0.0025 + max(0, min(0.009, (-nz - depth) * 0.28))
            m.points[i] = (x, ny, min(nz, hit.z - clearance))


def bottom(m, id):
    skirt = id in ("skirt", "midi", "chima", "cargoskirt")
    cropped = id in ("shorts", "widelegcrop")
    cloth = {
        "legging": 1,
        "jogger": 2,
        "track": 3,
        "cargo": 5,
        "salwar": 6,
        "skirt": 6,
        "midi": 6,
        "chima": 6, "cargoskirt": 5, "parachute": 3, "pleated": 4,
    }.get(id, 0)
    m.part(4, 0, cloth)
    m.loft(
        [
            (0.846, 0, 0, 0.16, 0.108),
            (0.90, 0, 0.006, 0.173, 0.114),
            (0.955, 0, 0.003, 0.15, 0.106),
            (0.993, 0, 0, 0.144, 0.103),
        ],
        32,
        10,
        0.003,
        underside=True,
    )
    if skirt:
        m.part(4, 11, cloth, 2)
        end = {"skirt": 0.652, "midi": 0.37, "chima": 0.148, "cargoskirt": .43}[id]

        def pleat(p, a, v):
            f = (
                (1 - v) ** 0.7
                * (0.011 if id != "midi" else 0.006)
                * cos(a * (18 if id == "skirt" else 9) + v * 0.8)
            )
            return (p[0] + f * cos(a), p[1] + 0.006 * (1 - v) * sin(a * 4), p[2] + f * sin(a))

        m.loft(
            [
                (end, 0, 0, 0.218 if id != "chima" else 0.242, 0.16),
                (end + 0.02, 0, 0, 0.216, 0.155),
                (0.83, 0, 0, 0.185, 0.129),
                (0.965, 0, 0, 0.147, 0.107),
            ],
            48,
            16,
            0.001,
            pleat,
        )
    for s in (-1, 1):
        reg = 7 if s == 1 else 9
        x = 0.094 * s
        a = {
            "wide": 0.093, "carpenter": .085, "parachute": .102, "barrel": .089, "pleated": .09,
            "baggy": 0.088,
            "cargo": 0.08,
            "track": 0.071,
            "jogger": 0.049,
            "legging": 0.042,
            "salwar": 0.051,
        }.get(id, 0.065)
        end = {"skirt": 0.652, "midi": 0.37, "chima": 0.148, "cargoskirt": .43}[id] if skirt else 0.64 if cropped else 0.097
        if skirt:
            m.part(0, reg, 0)
            knee = [
                (0.10, x, 0, 0.043, 0.044),
                (0.34, x, 0.006, 0.064, 0.068),
                (0.51, x, 0, 0.059, 0.062),
                (0.69, x, 0, 0.070, 0.072),
                (0.87, x * 0.89, 0, 0.073, 0.073),
            ]
            exposed = [row for row in knee if row[0] < end]
            exposed.append(
                (end + 0.004, x, 0, min(0.067, 0.041 + 0.042 * end), min(0.070, 0.042 + 0.045 * end))
            )
            m.loft(exposed, 20, 9)
            continue
        m.part(4, reg, cloth)

        def folds(p, angle, v):
            f = 0.0065 * exp(-(((v - 0.13) / 0.13) ** 2)) * sin(v * 64 + angle * 2.0)
            if id == "legging":
                f *= 0.15
            return (p[0] + f * cos(angle), p[1], p[2] + f * sin(angle))

        m.loft(
            [
                (end, x, 0, a, a * 0.99),
                (end + 0.017, x, -0.003, a + 0.003, a + 0.003),
                (end + 0.048, x, -0.005, a + 0.008, a + 0.008),
                (max(end + 0.06, 0.34), x, 0.004, a + 0.013, a + 0.014),
                (max(end + 0.065, 0.52), x, -0.003, 0.078 if id != "legging" else 0.061, 0.081),
                (max(end + 0.075, 0.65), x, 0, 0.088, 0.094),
                (0.81, x * 0.99, 0.003, 0.093, 0.10),
                (0.90, x * 0.84, 0, 0.084, 0.090),
                (0.944, x * 0.75, 0, 0.076, 0.085),
            ],
            24,
            18,
            0.003,
            folds,
        )
        if id in ("trousers", "baggy", "wide", "cargo", "carpenter", "parachute", "barrel", "pleated", "widelegcrop"):
            leg_shell = BVHTree.FromPolygons([Vector(v) for v in m.points], m.faces)

            def sewn(px, py, lift=0.003):
                hit = leg_shell.ray_cast(Vector((px, py, -0.5)), Vector((0, 0, 1)), 0.65)[0]
                return px, py, (hit.z if hit is not None else -0.09) - lift

            # Curved front pocket opening stitched into the hip instead of a floating flap.
            m.part(3, reg, 5)
            m.cord(
                [sewn(x + s * (-0.044 + 0.095 * t), 0.875 - 0.062 * t**1.5) for t in [i / 7 for i in range(8)]],
                0.0024,
            )
            m.part(4, reg, 0)
            m.cord([(x - 0.055, 0.857, 0.088), (x, 0.838, 0.105), (x + 0.054, 0.853, 0.085)], 0.003)
        if cropped:
            m.part(0, reg)
            m.loft(
                [
                    (0.102, x, 0, 0.041, 0.042),
                    (0.35, x, 0.003, 0.063, 0.067),
                    (0.51, x, 0, 0.059, 0.062),
                    (0.65, x, 0, 0.067, 0.071),
                ],
                16,
                8,
            )
        m.part(3 if id == "track" else 4, reg, cloth)
        m.cord(
            [
                (x + s * (a + 0.004), end + 0.008, 0),
                (x + s * (a + 0.012), max(end + 0.035, 0.34), 0),
                (x + s * 0.084, max(end + 0.06, 0.59), 0),
                (x + s * 0.09, 0.79, 0.002),
                (x * 0.85 + s * 0.079, 0.91, 0.002),
            ],
            0.0025,
            0.0038,
        )
        if id == "cargo":
            m.part(4, reg, 5)

            def bellows(u, v):
                return sewn(
                    x + (u - 0.5) * 0.107,
                    0.621 + v * 0.131,
                    0.0035 + 0.015 * sin(pi * u) ** 0.6 * sin(pi * v) ** 0.6,
                )

            m.surface(5, 8, bellows, False)
            m.part(4, reg, 5)
            m.surface(
                4,
                8,
                lambda u, v: sewn(
                    x + (u - 0.5) * 0.110, 0.715 + 0.042 * v + 0.004 * abs(2 * u - 1), 0.007 + 0.009 * (1 - v)
                ),
                False,
            )
    m.part(4, 0, cloth)
    m.loft([(0.951, 0, 0, 0.150, 0.111), (0.957, 0, 0, 0.152, 0.112), (0.986, 0, 0, 0.147, 0.107)], 32, 3)


def footwear(m, id):
    for s in (-1, 1):
        x = s * 0.094
        reg = 7 if s == 1 else 9
        boot = id in ("boots", "platform", "chelsea")
        h = {"hightops": 0.194, "boots": 0.279, "platform": 0.215, "slides": 0.158, "loafers": 0.129, "chelsea": .24, "maryjane": .125, "court": .14, "trail": .16}.get(
            id, 0.15
        )
        sole = 0.050 if id == "platform" else 0.034 if id in ("sneakers", "boots") else 0.023
        m.part(13 if not boot else 7, reg, 4)
        m.loft(
            [
                (0.009, x, -0.051, 0.062, 0.125),
                (0.015, x, -0.051, 0.066, 0.128),
                (sole, x, -0.051, 0.067, 0.127),
                (sole + 0.008, x, -0.050, 0.064, 0.124),
            ],
            26,
            6,
            underside=True,
        )
        if id == "slides":
            m.part(8, reg, 1)
            m.loft(
                [
                    (0.03, x, -0.045, 0.057, 0.113),
                    (0.059, x, -0.054, 0.059, 0.112),
                    (0.082, x, -0.047, 0.054, 0.104),
                    (0.113, x, 0, 0.045, 0.055),
                    (0.171, x, 0.003, 0.043, 0.049),
                    (0.192, x, 0.003, 0.046, 0.049),
                ],
                26,
                13,
            )
            sock = BVHTree.FromPolygons([Vector(v) for v in m.points], m.faces)

            def strap(u, v):
                sx = x + 0.065 * cos(pi * u)
                sz = -0.124 + 0.068 * v + 0.005 * cos(2 * pi * u)
                sy = 0.035 + (0.069 + 0.014 * v) * sin(pi * u)
                hit = sock.ray_cast(Vector((sx, 0.30, sz)), Vector((0, -1, 0)), 0.30)[0]
                if hit is not None:
                    sy = max(sy, hit.y + 0.005)
                return sx, sy, sz

            m.part(5, reg, 3)
            m.surface(
                5 if m.far else 10,
                8 if m.far else 22,
                strap,
                False,
            )
            continue
        m.part(5, reg, 4 if boot or id == "loafers" else 5)
        m.loft(
            [
                (sole + 0.003, x, -0.05, 0.063, 0.124),
                (0.063, x, -0.056, 0.064, 0.119),
                (0.083, x, -0.051, 0.059, 0.113),
                (0.103, x, -0.014, 0.054, 0.083),
                (min(h - 0.019, 0.123), x, 0.003, 0.047, 0.061),
                (h - 0.012, x, 0.004, 0.049, 0.055),
                (h, x, 0.005, 0.052, 0.055),
            ],
            30,
            13,
            0.0016,
        )
        if id in ("runner", "sneakers", "hightops", "trail", "court"):
            m.part(3 if id == "runner" else 13, reg, 5)
            for side in [-1, 1]:
                m.cord(
                    [
                        (x + 0.049 * side, 0.067, -0.13),
                        (x + 0.059 * side, 0.066, -0.078),
                        (x + 0.062 * side, 0.073, -0.017),
                        (x + 0.05 * side, 0.096, 0.029),
                    ],
                    0.003,
                    0.009,
                )
            m.part(7, reg, 5)
            m.cord([(x - 0.044, 0.081, -0.121), (x, 0.091, -0.133), (x + 0.044, 0.081, -0.121)], 0.0034)
        if id == "slides":
            m.part(8, reg, 1)
            m.loft(
                [(0.105, x, 0, 0.046, 0.051), (0.132, x, 0, 0.047, 0.051), (0.19, x, 0, 0.044, 0.047)], 24, 7
            )
        elif id != "loafers":
            m.part(7 if not boot else 3, reg, 5)
            for j in range(4 if not m.far else 1):
                y = 0.083 + j * 0.008
                z = -0.126 + j * 0.019
                m.cord(
                    [(x - 0.029, y, z), (x, y + 0.009, z - 0.004), (x + 0.029, y + 0.001, z + 0.009)], 0.0028
                )
        else:
            m.part(3, reg, 4)
            m.patch(
                [
                    (x - 0.044, 0.091, -0.111),
                    (x + 0.044, 0.091, -0.111),
                    (x + 0.041, 0.111, -0.076),
                    (x - 0.041, 0.111, -0.076),
                ]
            )
        if boot and not m.far:
            m.part(7, reg, 4)
            for j in range(7):
                z = -0.145 + j * 0.029
                m.ell(x, 0.011, z, 0.054, 0.007, 0.014, 4, 10)


def hair(m, id):
    m.part(1, 2)
    coils = id in ("afro", "coily", "curly", "taper", "tips", "crop")
    close = id in ("buzz", "designbuzz", "waves", "fade", "taper", "undercut", "pixie", "short", "crop")
    braid = id in ("braids", "boxbraids", "cornrows", "knotless", "twists", "locs")
    bun = id in ("bun", "topknot", "space", "pony")
    length = {
        "long": 0.29,
        "butterfly": 0.24,
        "wolf": 0.18,
        "flow": 0.13,
        "bob": 0.145,
        "mullet": 0.21,
        "wavy": 0.16,
    }.get(id, 0.065)
    volume = 0.036 if id == "afro" else 0.015 if coils else 0.005 if close else 0.012
    volume += {
        "buzz": -0.003,
        "designbuzz": -0.002,
        "undercut": 0.009,
        "pixie": 0.013,
        "short": 0.010,
        "fade": 0.002,
        "waves": 0.004,
        "mullet": 0.004,
    }.get(id, 0)

    def shell(u, v):
        a = TAU * u
        front = (1 - sin(a)) / 2
        edge = 1.555 + 0.158 * front**2.4
        if close:
            edge += 0.042 * (1 - front)
        if id in ("fade", "taper", "undercut"):
            edge += 0.028 * (1 - front) * abs(cos(a))
        if id == "pixie":
            edge += 0.017 * cos(a)
        if id == "mullet":
            edge += 0.022 * abs(cos(a))
        if id == "wolf":
            edge -= 0.012 * cos(7 * a)
        if id in ("curtain", "flow", "butterfly"):
            edge -= 0.02 * front * (1 - abs(cos(a)))
        t = (1 - v) * math.acos(max(-1, min(1, (edge - 1.66) / (0.127 + volume)))) + 0.012 * v
        wave = (0.003 if close else 0.005) * sin(22 * a + t * 2)
        return (
            (0.108 + volume + wave) * sin(t) * cos(a),
            1.66 + (0.126 + volume) * cos(t),
            0.008 + (0.119 + volume + wave) * sin(t) * sin(a),
        )

    m.surface(5 if m.far else 13, 12 if m.far else 40, shell)
    if coils:
        count = 7 if m.far else (26 if id == "crop" else 34)
        for j in range(count):
            a = j * 2.39996
            t = 0.20 + 1.15 * (j / count) ** 0.55
            x = (0.103 + volume) * sin(t) * cos(a)
            z = 0.008 + (0.108 + volume) * sin(t) * sin(a)
            y = 1.67 + (0.114 + volume) * cos(t)
            m.part(8 if id == "tips" and j % 3 == 0 else 1, 2)
            m.ell(x, y, z, 0.026 if id == "afro" else 0.018, 0.025, 0.023, 4, 7)
    elif id == "cornrows":
        # Scalp-hugging rows start at the forehead, arc over the crown and
        # narrow toward the nape. Small offsets leave partings between rows.
        for j in range(7 if m.far else 11):
            side = (j / (6 if m.far else 10) - 0.5) * 1.7
            path = []
            for k in range(15):
                theta = -1.15 + 2.92 * k / 14
                span = math.sqrt(1 - side * side)
                path.append((0.119 * side, 1.66 + 0.141 * span * cos(theta), 0.008 + 0.133 * span * sin(theta)))
            m.cord(path, lambda v: 0.006 * (1 - 0.40 * v), width=0.0065, sides=6)
    elif braid or (not close and not bun):
        n = (
            (5 if m.far else 12)
            if braid
            else (5 if m.far else (9 if id in ("curtain", "wolf", "flow", "mullet", "butterfly") else 13))
        )
        for j in range(n):
            a = -0.39 + (pi + 0.78) * j / (n - 1)
            drape = (
                0.21 + 0.04 * sin(j * 4.1) if braid else length * (0.68 + 0.32 * sin(a)) + 0.023 * cos(j * 0.84)
            )
            if id == "cornrows":
                drape = 0.06 + 0.02 * sin(a)
            if id == "boxbraids":
                drape += 0.042 * (j % 2)
            if id == "knotless":
                drape += 0.07
            if id == "locs":
                drape -= 0.044 * cos(j * 0.65)
            if id == "mullet":
                drape *= 0.5 + 0.65 * sin(a)
            if id == "wolf":
                drape *= 0.7 + 0.3 * cos(j * 2)
            if id == "bob":
                drape = 0.138
            path = []
            for k in range(13):
                v = k / 12
                t = 0.48 + 1.25 * min(1, v * 2)
                curl = (
                    0.009 * sin(v * 20 + j)
                    if id in ("twists", "wavy", "butterfly")
                    else 0.004 * sin(v * 12 + j)
                )
                # Plaits lie on top of the cap from their roots to the nape.
                clearance = 0.012 if braid else 0.0
                path.append(
                    (
                        (0.111 + clearance + curl) * sin(t) * cos(a) * (1 + 0.10 * v),
                        1.66 + (0.122 + clearance) * cos(t) - drape * max(0, v * 2 - 1),
                        0.009 + (0.122 + clearance + curl) * sin(t) * sin(a),
                    )
                )
            m.part(1, 2, 0, 3 if drape > 0.10 else 0)
            if braid and id != "locs":
                # Rotate a lobed cross-section down the lock. Box and knotless
                # braids show three crosses, twists have two rounded strands.
                strands = 2 if id == "twists" else 3

                def plait(u, v):
                    k = min(int(v * 12), 11)
                    center = Vector(path[k]).lerp(Vector(path[k + 1]), v * 12 - k)
                    angle = TAU * u
                    radius = 0.0105 * (1 - 0.48 * v) * (1 + 0.40 * cos(strands * angle - v * TAU * 4))
                    if id == "knotless":
                        radius *= 0.70 + 0.30 * min(1, v * 7)
                    return center + Vector((cos(angle) * radius, 0, sin(angle) * radius))

                m.surface(4 if m.far else 14, 5 if m.far else 7, plait)
                continue
            m.cord(
                path,
                lambda v: (0.009 if braid else 0.012)
                * (1.0 - 0.65 * v)
                * (1 + 0.10 * sin(52 * v) if braid else 1),
                width=0.009 if braid else 0.022,
                sides=6,
            )
    if id in ("curtain", "butterfly", "flow", "wolf", "mullet", "pixie", "crop"):
        for s in (-1, 1):
            for j in range(1 if m.far else 4):
                m.part(1, 2)
                m.cord(
                    [
                        (
                            s * (0.006 + 0.014 * j + 0.081 * v**0.72),
                            1.769 - 0.111 * v + 0.022 * sin(pi * v) - j * 0.002,
                            -0.033 - 0.084 * sin(v * pi * 0.72) + j * 0.002,
                        )
                        for v in [i / 10 for i in range(11)]
                    ],
                    lambda v: 0.014 * (1 - 0.74 * v),
                    width=0.017,
                )
    if bun:
        for x in ([-0.077, 0.077] if id == "space" else [0]):
            m.part(1, 2)
            y = 1.765 if id in ("space", "topknot") else 1.697
            m.ell(x, y, 0.089, 0.048, 0.045, 0.05, 10, 18)
            if id == "pony":
                m.cord(
                    [(0, y, 0.11), (0.017, 1.60, 0.156), (0.023, 1.49, 0.143), (0.018, 1.44, 0.126)],
                    lambda v: 0.033 * (1 - 0.7 * v),
                )
    if id in ("waves", "buzz", "short", "fade", "undercut", "pixie", "designbuzz"):
        for j in range(2 if m.far else 13):
            a = TAU * j / 13
            m.part(1, 2)
            m.cord(
                [
                    shell(((a + 0.19 * v + 0.045 * sin(v * 8)) / TAU) % 1, 0.24 + 0.67 * v)
                    for v in [k / 9 for k in range(10)]
                ],
                0.0016 if id in ("buzz", "designbuzz") else 0.0034,
                width=0.0025 if id == "waves" else 0.0045,
                sides=4,
            )
    if id == "designbuzz":
        m.part(0, 2)
        m.cord([(0.097, 1.71, 0.023), (0.110, 1.68, 0.007), (0.108, 1.677, -0.012)], 0.0022)


def headwear(m, id):
    m.part(6, 2, 1 if id == "beanie" else 5)
    soft = id in ("hijab", "sporthijab", "hijabwrap", "niqab", "headscarf", "balaclava")
    if soft:

        def shell(u, v):
            a = u * TAU
            front = max(0, -sin(a))
            edge = (
                (1.471 if id == "sporthijab" else 1.522 if id == "headscarf" else 1.427)
                + (0.25 if id == "sporthijab" else 0.194 if id == "headscarf" else 0.294) * front**2.0
                if id != "niqab"
                else 1.428 + 0.254 * min(1, front / 0.60) ** 2
            )
            t = (1 - v) * min(1.56, math.acos(max(-1, min(1, (edge - 1.665) / 0.141)))) + 0.012 * v
            y = 1.665 + 0.143 * cos(t) - max(0, 1.665 - edge) * (1 - v) ** 2
            return (
                (0.130 + 0.02 * (1 - v)) * cos(a) * sin(t),
                y,
                0.012 + 0.142 * sin(a) * sin(t) + 0.005 * cos(9 * a) * sin(t),
            )

        m.surface(5 if m.far else 18, 12 if m.far else 40, shell)
        if id in ("hijab", "hijabwrap", "headscarf"):
            m.part(6, 2, 6)
            if id == "headscarf":
                m.ell(0, 1.605, 0.142, 0.035, 0.023, 0.022, 7, 13)
                for s in [-1, 1]:
                    m.cord([(0, 1.61, 0.144), (s * 0.025, 1.55, 0.15), (s * 0.032, 1.49, 0.148)], 0.005, 0.019)
            else:
                for j in range(3 if id == "hijabwrap" else 1):
                    m.cord(
                        [
                            (0.131 * cos(a), 1.525 + 0.042 * sin(a + 0.8) + j * 0.019, 0.011 + 0.135 * sin(a))
                            for a in [TAU * i / 26 for i in range(27)]
                        ],
                        0.004,
                        0.011,
                    )
        if id == "niqab":
            m.part(6, 2, 6)
            m.surface(
                5 if m.far else 13,
                7 if m.far else 29,
                lambda u, v: (
                    sin((u - 0.5) * 3.36) * (0.148 - 0.024 * v),
                    1.444 + 0.191 * v + abs(2 * u - 1) ** 2 * (0.062 - 0.041 * v),
                    -0.158 * cos((u - 0.5) * 3.36) - 0.007 * sin(v * pi),
                ),
                False,
            )
        return
    dome = {
        "kippah": 0.055,
        "cap": 0.09,
        "gradcap": 0.046,
        "bucket": 0.092,
        "turban": 0.115,
        "patka": 0.10, "cadet": .075, "earmuffs": .025,
    }.get(id, 0.127)
    low = 1.70 if id != "kippah" else 1.753
    m.loft(
        [
            (low, 0, 0.003, 0.12 if id != "kippah" else 0.083, 0.128 if id != "kippah" else 0.082),
            (low + 0.014, 0, 0.004, 0.122, 0.128),
            (low + dome * 0.68, 0, 0.009, 0.095, 0.104),
            (low + dome * 0.90, 0, 0.011, 0.06, 0.066),
            (low + dome, 0, 0.01, 0.006, 0.006),
        ],
        40,
        15,
        0.0024,
    )
    if id in ("beanie", "turban", "patka"):
        m.part(6, 2, 1)
        for j in range(4 if id == "turban" else 2):
            m.loft(
                [
                    (low + 0.005 + j * 0.015, 0, 0.004, 0.122 - j * 0.004, 0.132 - j * 0.004),
                    (low + 0.018 + j * 0.015, 0, 0.004, 0.126 - j * 0.004, 0.135 - j * 0.004),
                    (low + 0.032 + j * 0.015, 0, 0.004, 0.12 - j * 0.004, 0.13 - j * 0.004),
                ],
                24,
                4,
                custom=lambda p, a, v: (p[0], p[1] + (0.018 * sin(a + 0.4) if id == "turban" else 0), p[2]),
            )
    if id in ("cap", "cadet"):
        m.surface(
            4 if m.far else 9,
            10 if m.far else 28,
            lambda u, v: (
                0.108 * cos(pi * u) * (1 - 0.1 * v),
                low + 0.006 - 0.018 * v - 0.009 * cos(pi * u) ** 2,
                -0.009 - (0.124 + 0.074 * v) * sin(pi * u),
            ),
            False,
        )
    if id == "bucket":
        m.loft(
            [
                (low - 0.038, 0, 0, 0.153, 0.163),
                (low - 0.033, 0, 0, 0.155, 0.165),
                (low + 0.012, 0, 0, 0.117, 0.125),
            ],
            36,
            7,
            0.003,
        )
    if id == "gradcap":
        m.patch(
            [
                (-0.177, low + 0.052, 0),
                (0, low + 0.052, -0.177),
                (0.177, low + 0.052, 0),
                (0, low + 0.052, 0.177),
            ]
        )
        m.cord([(0.145, low + 0.056, 0), (0.152, low + 0.045, -0.012), (0.15, low - 0.048, -0.018)], 0.005)


def accessory(m, group, id):
    if group == "bag":
        back = id == "backpack"
        tote = id == "tote"
        x = -0.275 if tote else 0.101 if id == "crossbody" else 0
        y = 1.17 if back else 1.015 if tote or id == "crossbody" else 1.24
        z = 0.177 if back else 0.018 if tote else -0.162
        w = 0.144 if back else 0.10 if tote else 0.126
        h = 0.170 if back else 0.133 if tote else 0.077
        d = 0.071 if back else 0.047
        m.part(9, 1, 5)
        m.loft(
            [
                (y - h, x, z, w * 0.60, d * 0.60),
                (y - h + 0.016, x, z, w * 0.94, d),
                (y - h * 0.5, x, z, w, d * 1.08),
                (y + h * 0.50, x, z, w, d),
                (y + h * 0.9, x, z, w * 0.86, d * 0.80),
                (y + h, x, z, w * 0.65, d * 0.38),
            ],
            32,
            14,
            0.0035,
        )
        m.part(7, 1, 5)
        if back:
            for s in (-1, 1):
                path = [
                    (s * 0.086, y + h * 0.8, 0.183),
                    (s * 0.12, 1.44, 0.114),
                    (s * 0.127, 1.478, 0.032),
                    (s * 0.135, 1.452, -0.079),
                    (s * 0.125, 1.34, -0.134),
                    (s * 0.115, 1.19, -0.127),
                    (s * 0.154, 1.12, -0.04),
                    (s * 0.14, y - 0.10, 0.139),
                ]
                m.cord(path, 0.008, 0.022)
        elif tote:
            for s in (-1, 1):
                m.cord(
                    [
                        (x - 0.073, y + h, z + s * 0.033),
                        (-0.241, 1.356, 0.019 + s * 0.058),
                        (-0.164, 1.461, 0.011 + s * 0.061),
                        (-0.147, 1.477, 0.018),
                        (-0.18, 1.421, 0.018 - s * 0.07),
                        (x + 0.077, y + h, z + s * 0.033),
                    ],
                    0.005,
                    0.012,
                )
        else:
            m.part(9, 1, 5, 4)
            m.cord(
                [
                    (x + w * 0.75, y, z),
                    (0.139, 1.195, -0.115),
                    (0.013, 1.32, -0.155),
                    (-0.12, 1.443, -0.103),
                    (-0.138, 1.47, 0.015),
                    (-0.107, 1.42, 0.107),
                    (0.12, 1.15, 0.116),
                    (0.158, y, 0.015),
                    (x + w * 0.74, y, z),
                ],
                0.006,
                0.015,
            )
        m.part(9, 1, 5)
        if back:
            m.loft(
                [
                    (y - h + 0.018, x, z + d * 0.82, w * 0.62, 0.017),
                    (y - h + 0.039, x, z + d * 0.91, w * 0.81, 0.030),
                    (y - 0.024, x, z + d * 0.94, w * 0.82, 0.031),
                    (y - 0.006, x, z + d * 0.86, w * 0.70, 0.018),
                ],
                24,
                6,
                0.0025,
            )
        if tote:
            for sign in [-1, 1]:
                m.cord(
                    [
                        (x + sign * w * 0.54, y - h * 0.87, z - d * 0.8),
                        (x + sign * w * 0.55, y, z - d * 1.08),
                        (x + sign * w * 0.55, y + h * 0.84, z - d * 0.81),
                    ],
                    0.0025,
                    0.008,
                )
        m.part(3, 1, 4)
        m.cord(
            [
                (x + w * cos(a), y + h * 0.55, z - d * 0.94 - 0.006 * sin(a))
                for a in [pi * i / 18 for i in range(19)]
            ],
            0.0035,
        )
    elif group == "audio":
        if id == "headphones":
            m.part(7, 2, 4)
            m.cord(
                [(0.136 * cos(i * pi / 24), 1.654 + 0.158 * sin(i * pi / 24), 0.008) for i in range(25)],
                0.011,
                0.017,
            )
        for s in (-1, 1):
            m.part(7 if id == "headphones" else 8, 2, 4)
            m.ell(
                s * (0.128 if id == "headphones" else 0.111),
                1.652,
                0.002,
                0.023 if id == "headphones" else 0.009,
                0.049 if id == "headphones" else 0.011,
                0.038 if id == "headphones" else 0.011,
            )
            if id == "earbuds":
                m.cord([(s * 0.115, 1.651, -0.001), (s * 0.117, 1.629, -0.003)], 0.004)
            if id == "headphones":
                # Outer shells, cushions and fork hardware sit proud of the ear pad.
                m.part(3, 2, 3)
                m.ell(s * 0.145, 1.652, 0.002, 0.010, 0.041, 0.032, 6, 15)
                m.part(7, 2, 4)
                m.ell(s * 0.151, 1.651, 0.002, 0.007, 0.031, 0.024, 5, 12)
                for side in (-1, 1):
                    m.part(3, 2, 4)
                    m.cord(
                        [
                            (s * 0.135, 1.70, 0.008),
                            (s * 0.145, 1.689, 0.008 + side * 0.018),
                            (s * 0.146, 1.662, 0.006 + side * 0.030),
                        ],
                        0.0036,
                    )
    elif group == "neckwear":
        if id == "chain":
            for i in range(24 if not m.far else 8):
                n = 24 if not m.far else 8
                a = TAU * i / n
                x = 0.105 * cos(a)
                z = 0.108 * sin(a)
                y = 1.49 - 0.082 * max(0, -sin(a))
                m.part(8, 1, 4)
                m.cord(
                    [
                        (x + 0.007 * cos(t) * sin(a), y + 0.005 * sin(t), z - 0.007 * cos(t) * cos(a))
                        for t in [TAU * j / 8 for j in range(9)]
                    ],
                    0.0018,
                )
        else:
            m.part(6, 1, 5)
            m.loft(
                [
                    (1.326, 0, -0.124, 0.024, 0.012),
                    (1.40, 0, -0.084, 0.134, 0.067),
                    (1.473, 0, 0.008, 0.132, 0.139),
                    (1.509, 0, 0.009, 0.084, 0.098),
                ],
                36,
                15,
                0.007,
            )
    elif group == "wrist":
        m.part(8, 3, 4)
        for j in range(2):
            m.cord(
                [
                    (0.216 + 0.018 * cos(t), 0.854 + j * 0.009, 0.001 + 0.028 * sin(t))
                    for t in [TAU * i / 20 for i in range(21)]
                ],
                0.0025,
            )
    else:
        m.part(6, 2, 4)
        m.ell(0, 1.663, 0.130, 0.041, 0.032, 0.013)
        for j in range(5):
            m.cord(
                [
                    (-0.035 + j * 0.016, 1.684, 0.13),
                    (-0.030 + j * 0.016, 1.676, 0.147),
                    (-0.026 + j * 0.016, 1.632, 0.137),
                ],
                0.004,
            )


def sculpt_facial_hair(m, id):
    # Cross sections are drafted on a 100 mm cylinder. The runtime
    # replaces its radius with the selected face, retaining the relief.
    span, height, depth, drop = {
        "pencil": (.33, .0036, .0024, .0050),
        "moustache": (.37, .0067, .0048, .0075),
        "chevron": (.40, .0081, .0054, .0110),
        "goatee": (.32, .0048, .0038, .0065),
    }[id]

    def polar(angle, y, relief):
        radius = .100 + relief
        return sin(angle) * radius, y, -cos(angle) * radius

    def lock(u, v, angle, y, relief, width, thickness):
        # A short tapered bundle. Curved ribs break up the silhouette
        # while the shared hair dye supplies the colour of every strand.
        phi = TAU * u
        taper = .025 + .975 * sin(pi * v) ** .68
        return polar(angle + width * taper * cos(phi), y, relief + thickness * taper * sin(phi))

    for side in (-1, 1):

        def lobe(u, v):
            phi = side * TAU * u
            taper = .025 + .975 * sin(pi * v) ** .55
            angle = side * (.002 + span * v)
            y = 1.5998 + .0022 * sin(pi * v) - drop * v ** 1.4
            return polar(angle, y + .84 * height * taper * cos(phi),
                         .0008 + .73 * depth * taper * (1 + sin(phi)))

        m.surface(12, 10, lobe)
        count = 2 if m.far else 12
        for i in range(count):
            t = (i + .48) / count
            envelope = sin(pi * t) ** .58

            def whiskers(u, v):
                angle = side * (.002 + span * t + (.018 + .052 * t) * v)
                center = 1.6004 + .0022 * sin(pi * t) - drop * t ** 1.4
                y = center + height * envelope * (.67 - (1.70 + .14 * sin(21 * i)) * v)
                relief = .0011 + depth * envelope * (.55 + 1.15 * sin(pi * v))
                return lock(u, v, angle, y, relief, .7 * span / count,
                            .0013 * envelope)

            m.surface(4, 4, whiskers)

    if id == "goatee":
        def chin(u, v):
            phi = -TAU * u
            taper = .018 + .982 * sin(pi * v) ** .61
            width = .29 - .17 * v + .046 * sin(TAU * v)
            angle = width * taper * cos(phi)
            y = 1.542 + .031 * v + .006 * (angle / .24) ** 2
            return polar(angle, y, .0004 + .0027 * taper * (1 + sin(phi)))

        m.surface(12, 14, chin)
        # The two tapered wings follow the jaw up beside the mouth. Leave
        # clear skin under the lower lip on either side of the middle tuft.
        for side in (-1, 1):
            def wing(u, v):
                angle = side * (.295 + .022 * sin(pi * v) - .18 * v ** 1.4)
                y = 1.588 - .038 * v
                relief = .0012 + .0030 * sin(pi * v)
                width = .024 + .063 * v
                return lock(u, v, angle, y, relief, width, .0028)

            m.surface(12, 10, wing)
        count = 3 if m.far else 15
        for i in range(count):
            t = 2 * (i + .5) / count - 1

            def chin_locks(u, v):
                angle = t * (.16 + .11 * sin(pi * v) - .065 * v)
                top = 1.574 - .014 * abs(t) ** .8
                end = 1.540 + .012 * t * t + .0018 * sin(13 * i)
                y = top + (end - top) * v
                relief = .0011 + .0054 * sin(pi * v) ** .72
                return lock(u, v, angle, y, relief, .43 / count, .0016)

            m.surface(5, 5, chin_locks)


def detail(m, g, id):
    if g == "gloves":
        for s in (-1, 1):
            reg = 3 if s == 1 else 5
            m.part(6, reg, 1)
            m.loft(
                [
                    (0.803, s * 0.213, 0, 0.008, 0.009),
                    (0.819, s * 0.213, 0, 0.032, 0.031),
                    (0.859, s * 0.212, 0, 0.049, 0.037),
                    (0.90, s * 0.21, 0, 0.046, 0.04),
                    (0.936, s * 0.21, 0.001, 0.045, 0.043),
                ],
                22,
                10,
                0.0015,
            )
            m.ell(s * 0.175, 0.867, -0.017, 0.017, 0.034, 0.016, 6, 12)
            m.part(3, reg, 1)
            m.loft(
                [
                    (0.904, s * 0.21, 0, 0.047, 0.044),
                    (0.916, s * 0.21, 0, 0.048, 0.046),
                    (0.943, s * 0.21, 0, 0.046, 0.044),
                ],
                16,
                4,
            )
    elif g == "glasses":
        for s in (-1, 1):
            m.part(7, 2, 4)
            x = s * 0.047
            m.cord(
                [
                    (x + 0.042 * cos(t), 1.651 + 0.023 * sin(t), -0.115 + 0.009 * abs(cos(t)))
                    for t in [TAU * i / 24 for i in range(25)]
                ],
                0.0035,
            )
            m.cord([(s * 0.089, 1.657, -0.106), (s * 0.109, 1.66, -0.039), (s * 0.114, 1.652, 0.012)], 0.0028)
            if id == "shades":
                m.ell(x, 1.651, -0.111, 0.040, 0.022, 0.004, 6, 16)
        m.cord([(-0.011, 1.653, -0.110), (0, 1.660, -0.117), (0.011, 1.653, -0.110)], 0.003)
    elif g in ("earring", "hearing"):
        for s in (-1, 1):
            m.part(8 if g == "earring" else 7, 2, 4)
            if g == "earring":
                m.ell(s * 0.115, 1.63, 0.001, 0.007, 0.007, 0.007, 7, 12)
            else:
                m.cord(
                    [
                        (s * 0.116, 1.637, 0.020),
                        (s * 0.121, 1.649, 0.022),
                        (s * 0.118, 1.665, 0.01),
                        (s * 0.112, 1.662, -0.005),
                        (s * 0.112, 1.648, -0.009),
                    ],
                    0.004,
                )
    elif g == "forehead":
        m.part(6, 2)
        m.ell(0, 1.676, -0.11, 0.005, 0.007, 0.003, 7, 12)
    elif g == "nose":
        m.part(8, 2, 4)
        m.cord(
            [
                (0.014 + 0.006 * cos(t), 1.621 + 0.007 * sin(t), -0.129)
                for t in [TAU * i / 16 for i in range(17)]
            ],
            0.0015,
        )
    elif g == "lanyard":
        m.part(3, 1, 5)
        for s in (-1, 1):
            m.cord(
                [
                    (s * 0.076, 1.48, 0.029),
                    (s * 0.084, 1.447, -0.092),
                    (s * 0.054, 1.404, -0.148),
                    (0, 1.326, -0.168),
                ],
                0.0023,
                0.006,
            )
        m.part(11, 1, 3)
        base = len(m.points)
        for x, y in [(-0.025, 1.315), (0.025, 1.315), (0.025, 1.25), (-0.025, 1.25)]:
            m.points.append((x, y, -0.174))
            m.codes.append((11, 1, 3, 0))
        m.faces.append((base, base + 1, base + 2, base + 3))
    elif g == "scarf":
        m.part(6, 1, 1)
        m.loft(
            [
                (1.417, 0, 0, 0.124, 0.133),
                (1.446, 0, 0.007, 0.134, 0.142),
                (1.485, 0, 0.008, 0.132, 0.14),
                (1.519, 0, 0.006, 0.092, 0.096),
            ],
            30,
            12,
            0.006,
        )
        m.patch(
            [(-0.105, 1.46, -0.09), (-0.051, 1.456, -0.126), (-0.027, 1.186, -0.15), (-0.075, 1.174, -0.144)]
        )
        for i in range(8):
            m.cord([(-0.073 + i * 0.006, 1.181, -0.145), (-0.074 + i * 0.006, 1.158, -0.143)], 0.0018)
    elif g == "wrist":
        m.part(7 if id == "watch" else 8, 5, 4)
        m.cord(
            [
                (-0.212 + 0.045 * cos(t), 0.923, 0.003 + 0.045 * sin(t))
                for t in [TAU * i / 24 for i in range(25)]
            ],
            0.004 if id == "bangle" else 0.007,
            width=0.005 if id == "bangle" else 0.011,
        )
        if id == "watch":
            m.ell(-0.253, 0.924, 0, 0.009, 0.018, 0.017, 6, 14)
    else:
        m.part(1, 2)
        if id in ("pencil", "moustache", "chevron", "goatee"):
            sculpt_facial_hair(m, id)
            return
        if id in ("beard", "fullbeard"):
            for side in (-1, 1):
                def moustache(u, v):
                    a = TAU*u
                    width = .033
                    thickness = .007 * (.18+.82*sin(pi*v)**.65)
                    return (side*(.001+width*v), 1.605-.006*v*v+thickness*cos(a),
                            -.112+.011*v*v+thickness*.62*sin(a))
                m.surface(10, 10, moustache)
        if id in ("beard", "fullbeard", "stubble"):
            def jaw(u, v):
                a = (u-.5)*3.18
                cheek = abs(sin(a))
                upper = 1.574 + .060*cheek**2
                lower = 1.539 + .050*cheek**2
                if id == "fullbeard":
                    lower -= .020*(1-.5*cheek)
                y = lower+(upper-lower)*v
                volume = (.005 if id=="stubble" else .011)*sin(pi*v)
                radius = .079 + .014*v + volume
                depth = .086 + .019*v + volume
                return (sin(a)*radius, y, -.002-cos(a)*depth)
            m.surface(10, 44, jaw, False)
