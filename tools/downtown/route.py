#!/usr/bin/env python3
"""Walking routes over the street and path network of the campus map and downtown together, for the walk test
(tools/downtown/walk_test.gd) and the walk frame strips. Writes data/downtown/walk_routes.json.

    python3 tools/downtown/route.py

A route is the shortest way along mapped streets and paths (motorways left out) between named points. If the two
maps did not join, or a street had a gap, no route would exist: the script fails loudly.
"""
import heapq, json, math, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LAT0, LON0 = 41.5025, -81.6752
KX = 111320 * math.cos(math.radians(LAT0))
KZ = 110574


def proj(lat, lon):
    return ((lon - LON0) * KX, -(lat - LAT0) * KZ)


# name -> (lat, lon), from OpenStreetMap
POINTS = {
    "campus": None,                               # the game's spawn (world/manifest.json)
    "playhouse": (41.50105, -81.68085),           # Euclid Avenue at East 14th Street
    "east4th": (41.49930, -81.69010),             # East 4th Street at Euclid Avenue
    "public_square": (41.49965, -81.69370),       # the middle of Public Square
    "tower_city": (41.49830, -81.69395),          # Terminal Tower's Public Square doors
    "mall": (41.50420, -81.69440),                # Mall B, by the convention centre
    "rock_hall": (41.50815, -81.69560),           # the Rock Hall plaza
    "voinovich": (41.51075, -81.69480),           # Voinovich Park, the lake end
    "stadium": (41.50560, -81.69790),             # Huntington Bank Field, the east side
    "progressive": (41.49690, -81.68600),         # Progressive Field, East 9th Street gate
    "rocket": (41.49700, -81.68780),              # Rocket Arena, Huron Road
}
ROUTES = {
    "campus_to_square": ["campus", "playhouse", "east4th", "public_square"],
    "square_to_lake": ["public_square", "mall", "rock_hall", "voinovich"],
    "campus_to_lake": ["campus", "playhouse", "east4th", "public_square", "mall", "rock_hall", "voinovich"],
    "gateway": ["public_square", "tower_city", "rocket", "progressive", "east4th"],
    "lakefront": ["voinovich", "rock_hall", "stadium"],
}


