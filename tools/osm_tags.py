#!/usr/bin/env python3
"""Extract the OSM appearance tags the world build uses (owner's rule: where OSM has a colour, roof shape, material
or levels, use it instead of a random pick). Reads the old game's raw Overpass dump (~/projects/csu-sim/data/osm.json,
read only) and writes data/osm_building_tags.json: {"<way id>": {"building:colour": ..., "roof:colour": ...,
"roof:shape": ..., "material": ...}} for buildings that carry any of them. Levels are already in world.json (hs).
    python3 tools/osm_tags.py
"""
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.expanduser('~/projects/csu-sim/data/osm.json')
KEYS = ('building:colour', 'roof:colour', 'roof:shape', 'material', 'building:material', 'roof:height')
out = {}
for e in json.load(open(SRC))['elements']:
    t = e.get('tags', {})
    if not t.get('building'):
        continue
    keep = {k: t[k] for k in KEYS if k in t}
    if keep and keep != {'roof:shape': 'flat'}:      # flat is what every block already gets
        out[str(e['id'])] = keep
json.dump(out, open(os.path.join(ROOT, 'data', 'osm_building_tags.json'), 'w'), indent=1, sort_keys=True)
print(len(out), 'buildings with appearance tags')
for k, v in sorted(out.items()):
    print(' ', k, v)
