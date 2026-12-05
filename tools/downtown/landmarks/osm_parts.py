#!/usr/bin/env python3
"""What OpenStreetMap has for a building, in world metres, for anchoring a landmark model to the real footprint.
  python3 tools/downtown/landmarks/osm_parts.py "Terminal Tower"      (a name, part of a name, or an OSM id)
  python3 tools/downtown/landmarks/osm_parts.py --near -1542,315,120   (everything within 120 m of x,z)
Prints each outline and 3D part: id, name, height (and where it came from: height tag, levels, or a guess), y0
(min_height), the OSM tags kept, the centre, the size of its bounding box, and the ring as (x, z) corners.
World metres: +x east, +z south, origin at 41.5025, -81.6752. Looks in the downtown map and the campus map."""
import json, math, os, sys
ROOT = os.path.join(os.path.dirname(__file__), "..", "..", "..")
def load(p):
    with open(os.path.join(ROOT, p)) as f: return json.load(f)
down, campus = load("data/downtown/world.json"), load("data/world.json")
tags = load("data/downtown/osm_building_tags.json")
try: tags.update(load("data/osm_building_tags.json"))
except Exception: pass
names = {n["id"]: n["n"] for n in down.get("names", [])}
def ring(r): return [(r[i] / 10, r[i + 1] / 10) for i in range(0, len(r), 2)]
def show(b, where):
    rg = ring(b["r"]); xs = [p[0] for p in rg]; zs = [p[1] for p in rg]
    nm = b.get("n") or names.get(b["id"]) or (("part of " + str(names.get(b.get("of"), b.get("of")))) if b.get("of") else "")
    print("%s id %s  %s" % (where, b["id"], nm))
    print("   height %.1f m (%s)%s   centre (%.1f, %.1f)   box %.1f x %.1f m" % (b["h"], b.get("hs", "?"),
        "  y0 %.1f" % b["y0"] if b.get("y0") else "", sum(xs) / len(xs), sum(zs) / len(zs), max(xs) - min(xs), max(zs) - min(zs)))
    t = tags.get(str(b["id"]), {})
    if t: print("   tags", json.dumps(t))
    print("   ring", " ".join("(%.1f,%.1f)" % p for p in rg))
args = sys.argv[1:]
if not args: sys.exit(__doc__)
hits = 0
if args[0] == "--near":
    x, z, r = [float(v) for v in args[1].split(",")]
    for where, w in (("downtown", down), ("campus", campus)):
        for b in w["buildings"]:
            rg = ring(b["r"])
            if min(math.hypot(p[0] - x, p[1] - z) for p in rg) < r: show(b, where); hits += 1
        for a in w.get("areas", []):
            rg = ring(a["r"])
            if min(math.hypot(p[0] - x, p[1] - z) for p in rg) < r:
                print("%s area %s %s  centre (%.1f, %.1f)  ring %s" % (where, a["k"], a.get("n", ""), sum(p[0] for p in rg) / len(rg), sum(p[1] for p in rg) / len(rg), " ".join("(%.1f,%.1f)" % p for p in rg)))
else:
    q = args[0].lower()
    ids = {i for i, n in names.items() if q in n.lower()}
    for where, w in (("downtown", down), ("campus", campus)):
        for b in w["buildings"]:
            if str(b["id"]) == q or b.get("of") in ids or b["id"] in ids or q in (b.get("n") or "").lower() or str(b.get("of")) == q:
                show(b, where); hits += 1
print("%d found" % hits)