def main():
    campus = json.load(open(os.path.join(ROOT, "data", "world.json")))
    down = json.load(open(os.path.join(ROOT, "data", "downtown", "world.json")))
    man = json.load(open(os.path.join(ROOT, "world", "manifest.json")))
    POINTS["campus"] = tuple(man["spawn"])
    # Buildings, to keep the routes outdoors: a mapped path that runs into a building (a lobby, an arcade, a
    # passage under a roof OSM draws as a footprint) is not a street-level way in the game, where footprints are solid.
    rings, bcell = [], {}
    for w in (campus, down):
        for b in w["buildings"]:
            if b.get("y0", 0) > 2.5:
                continue
            r = b["r"]
            ring = [(r[i] / 10, r[i + 1] / 10) for i in range(0, len(r), 2)]
            xs = [q[0] for q in ring]
            zs = [q[1] for q in ring]
            for ix in range(int(min(xs) // 20), int(max(xs) // 20) + 1):
                for iz in range(int(min(zs) // 20), int(max(zs) // 20) + 1):
                    bcell.setdefault((ix, iz), []).append(len(rings))
            rings.append(ring)

    def in_ring(x, z, ring):
        c = False
        j = len(ring) - 1
        for i in range(len(ring)):
            xi, zi = ring[i]
            xj, zj = ring[j]
            if (zi > z) != (zj > z) and x < (xj - xi) * (z - zi) / (zj - zi) + xi:
                c = not c
            j = i
        return c

    def indoors(a, b):
        n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / 1.5))
        for k in range(n + 1):
            x = a[0] + (b[0] - a[0]) * k / n
            z = a[1] + (b[1] - a[1]) * k / n
            for bi in bcell.get((int(x // 20), int(z // 20)), []):
                if in_ring(x, z, rings[bi]):
                    return True
        return False

    lines = []
    dropped = 0
    for w in (campus, down):
        for r in w["roads"]:
            if r.get("c") in ("motorway", "trunk") or r.get("pier") == "rock":
                continue
            p = r["p"]
            ln = [(p[i] / 10, p[i + 1] / 10) for i in range(0, len(p), 2)]
            run = [ln[0]]
            for a, b in zip(ln, ln[1:]):
                if indoors(a, b):
                    dropped += 1
                    if len(run) >= 2:
                        lines.append(run)
                    run = [b]
                else:
                    run.append(b)
            if len(run) >= 2:
                lines.append(run)
    print("segments left out because they pass through a building footprint:", dropped)
    # Graph: every vertex is a node; ways that share a vertex meet there. A way's end that lies on another way's
    # segment (the other way was simplified past the shared node) is joined to that segment's ends.
    adj = {}

    def link(a, b):
        d = math.hypot(a[0] - b[0], a[1] - b[1])
        adj.setdefault(a, []).append((b, d))
        adj.setdefault(b, []).append((a, d))

    cell = {}
    segs = []
    for ln in lines:
        for a, b in zip(ln, ln[1:]):
            link(a, b)
            segs.append((a, b))
            n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / 8))
            for k in range(n + 1):
                x = a[0] + (b[0] - a[0]) * k / n
                z = a[1] + (b[1] - a[1]) * k / n
                cell.setdefault((int(x // 10), int(z // 10)), set()).add(len(segs) - 1)

    def near_segs(p, reach=1):
        cx, cz = int(p[0] // 10), int(p[1] // 10)
        out = set()
        for ix in range(-reach, reach + 1):
            for iz in range(-reach, reach + 1):
                out |= cell.get((cx + ix, cz + iz), set())
        return out

    def seg_dist(p, a, b):
        dx, dz = b[0] - a[0], b[1] - a[1]
        L2 = dx * dx + dz * dz or 1e-9
        t = max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dz) / L2))
        return math.hypot(a[0] + dx * t - p[0], a[1] + dz * t - p[1])

    joined = 0
    for ln in lines:
        for p in ln:                       # every vertex: other ways were simplified, so any vertex may be the shared one
            for si in near_segs(p):
                a, b = segs[si]
                if p in (a, b):
                    continue
                if seg_dist(p, a, b) < 1.2:
                    link(p, a)
                    link(p, b)
                    joined += 1

    # The connected network the spawn is on: named points snap to it (a path inside a plaza may be an island).
    start = min(adj, key=lambda q: math.hypot(q[0] - POINTS["campus"][0], q[1] - POINTS["campus"][1]))
    main_net = {start}
    stack = [start]
    while stack:
        u = stack.pop()
        for v, _ in adj[u]:
            if v not in main_net:
                main_net.add(v)
                stack.append(v)
    print("network: %d of %d nodes joined to the campus spawn" % (len(main_net), len(adj)))

    def nearest(pt):
        best, bd = None, 1e18
        for reach in (2, 6, 20):
            for si in near_segs(pt, reach):
                for q in segs[si]:
                    d = math.hypot(q[0] - pt[0], q[1] - pt[1])
                    if q in main_net and d < bd:
                        best, bd = q, d
            if best:
                break
        return best, bd

    def path(a, b):
        dist = {a: 0.0}
        prev = {}
        pq = [(0.0, a)]
        while pq:
            d, u = heapq.heappop(pq)
            if u == b:
                break
            if d > dist.get(u, 1e18):
                continue
            for v, w in adj.get(u, []):
                nd = d + w
                if nd < dist.get(v, 1e18):
                    dist[v] = nd
                    prev[v] = u
                    heapq.heappush(pq, (nd, v))
        if b not in dist:
            return None, 0.0
        out = [b]
        while out[-1] != a:
            out.append(prev[out[-1]])
        return out[::-1], dist[b]

    out = {"points": {}, "routes": {}}
    node = {}
    for name, ll in POINTS.items():
        xz = ll if name == "campus" else proj(*ll)
        q, d = nearest(xz)
        node[name] = q
        out["points"][name] = {"x": round(xz[0], 1), "z": round(xz[1], 1), "on": [round(q[0], 1), round(q[1], 1)], "off": round(d, 1)}
    ok = True
    for rname, stops in ROUTES.items():
        pts, total = [], 0.0
        for a, b in zip(stops, stops[1:]):
            leg, d = path(node[a], node[b])
            if leg is None:
                print("NO ROUTE %s: %s -> %s" % (rname, a, b))
                ok = False
                break
            total += d
            pts += leg if not pts else leg[1:]
        else:
            flat = []
            for x, z in pts:
                flat += [round(x, 1), round(z, 1)]
            out["routes"][rname] = {"stops": stops, "m": round(total), "p": flat}
            print("%-18s %5d m, %4d points" % (rname, total, len(pts)))
    json.dump(out, open(os.path.join(ROOT, "data", "downtown", "walk_routes.json"), "w"), separators=(",", ":"))
    print("graph: %d nodes, %d way-on-way joins" % (len(adj), joined))
    if not ok:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
