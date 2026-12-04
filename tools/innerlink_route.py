#!/usr/bin/env python3
"""Write data/innerlink_route.json: CSU's Innerlink (the second-level indoor route) as the step 3 build uses it.

Sources (research/step3-innerlink-berkman-2026-12-03.md, viewed 2026-12-03):
  R1 CSU news 2022 (route membership, hours 6 am to midnight, the three out-of-hours access points),
  R4 2026 campus map (which links are bridges and which street each crosses),
  R5 2014 Master Plan figs 2.40 / 3.49 (the route through each building, unscaled),
  R7 Student Center level-2 architect plan (both Innerlink bridge ends),
  OSM way 774730581 (the Law -> Music & Communication link, the only mapped one), OSM footprints (data/world.json).

What is real and what is not (each element carries its own label in the JSON):
  verified     the buildings on the route and their order; the hours; the three access points; that it runs on the
               second floor; which pairs are bridges, which are joined buildings, and which street a bridge crosses.
  approximate  every bridge's exact position (closest facing walls of the two OSM footprints, except Law -> Music
               from OSM, and Berkman -> Science & Research moved to Berkman's east wall a little north of where the
               route enters, as R5 draws it); widths and heights; the corridor's path inside each building (R5, no
               scale); the walking level (4.6 m everywhere: the East Garage really joins at its level 3, and R5 marks
               a floor change at the Business / Law Library end, neither modelled).
  no reference corridor finishes inside the buildings (built plain); the West Garage and Urban joins' form.
"""
import json, math, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W = json.load(open(os.path.join(ROOT, 'data', 'world.json')))
Y = 4.6        # walking level above the street, m (approximate: no section drawing found)
WIDTH = 3.6    # bridge and corridor width, m (approximate: P1 photo, four people abreast, 3.5-4 m)

BUILDINGS = {  # key: (OSM id, name today, R1 name)
    'WG': (116620435, 'West Garage', 'West Garage'),
    'UR': (353118744, 'Glickman-Miller Hall (Urban)', 'Urban Affairs'),
    'BU': (353118869, 'Monte Ahuja Hall (Business)', 'Business'),
    'LAW': (353119328, 'Law Library and Wolstein Hall (Law)', 'the Law Library, Law Building'),
    'MU': (353119166, 'Music and Communication', 'Music and Communications'),
    'SC': (353119400, 'Student Center', 'Student Center'),
    'BH': (353119401, 'Berkman Hall', 'Berkman Hall'),
    'SR': (353119810, 'Science and Research Center / Science Building', 'Basic Science, Science Research'),
    'FH': (353119811, 'Fenn Hall', 'Fenn Hall'),
    'RC': (353120090, 'Recreation Center', 'the Rec Center'),
    'EG': (120933098, 'East Garage', 'East Garage'),
}
# (a, b, kind, note). kind: glass / concrete (sky bridges), link (short enclosed join, form unknown), direct (joined).
LINKS = [
    ('WG', 'BU', 'link', 'West Garage level 2 into Business (R1); R4 draws the blocks touching, no bridge; form unknown'),
    ('UR', 'BU', 'link', 'Urban and Business drawn as one joined mass (R4); form unknown'),
    ('BU', 'LAW', 'glass', 'sky bridge over East 18th St to the Law Library (R4 bar with a street edge; R5 "Floor Change" here)'),
    ('LAW', 'MU', 'glass', 'enclosed link at mid-block (R4); position from OSM way 774730581'),
    ('MU', 'SC', 'concrete', 'the "Music Bridge" over East 21st St (R4); structural concrete over a main street (R8 text, no photo)'),
    ('SC', 'BH', 'glass', 'sky bridge from the Student Center\'s north-east side to Berkman (R4, R7 "CAMPUS INNERLINK BRIDGE")'),
    ('BH', 'SR', 'glass', 'short link from Berkman\'s east wall to Science and Research (R4; R5 marks a narrow corridor here)'),
    ('SR', 'FH', 'direct', 'joined buildings (R4); the route turns north up Fenn Hall (R5)'),
    ('FH', 'RC', 'glass', 'bridge across the gap north of Fenn Hall (R4)'),
    ('RC', 'EG', 'glass', 'bridge into the East Garage, which it reaches at the garage\'s level 3 (R1, R4)'),
]
OSM_LAW_MU = ((-220.3, 34.1), (-182.9, 29.3))  # OSM way 774730581
BH_EXIT_Z = -32.0                               # R5: leaves Berkman's east side a little north of where it enters

