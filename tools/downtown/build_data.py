#!/usr/bin/env python3
"""Bake the downtown / lakefront OpenStreetMap extract into data/downtown/*.json.

    python3 tools/downtown/fetch_osm.py      # once (private/downtown/osm.json, not in git)
    python3 tools/downtown/build_data.py

Same projection, units and record shapes as the campus map (old tools/build_world.py -> data/world.json), so
tools/downtown/build_downtown.gd can bake it with the campus tile builder. Nothing that is already in the campus
map is repeated: a building, road or area whose OSM id the campus bake used is left out
(data/downtown/campus_ids.json; made from the classic game's data/osm.json when that checkout is present).

Writes:
  data/downtown/world.json     buildings (with building parts: "y0" = min height), roads, areas, trees, rails, coast
  data/downtown/streets.json   junctions, signals, crossings, stops (as data/streets.json)
  data/downtown/pois.json      named shops, food, sights and stations from OSM (a starting list for research)
  data/downtown/osm_building_tags.json   colour / material / roof tags per building (as data/osm_building_tags.json)
Map data (c) OpenStreetMap contributors, ODbL.
"""
import json, math, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DATA = os.path.join(ROOT, "data", "downtown")
RAW = os.path.join(ROOT, "private", "downtown", "osm.json")
CLASSIC = os.path.expanduser("~/projects/csu-sim/data/osm.json")

LAT0, LON0 = 41.5025, -81.6752
KX = 111320 * math.cos(math.radians(LAT0))
KZ = 110574
# The campus map's box (data/world.json "bbox") and this extract's.
CS, CW, CN, CE = 41.4925, -81.6880, 41.5125, -81.6620
S, W, N, E = 41.4925, -81.7040, 41.5160, -81.6620


def proj(lat, lon):
    return ((lon - LON0) * KX, -(lat - LAT0) * KZ)


X0, Z1 = proj(S, W)       # west, south (z grows south)
X1, Z0 = proj(N, E)       # east, north
CX0, CZ1 = proj(CS, CW)
CX1, CZ0 = proj(CN, CE)


def in_campus_box(x, z):
    return CX0 <= x <= CX1 and CZ0 <= z <= CZ1


def in_box(x, z, m=0.0):
    return X0 - m <= x <= X1 + m and Z0 - m <= z <= Z1 + m


def area(r):
    a = 0.0
    for i in range(len(r)):
        x1, z1 = r[i]
        x2, z2 = r[(i + 1) % len(r)]
        a += x1 * z2 - x2 * z1
    return a / 2


def dp(pts, eps):
    if len(pts) < 3:
        return pts
    keep = [False] * len(pts)
    keep[0] = keep[-1] = True
    stack = [(0, len(pts) - 1)]
    while stack:
        a, b = stack.pop()
        ax, az = pts[a]
        bx, bz = pts[b]
        dx, dz = bx - ax, bz - az
        L = math.hypot(dx, dz) or 1e-9
        best, bi = 0.0, -1
        for i in range(a + 1, b):
            d = abs((pts[i][0] - ax) * dz - (pts[i][1] - az) * dx) / L
            if d > best:
                best, bi = d, i
        if best > eps:
            keep[bi] = True
            stack += [(a, bi), (bi, b)]
    return [p for p, k in zip(pts, keep) if k]


def simplify_ring(r, eps):
    if len(r) < 5:
        return r
    far = max(range(len(r)), key=lambda i: (r[i][0] - r[0][0]) ** 2 + (r[i][1] - r[0][1]) ** 2)
    a = dp(r[: far + 1], eps)
    b = dp(r[far:] + [r[0]], eps)
    out = a[:-1] + b[:-1]
    return out if len(out) >= 3 else r


def inside(pt, ring):
    x, z = pt
    c = False
    j = len(ring) - 1
    for i in range(len(ring)):
        xi, zi = ring[i]
        xj, zj = ring[j]
        if (zi > z) != (zj > z) and x < (xj - xi) * (z - zi) / (zj - zi) + xi:
            c = not c
        j = i
    return c


