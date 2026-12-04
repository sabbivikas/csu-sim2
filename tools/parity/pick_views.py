#!/usr/bin/env python3
"""Suggest a street-level camera for each parity target: on open ground (not in a building), with a clear line of
sight to the building's centre (no other footprint in between), preferring points on roads or footpaths, at a
distance that fits the building in a 55-degree view. Prints JSON views for tools/parity/views.json (hand-tuned after).
    python3 tools/parity/pick_views.py"""
import json, math, os
W = json.load(open(os.path.join(os.path.dirname(__file__), '..', '..', 'data', 'world.json')))
B = [(b['id'], b.get('n') or '', b['h'], [(b['r'][i] / 10, b['r'][i + 1] / 10) for i in range(0, len(b['r']), 2)]) for b in W['buildings']]

def inside(p, poly):
    c = False
    for i in range(len(poly)):
        a, b = poly[i], poly[i - 1]
        if (a[1] > p[1]) != (b[1] > p[1]) and p[0] < (b[0] - a[0]) * (p[1] - a[1]) / (b[1] - a[1]) + a[0]: c = not c
    return c

def cross(p, q, a, b):
    d = lambda u, v, w: (v[0] - u[0]) * (w[1] - u[1]) - (v[1] - u[1]) * (w[0] - u[0])
    return d(p, q, a) * d(p, q, b) < 0 and d(a, b, p) * d(a, b, q) < 0

def blocked(p, q, skip):
    for bid, _, h, poly in B:
        if bid in skip or h < 3: continue
        if any(cross(p, q, poly[i - 1], poly[i]) for i in range(len(poly))): return True
    return False

ROADPTS = []
for r in W['roads']:
    p = r['p']
    for i in range(0, len(p) - 2, 2):
        a, b = (p[i] / 10, p[i + 1] / 10), (p[i + 2] / 10, p[i + 3] / 10)
        n = max(1, int(math.dist(a, b) / 4))
        for k in range(n + 1): ROADPTS.append((a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n, r['w'] / 2))

def on_street(p):
    return any(abs(p[0] - x) < w and abs(p[1] - z) < w and math.hypot(p[0] - x, p[1] - z) < w for x, z, w in ROADPTS)

def pick(bid, eye=1.7):
    _, name, h, poly = next(b for b in B if b[0] == bid)
    cx = sum(p[0] for p in poly) / len(poly); cz = sum(p[1] for p in poly) / len(poly)
    size = max(max(p[0] for p in poly) - min(p[0] for p in poly), max(p[1] for p in poly) - min(p[1] for p in poly))
    best = None
    for R in (0.8 * size + 25, 0.8 * size + 45, 0.8 * size + 70, size + 100):
        for k in range(48):
            a = k / 48 * math.tau
            p = (cx + R * math.cos(a), cz + R * math.sin(a))
            if any(inside(p, poly2) for _, _, _, poly2 in B): continue
            if blocked(p, (cx, cz), {bid}): continue
            score = R + (0 if on_street(p) else 40)
            if best is None or score < best[0]: best = (score, p)
        if best: break
    p = best[1] if best else (cx + size, cz + size)
    return [round(p[0], 1), eye, round(p[1], 1), round(cx, 1), round(min(h * 0.45, 30), 1), round(cz, 1)]

if __name__ == '__main__':
    T = {'student_center': 353119400, 'berkman': 353119401, 'fenn_tower': 353119792, 'julka': 353119791,
         'washkewicz_fenn_hall': 353119884, 'science_research': 353119810, 'law': 353119328, 'music_communication': 353119166,
         'monte_ahuja': 353118869, 'urban_levin': 353118744, 'rec_center': 353120090, 'wolstein': 53639570,
         'college_of_health': 363490995}
    print(json.dumps({k: pick(v) for k, v in T.items()}, indent=1))
