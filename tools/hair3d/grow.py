"""Grow every campus hairstyle as two-LOD, card-and-clump geometry in Godot bind space.

+Y up, -Z is the face. Units are metres. Each style is a scalp-fitted base shell, plus
  * curl ringlets and crossed coil cards for curly, coily, afro, taper, tips and crop,
  * plait, twist and loc tubes rooted on parted sections for the protective styles,
  * layered strand cards with tapered ends for straight and long cuts.
Cards carry a 4-bit card coordinate in the textile byte (16 + 16 * v + u). u 0..7 is a
strand card and u 8..15 a coil card; shaders/people_skin.gdshader cuts out the strands.
The distant level has no cards: clumps and tubes alone keep the silhouette.
"""

import json
import math
from math import sin, cos, pi, tau, sqrt, exp
from pathlib import Path

HERE = Path(__file__).resolve().parent
_SCALP = json.loads((HERE / "scalp.json").read_text())
TABLE, MEDIAN, NARROW = _SCALP["widest"], _SCALP["median"], _SCALP["narrowest"]
CENTER = (0.0, 1.655, 0.0)
SLOT_HAIR, SLOT_TIP = 1, 8
# Skin to hair blends (BodyMesh palette slots 39..42 carry 25, 47, 70 and 92 per cent dye).
FADE = (39, 40, 41, 42)


# ---------------------------------------------------------------- vectors
def add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def mul(a, k):
    return (a[0] * k, a[1] * k, a[2] * k)


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def norm(a):
    length = sqrt(dot(a, a))
    return mul(a, 1 / length) if length > 1e-9 else (0.0, 1.0, 0.0)


def lerp(a, b, k):
    return add(a, mul(sub(b, a), k))


def smooth(a, b, x):
    k = min(1.0, max(0.0, (x - a) / (b - a)))
    return k * k * (3 - 2 * k)


def hash1(n):
    return (sin(n * 12.9898 + 4.1414) * 43758.5453) % 1.0


def direction(t, p):
    return (sin(t) * cos(p), cos(t), sin(t) * sin(p))


TIGHT = [False]


def scalp(t, p):
    """Measured skull radius from CENTER (bilinear in the 5 x 7.5 degree table)."""
    t = min(max(t, 0.0), pi)
    fj = t / math.radians(5)
    j = min(int(fj), len(TABLE) - 2)
    kj = fj - j
    fi = (p % tau) / tau * len(TABLE[0])
    i = int(fi) % len(TABLE[0])
    ki = fi - int(fi)
    i2 = (i + 1) % len(TABLE[0])
    def at(table):
        top = table[j][i] * (1 - ki) + table[j][i2] * ki
        bottom = table[j + 1][i] * (1 - ki) + table[j + 1][i2] * ki
        return top * (1 - kj) + bottom * kj

    front = max(0.0, -sin(p))
    low = smooth(0.85, 1.25, t) * (0.4 + 0.6 * front) + smooth(1.6, 2.0, t) * (1 - front)
    r = at(TABLE) * (1 - min(1.0, low)) + at(MEDIAN) * min(1.0, low)
    if TIGHT[0]:
        # Skin-tight cuts hug the narrowest face below the crown so no edge stands off the temples.
        k = smooth(0.6, 1.0, t)
        r = r * (1 - k) + at(MEDIAN) * k
    return r


def on_head(t, p, offset):
    return add(CENTER, mul(direction(t, p), scalp(t, p) + offset))


def angles(point):
    d = norm(sub(point, CENTER))
    return math.acos(max(-1, min(1, d[1]))), math.atan2(d[2], d[0])


def outside_body(p, margin=0.012):
    """Keep falling hair outside the neck and the shoulders and back."""
    x, y, z = p
    if y < 1.60:
        # Neck, slightly behind the head centre.
        r = 0.066 + margin
        dx, dz = x, z - 0.01
        d = sqrt(dx * dx + dz * dz)
        if d < r:
            k = r / max(d, 1e-6)
            x, z = dx * k, 0.01 + dz * k
    if y < 1.475:
        # Shoulder girdle and upper back as an ellipse that widens below the collar.
        wide = 0.105 + 0.11 * smooth(1.475, 1.40, y)
        deep = 0.085 + 0.035 * smooth(1.475, 1.36, y)
        ex, ez = x / (wide + margin), (z - 0.005) / (deep + margin)
        d = sqrt(ex * ex + ez * ez)
        if d < 1:
            x, z = x / d, 0.005 + (z - 0.005) / d
    return (x, y, z)


# ---------------------------------------------------------------- mesh
class Mesh:
    def __init__(self, far):
        self.far = far
        self.points, self.codes, self.normals, self.tris = [], [], [], []

    def vert(self, p, slot=SLOT_HAIR, card=0, normal=None):
        self.points.append(tuple(p))
        self.codes.append((slot, card))
        self.normals.append(normal)
        return len(self.points) - 1

    def tri(self, a, b, c, inside):
        """Wind so the normal points away from the inside reference point."""
        pa, pb, pc = self.points[a], self.points[b], self.points[c]
        n = cross(sub(pb, pa), sub(pc, pa))
        centre = mul(add(add(pa, pb), pc), 1 / 3)
        if dot(n, sub(centre, inside)) < 0:
            b, c = c, b
        self.tris.append((a, b, c))

    def quad(self, a, b, c, d, inside):
        self.tri(a, b, c, inside)
        self.tri(a, c, d, inside)

    def card_quad(self, a, b, c, d, back):
        """Both faces of a card. back maps a front vertex to its back copy."""
        for (x, y, z) in ((a, b, c), (a, c, d)):
            self.tris.append((x, y, z))
            self.tris.append((back[x], back[z], back[y]))

    def finish(self):
        """Area weighted smooth normals where no card normal was set."""
        acc = [(0.0, 0.0, 0.0)] * len(self.points)
        for a, b, c in self.tris:
            n = cross(sub(self.points[b], self.points[a]), sub(self.points[c], self.points[a]))
            for v in (a, b, c):
                acc[v] = add(acc[v], n)
        self.normals = [norm(n) if n is not None else norm(acc[i]) for i, n in enumerate(self.normals)]
        return self


