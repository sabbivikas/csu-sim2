#!/usr/bin/env python3
"""Fetch the Cleveland harbour's breakwaters, outlying piers and navigation lights from OpenStreetMap (stage 3: the lake).

    python3 tools/downtown/fetch_lake.py [--refetch]

The main extract (tools/downtown/fetch_osm.py) stops at lat 41.5160 and lon -81.7040, short of the outer breakwater
and the pierhead lights. This asks Overpass for the whole harbour (lat 41.4950..41.5450, lon -81.7700..-81.6300) and
writes data/downtown/lake_extra.json in world metres (+x east, +z south, the game's projection):

    {"source": ..., "timestamp": <Overpass data timestamp>, "box": [S, W, N, E],
     "breakwaters": [{"id", "name", "kind": "breakwater"|"groyne", "closed", "in_extract", "p": [x0, z0, x1, z1, ...]}],
     "piers":       [the same, only man_made=pier ways with no node inside the main extract's box],
     "lights":      [{"id", "type": "node"|"way", "name", "x", "z", "tags": {...}}]}

`in_extract` is true when at least one of the way's nodes lies inside the main extract's box, so the way is already in
private/downtown/osm.json (do not draw it twice). `closed` is true when the way is a ring (an area), and then the
last point repeats the first. The raw reply is cached in private/downtown/osm_lake.json (not in git).
Map data (c) OpenStreetMap contributors (ODbL).
"""
import json, os, sys, time, urllib.parse, urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
RAW = os.path.join(ROOT, "private", "downtown", "osm_lake.json")
OUT = os.path.join(ROOT, "data", "downtown", "lake_extra.json")
# South, west, north, east: the harbour from Edgewater to Gordon Park, out past the outer breakwater.
S, W, N, E = 41.4950, -81.7700, 41.5450, -81.6300
# The main extract's box (fetch_osm.py).
XS, XW, XN, XE = 41.4925, -81.7040, 41.5160, -81.6620
BB = f"({S},{W},{N},{E})"
QUERY = f"""
[out:json][timeout:180];
(
  way["man_made"~"^(breakwater|groyne|pier)$"]{BB};
  relation["man_made"~"^(breakwater|groyne|pier)$"]{BB};
  node["man_made"~"^(lighthouse|beacon)$"]{BB};
  way["man_made"~"^(lighthouse|beacon)$"]{BB};
  node["man_made"="tower"]["tower:type"~"light|navigation|beacon"]{BB};
  node["seamark:type"]{BB};
  way["seamark:type"]{BB};
);
out body;
>;
out skel qt;
"""
MIRRORS = ["https://overpass-api.de/api/interpreter", "https://overpass.kumi.systems/api/interpreter",
           "https://overpass.private.coffee/api/interpreter"]
# Seamark types that are lights or fixed marks someone could see from the shore (buoys are left out: they are
# lifted for the winter and are too small to matter here; they stay in the raw cache).
LIGHT_SEAMARKS = ("light_major", "light_minor", "light_vessel", "light_float", "landmark", "beacon_lateral",
                  "beacon_cardinal", "beacon_isolated_danger", "beacon_safe_water", "beacon_special_purpose",
                  "fog_signal")


def wx(lon):
    return (lon + 81.6752) * 83370.53224677072


def wz(lat):
    return -(lat - 41.5025) * 110574.0


def fetch():
    if os.path.exists(RAW) and "--refetch" not in sys.argv:
        print("cached:", RAW, os.path.getsize(RAW), "bytes")
        return json.load(open(RAW))
    body = urllib.parse.urlencode({"data": QUERY}).encode()
    for attempt in range(3):
        for url in MIRRORS:
            try:
                req = urllib.request.Request(url, data=body, headers={"User-Agent": "campus-sim-bake/0.1"})
                raw = urllib.request.urlopen(req, timeout=200).read()
                d = json.loads(raw)
                os.makedirs(os.path.dirname(RAW), exist_ok=True)
                open(RAW, "wb").write(raw)
                print("fetched from", url, len(raw), "bytes,", len(d["elements"]), "elements")
                return d
            except Exception as e:
                print("mirror failed:", url, e)
        time.sleep(10 * (attempt + 1))
    raise SystemExit("all Overpass mirrors failed")


def in_main(lat, lon):
    return XS <= lat <= XN and XW <= lon <= XE