def num(s):
    try:
        t = "".join(ch if (ch.isdigit() or ch == ".") else " " for ch in str(s)).split()
        return float(t[0]) if t else None
    except ValueError:
        return None


def metres(s):
    """An OSM length: metres unless it says feet (12' or 40 ft)."""
    v = num(s)
    if v is None:
        return None
    t = str(s)
    return v * 0.3048 if ("'" in t or "ft" in t) else v


def stitch(ways):
    ways = [list(w) for w in ways if len(w) >= 2]
    rings = []
    while ways:
        cur = ways.pop()
        while cur[0] != cur[-1]:
            for i, w in enumerate(ways):
                if w[0] == cur[-1]:
                    cur += w[1:]
                elif w[-1] == cur[-1]:
                    cur += w[-2::-1]
                else:
                    continue
                ways.pop(i)
                break
            else:
                break
        if cur[0] == cur[-1] and len(cur) >= 4:
            rings.append(cur)
    return rings


def chain(ways):
    """Join open ways end to end, keeping direction (coastline: land on the left)."""
    ways = [list(w) for w in ways if len(w) >= 2]
    out = []
    while ways:
        cur = ways.pop()
        grew = True
        while grew:
            grew = False
            for i, w in enumerate(ways):
                if w[0] == cur[-1]:
                    cur += w[1:]
                elif w[-1] == cur[0]:
                    cur = w[:-1] + cur
                else:
                    continue
                ways.pop(i)
                grew = True
                break
        out.append(cur)
    return out


def clip_line(pts, m=40.0):
    """The runs of a polyline that lie inside the box grown by m (ways come whole from Overpass, however far they go)."""
    x0, x1, z0, z1 = X0 - m, X1 + m, Z0 - m, Z1 + m

    def inb(p):
        return x0 <= p[0] <= x1 and z0 <= p[1] <= z1

    def cross(a, b):                      # the point where a-b leaves or enters the box (a and b on different sides)
        lo, hi = 0.0, 1.0
        ia = inb(a)
        for _ in range(30):
            mid = (lo + hi) / 2
            q = (a[0] + (b[0] - a[0]) * mid, a[1] + (b[1] - a[1]) * mid)
            if inb(q) == ia:
                lo = mid
            else:
                hi = mid
        t = (lo + hi) / 2
        return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)

    runs, cur = [], []
    for i, p in enumerate(pts):
        if inb(p):
            if not cur and i > 0:
                cur.append(cross(pts[i - 1], p))
            cur.append(p)
        elif cur:
            cur.append(cross(cur[-1], p))
            runs.append(cur)
            cur = []
    if cur:
        runs.append(cur)
    return [r for r in runs if len(r) >= 2]


ROAD_W = {"motorway": 14, "trunk": 14, "primary": 14, "secondary": 12, "tertiary": 10, "residential": 8,
          "unclassified": 8, "living_street": 7, "service": 5, "pedestrian": 6, "footway": 3, "path": 2.5,
          "cycleway": 3, "steps": 3, "track": 3}
WALK = {"pedestrian", "footway", "path", "cycleway", "steps"}
LOOK_TAGS = ("building:colour", "roof:colour", "roof:shape", "roof:height", "building:material", "material",
             "roof:material", "building:levels", "height", "min_height", "building", "start_date", "architect")


def dm(pts):
    out = []
    for x, z in pts:
        out += [round(x * 10), round(z * 10)]
    return out


def along(pts, x, z):
    best, at, run = 1e18, 0.0, 0.0
    for (ax, az), (bx, bz) in zip(pts, pts[1:]):
        dx, dz = bx - ax, bz - az
        L2 = dx * dx + dz * dz or 1e-9
        t = max(0.0, min(1.0, ((x - ax) * dx + (z - az) * dz) / L2))
        d = (ax + dx * t - x) ** 2 + (az + dz * t - z) ** 2
        if d < best:
            best, at = d, run + math.sqrt(L2) * t
        run += math.sqrt(L2)
    return at