# ---------------------------------------------------------------- building blocks
def shell(m, edge, volume, rows, cols, fade_rows=2, part=None, ridge=None, tip_slot=None, side_fade=None, slot_fn=None, tuck=0.0):
    """Scalp-fitted cap from the crown to the hairline edge(phi).

    volume(t, phi, v) is the height above the skull; v runs 0 at the crown to 1 at the hairline.
    The last fade_rows blend from hair into skin for a soft hairline. part(phi, v) marks a parting.
    side_fade(phi, v) > 0 replaces hair by graded skin blends (fades and tapers)."""
    first = len(m.points)
    t0 = 0.05
    for j in range(rows + 1):
        v = j / rows
        for i in range(cols):
            p = tau * i / cols
            t = t0 + v * (edge(p) - t0)
            h = volume(t, p, v)
            if ridge:
                h += ridge(t, p, v)
            if j == rows:
                # The edge dips under the skin, so on narrower faces it never stands off the temple.
                h -= tuck
            slot = SLOT_HAIR
            from_edge = rows - j
            if from_edge < fade_rows:
                slot = FADE[min(3, 1 + 2 * from_edge)] if fade_rows > 1 else FADE[1]
            if side_fade:
                f = side_fade(p, v)
                if f > 0.05:
                    slot = FADE[max(0, min(3, int(4 * (1 - f))))]
            if part and part(p, v):
                slot = FADE[0] if side_fade else FADE[2]
            if tip_slot and tip_slot(t, p, v):
                slot = SLOT_TIP
            if slot_fn:
                slot = slot_fn(t, p, v, slot)
            m.vert(on_head(t, p, 0.0012 + h), slot)
    pole = m.vert(on_head(0.0, 0.0, 0.0012 + volume(0.0, 0.0, 0.0) + (ridge(0.0, 0.0, 0.0) if ridge else 0)))
    for i in range(cols):
        m.tri(pole, first + i, first + (i + 1) % cols, CENTER)
    for j in range(rows):
        for i in range(cols):
            a = first + j * cols + i
            b = first + j * cols + (i + 1) % cols
            m.quad(a, b, b + cols, a + cols, CENTER)
    return first


def tube(m, path, radius, sides, inside_axis=True, slot_at=None, lobes=0, twist=0.0, lumpy=0.0, seed=0, code=0):
    """A swept tube with optional lobed cross-section (plaits, twists) and lumps (locs)."""
    first = len(m.points)
    n = len(path)
    frames = []
    for k in range(n):
        tangent = norm(sub(path[min(k + 1, n - 1)], path[max(k - 1, 0)]))
        ref = (0.0, 0.0, 1.0) if abs(tangent[2]) < 0.9 else (1.0, 0.0, 0.0)
        side = norm(cross(tangent, ref))
        up = cross(side, tangent)
        frames.append((side, up))
    for k in range(n):
        v = k / (n - 1)
        side, up = frames[k]
        r = radius(v)
        for i in range(sides):
            a = tau * i / sides + twist * v
            rr = r
            if lobes:
                rr *= 1 + 0.30 * cos(lobes * (tau * i / sides) - twist * v * 2)
            if lumpy:
                rr *= 1 + lumpy * sin(v * 23 + seed * 3.1 + i * 1.7) * sin(v * 9 + seed)
            offset = add(mul(side, rr * cos(a)), mul(up, rr * sin(a)))
            m.vert(add(path[k], offset), slot_at(v) if slot_at else SLOT_HAIR, code)
    for k in range(n - 1):
        for i in range(sides):
            a = first + k * sides + i
            b = first + k * sides + (i + 1) % sides
            m.quad(a, b, b + sides, a + sides, path[k])
    # Close both ends with a small fan.
    for end, k in ((0, 0), (1, n - 1)):
        tip_dir = norm(sub(path[k], path[k - 1 if k else 1])) if n > 1 else (0, -1, 0)
        cap = m.vert(add(path[k], mul(tip_dir, radius(end) * 0.5)), slot_at(end) if slot_at else SLOT_HAIR, code)
        for i in range(sides):
            a = first + k * sides + i
            b = first + k * sides + (i + 1) % sides
            m.tri(a, b, cap, path[k])
    return first


def card(m, path, width, ucodes, outward_ref=CENTER, slot_at=None, flat=None):
    """A double-sided card strip along path. width(v) and the side vector follow the
    surface: side = tangent x outward. ucodes: column u codes (0..7 strand, 8..15 coil)."""
    n = len(path)
    cols = len(ucodes)
    front = []
    for k in range(n):
        v = k / (n - 1)
        tangent = norm(sub(path[min(k + 1, n - 1)], path[max(k - 1, 0)]))
        out = norm(sub(path[k], outward_ref)) if flat is None else flat
        side = norm(cross(tangent, out))
        w = width(v)
        row = []
        for c, u in enumerate(ucodes):
            s = (c / (cols - 1) - 0.5) * w
            # A slight curl across the card so it never reads as a flat plane edge-on.
            bow = 0.18 * w * (abs(c / (cols - 1) - 0.5) * 2) ** 2
            p = add(add(path[k], mul(side, s)), mul(out, -bow))
            code = 16 + 16 * round(14 * v) + u
            normal = norm(add(mul(out, 0.75), mul(norm(sub(p, CENTER)), 0.25)))
            row.append(m.vert(p, slot_at(v) if slot_at else SLOT_HAIR, code, normal))
        front.append(row)
    back = {}
    for row in front:
        for idx in row:
            p = m.points[idx]
            slot, code = m.codes[idx]
            back[idx] = m.vert(p, slot, code, m.normals[idx])
    for k in range(n - 1):
        for c in range(cols - 1):
            a, b = front[k][c], front[k][c + 1]
            d, e = front[k + 1][c], front[k + 1][c + 1]
            # Orient the front face along the outward side.
            pa, pb, pd = m.points[a], m.points[b], m.points[d]
            nrm = cross(sub(pb, pa), sub(pd, pa))
            if dot(nrm, sub(pa, outward_ref)) < 0:
                m.card_quad(a, b, e, d, back)
            else:
                m.card_quad(a, d, e, b, back)