poly = {}
for b in W['buildings']:
    for k, (i, _, _) in BUILDINGS.items():
        if b['id'] == i:
            r = b['r']
            poly[k] = [(r[j] / 10, r[j + 1] / 10) for j in range(0, len(r), 2)]


def segs(p):
    return [(p[i], p[(i + 1) % len(p)]) for i in range(len(p))]


def cp(a, b, q):
    dx, dz = b[0] - a[0], b[1] - a[1]
    t = max(0.0, min(1.0, ((q[0] - a[0]) * dx + (q[1] - a[1]) * dz) / (dx * dx + dz * dz or 1e-9)))
    return (a[0] + t * dx, a[1] + t * dz)


def inside(P, x, z):
    c, j = False, len(P) - 1
    for i in range(len(P)):
        a, b = P[i], P[j]
        if (a[1] > z) != (b[1] > z) and x < (b[0] - a[0]) * (z - a[1]) / (b[1] - a[1]) + a[0]:
            c = not c
        j = i
    return c


def edge_pts(P, step=0.5):
    out = []
    for a, b in segs(P):
        n = max(1, int(math.dist(a, b) / step))
        out += [(a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n) for k in range(n)]
    return out


def nearest_on(P, q):
    best = None
    for a, b in segs(P):
        c = cp(a, b, q)
        d = math.dist(c, q)
        if best is None or d < best[0]:
            best = (d, c)
    return best[1]


