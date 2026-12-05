#!/usr/bin/env python3
"""Fetch OpenStreetMap data for downtown Cleveland and the lakefront (the area west and north of the campus map).

    python3 tools/downtown/fetch_osm.py [--refetch]

The raw Overpass reply is cached in private/downtown/osm.json (not in git: about 10 MB; refetch to rebuild).
tools/downtown/build_data.py turns it into data/downtown/world.json. Map data (c) OpenStreetMap contributors (ODbL).
"""
import json, os, sys, time, urllib.parse, urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "private", "downtown", "osm.json")
# South, west, north, east. West of the Cuyahoga's east bank at Tower City; north past the harbour breakwater;
# east to the campus map's east edge (the strip north of campus to the shoreline); south as the campus map.
S, W, N, E = 41.4925, -81.7040, 41.5160, -81.6620
BB = f"({S},{W},{N},{E})"
QUERY = f"""
[out:json][timeout:240];
(
  way["building"]{BB};
  relation["building"]{BB};
  way["building:part"]{BB};
  relation["building:part"]{BB};
  way["highway"]{BB};
  way["railway"]{BB};
  way["landuse"]{BB};
  way["leisure"]{BB};
  relation["leisure"]{BB};
  way["natural"]{BB};
  relation["natural"="water"]{BB};
  way["waterway"]{BB};
  way["man_made"]{BB};
  way["amenity"="parking"]{BB};
  way["amenity"="fountain"]{BB};
  way["barrier"]{BB};
  way["bridge"]{BB};
  node["natural"="tree"]{BB};
  node["highway"~"traffic_signals|crossing|bus_stop|street_lamp"]{BB};
  node["public_transport"]{BB};
  node["railway"~"station|stop|tram_stop|subway_entrance"]{BB};
  node["shop"]{BB};
  node["amenity"]{BB};
  node["tourism"]{BB};
  node["historic"]{BB};
  node["man_made"]{BB};
  way["shop"]{BB};
  way["tourism"]{BB};
  way["historic"]{BB};
  relation["route"~"bus|subway|light_rail|tram"]{BB};
);
out body;
>;
out skel qt;
"""
MIRRORS = ["https://overpass-api.de/api/interpreter", "https://overpass.kumi.systems/api/interpreter",
           "https://overpass.private.coffee/api/interpreter"]


def main():
    if os.path.exists(OUT) and "--refetch" not in sys.argv:
        print("cached:", OUT, os.path.getsize(OUT), "bytes")
        return
    body = urllib.parse.urlencode({"data": QUERY}).encode()
    for attempt in range(3):
        for url in MIRRORS:
            try:
                req = urllib.request.Request(url, data=body, headers={"User-Agent": "campus-sim-bake/0.1"})
                raw = urllib.request.urlopen(req, timeout=260).read()
                d = json.loads(raw)
                os.makedirs(os.path.dirname(OUT), exist_ok=True)
                open(OUT, "wb").write(raw)
                print("fetched from", url, len(raw), "bytes,", len(d["elements"]), "elements")
                return
            except Exception as e:
                print("mirror failed:", url, e)
        time.sleep(10 * (attempt + 1))
    raise SystemExit("all Overpass mirrors failed")


if __name__ == "__main__":
    main()