def helix(m, root, axis, length, coil, thick, turns, seed, sides=4, segs=10, slot_at=None):
    """A springy ringlet: a tube on a helix round axis, tapering to a soft tip."""
    axis = norm(axis)
    ref = (0.0, 1.0, 0.0) if abs(axis[1]) < 0.9 else (1.0, 0.0, 0.0)
    u = norm(cross(axis, ref))
    w = cross(axis, u)
    phase = seed * 2.4
    path = []
    for k in range(segs + 1):
        v = k / segs
        a = phase + tau * turns * v
        r = coil * (0.55 + 0.45 * smooth(0, 0.35, v))
        path.append(add(add(root, mul(axis, length * v)), add(mul(u, r * cos(a)), mul(w, r * sin(a)))))
    tube(m, path, lambda v: thick * (1 - 0.55 * v ** 1.6), sides, slot_at=slot_at)


# ---------------------------------------------------------------- hairlines
def hairline(front_t, side_t, back_t, ear_notch=0.0):
    """Edge theta by azimuth: forehead, temples/ears and nape, with an optional notch over the ear."""

    def edge(p):
        f = max(0.0, -sin(p))  # 1 at the face
        b = max(0.0, sin(p))  # 1 at the nape
        s = abs(cos(p))
        # A natural forehead: the hairline sits well above the brows.
        e = side_t + (front_t - 0.07 - side_t) * f ** 0.75 + (back_t - side_t) * b ** 1.4
        if ear_notch:
            e -= ear_notch * exp(-((s - 1) / 0.08) ** 2) * (1 - b) * (1 - f)
        return e

    return edge


def golden(count, t_max, t_min=0.0, jitter=0.0, seed=1):
    """Even points over a cap of the sphere (theta below t_max)."""
    pts = []
    c0, c1 = cos(t_min), cos(t_max)
    for k in range(count):
        z = c0 + (c1 - c0) * (k + 0.5) / count
        t = math.acos(z) + jitter * (hash1(k * 7 + seed) - 0.5)
        p = k * pi * (3 - sqrt(5)) + jitter * (hash1(k * 3 + seed) - 0.5)
        pts.append((t, p))
    return pts


# ---------------------------------------------------------------- curl family
CURL = {
    # vol: outer height over the skull, top: extra crown height, clumps: (count, length, radius),
    # puffs: rounded coil masses (count, size), cards: crossed coil cards at the outline
    "afro": dict(vol=0.066, top=0.010, clumps=(0, 0, 0), puffs=(80, 0.031), cards=46, edge=(0.98, 1.62, 2.12), card_len=0.034),
    "coily": dict(vol=0.032, top=0.010, clumps=(0, 0, 0), puffs=(54, 0.0150), cards=34, edge=(1.00, 1.56, 2.04), card_len=0.026),
    "curly": dict(vol=0.024, top=0.008, clumps=(65, 0.047, 0.0115), puffs=(0, 0), cards=16, edge=(0.98, 1.60, 2.12), card_len=0.030),
    "tips": dict(vol=0.018, top=0.012, clumps=(0, 0, 0), puffs=(40, 0.0125), cards=26, edge=(1.00, 1.50, 1.98), card_len=0.024),
    "taper": dict(vol=0.016, top=0.012, clumps=(0, 0, 0), puffs=(36, 0.0120), cards=26, edge=(1.00, 1.55, 2.02), card_len=0.022),
    "crop": dict(vol=0.012, top=0.008, clumps=(0, 0, 0), puffs=(0, 0), cards=0, edge=(1.02, 1.50, 1.98), card_len=0.030),
}


def clump(m, root, down, out, length, radius, k, sides=5, segs=6, slot_at=None):
    """A ringlet clump: a fat tube that leaves the head, falls along it and curls back under."""
    side = norm(cross(down, out))
    turn = 0.9 + 0.6 * hash1(k * 5)
    twist = 0.35 * (hash1(k * 11) - 0.5)
    path = []
    for s in range(segs + 1):
        v = s / segs
        a = turn * pi * v
        # A circle of radius rr in the down/out plane, so the end turns back in toward the head.
        rr = length / (turn * pi)
        q = add(root, add(mul(down, rr * sin(a)), mul(out, rr * (1 - cos(a)) * 0.55 + radius * 0.5)))
        q = add(q, mul(side, twist * length * v))
        path.append(q)
    tube(m, path, lambda v: radius * (0.80 + 0.35 * sin(pi * min(1.0, v * 1.2))) * (1 - 0.55 * v ** 2), sides,
         slot_at=slot_at)


def puff(m, centre, out, size, k, far=False, slot_at=None):
    """A rounded mass of tight coils, flattened against the head and lumpy at its edge."""
    rows, cols = (2, 4) if far else (3, 6)
    out = norm(out)
    u1 = norm(cross(out, (0.0, 1.0, 0.0) if abs(out[1]) < 0.9 else (1.0, 0.0, 0.0)))
    u2 = cross(out, u1)
    first = len(m.points)
    for j in range(rows + 1):
        v = j / rows
        a = pi * (0.02 + 0.96 * v)
        for i in range(cols):
            b = tau * i / cols + k
            bump = 1 + (0 if far else 0.22 * sin(3 * b + k) * sin(a))
            r = size * sin(a) * bump
            h = size * 0.72 * cos(a)
            q = add(centre, add(mul(out, h), add(mul(u1, r * cos(b)), mul(u2, r * sin(b)))))
            soft = norm(add(mul(norm(sub(q, centre)), 0.5), mul(norm(sub(q, CENTER)), 0.5)))
            m.vert(q, slot_at(v) if slot_at else SLOT_HAIR, 0, soft)
    for j in range(rows):
        for i in range(cols):
            a_ = first + j * cols + i
            b_ = first + j * cols + (i + 1) % cols
            m.quad(a_, b_, b_ + cols, a_ + cols, centre)
    for end, j in ((0, 0), (1, rows)):
        cap = m.vert(add(centre, mul(out, size * 0.72 * (1 if end == 0 else -1))), slot_at(end) if slot_at else SLOT_HAIR)
        for i in range(cols):
            a_ = first + j * cols + i
            b_ = first + j * cols + (i + 1) % cols
            m.tri(a_, b_, cap, centre)


