"""Swept, closed hair shells. The scalp, curl masses and long layers share a surface."""

from math import sin, cos, pi, tau, sqrt, exp
from mathutils import Vector

CURLS = {
    "afro": (0.038, 15),
    "coily": (0.024, 17),
    "curly": (0.020, 11),
    "taper": (0.012, 12),
    "crop": (0.013, 10),
    "tips": (0.018, 13),
}
LAYERS = {"long": 0.200, "butterfly": 0.166, "wolf": 0.129, "bob": 0.078}


def clumps(style, far):
    points, faces, card_uv = [], [], {}
    curly = style in CURLS
    volume, frequency = CURLS.get(style, (0.009, 11))
    cols, rows = (26, 10) if far else (72, 22)
    centres = []
    if curly:
        for k in range(86 if style in ("afro", "coily") else 56):
            a = k * pi * (3 - sqrt(5))
            t = 2.15 * sqrt((k + 0.5) / (86 if style in ("afro", "coily") else 56))
            centres.append((sin(t) * cos(a), cos(t), sin(t) * sin(a)))
    for j in range(rows + 1):
        v = j / rows
        for i in range(cols):
            a = tau * i / cols
            # Forehead opens into temples and nape. Cubic easing keeps a
            # soft continuous transition from both banks of the centre part.
            front = max(0, -sin(a))
            edge = {
                "afro": 2.10 - 0.57 * front,
                "coily": 1.72 - 0.48 * front,
                "curly": 1.98 - 0.55 * front,
                "taper": 1.34 - 0.08 * front,
                "crop": 1.36 - 0.02 * front,
                "tips": 1.67 - 0.23 * front,
            }.get(style, 1.97 - 0.79 * front**3)
            t = 0.009 + edge * v
            axis = (sin(t) * cos(a), cos(t), sin(t) * sin(a))
            if curly:
                # Smooth overlapping curl fields in skull space; no disconnected
                # ribbons, intersecting beads or degenerate decimated ringlets.
                x, y, z = axis
                dot = max(x * cx + y * cy + z * cz for cx, cy, cz in centres)
                dome = exp(-max(0, 1 - dot) * (80 if style == "curly" else 105))
                r = (
                    volume
                    + 0.019 * dome
                    + 0.0025 * sin(2 * frequency * x + 2 * sin(frequency * z)) * sin(frequency * y)
                )
                rim = 0.005 * sin(9 * a + sin(a * 5)) * v**4
                pos = (x * (0.111 + r), 1.658 + y * (0.132 + r) + rim, 0.008 + z * (0.110 + r))
            else:
                # Joined fluted sections fan round the cheeks, lengthening at
                # the back. Highlights follow their changing surface normals.
                curtain = 1 - front**4
                strand = a * frequency + 2.2 * sin(3.7 * v + a) + 0.5 * sin(a * 3)
                ridge = 0.0055 * cos(strand) * sin(t) ** 1.3
                tail = max(0, (v - 0.48) / 0.52)
                drape = LAYERS[style] * curtain * tail**1.4
                t = min(t, 1.66)
                flare = 0.012 * sin(pi * tail) * curtain
                pos = (
                    cos(a) * sin(t) * (0.117 + ridge + flare),
                    1.659 + cos(t) * 0.134 - drape + 0.010 * cos(strand) * tail,
                    0.012 + sin(a) * sin(t) * (0.120 + ridge + flare),
                )
            points.append(pos)
    for j in range(rows):
        for i in range(cols):
            a = j * cols + i
            b = j * cols + (i + 1) % cols
            faces.append((a, b, b + cols, a + cols))
    faces.append(tuple(reversed(range(cols))))
    # Tuck the ends inward instead of capping a concave hairline with a flat polygon.
    for i in range(cols):
        x, y, z = points[rows * cols + i]
        points.append((x * 0.68, y + 0.013, 0.012 + (z - 0.012) * 0.68))
        a = rows * cols + i
        b = rows * cols + (i + 1) % cols
        faces.append((a, b, b + cols, a + cols))
    # Swept, elliptical locks give the silhouette a readable part and layered
    # ends. Their backs overlap the continuous base from root to tip.
    nlocks = (15 if curly else 11) if not far else (0 if curly else 7)
    for k in range(nlocks):
        a = tau * (k + 0.35) / nlocks
        front = max(0, -sin(a))
        if not curly and front > 0.81:
            continue
        if curly:
            edge = {
                "afro": 2.10 - 0.57 * front,
                "coily": 1.72 - 0.48 * front,
                "curly": 1.98 - 0.55 * front,
                "taper": 1.34 - 0.08 * front,
                "crop": 1.36 - 0.02 * front,
                "tips": 1.67 - 0.23 * front,
            }[style]
        start = len(points)
        steps, sides = (5, 5) if far else (10, 7)
        for j in range(steps + 1):
            u = j / steps
            if curly:
                b = a + 0.088 * sin(u * tau * 1.12 + k)
                t = edge - 0.30 + 0.32 * u + 0.065 * cos(u * tau * 1.12 + k)
                r = volume + 0.012 + 0.003 * sin(pi * u)
                centre = Vector(
                    (
                        (0.111 + r) * sin(t) * cos(b),
                        1.658 + (0.132 + r) * cos(t),
                        0.008 + (0.110 + r) * sin(t) * sin(b),
                    )
                )
                normal = Vector((cos(b) * sin(t), cos(t), sin(b) * sin(t)))
                w = 0.010 * (0.25 + 0.75 * sin(pi * (0.05 + 0.93 * u)) ** 0.62)
            else:
                b = a + 0.16 * sin(u * 5 + k * 2.7) * u + 0.08 * sin(a) * u
                t = min(1.66, 0.38 + 2.06 * u)
                fall = LAYERS[style] * (1 - front**4) * max(0, (u - 0.43) / 0.57) ** 1.35
                flare = 0.011 * sin(pi * u)
                centre = Vector(
                    (
                        (0.120 + flare) * sin(t) * cos(b),
                        1.659 + 0.139 * cos(t) - fall + 0.015 * cos(k) * u,
                        0.012 + (0.123 + flare) * sin(t) * sin(b),
                    )
                )
                normal = Vector((sin(t) * cos(b), cos(t), sin(t) * sin(b)))
                w = (0.024 + 0.004 * cos(k)) * (0.09 + 0.91 * sin(pi * (0.04 + 0.95 * u)) ** 0.65)
            tangent = Vector((-sin(b), 0, cos(b)))
            for i in range(sides):
                angle = tau * i / sides
                points.append(centre + w * cos(angle) * tangent + w * 0.52 * sin(angle) * normal)
                if j:
                    q = start + (j - 1) * sides + i
                    n = start + (j - 1) * sides + (i + 1) % sides
                    faces.append((q, n, n + sides, q + sides))
        faces.append(tuple(reversed(range(start, start + sides))))
        faces.append(tuple(range(start + steps * sides, start + (steps + 1) * sides)))
        if not far:
            # A two-column curved card at the edge of each lock carries three
            # tapering flyaways. UVs are two four-bit values in the textile byte.
            card_start = len(points)
            for row in range(5):
                v = row / 4
                center_row = start + (steps - 2) * sides
                root = Vector(points[center_row])
                tip = Vector(points[start + steps * sides])
                drift = tip - root
                center = tip + drift * (v - 0.6) + tangent * (0.005 * sin(pi * v))
                for col in range(2):
                    card_uv[len(points)] = 16 + round(14 * v) * 16 + 15 * col
                    points.append(center + tangent * ((col - 0.5) * 0.012))
                if row:
                    q = card_start + 2 * row
                    face = (q - 2, q - 1, q + 1, q)
                    edge1 = Vector(points[q - 1]) - Vector(points[q - 2])
                    edge2 = Vector(points[q]) - Vector(points[q - 2])
                    faces.append(face if edge1.cross(edge2).dot(normal) > 0 else tuple(reversed(face)))
    return points, faces, card_uv