def main():
    d = fetch()
    nodes = {e["id"]: e for e in d["elements"] if e["type"] == "node"}
    ways = {e["id"]: e for e in d["elements"] if e["type"] == "way"}
    breakwaters, piers, lights = [], [], []
    piers_partly_in = 0

    def line(way, kind):
        pts = [nodes[n] for n in way["nodes"] if n in nodes]
        if len(pts) < 2:
            return None
        p = []
        for n in pts:
            p += [round(wx(n["lon"]), 1), round(wz(n["lat"]), 1)]
        return {"id": way["id"], "name": way.get("tags", {}).get("name", ""), "kind": kind,
                "closed": len(way["nodes"]) > 2 and way["nodes"][0] == way["nodes"][-1],
                "in_extract": any(in_main(n["lat"], n["lon"]) for n in pts), "p": p}

    # Ways that are only members of a tagged multipolygon relation carry no tags of their own: give them the
    # relation's kind and name.
    inherited = {}
    for r in (e for e in d["elements"] if e["type"] == "relation"):
        kind = r.get("tags", {}).get("man_made")
        for m in r.get("members", []):
            if m["type"] == "way" and m.get("role", "outer") in ("outer", ""):
                inherited[m["ref"]] = (kind, r.get("tags", {}).get("name", ""))

    for w in sorted(ways.values(), key=lambda e: e["id"]):
        tags = w.get("tags", {})
        kind = tags.get("man_made")
        name = None
        if kind not in ("breakwater", "groyne", "pier") and w["id"] in inherited:
            kind, name = inherited[w["id"]]
        if kind in ("breakwater", "groyne"):
            rec = line(w, kind)
            if rec:
                if name and not rec["name"]:
                    rec["name"] = name
                breakwaters.append(rec)
        elif kind == "pier":
            rec = line(w, kind)
            if rec:
                if rec["in_extract"]:
                    piers_partly_in += 1
                else:
                    if name and not rec["name"]:
                        rec["name"] = name
                    piers.append(rec)

    def is_light(tags):
        if tags.get("man_made") in ("lighthouse", "beacon"):
            return True
        if tags.get("man_made") == "tower" and tags.get("tower:type"):
            return True
        if tags.get("seamark:type") == "landmark":      # a conspicuous mast or chimney is only a light if it is lit
            return any(k.startswith("seamark:light:") for k in tags)
        return tags.get("seamark:type") in LIGHT_SEAMARKS

    for e in sorted(d["elements"], key=lambda e: (e["type"], e["id"])):
        tags = e.get("tags")
        if not tags or not is_light(tags):
            continue
        if e["type"] == "node":
            lat, lon = e["lat"], e["lon"]
        elif e["type"] == "way":
            pts = [nodes[n] for n in e["nodes"] if n in nodes]
            if not pts:
                continue
            if len(pts) > 1 and e["nodes"][0] == e["nodes"][-1]:
                pts = pts[:-1]
            lat = sum(n["lat"] for n in pts) / len(pts)
            lon = sum(n["lon"] for n in pts) / len(pts)
        else:
            continue
        lights.append({"id": e["id"], "type": e["type"],
                       "name": tags.get("name") or tags.get("seamark:name") or "",
                       "x": round(wx(lon), 1), "z": round(wz(lat), 1), "tags": tags})

    out = {"source": "OpenStreetMap via Overpass API (c) OpenStreetMap contributors, ODbL; tools/downtown/fetch_lake.py",
           "timestamp": d.get("osm3s", {}).get("timestamp_osm_base", ""),
           "box": [S, W, N, E],
           "breakwaters": breakwaters, "piers": piers, "lights": lights}
    with open(OUT, "w") as f:
        json.dump(out, f, separators=(",", ":"))
        f.write("\n")
    xs = [v for b in breakwaters for v in b["p"][0::2]]
    zs = [v for b in breakwaters for v in b["p"][1::2]]
    print("wrote", OUT, os.path.getsize(OUT), "bytes; data timestamp", out["timestamp"])
    print(" breakwaters/groynes:", len(breakwaters), "(", sum(1 for b in breakwaters if b["kind"] == "groyne"),
          "groynes;", sum(1 for b in breakwaters if b["in_extract"]), "already in the main extract )")
    if xs:
        print("  extent x %.1f..%.1f  z %.1f..%.1f" % (min(xs), max(xs), min(zs), max(zs)))
    print(" piers outside the main extract:", len(piers), "(", piers_partly_in, "more are in or cross the main box, left out )")
    print(" lights:", len(lights))
    for l in lights:
        print("  %s %d  %-44s x %.1f z %.1f" % (l["type"], l["id"], l["name"][:44], l["x"], l["z"]))


if __name__ == "__main__":
    main()