def curls(m, id):
    c = CURL[id]
    far = m.far
    edge = hairline(*c["edge"], ear_notch=0.10)
    taper = id in ("taper", "tips", "crop")

    full = id in ("curly", "afro")
    if full:
        # Match the broad temple and lower nape of the original cuts.
        rim, fringe = (2.10, 0.71) if id == "afro" else (1.98, 0.63)
        def edge(p):
            return rim - fringe * max(0.0, -sin(p))

    def roots(count, jitter, seed):
        points = golden(count if full else count * 2, region, 0.0, jitter, seed)
        if full:
            # Equal solid-angle spacing all the way down to each azimuth's rim.
            return [(math.acos(1 - (k + 0.5) / count * (1 - cos(edge(p) - 0.07))), p)
                    for k, (_, p) in enumerate(points)]
        return points

    def top_weight(t, p):
        # Tapered cuts keep their length on top and close in at the sides and nape.
        if taper:
            return 1 - smooth(0.60, 1.15, t)
        back = max(0.0, sin(p))
        return 1 - 0.28 * smooth(1.0, 2.0, t) * (1 - 0.5 * back)

    def height(t, p):
        if full:
            extra = 0.045 if id == "afro" else 0.030
            radii = (0.111 + extra, 0.132 + extra, 0.110 + extra)
            radius = 1 / sqrt(sum((d / r) ** 2 for d, r in zip(direction(t, p), radii)))
            lobes = sin(13 * t + 2 * cos(5 * p)) * sin(6 * p) * sin(t)
            return radius + 0.005 * lobes - scalp(t, p)
        h = c["vol"] * top_weight(t, p) + c["top"] * (1 - smooth(0.0, 0.9, t))
        return max(h, 0.003) if taper else h

    def volume(t, p, v):
        # The base sits inside the curl masses and slopes to a soft, uneven hairline.
        if full:
            return height(t, p) * (1 - 0.88 * smooth(0.89, 1.0, v))
        fall = 1 - smooth(0.70, 1.0, v) * 0.95
        ragged = 1 + 0.25 * sin(p * 9 + 2 * sin(p * 4))
        return max(0.0, height(t, p) * 0.62 * fall * ragged)

    def side_fade(p, v):
        side = abs(cos(p)) + max(0.0, sin(p))
        return smooth(0.50, 0.97, v) * min(1.0, side)

    def tip(t, p, v):
        return False

    rows, cols = (7, 18) if far else ((10, 28) if id == "curly" else (12, 32))
    shell(m, edge, volume, rows, cols, fade_rows=0 if full else (1 if far else 3), side_fade=side_fade if taper else None, tip_slot=tip)
    tips_slot = (lambda v: SLOT_TIP if v > 0.5 else SLOT_HAIR) if id == "tips" else None

    if id == "crop":
        crop(m, edge, volume)
        return
    region = 1.0 if taper else 2.2
    # Coil masses: rounded puffs that overlap into a cloud with a broken outline.
    count, size = c["puffs"]
    if count:
        n = 16 if far else count
        for k, (t, p) in enumerate(roots(n, 0.18, 5 + len(id))):
            if n <= 0:
                break
            e = edge(p)
            if t > e - 0.06:
                continue
            n -= 1
            h = volume(t, p, t/e) if full else height(t, p) * (1 - 0.55 * smooth(e - 0.35, e, t))
            scale = (1.25 if far else 1.0) * (0.8 + 0.4 * hash1(k * 3))
            centre = on_head(t, p, 0.0012 + max(0.004, h - size * (0.12 if full else 0.55) * scale))
            puff(m, centre, sub(centre, CENTER), size * scale * (0.75 + 0.25 * h / max(c["vol"], 1e-3)), k, far, tips_slot)
    # Ringlets: C-shaped clumps lying along the head, falling and curling back under.
    count, length, radius = c["clumps"]
    if count:
        n = 18 if far else count
        for k, (t, p) in enumerate(roots(n, 0.2, 13)):
            if n <= 0:
                break
            e = edge(p)
            if t > e - 0.05:
                continue
            n -= 1
            root = on_head(t, p, volume(t, p, t/e) - 0.002 if full else 0.0012 + height(t, p) * 0.55)
            out = norm(sub(root, CENTER))
            gravity = (0.0, -1.0, 0.0)
            down = sub(gravity, mul(out, dot(gravity, out)))
            if sqrt(dot(down, down)) < 0.2:
                down = norm(add(down, (0.3 * cos(k * 2.4), 0.0, 0.3 * sin(k * 2.4))))
            down = norm(down)
            scale = 0.8 + 0.4 * hash1(k * 7)
            clump(m, root, down, out, length * scale * (1.3 if far else 1.0), radius * (1.3 if far else 1.0) * scale, k,
                  sides=4 if far else 5, segs=3 if far else 6)
    if id == "curly":
        # Ringlets spill over the front hairline so it never reads as a band.
        for k in range(5 if far else 9):
            p = -pi / 2 + (k / (4 if far else 8) - 0.5) * 2.0
            t = edge(p) - 0.10
            root = on_head(t, p, volume(t, p, t/edge(p)) - 0.003)
            out = norm(sub(root, CENTER))
            down = norm(sub((0.0, -1.0, -0.15), mul(out, dot((0.0, -1.0, -0.15), out))))
            clump(m, root, down, out, 0.034 * (0.8 + 0.4 * hash1(k * 3)), 0.0075 * (1.3 if far else 1.0), k + 50,
                  sides=4 if far else 5, segs=3 if far else 6)
    if far:
        return
    # Crossed coil cards along the outline and hairline turn the edge into loops.
    for k, (t, p) in enumerate(golden(c["cards"], region if taper else region + 0.1, 0.05, 0.3, 3)):
        e = edge(p)
        if t > e - (0.16 if taper else 0.08):
            continue
        h = height(t, p)
        root = on_head(t, p, volume(t, p, t/e) - 0.006 if full else 0.0012 + h * 0.6)
        out = norm(sub(root, CENTER))
        near_edge = smooth(e - 0.40, e - 0.05, t)
        axis = norm(add(out, (0.0, -0.35, 0.0)))
        length = c["card_len"] * (0.8 + 0.4 * hash1(k * 13)) * (1 - 0.4 * near_edge)
        tangent = norm(cross(out, (0.0, 1.0, 0.0))) if abs(out[1]) < 0.95 else (1.0, 0.0, 0.0)
        for turn in (0, 1):
            ang = 0.6 + turn * pi / 2 + k
            flat = norm(cross(axis, add(mul(tangent, cos(ang)), mul(cross(axis, tangent), sin(ang)))))
            path = [add(root, mul(axis, length * s)) for s in (0, 0.5, 1)]
            card(m, path, lambda v: 0.026 * (1 - 0.2 * v), (8, 15), slot_at=tips_slot, flat=flat)