def campus_ids():
    """OSM way / relation ids the campus bake already used, so nothing is drawn twice."""
    path = os.path.join(DATA, "campus_ids.json")
    if os.path.exists(CLASSIC):
        osm = json.load(open(CLASSIC))
        ids = sorted(e["id"] for e in osm["elements"] if e["type"] in ("way", "relation"))
        os.makedirs(DATA, exist_ok=True)
        json.dump(ids, open(path, "w"), separators=(",", ":"))
    return set(json.load(open(path)))


def main():
    osm = json.load(open(RAW))
    used = campus_ids()
    campus_world = json.load(open(os.path.join(ROOT, "data", "world.json")))
    used |= {int(b["id"]) for b in campus_world["buildings"]}

    nodes, node_tags, ways, rels = {}, {}, {}, []
    for e in osm["elements"]:
        if e["type"] == "node":
            nodes[e["id"]] = proj(e["lat"], e["lon"])
            if e.get("tags"):
                node_tags[e["id"]] = e["tags"]
        elif e["type"] == "way":
            # a way that is also a relation member comes twice: once with tags, once as a bare skeleton
            if e["id"] not in ways or e.get("tags"):
                ways[e["id"]] = e
        else:
            rels.append(e)

    def ring_of(ids):
        pts = [nodes[i] for i in ids if i in nodes]
        if len(pts) > 1 and pts[0] == pts[-1]:
            pts = pts[:-1]
        return pts

    def centroid(r):
        return (sum(p[0] for p in r) / len(r), sum(p[1] for p in r) / len(r))

    # --- buildings and building parts --------------------------------------------------------------------------
    outlines, parts, tags_out = [], [], {}
    extra_names = []

    def height_of(t, a, ring_kind):
        h = metres(t.get("height"))
        src = "height"
        if h is None:
            lv = num(t.get("building:levels"))
            if lv:
                h, src = lv * 3.6 + 1.5, "levels"
            else:
                kind = t.get(ring_kind)
                src = "guess"
                if kind in ("house", "detached", "residential"):
                    h = 7
                elif kind in ("shed", "kiosk", "carport", "garage"):
                    h = 3.5
                elif kind == "parking" or "Garage" in t.get("name", ""):
                    h = 14
                else:
                    h = min(9 + math.sqrt(a) / 6, 19)
        return h, src

    def add(t, ring, osm_id, is_part):
        kind = t.get("building:part" if is_part else "building")
        if kind in ("roof", "construction", "no"):
            return
        ring = simplify_ring(ring, 0.5)
        a = abs(area(ring))
        if len(ring) < 3 or a < (4 if is_part else 12):
            return
        cx, cz = centroid(ring)
        if not in_box(cx, cz):
            return
        h, src = height_of(t, a, "building:part" if is_part else "building")
        b = {"id": osm_id, "h": round(h, 1), "hs": src, "c": 0, "r": dm(ring), "_ring": ring, "_a": a}
        y0 = metres(t.get("min_height"))
        if y0 is None and num(t.get("building:min_level")):
            y0 = num(t["building:min_level"]) * 3.6
        if is_part and y0:
            b["y0"] = round(min(y0, h - 0.5), 1)
        if t.get("name"):
            b["n"] = t["name"]
        look = {k: t[k] for k in LOOK_TAGS if k in t}
        if look:
            tags_out[str(osm_id)] = look
        (parts if is_part else outlines).append(b)

    for w in ways.values():
        t = w.get("tags") or {}
        if w["id"] in used:
            continue
        if "building:part" in t and t.get("building:part") != "no":
            add(t, ring_of(w["nodes"]), w["id"], True)
        elif "building" in t:
            add(t, ring_of(w["nodes"]), w["id"], False)
    for w in ways.values():
        t = w.get("tags") or {}
        if w["id"] not in used and t.get("leisure") == "stadium" and "building" not in t and w["nodes"][0] == w["nodes"][-1]:
            # the grounds of a stadium whose building is mapped separately: a name for the map, no shell
            ring = simplify_ring(ring_of(w["nodes"]), 1.0)
            if t.get("name") and len(ring) >= 3 and in_box(*centroid(ring)):
                extra_names.append({"n": t["name"], "id": w["id"], "r": dm(ring)})
    for r in rels:
        t = r.get("tags", {})
        if r["id"] in used or not ("building" in t or "building:part" in t):
            continue
        outers = [ways[m["ref"]]["nodes"] for m in r["members"]
                  if m["type"] == "way" and m.get("role") != "inner" and m["ref"] in ways]
        for ids in stitch(outers):
            add(t, ring_of(ids), r["id"], "building" not in t)

    # Simple 3D buildings: where parts cover an outline, the parts are the building and the outline is dropped.
    campus_rings = [[(b["r"][i] / 10, b["r"][i + 1] / 10) for i in range(0, len(b["r"]), 2)]
                    for b in campus_world["buildings"]]
    buildings, n_replaced, n_campus_parts = [], 0, 0
    part_owner = {}
    for o in outlines:
        mine = [p for p in parts if id(p) not in part_owner and inside(centroid(p["_ring"]), o["_ring"])]
        for p in mine:
            part_owner[id(p)] = o
        o["_parts"] = mine
    for o in outlines:
        # only parts that start at the ground count toward covering the footprint
        cover = sum(p["_a"] for p in o["_parts"] if not p.get("y0"))
        if o["_parts"] and cover >= 0.7 * o["_a"]:
            n_replaced += 1
            for p in o["_parts"]:
                p["of"] = o["id"]
                if "n" not in p and "n" in o:
                    p["pn"] = o["n"]          # the whole building's name (names list); not drawn per part
            o["_drop"] = True
        elif o["_parts"]:
            # partly covered: keep the outline as the podium, no taller than the lowest ground part
            for p in o["_parts"]:
                p["of"] = o["id"]
    for p in parts:
        if id(p) not in part_owner:
            c = centroid(p["_ring"])
            if any(inside(c, r) for r in campus_rings):     # a part of a campus building: the campus map's business
                n_campus_parts += 1
                p["_drop"] = True
    for b in outlines + parts:
        if b.get("_drop"):
            continue
        buildings.append({k: v for k, v in b.items() if not k.startswith("_")})
    # names: one entry per named building (the outline's ring), even where parts replaced it
    names = [{"n": o["n"], "id": o["id"], "r": o["r"]} for o in outlines if "n" in o] + extra_names

    # --- roads, rails, areas, coast -----------------------------------------------------------------------------
    roads, areas, rails, road_ways, coast_ways = [], [], [], [], []
    for w in ways.values():
        t = w.get("tags")
        if not t or "building" in t or "building:part" in t:
            continue
        ids = w["nodes"]
        closed = ids[0] == ids[-1]
        if t.get("natural") == "coastline":
            coast_ways.append(ids)
            continue
        if w["id"] in used:
            continue
        pts_all = [nodes[i] for i in ids if i in nodes]
        if not any(in_box(x, z, 30) for x, z in pts_all):
            continue
        if "highway" in t:
            k = t["highway"].replace("_link", "")
            if k not in ROAD_W or t.get("tunnel") in ("yes", "building_passage") and k not in WALK:
                continue
            if t.get("tunnel") == "yes" or t.get("indoor") == "yes" or (num(t.get("level")) or 0) != 0 and k in WALK:
                continue                       # underground and indoor walks (Tower City, skywalks) are not street level
            if closed and (t.get("area") == "yes") and k in ("pedestrian", "footway"):
                ring = simplify_ring(ring_of(ids), 0.6)
                if len(ring) >= 3 and abs(area(ring)) > 20:
                    a_ = {"k": "plaza", "r": dm(ring)}
                    if t.get("name"):
                        a_["n"] = t["name"]
                    areas.append(a_)
                continue
            width = metres(t.get("width")) or (num(t.get("lanes")) or 0) * 3.4 or ROAD_W[k]
            for pts in clip_line(dp(pts_all, 0.6)):
                r = {"k": "walk" if k in WALK else "road", "w": round(width, 1), "p": dm(pts)}
                if t.get("name"):
                    r["n"] = t["name"]
                if t.get("bridge") and t.get("bridge") != "no":
                    r["br"] = int(num(t.get("layer")) or 1)
                if k == "steps":
                    r["st"] = 1
                if r["k"] == "road":
                    r["c"] = k
                    if num(t.get("lanes")):
                        r["l"] = int(num(t["lanes"]))
                    if t.get("oneway") in ("yes", "1", "true") or t.get("junction") == "roundabout":
                        r["o"] = 1
                    elif t.get("oneway") == "-1":
                        r["o"] = -1
                    road_ways.append((len(roads), ids, pts))
                roads.append(r)
        elif t.get("railway") in ("rail", "light_rail", "subway", "tram") :
            for pts in clip_line(dp(pts_all, 0.5)):
                r = {"k": t["railway"], "p": dm(pts)}
                for src, dst in (("name", "n"), ("tunnel", "tu"), ("bridge", "br"), ("service", "sv"), ("layer", "ly")):
                    if t.get(src) and t.get(src) != "no":
                        r[dst] = t[src]
                rails.append(r)
        else:
            k = None
            v = t.get("landuse") or t.get("leisure") or t.get("natural") or ""
            if v in ("grass", "meadow", "village_green", "recreation_ground", "park", "garden", "grassland",
                     "playground", "flowerbed", "dog_park"):
                k = "grass"
            elif v in ("forest", "wood", "scrub"):
                k = "wood"
            elif v in ("water", "basin") or t.get("amenity") == "fountain" or v == "swimming_pool":
                k = "water"
            elif v in ("pitch", "track"):
                k = "pitch"
            elif v in ("sand", "beach"):
                k = "sand"
            elif t.get("amenity") == "parking" and t.get("parking") not in ("underground", "multi-storey"):
                k = "parking"
            elif t.get("man_made") in ("pier", "breakwater", "groyne", "quay"):
                k = "pier" if t["man_made"] in ("pier", "quay") else "rock"
            elif v == "railway":
                k = "rail"
            elif t.get("place") == "square" or v == "plaza":
                k = "plaza"
            if not k:
                continue
            if closed:
                ring = simplify_ring(ring_of(ids), 1.0 if k != "water" else 0.4)
                if len(ring) >= 3 and abs(area(ring)) > (6 if k == "water" else 20) and in_box(*centroid(ring), 60):
                    a_ = {"k": k, "r": dm(ring)}
                    if t.get("name"):
                        a_["n"] = t["name"]
                    areas.append(a_)
            elif k in ("pier", "rock"):          # a pier or breakwater mapped as a line: a strip
                pts = dp(pts_all, 0.5)
                if len(pts) >= 2:
                    roads.append({"k": "walk", "w": metres(t.get("width")) or (4 if k == "pier" else 6), "p": dm(pts),
                                  "pier": k, **({"n": t["name"]} if t.get("name") else {})})
    for r in rels:                                   # multipolygon water and parks
        t = r.get("tags", {})
        if r["id"] in used or "building" in t or "building:part" in t:
            continue
        v = t.get("natural") or t.get("leisure") or ""
        k = "water" if v == "water" else "grass" if v in ("park", "garden") else None
        if not k:
            continue
        outers = [ways[m["ref"]]["nodes"] for m in r["members"]
                  if m["type"] == "way" and m.get("role") != "inner" and m["ref"] in ways]
        for ids in stitch(outers):
            ring = simplify_ring(ring_of(ids), 1.0)
            if len(ring) >= 3 and abs(area(ring)) > 20 and in_box(*centroid(ring), 60):
                areas.append({"k": k, "r": dm(ring), **({"n": t["name"]} if t.get("name") else {})})

    # Lake Erie is a natural=water multipolygon in OSM: its outer ways that pass near the box are the shoreline
    # (harbour basins, piers and breakwaters included). Inner ways are islands or enclosed structures.
    for r in rels:
        if r.get("tags", {}).get("name") == "Lake Erie" and r["tags"].get("natural") == "water":
            for m in r["members"]:
                if m["type"] == "way" and m["ref"] in ways:
                    ids = ways[m["ref"]]["nodes"]
                    if any(i in nodes and in_box(*nodes[i], 1500) for i in ids):
                        coast_ways.append(ids)
    coast = []
    for ids in chain(coast_ways):
        pts = dp([nodes[i] for i in ids if i in nodes], 0.5)
        if len(pts) >= 2:
            coast.append(dm(pts))

    trees = []
    lamps = []
    for nid, t in node_tags.items():
        x, z = nodes[nid]
        if not in_box(x, z) or in_campus_box(x, z):
            continue
        if t.get("natural") == "tree":
            trees.append((x, z))
        elif t.get("highway") == "street_lamp":
            lamps.append((x, z))

    # --- streets.json: junctions, signals, crossings, stops ---------------------------------------------------
    signal_ids, crossings, stops = set(), [], []
    for nid, t in node_tags.items():
        x, z = nodes[nid]
        if not in_box(x, z):
            continue
        if t.get("highway") == "traffic_signals":
            signal_ids.add(nid)
        if in_campus_box(x, z):
            continue
        if t.get("highway") == "crossing":
            crossings += [round(x, 1), round(z, 1)]
        elif t.get("name") and (t.get("highway") == "bus_stop" or t.get("public_transport") or t.get("railway") in ("station", "stop", "tram_stop")):
            stops.append({"n": t["name"], "x": round(x, 1), "z": round(z, 1), "net": t.get("network", ""),
                          "ref": t.get("route_ref", ""), "rail": 1 if t.get("railway") or t.get("train") == "yes" or t.get("light_rail") == "yes" or t.get("subway") == "yes" else 0})
    signal_pts = [nodes[i] for i in signal_ids]
    uses = {}
    for idx, ids, pts in road_ways:
        for nid in set(ids):
            uses.setdefault(nid, []).append((idx, pts))
    junctions = []
    for nid, lst in uses.items():
        if len(lst) < 2 or nid not in nodes:
            continue
        x, z = nodes[nid]
        if not in_box(x, z) or in_campus_box(x, z):
            continue
        # Downtown's signals are mostly mapped on the approaches, not on the junction node: a signal within 28 m counts.
        sig = nid in signal_ids or any((x - sx) ** 2 + (z - sz) ** 2 < 28 * 28 for sx, sz in signal_pts)
        junctions.append({"x": round(x, 1), "z": round(z, 1), "sig": 1 if sig else 0,
                          "r": [[idx, round(along(pts, x, z), 1)] for idx, pts in lst]})

    # --- pois ----------------------------------------------------------------------------------------------------
    pois = []

    def poi(t, x, z, osm_ref):
        if not t.get("name") or not in_box(x, z) or in_campus_box(x, z):
            return
        kind = t.get("shop") and "shop:" + t["shop"] or t.get("amenity") and "amenity:" + t["amenity"] or \
            t.get("tourism") and "tourism:" + t["tourism"] or t.get("historic") and "historic:" + t["historic"] or \
            t.get("railway") and "railway:" + t["railway"] or t.get("leisure") and "leisure:" + t["leisure"] or ""
        if not kind or kind in ("amenity:parking", "amenity:parking_entrance", "amenity:bench", "amenity:bicycle_parking"):
            return
        p = {"n": t["name"], "k": kind, "x": round(x, 1), "z": round(z, 1), "osm": osm_ref}
        addr = " ".join(v for v in (t.get("addr:housenumber"), t.get("addr:street")) if v)
        if addr:
            p["addr"] = addr
        for a, b in (("cuisine", "cuisine"), ("opening_hours", "hours"), ("website", "web"), ("brand", "brand"), ("level", "level"), ("disused", "disused")):
            if t.get(a):
                p[b] = t[a]
        pois.append(p)

    for nid, t in node_tags.items():
        poi(t, *nodes[nid], "n%d" % nid)
    for w in ways.values():
        t = w.get("tags") or {}
        if t.get("name") and (t.get("shop") or t.get("amenity") or t.get("tourism") or t.get("historic") or t.get("leisure")):
            ring = ring_of(w["nodes"])
            if ring:
                poi(t, *centroid(ring), "w%d" % w["id"])

    # --- transit routes (relations) ------------------------------------------------------------------------------
    routes = []
    for r in rels:
        t = r.get("tags", {})
        if t.get("type") != "route" or t.get("route") not in ("bus", "subway", "light_rail", "tram"):
            continue
        segs = []
        for m in r["members"]:
            if m["type"] == "way" and m["ref"] in ways and m.get("role", "") in ("", "forward", "backward"):
                pts = [nodes[i] for i in ways[m["ref"]]["nodes"] if i in nodes]
                pts = [p for p in pts if in_box(p[0], p[1], 200)]
                if len(pts) >= 2:
                    segs.append(dm(dp(pts, 1.0)))
        if segs:
            routes.append({"ref": t.get("ref", ""), "n": t.get("name", ""), "k": t["route"], "net": t.get("network", ""),
                           "op": t.get("operator", ""), "segs": segs})

    world = {
        "origin": [LAT0, LON0], "bbox": [S, W, N, E], "campus_bbox": [CS, CW, CN, CE], "k": [KX, KZ],
        "campus": campus_world["campus"], "buildings": buildings, "names": names, "roads": roads, "areas": areas,
        "trees": dm(trees), "lamps": dm(lamps), "rails": rails, "coast": coast,
    }
    os.makedirs(DATA, exist_ok=True)
    json.dump(world, open(os.path.join(DATA, "world.json"), "w"), separators=(",", ":"))
    json.dump({"junctions": junctions, "crossings": crossings, "stops": stops},
              open(os.path.join(DATA, "streets.json"), "w"), separators=(",", ":"))
    json.dump(pois, open(os.path.join(DATA, "pois.json"), "w"), separators=(",", ":"), ensure_ascii=False)
    json.dump(routes, open(os.path.join(DATA, "routes.json"), "w"), separators=(",", ":"), ensure_ascii=False)
    json.dump(tags_out, open(os.path.join(DATA, "osm_building_tags.json"), "w"), separators=(",", ":"), ensure_ascii=False)
    hs = {}
    for b in buildings:
        hs[b["hs"]] = hs.get(b["hs"], 0) + 1
    print(f"buildings {len(buildings)} ({sum(1 for b in buildings if 'of' in b)} parts; {n_replaced} outlines replaced by "
          f"their parts; {n_campus_parts} campus parts skipped), named outlines {len(names)}")
    print("height sources:", hs)
    print(f"roads {len(roads)} ({sum(1 for r in roads if r['k'] == 'road')} drivable), areas {len(areas)} "
          f"{ {k: sum(1 for a in areas if a['k'] == k) for k in sorted(set(a['k'] for a in areas))} }")
    print(f"trees {len(trees)}, mapped lamps {len(lamps)}, rails {len(rails)}, coast lines {len(coast)} "
          f"({sum(len(c) // 2 for c in coast)} points)")
    print(f"junctions {len(junctions)} ({sum(j['sig'] for j in junctions)} signalised), crossings {len(crossings) // 2}, "
          f"stops {len(stops)}, pois {len(pois)}, routes {len(routes)}")
    for f in ("world.json", "streets.json", "pois.json", "routes.json", "osm_building_tags.json"):
        print(f, os.path.getsize(os.path.join(DATA, f)) // 1024, "KB")


if __name__ == "__main__":
    main()