def closest_pair(A, B):
    """Closest facing points, kept clear of corners: the middle of the run of A's edge within 1 m of the best gap."""
    pts = edge_pts(A)
    ds = [math.dist(p, nearest_on(B, p)) for p in pts]
    m = min(ds)
    run = [p for p, d in zip(pts, ds) if d < m + 1.0]
    p = run[len(run) // 2]
    return p, nearest_on(B, p)


def wall_at_z(P, z, side):
    """Where a horizontal line at z meets the polygon's west (side -1) or east (side +1) wall."""
    xs = []
    for a, b in segs(P):
        if (a[1] - z) * (b[1] - z) <= 0 and a[1] != b[1]:
            xs.append(a[0] + (b[0] - a[0]) * (z - a[1]) / (b[1] - a[1]))
    return (max(xs) if side > 0 else min(xs), z)


def into(P, p, other, d=2.0):
    """A point d metres inside P from wall point p, away from `other`."""
    ux, uz = p[0] - other[0], p[1] - other[1]
    L = math.hypot(ux, uz) or 1.0
    for dd in (d, d / 2, 0.5):
        q = (p[0] + ux / L * dd, p[1] + uz / L * dd)
        if inside(P, *q):
            return q
    return p


def centroid(P):
    a = cx = cz = 0.0
    for (x0, z0), (x1, z1) in segs(P):
        c = x0 * z1 - x1 * z0
        a += c; cx += (x0 + x1) * c; cz += (z0 + z1) * c
    return (cx / (3 * a), cz / (3 * a))


def seg_inside(P, a, b):
    return all(inside(P, a[0] + (b[0] - a[0]) * t / 20, a[1] + (b[1] - a[1]) * t / 20) for t in range(21))


links, ends = [], {k: [] for k in BUILDINGS}
for a, b, kind, note in LINKS:
    if (a, b) == ('LAW', 'MU'):
        p, q = nearest_on(poly[a], OSM_LAW_MU[0]), nearest_on(poly[b], OSM_LAW_MU[1])
        lab = 'approximate (position from OSM; width, height and look guessed)'
    elif (a, b) == ('BH', 'SR'):
        p = wall_at_z(poly['BH'], BH_EXIT_Z, 1)
        q = wall_at_z(poly['SR'], BH_EXIT_Z, -1)
        lab = 'approximate (R5 schematic; position, size and look guessed)'
    else:
        p, q = closest_pair(poly[a], poly[b])
        lab = 'approximate (R4/R5 schematic; position, size and look guessed)'
    if kind == 'direct':
        lab = 'approximate (joined buildings per R4; doorway position guessed)'
    links.append({'a': a, 'b': b, 'kind': kind, 'p': [round(p[0], 2), round(p[1], 2)], 'q': [round(q[0], 2), round(q[1], 2)],
                  'length': round(math.dist(p, q), 1), 'label': lab, 'note': note})
    ends[a].append(('link', len(links) - 1, p, q))
    ends[b].append(('link', len(links) - 1, q, p))

# The corridor inside each building: from each link end a short way in, then to a hub; straight across when it fits.
corridors = {}
for k, es in ends.items():
    P = poly[k]
    ins = [into(P, e[2], e[3]) for e in es]
    paths = []
    if len(ins) == 1:                           # end of the line (the garages): a short stub
        paths.append([list(es[0][2]), list(ins[0])])
    elif len(ins) == 2 and seg_inside(P, ins[0], ins[1]):
        paths.append([list(es[0][2]), list(ins[0]), list(ins[1]), list(es[1][2])])
    else:
        hub = centroid(P)
        if not inside(P, *hub):
            hub = ins[0]
        for e, i in zip(es, ins):
            path = [list(e[2]), list(i)]
            if not seg_inside(P, i, hub):       # an elbow, so the corridor stays inside the footprint
                elbow = (i[0], hub[1]) if inside(P, i[0], hub[1]) else (hub[0], i[1])
                path.append(list(elbow))
            path.append(list(hub))
            paths.append(path)
    corridors[k] = [[[round(x, 2), round(z, 2)] for x, z in pth] for pth in paths]

out = {
    'note': 'CSU Innerlink for the step 3 build (tools/innerlink_route.py). See the docstring there and '
            'research/step3-innerlink-berkman-2026-12-03.md. Coordinates: world metres, +x east, +z south.',
    'y': Y, 'width': WIDTH,
    'hours': {'open': '06:00', 'close': '24:00', 'label': 'verified (R1, R2)'},
    'access': [
        {'at': 'WG', 'into': 'BU', 'text': 'West Garage level 2 into the Business Building', 'label': 'verified (R1)'},
        {'at': 'SC', 'into': 'SC', 'text': 'Student Center, Euclid Avenue entrance', 'label': 'verified (R1)'},
        {'at': 'EG', 'into': 'RC', 'text': 'East Garage level 3 into the Recreation Center', 'label': 'verified (R1)'},
    ],
    'buildings': {k: {'id': v[0], 'name': v[1], 'r1_name': v[2], 'label': 'verified (on the route, R1)',
                      'corridor_label': 'approximate path (R5, unscaled); finishes no reference (built plain)'}
                  for k, v in BUILDINGS.items()},
    'links': links,
    'corridors': corridors,
    'bridge_look': {'label': 'verified for one unidentified Innerlink bridge (P1 photo), approximate on each named bridge',
                    'glazing': 'floor to ceiling, white mullions, transom at about 0.5 m', 'truss': '#ceced6',
                    'floor': '#2e3136', 'ceiling': '#d2d2cc', 'sign': '#2f8f4e'},
}
json.dump(out, open(os.path.join(ROOT, 'data', 'innerlink_route.json'), 'w'), indent=1)
for l in links:
    print(l['a'], '->', l['b'], l['kind'], l['length'], 'm', l['p'], l['q'])
for k, c in corridors.items():
    print(k, [len(p) for p in c])