def crop(m, edge, volume):
    """Choppy textured crop: flat chunky pieces brushed forward, a broken fringe on the brow."""
    far = m.far
    for k, (t, p) in enumerate(golden(12 if far else 30, 1.05, 0.0, 0.15, 5)):
        if t > edge(p) - 0.10:
            continue
        root = on_head(t, p, 0.0012 + volume(t, p, 0.2))
        out = norm(sub(root, CENTER))
        fwd = norm((0.35 * sin(k * 1.9), -0.25, -1.0))
        fwd = norm(sub(fwd, mul(out, dot(fwd, out))))
        length = 0.034 + 0.02 * hash1(k * 5)
        path = []
        for s in range(4):
            v = s / 3
            q = add(root, mul(fwd, length * v))
            tt, pp = angles(q)
            path.append(on_head(tt, pp, 0.0012 + volume(tt, pp, 0.2) + 0.007 * sin(pi * min(1, v * 1.3)) + 0.003))
        tube(m, path, lambda v: 0.0085 * (1 - 0.75 * v), 3 if far else 4)
    if far:
        return
    for k in range(16):
        p = -pi / 2 + (k / 15 - 0.5) * 1.5
        t = 0.62 + 0.12 * hash1(k * 3)
        root = on_head(t, p, 0.0012 + volume(t, p, 0.3))
        out = norm(sub(root, CENTER))
        tip_ = on_head(1.06 + 0.12 * hash1(k), p + 0.10 * sin(k * 2.3), 0.003)
        mid = add(lerp(root, tip_, 0.5), mul(out, 0.008))
        card(m, [root, mid, tip_], lambda v: 0.034 * (1 - 0.3 * v), (0, 3, 7))


# ---------------------------------------------------------------- protective styles
def parted_roots(rows, per_row, t_front, t_back, spread=1.25, offset=0.0):
    """Box sections: rows from the forehead to the nape, staggered like brick work."""
    roots = []
    for r in range(rows):
        v = (r + 0.5) / rows
        t_mid = t_front + (t_back - t_front) * v
        n = per_row + (r % 2)
        for k in range(n):
            s = ((k + 0.5) / n - 0.5) * 2
            # Rows run across the head in a crown-centred grid: x from the side angle.
            p_side = s * spread * (0.75 + 0.5 * sin(pi * v))
            roots.append((r, k, t_mid, p_side + offset))
    return roots


def section_point(t_mid, across, lift):
    """Crown-grid coordinates: t_mid runs front (small) to back over the top, across is left/right."""
    # Build in the head's sagittal frame, then tilt sideways.
    a = t_mid - pi / 2  # -pi/2 face .. +pi/2 nape
    d = (0.0, cos(a), sin(a))
    d = (sin(across), d[1] * cos(across), d[2] * cos(across))
    t = math.acos(max(-1, min(1, d[1])))
    p = math.atan2(d[2], d[0])
    return on_head(t, p, lift)


def parts(t, p, rows, per, far, t_front=0.66, t_back=2.50, spread=1.10):
    """Slot on the scalp: hair-tinted inside a section, skin-coloured on its partings."""
    if far:
        return FADE[3]
    d = direction(t, p)
    a = math.atan2(d[2], d[1])
    across = math.asin(max(-1.0, min(1.0, d[0])))
    t_mid = a + pi / 2
    row_f = (t_mid - t_front) / (t_back - t_front) * rows
    if row_f < 0 or row_f > rows:
        return FADE[3]
    r = int(row_f)
    v = (r + 0.5) / rows
    n = per + (r % 2)
    col_f = (across / (spread * (0.75 + 0.5 * sin(pi * v))) / 2 + 0.5) * n
    if abs(row_f - round(row_f)) < 0.09 or abs(col_f - round(col_f)) < 0.07:
        return FADE[0]
    return FADE[3]


TEXTURE = {"boxbraids": 1, "knotless": 1, "braids": 1, "twists": 2, "locs": 3, "cornrows": 4}


def protective(m, id):
    far = m.far
    if id == "cornrows":
        cornrows(m)
        return
    params = {
        "boxbraids": dict(rows=6, per=5, r=0.0058, length=0.30, sides=4, segs=10),
        "knotless": dict(rows=6, per=5, r=0.0050, length=0.38, sides=4, segs=10),
        "braids": dict(rows=5, per=5, r=0.0068, length=0.20, sides=5, segs=9),
        "twists": dict(rows=6, per=5, r=0.0066, length=0.15, sides=4, segs=8),
        "locs": dict(rows=5, per=5, r=0.0080, length=0.22, sides=5, segs=9),
    }[id]
    rows, per = params["rows"], params["per"]
    if far:
        rows, per = 4, 3
    segs = 5 if far else params["segs"]
    sides = 3 if far else params["sides"]
    code = 0 if far else TEXTURE[id]
    # New growth tints the scalp under the sections; skin-coloured parts mark the grid.
    edge = hairline(1.0, 1.52, 2.02, ear_notch=0.12)
    shell(m, edge, lambda t, p, v: 0.0006, 5 if far else 15, 16 if far else 30, fade_rows=1,
          slot_fn=lambda t, p, v, slot: slot if v > 0.97 else parts(t, p, rows, per, far))
    for n, (r, k, t_mid, across) in enumerate(parted_roots(rows, per, 0.66, 2.50, spread=1.10)):
        start = section_point(t_mid, across, 0.0)
        t0, p0 = angles(start)
        # Front sections sweep back and to the side so the face stays clear.
        side = 1.0 if cos(p0) >= 0 else -1.0
        front = max(0.0, -sin(p0))
        p_drop = p0 + side * (0.25 + 0.9 * front) * (1 if sin(p0) < 0.3 else 0.3)
        if max(0.0, -sin(p_drop)) > 0.35:
            p_drop = -pi / 2 + side * (pi / 2 - 0.36)
        t_drop = 1.70 + 0.06 * hash1(n)
        layer = 0.0005 * (rows - r)  # front rows lie over the back rows
        length = params["length"] * (0.88 + 0.24 * hash1(n * 7))
        if id == "knotless":
            length *= 0.9 + 0.2 * (r / max(1, rows - 1))
        lie = max(2, round(segs * 0.45))
        path = []
        for s_ in range(lie + 1):
            v = s_ / lie
            t = t0 + (t_drop - t0) * v
            p = p0 + (p_drop - p0) * v
            path.append(on_head(t, p, params["r"] * 0.65 + layer + 0.0005))
        top = path[-1]
        hang = segs - lie
        for s_ in range(1, hang + 1):
            v = s_ / hang
            q = add(top, (0.0, -length * v, 0.0))
            horizontal = norm((top[0], 0.0, top[2] - 0.01))
            q = add(q, mul(horizontal, 0.010 * sin(pi * v) + 0.006 * (n % 3) * v))
            path.append(outside_body(q, params["r"] + 0.004))
        if id == "locs":
            tube(m, path, lambda v: params["r"] * (1 - 0.12 * v), sides, lumpy=0.0 if far else 0.10, seed=n, code=code)
        else:
            def radius(v, knot=id == "knotless", base=params["r"]):
                r_ = base * (1 - 0.28 * v)
                if knot:
                    r_ *= 0.55 + 0.45 * smooth(0.0, 0.10, v)
                return r_
            tube(m, path, radius, sides, code=code)


def cornrows(m):
    far = m.far
    rows = 6 if far else 11
    sides = 4 if far else 5
    segs = 8 if far else 16
    for r in range(rows):
        across = ((r + 0.5) / rows - 0.5) * 2.1
        path = []
        for s in range(segs + 1):
            v = s / segs
            t_mid = 0.62 + v * 2.0
            path.append(section_point(t_mid, across * (1 - 0.30 * v ** 2), 0.0058))
        tail = path[-1]
        for s in range(1, 3 if far else 4):
            path.append(outside_body(add(tail, (0.0, -0.020 * s, 0.008 * s)), 0.008))
        tube(m, path, lambda v: 0.0068 * (1 - 0.30 * v), sides, code=0 if far else 4)
    edge = hairline(0.95, 1.50, 2.05)
    shell(m, edge, lambda t, p, v: 0.0005, 3 if far else 6, 12 if far else 28, fade_rows=0,
          side_fade=lambda p, v: 1.0)


# ---------------------------------------------------------------- short and close cuts
def close_cut(m, id):
    far = m.far
    edge = hairline(1.00, 1.43, 2.05, ear_notch=0.06)
    top = {"buzz": 0.0025, "designbuzz": 0.0025, "waves": 0.0045, "fade": 0.007, "undercut": 0.016, "short": 0.016, "pixie": 0.014}[id]

    def volume(t, p, v):
        h = top * (1 - 0.5 * smooth(0.5, 1.0, v))
        if id in ("fade", "undercut"):
            h *= 1 - 0.85 * smooth(0.95, 1.30, t) * (abs(cos(p)) + max(0.0, sin(p)))
            h = max(h, 0.0035)  # a faded shell still clears wider skulls instead of breaking into patches
        return h

    def ridge(t, p, v):
        if far:
            return 0.0
        if id == "waves":
            # Concentric 360 waves rippling out from the crown with a slight spiral.
            phase = t * 26 + 1.2 * sin(p * 2 + t * 3)
            return 0.0024 * (abs(sin(phase)) - 0.5)
        if id in ("short", "pixie", "undercut"):
            return 0.0018 * sin(p * 18 + t * 6) * smooth(0.2, 0.6, v)
        return 0.0

    def side_fade(p, v):
        side = min(1.0, abs(cos(p)) + max(0.0, sin(p)))
        if id == "fade":
            return smooth(0.45, 1.0, v) * side
        if id == "undercut":
            return smooth(0.55, 0.75, v) * side * 0.85
        if id in ("buzz", "designbuzz"):
            return 0.15 + 0.6 * smooth(0.65, 1.0, v)
        if id == "waves":
            return 0.2 * smooth(0.8, 1.0, v)
        return 0.0

    def part(p, v):
        # Etched line above the right ear on the design buzz.
        if id != "designbuzz":
            return False
        return abs(sin(p) + 0.25 * (v - 0.5)) < 0.16 and 0.40 < v < 0.70

    rows, cols = (6, 16) if far else (32 if id == "waves" else 16, 48 if id == "waves" else 36)
    TIGHT[0] = id in ("buzz", "designbuzz", "waves", "fade")
    shell(m, edge, volume, rows, cols, fade_rows=1 if far else 2, ridge=ridge, side_fade=side_fade, part=part,
          tuck=0.007)
    TIGHT[0] = False
    if far:
        return
    if id in ("short", "pixie", "undercut"):
        # Textured top: short strand cards brushed forward (short, pixie) or back (undercut).
        count = 34 if id != "undercut" else 30
        for k, (t, p) in enumerate(golden(count, 0.72 if id == "undercut" else 1.0, 0.05, 0.2, 9)):
            root = on_head(t, p, 0.0012 + volume(t, p, 0.2) * 0.6)
            out = norm(sub(root, CENTER))
            if id == "undercut":
                flow = (0.0, -0.2, 1.0)
            elif id == "pixie":
                flow = (0.7 * (1 if hash1(k) > 0.3 else -0.3), -0.3, -1.0)
            else:
                flow = (0.2 * sin(k), -0.2, -1.0)
            flow = norm(sub(flow, mul(out, dot(flow, out))))
            length = (0.035 if id != "pixie" else 0.05) * (0.8 + 0.4 * hash1(k * 3))
            path = []
            for s in range(4):
                v = s / 3
                q = add(root, mul(flow, length * v))
                tt, pp = angles(q)
                q = on_head(tt, pp, 0.0015 + volume(tt, pp, 0.3) + 0.004 * sin(pi * v) + 0.002)
                path.append(q)
            card(m, path, lambda v: 0.022 * (1 - 0.2 * v), (0, 3, 7))


# ---------------------------------------------------------------- straight and long cuts
LONG = {
    # length below the ear at the back, at the sides, card layers, fringe kind, wave, shell volume
    "long": dict(back=0.30, side=0.26, layers=2, fringe="part", wave=0.0, vol=0.008, count=22),
    "wavy": dict(back=0.17, side=0.15, layers=2, fringe="part", wave=0.012, vol=0.010, count=20),
    "butterfly": dict(back=0.24, side=0.16, layers=3, fringe="butterfly", wave=0.004, vol=0.012, count=16),
    "wolf": dict(back=0.17, side=0.10, layers=3, fringe="shag", wave=0.004, vol=0.012, count=18),
    "flow": dict(back=0.10, side=0.075, layers=2, fringe="part", wave=0.003, vol=0.010, count=20),
    "curtain": dict(back=0.09, side=0.06, layers=2, fringe="curtain", wave=0.002, vol=0.010, count=18),
    "bob": dict(back=0.105, side=0.105, layers=2, fringe="part", wave=0.0, vol=0.010, count=22),
    "mullet": dict(back=0.17, side=0.02, layers=2, fringe="shag", wave=0.004, vol=0.010, count=16),
}


def long_cut(m, id):
    c = LONG[id]
    far = m.far
    edge = hairline(0.98, 1.58, 2.05, ear_notch=0.06)

    def volume(t, p, v):
        return c["vol"] * (1 - 0.6 * smooth(0.7, 1.0, v)) + 0.004 * (1 - smooth(0.0, 0.8, t))

    def ridge(t, p, v):
        return 0.0 if far else 0.0015 * sin(p * 22 + 2.5 * sin(t * 3)) * smooth(0.15, 0.5, v)

    def part(p, v):
        return c["fringe"] in ("part", "curtain", "butterfly") and abs(p + pi / 2) < 0.09 and 0.15 < v < 0.95

    rows, cols = (6, 16) if far else (12, 36)
    shell(m, edge, volume, rows, cols, fade_rows=1 if far else 2, ridge=ridge, part=None if far else part)

    def drop_length(p):
        b = max(0.0, sin(p))  # back
        return c["side"] + (c["back"] - c["side"]) * b ** 1.2

    count = (8 if far else c["count"])
    for layer in range(1 if far else c["layers"]):
        n = count - 2 * layer
        for k in range(n):
            # Spread round the sides and back, leaving the face clear.
            a = -pi / 2 + (0.55 + (k + 0.5 * (layer % 2)) / n * (tau - 1.1))
            jitter = 0.08 * (hash1(k * 17 + layer) - 0.5)
            p = a + jitter
            front = max(0.0, -sin(p))
            t_root = 0.30 + 0.25 * layer + 0.10 * hash1(k + 3 * layer)
            length = drop_length(p) * (1 - 0.22 * layer) * (0.84 + 0.30 * hash1(k * 5 + layer))
            if id == "wolf" or id == "mullet":
                length *= 1 - 0.35 * layer
            steps = 4 if far else (8 if length > 0.15 else 6)
            lift = volume(t_root, p, 0.3) + 0.003 + 0.0032 * layer
            path = fall_path(t_root, p, lift, edge(p), length, steps, k,
                             wave=c["wave"], tuck=0.016 if id == "bob" else 0.004, margin=0.01 + 0.004 * layer)
            if far:
                tube(m, path, lambda v: 0.016 * (1 - 0.5 * v), 3)
            else:
                width = (0.048 if layer == 0 else 0.040) * (1.0 - 0.15 * front)
                card(m, path, lambda v, w=width: w * (1 - 0.35 * v ** 1.5), (0, 3, 7))
    fringe(m, id, c["fringe"], volume)


def fall_path(t_root, p, lift, edge_t, drop, steps, k, wave=0.0, tuck=0.004, margin=0.01):
    """Hair that lies on the skull, leaves it at its widest point and falls.

    The horizontal radius never shrinks once the head curves away, so there is no crease
    between the crown and the lengths. drop is the length below the hairline edge."""
    dense = []
    t = t_root
    widest = 0.0
    previous = None
    travelled = 0.0
    target = None
    while True:
        q = on_head(min(t, 2.05), p, lift)
        radial = sqrt(q[0] ** 2 + (q[2] - 0.005) ** 2)
        widest = max(widest, radial)
        if radial < widest:
            k_ = widest / max(radial, 1e-6)
            q = (q[0] * k_, q[1], 0.005 + (q[2] - 0.005) * k_)
        if t > 2.05:
            q = (dense[-1][0], dense[-1][1] - 0.004, dense[-1][2])
        if previous is not None:
            travelled += sqrt(dot(sub(q, previous), sub(q, previous)))
        if target is None and t >= edge_t:
            target = travelled + drop
        dense.append(q)
        previous = q
        if target is not None and travelled >= target:
            break
        t += 0.02 if t <= 2.05 else 0.0
        if len(dense) > 400:
            break
    total = travelled
    path = []
    for s_ in range(steps + 1):
        d = total * s_ / steps
        acc = 0.0
        q = dense[-1]
        for i in range(len(dense) - 1):
            seg = sqrt(dot(sub(dense[i + 1], dense[i]), sub(dense[i + 1], dense[i])))
            if acc + seg >= d:
                q = lerp(dense[i], dense[i + 1], (d - acc) / max(seg, 1e-6))
                break
            acc += seg
        v = s_ / steps
        horizontal = norm((q[0], 0.0, q[2] - 0.005))
        hang = smooth(0.35, 1.0, v)
        q = add(q, mul(horizontal, 0.006 * sin(pi * v) * hang - tuck * smooth(0.75, 1.0, v)))
        if wave:
            q = add(q, mul(horizontal, wave * sin(v * 9 + k) * hang))
        q = outside_body(q, margin)
        if q[2] < 0.0 and abs(q[0]) < 0.105 and q[1] < 1.70:
            q = ((0.105 if q[0] >= 0 else -0.105), q[1], q[2])
        path.append(q)
    return path


def fringe(m, id, kind, volume):
    far = m.far
    if kind == "part" and id not in ("flow", "long"):
        return
    pieces = []
    if kind == "curtain" or kind == "butterfly":
        # Centre-parted bangs sweeping out to the cheekbones.
        for s in (-1, 1):
            for j in range(2 if far else 5):
                pieces.append((s, j, 0.035 + 0.008 * j, 0.11 + 0.018 * j + (0.04 if kind == "butterfly" else 0)))
    elif kind == "shag":
        for j in range(3 if far else 9):
            s = (j / (2 if far else 8) - 0.5) * 2
            pieces.append((s, j, 0.03, 0.07 + 0.02 * hash1(j)))
    elif kind == "part":
        # Middle-part flow and long layers: the first lengths frame the face.
        for s in (-1, 1):
            for j in range(1 if far else 3):
                pieces.append((s, j, 0.02 + 0.01 * j, 0.15 if id == "flow" else 0.26))
    for s, j, spread, length in pieces:
        root_p = -pi / 2 + (0.04 + 0.08 * j) * (1 if s >= 0 else -1) if kind != "shag" else -pi / 2 + s * 0.55
        root_t = 0.28 + 0.06 * j if kind != "shag" else 0.42
        root = on_head(root_t, root_p, volume(root_t, root_p, 0.2) + 0.004)
        path = []
        steps = 3 if far else 7
        for k in range(steps + 1):
            v = k / steps
            if kind == "shag":
                # Straight down the forehead to the brows, choppy lengths.
                t = root_t + (0.98 - root_t + 0.05) * v
                q = on_head(t, root_p + 0.05 * sin(j * 1.3), 0.010 + 0.006 * sin(pi * v))
                q = add(q, (0, -length * 0.25 * v ** 2, 0))
            else:
                # Arc over the forehead then out and down past the cheekbone.
                side = 1 if s > 0 else -1
                t = root_t + (1.25 - root_t) * min(1.0, v * 1.15)
                p = -pi / 2 + side * (0.10 + 0.55 * v ** 1.3 + 0.05 * j)
                q = on_head(t, p, 0.010 + 0.006 * sin(pi * v) + 0.003 * j)
                if v > 0.6:
                    q = add(q, (0.0, -(v - 0.6) / 0.4 * (length - 0.1) * (1 if kind != "part" else 1.0), 0.0))
                if q[2] < 0.0 and abs(q[0]) < 0.10 and q[1] < 1.69:
                    q = ((0.10 if q[0] >= 0 else -0.10), q[1], q[2])
            path.append(q)
        if far:
            tube(m, path, lambda v: 0.010 * (1 - 0.5 * v), 3)
        else:
            card(m, path, lambda v: 0.030 * (1 - 0.4 * v), (0, 3, 7))


# ---------------------------------------------------------------- gathered styles
def gathered(m, id):
    far = m.far
    edge = hairline(0.98, 1.58, 2.08, ear_notch=0.06)
    gather = {
        "pony": (0.0, 1.735, 0.090),
        "bun": (0.0, 1.700, 0.108),
        "topknot": (0.0, 1.790, 0.055),
        "space": None,
    }[id]

    def ridge(t, p, v):
        # Slicked grooves converge on the gather point.
        if far:
            return 0.0
        return 0.0010 * sin(p * 26 + t * 4) * smooth(0.1, 0.6, v)

    shell(m, edge, lambda t, p, v: 0.0035 * (1 - smooth(0.7, 1.0, v)), 6 if far else 14, 16 if far else 36,
          fade_rows=1 if far else 2, ridge=ridge)
    centres = [(-0.072, 1.775, 0.010), (0.072, 1.775, 0.010)] if id == "space" else [gather]
    for g in centres:
        r = 0.034 if id in ("bun", "topknot") else (0.030 if id == "space" else 0.020)
        # A wrapped bun: a lumpy ball with a spiral wrap of tube.
        if id != "pony":
            m_rows, m_cols = (4, 8) if far else (9, 16)
            first = len(m.points)
            for j in range(m_rows + 1):
                v = j / m_rows
                for i in range(m_cols):
                    a = tau * i / m_cols
                    bump = 0 if far else 0.0025 * sin(a * 5 + v * 9) * sin(pi * v)
                    rr = r * sin(pi * (0.06 + 0.88 * v)) + bump
                    out = norm(sub(g, CENTER))
                    ref = (1.0, 0.0, 0.0)
                    u1 = norm(cross(out, ref))
                    u2 = cross(out, u1)
                    q = add(g, add(mul(out, -r * 0.85 * cos(pi * (0.06 + 0.88 * v))), add(mul(u1, rr * cos(a)), mul(u2, rr * sin(a)))))
                    m.vert(q)
            for j in range(m_rows):
                for i in range(m_cols):
                    a = first + j * m_cols + i
                    b = first + j * m_cols + (i + 1) % m_cols
                    m.quad(a, b, b + m_cols, a + m_cols, g)
            if not far:
                spiral = []
                out = norm(sub(g, CENTER))
                u1 = norm(cross(out, (1.0, 0.0, 0.0)))
                u2 = cross(out, u1)
                for s in range(25):
                    v = s / 24
                    a = v * tau * 1.6
                    rr = r * (0.95 - 0.5 * v)
                    h = r * (0.1 + 0.8 * v)
                    spiral.append(add(g, add(mul(out, h - r * 0.4), add(mul(u1, rr * cos(a)), mul(u2, rr * sin(a))))))
                tube(m, spiral, lambda v: 0.0085 * (1 - 0.4 * v), 5)
        else:
            # Elastic, then a full tail of strand cards round a core.
            core = [g, add(g, (0.0, -0.03, 0.05)), add(g, (0.0, -0.10, 0.085)), add(g, (0.0, -0.18, 0.09)), add(g, (0.0, -0.24, 0.08))]
            core = [outside_body(q, 0.03) if q[1] < 1.6 else q for q in core]
            tube(m, core, lambda v: 0.024 * (1 - 0.50 * v), 4 if far else 7, lumpy=0 if far else 0.10)
            tube(m, [add(g, (0, 0, -0.008)), add(g, (0, 0, 0.008))], lambda v: 0.016, 4 if far else 8)
            if not far:
                for k in range(10):
                    a = tau * k / 10
                    off = (0.016 * cos(a), 0.0, 0.016 * sin(a) * 0.8)
                    path = []
                    for s in range(8):
                        v = s / 7
                        i = min(int(v * 4), 3)
                        q = lerp(core[i], core[i + 1], v * 4 - i)
                        spread = 0.016 + 0.012 * sin(pi * v)
                        q = add(q, mul(off, spread / 0.016))
                        path.append(q)
                    card(m, path, lambda v: 0.026 * (1 - 0.5 * v), (0, 3, 7), outward_ref=core[2])


# ---------------------------------------------------------------- entry
GROUPS = {
    **{k: curls for k in CURL},
    **{k: protective for k in ("boxbraids", "knotless", "braids", "twists", "locs", "cornrows")},
    **{k: close_cut for k in ("buzz", "designbuzz", "waves", "fade", "undercut", "short", "pixie")},
    **{k: long_cut for k in LONG},
    **{k: gathered for k in ("pony", "bun", "topknot", "space")},
}


def build(id, far):
    m = Mesh(far)
    GROUPS[id](m, id)
    return m.finish()
