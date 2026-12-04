#!/usr/bin/env python3
"""Write research/reference-index.md: one row per building (all of data/world.json) and per outdoor feature, with its
source, what the source shows, what it does not show, and one label: verified / approximate / no reference.
The hand-written entries below are the only place a building gets more than "no reference"; each cites a source that
was viewed this session (VIEWED) or is recorded with a source in the old project's research files (RECORDED).
    python3 tools/reference_index.py
"""
import json, os, collections

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
W = json.load(open(os.path.join(ROOT, 'data', 'world.json')))
P = json.load(open(os.path.join(ROOT, 'data', 'places.json')))['places']
VIEW_DATE = '2026-12-02'
C = 'https://commons.wikimedia.org/wiki/File:'

# id -> (label, model, sources, shows, does not show / guessed, viewed this session?)
KNOWN = {
    353119792: ('approximate', 'models/fenn-tower.glb',
                f'{C}FennTCSU.jpg; {C}Fenn_Tower.jpg; {C}FennCSUCLE.jpg (Commons); OSM height 81.1 m',
                'buff brick with paler stone base, recessed window strips between piers, stepped shoulders, decorated crown, lower podium',
                'north and east faces; which end the tower stands on; tower plan size; podium height', True),
    353119402: ('approximate', 'models/schwartz-library.glb + models/rhodes-tower.glb',
                f'{C}CLERHODES.jpg; {C}Rhodes_Tower.jpg (Commons); OSM way 285558413 (Rhodes, building:part, height 110.6 m)',
                'Rhodes: pale concrete, 11 slots of small windows, dark band under a solid crown, blank lower band. Podium: heavy block, deep roof slab, tall fins, dark recessed glass',
                'storey count of the slot zone; podium walls away from the photographed corner; the "CSU" crown letters are left out on purpose (no wordmarks)', True),
    353119400: ('approximate', 'models/student-center.glb',
                f'{C}Cleveland_State_University,_Cleveland,_OH_(27420355137).jpg; CSU master plan Part 2 fig. 4.1 (recorded)',
                'pale stone panels, large green-tinted curtain wall, punched windows, thin roof edge',
                'which walls are glass beyond the photographed one; the photo is not labelled as the Student Center (identified from Rhodes behind it); height', True),
    353119401: ('approximate', 'models/berkman-hall.glb',
                f'{C}CSU_Main_Class_Room_building.JPG',
                'bowed green-tinted glass front about five storeys, white floor bands, roof sunshade, beige precast walls with punched windows',
                'which wall carries the bow; bow length/depth; the other walls; rooftop plant', True),
    53639570: ('approximate', 'models/wolstein-center.glb',
               f'{C}Wolstein_Center_Entrance.jpg',
               'curved drum of ribbed light-grey metal, sloped glass band, glazed entrance behind round columns, brown brick round stair tower',
               'height (19 m guessed, not mapped); the east wing; lettering left out on purpose; stair towers not modelled', True),
    353119328: ('approximate', 'models/campus-buildings.glb',
                f'{C}Cleveland_Marshall_College_of_Law.JPG',
                'brown brick with wide dark windows, pale stone entrance front with square piers, glazed bridge, round drum',
                'stone entrance front, bridge and drum not modelled; other walls repeat the brick treatment', True),
    353119166: ('approximate', 'models/campus-buildings.glb', f'{C}CSU_Music_Communication_Building.JPG',
                'pale concrete, thin dark horizontal window bands, round concrete stair tower, white pyramid skylights',
                'stair tower and skylights not modelled; other walls repeat the bands', True),
    353119810: ('approximate', 'models/campus-buildings.glb', f'{C}CSU_Science_and_Research_Center.JPG',
                'pale beige block with a continuous dark window band (mostly hidden by trees and a sculpture)',
                'almost everything below the top band; other walls', True),
    353118744: ('approximate', 'models/campus-buildings.glb', f'{C}Maxine_Goodman_Levin_College_Of_Urban_Affairs.JPG',
                'blue reflective curtain wall on a pale stone base, a taller glass block at one end',
                'other walls; heights of the parts', True),
    353118869: ('approximate', 'models/campus-buildings.glb', f'{C}Nance_College_Of_Business_Administration1.JPG',
                'curved blue reflective curtain wall, a plain beige block rising behind',
                'dimensions of the setback block; other walls', True),
    353120253: ('approximate', 'models/campus-buildings.glb',
                f'{C}University_Hall,_Cleveland_State_University.jpg (recorded); case.edu ECH article (recorded)',
                'dark red brick, three storeys, stone-framed windows and bays, stone cornice, hipped roof, chimneys',
                'bay sizes and chimney positions; not re-viewed this session', False),
    353119884: ('approximate', 'models/campus-buildings.glb (remodelled 2026-12-02 from the photo: glassbox recipe)',
                'https://www.archdaily.com/941107/washkewicz-college-of-engineering-hed (HED, photos by Brian Hart)',
                'four storeys of glass curtain wall in pale metal frame bands, thin projecting roof, glazed corners, brick Fenn Hall behind',
                'the old model was a grey box with punched windows: the reference won and it was remodelled; frame band spacing, glass tint, back walls and the makerspace are guessed', True),
    353120090: ('approximate', 'models/campus-buildings.glb',
                'Dunlop and Johnston portfolio p.40 (recorded in the old research/landmarks.md)',
                'materials and a raised glass volume', 'tower placement and height; not re-viewed this session', False),
    363490995: ('approximate', 'models/class-buildings.glb',
                'pcparch.com project page; csuohio.edu im-ext.jpg (recorded)',
                '3 storeys, pale cream panels, recessed ground glass, slot windows, glass corner entrance under a thin roof, amber panel',
                'which corner is the glass entrance; not re-viewed this session. OSM names this footprint "NEOMED Campus at CSU, Health/Counseling Services"', False),
    133048099: ('approximate', 'models/class-buildings.glb',
                'artsandsciences.csuohio.edu photos; freshwatercleveland.com Middough_Building.jpg (recorded)',
                '5 storeys, white terra cotta, ornamented piers, industrial windows on floors 3-5',
                'which face is ornate; south and east walls; not re-viewed this session', False),
    367473901: ('approximate', 'models/class-buildings.glb',
                'clevelandhistorical.org photo; ideastream.org directions page (recorded)',
                'Euclid front: 6 storeys, white terra cotta, shopfront glass, square dark windows, dentil cornice',
                'sides and back; the full-front photo predates the renovation; not re-viewed this session', False),
    353119791: ('approximate', 'models/class-buildings.glb',
                'smbhinc.com; engagecsu.com/visit; claddingcorp.com (recorded)',
                '3 storeys, cream fibre-cement panels, tan volumes, dark slot windows, glass stair tower, blue glass box',
                'which walls are tan/grey/rust; stair tower corner; not re-viewed this session', False),
}
HEIGHT_REFS = {k: v for k, v in json.load(open(os.path.join(ROOT, 'data', 'height_refs.json'))).items() if not k.startswith('_')}
NO_PHOTO_BATCH = {443870878, 104247593, 353119811, 510784003, 353119165, 104247603, 451583936, 353120409, 5406168,
                  387414102, 137993275, 120933098, 116620435, 53639569, 363490981}


def ring(flat):
    return [(flat[i] / 10.0, flat[i + 1] / 10.0) for i in range(0, len(flat), 2)]


def inside(pts, x, z):
    c = False
    j = len(pts) - 1
    for i in range(len(pts)):
        (ax, az), (bx, bz) = pts[i], pts[j]
        if (az > z) != (bz > z) and x < (bx - ax) * (z - az) / (bz - az) + ax:
            c = not c
        j = i
    return c


# The 1900 Euclid Lofts: the footprint holding its places.json point.
for p in P:
    if p['n'].startswith('1900 Euclid Lofts') or p.get('a', '').startswith('1900 Euclid'):
        for b in W['buildings']:
            if inside(ring(b['r']), p['at'][0], p['at'][1]) and b['id'] not in KNOWN:
                KNOWN[b['id']] = ('approximate', 'rule-built walls, style from the photo (dark brown brick)',
                                  'https://www.forrent.com/oh/cleveland/the-lofts/hq50xv3 ("1900 Euclid Lofts - Outside")',
                                  'dark brown brick, eight storeys, tall paired sash windows, shopfront base',
                                  'exact window layout (generic grid); side and back walls; height from OSM levels or guess', True)
                break

# Photo research that came after the hand-written KNOWN list (each file written by its research pass, see research/).
def _load(name):
    f = os.path.join(ROOT, 'data', name)
    return json.load(open(f)) if os.path.exists(f) else {}
CAMPUS_REFS = _load('campus_refs.json')        # research/campus-photos-2026-12-02.md: the 15 type-recipe CSU buildings
PLACE_REFS = _load('building_refs.json')       # research/place-buildings-2026-12-02.md: buildings hosting places
OSM_TAGS = _load('osm_building_tags.json')     # tools/osm_tags.py
LABEL_NUM = {'no reference': 0, 'approximate': 1, 'verified': 2}
labels = {}

rows, counts = [], collections.Counter()
for b in sorted(W['buildings'], key=lambda b: (not b.get('c'), not b.get('n'), b.get('n') or '', b['id'])):
    hs = {'guess': 'guessed', 'levels': 'from OSM levels', 'height': 'OSM height'}[b['hs']]
    if str(b['id']) in HEIGHT_REFS:
        hr = HEIGHT_REFS[str(b['id'])]
        b = dict(b, h=hr['h'])
        hs = f"from {hr['storeys']} storeys ({hr['src']}; metres per storey guessed)"
    if b['id'] == 367476616:
        hs += '; tower band along Euclid 82.9 m (CTBUH, Wikipedia; band depth guessed)'
    if b['id'] in KNOWN:
        lab, model, src, shows, notshown, viewed = KNOWN[b['id']]
        src += f' — viewed {VIEW_DATE}' if viewed else ' — recorded, not re-viewed this session'
    elif str(b['id']) in CAMPUS_REFS:
        r = CAMPUS_REFS[str(b['id'])]
        lab, src = r['label'], (r.get('src') or 'none found')
        model = 'models/campus-buildings.glb (' + ('recipe from the photo' if lab != 'no reference' else 'old recipe by building type: no photo found') + ')'
        shows, notshown = r.get('shows') or '—', r.get('not_shown') or '—'
        if lab != 'no reference':
            src += f' — viewed {VIEW_DATE}'
    elif str(b['id']) in PLACE_REFS:
        r = PLACE_REFS[str(b['id'])]
        lab, src = r.get('label', 'approximate'), r['src'] + f' — viewed {VIEW_DATE}'
        model = f"rule-built walls, style {r['style']} {r['tone']} from the photo"
        shows, notshown = r.get('shows', 'wall material and colour'), r.get('not_shown', 'window layout (generic grid); unseen walls; height from OSM or guessed')
    elif b['id'] in NO_PHOTO_BATCH:
        lab, model, src = 'no reference', 'models/campus-buildings.glb (old recipe by building type)', 'none found'
        shows, notshown = '—', 'everything above the footprint: the walls, windows and colours are the old game\'s recipe, unverified (see the a/b question in DESIGN.md)'
    else:
        lab, model, src = 'no reference', 'rule-built footprint, generic windows (placed by rule)', 'OSM footprint only'
        shows, notshown = 'footprint position and outline', 'walls, windows, colours (seeded generic family)'
    if str(b['id']) in OSM_TAGS and lab == 'no reference':
        t = OSM_TAGS[str(b['id'])]
        lab = 'approximate'
        shows = 'OSM tags: ' + ', '.join(f'{k}={v}' for k, v in t.items())
        notshown = 'windows and everything the tags do not say (generic grid); roof height guessed unless tagged'
        model = 'rule-built, colour / material / roof shape from OSM tags'
    # Owner's rule (3 Dec 2026): verified = every street-facing side matches photos that were viewed; unseen sides
    # are noted, not held against it. A ref says so with `street_verified` (which sides, which photo). Without it a
    # sourced building stays approximate: its street fronts still have something unmodelled, estimated or generic.
    ref = CAMPUS_REFS.get(str(b['id'])) or PLACE_REFS.get(str(b['id'])) or {}
    if ref.get('street_verified'):
        lab = 'verified'
        shows += '; street sides checked: ' + ref['street_verified']
    counts[lab] += 1
    labels[str(b['id'])] = max(labels.get(str(b['id']), 0), LABEL_NUM[lab])
    rows.append(f"| {b['id']} | {b.get('n') or '(unnamed)'} | {'yes' if b.get('c') else ''} | {b['h']} m, {hs} | {model} | {src} | {shows} | {notshown} | **{lab}** |")

FEATURES = [
    ('Footprints, streets, footpaths, areas, coastline', 'OpenStreetMap (old data/world.json, setting.json)', 'positions and outlines', 'kerb heights, surface materials', 'verified (positions; tests/test_geo.gd)'),
    ('Building heights', 'OSM height (9), building:levels (154)', 'height or storey count', '1,344 of 1,507 heights are guessed and marked so above', 'approximate'),
    ('Lane lines, stop bars, zebra crossings, curbs', 'old data/streets.json (from OSM junctions, signals, crossings)', 'where junctions, signals and crossings are', 'line styles, crossing paint, kerb shape: placed by rule', 'approximate'),
    ('Traffic lights', 'OSM highway=traffic_signals (streets.json)', 'which junctions have signals', 'head design, phases (old game\'s 46 s cycle)', 'approximate'),
    ('HealthLine stations', 'OSM stops (streets.json); research/playhouse-square.md (median stations, Wikipedia/riderta)', 'station names and positions, median platforms', 'platform and shelter shapes: guessed', 'approximate'),
    ('Trees', 'OSM natural=tree (158, 10 with species)', 'mapped tree spots', '~2,400 of ~2,545 are scatter/street trees placed by rule; species mostly unknown', 'approximate (mapped) / placed by rule'),
    ('Lamps (380), benches, bins, bike racks, wayfinding', 'none: the old game placed them by rule along footpaths', '—', 'real positions and designs', 'no reference (placed by rule)'),
    ('Place signs (38 entries in places.json)', 'research/places.md: each place checked against a listing; Google Maps listings 2026-12-02 (recorded)', 'names, kinds, addresses', 'storefront looks; sign colours are plain choices, no logos', 'approximate'),
    ('GE Chandelier', f'{C}GE-Chandelier-at-night.jpg (viewed {VIEW_DATE}); Guinness/playhousesquare.org facts (recorded)', 'tiers, gold arms from corners, size 20 ft x 17 ft', 'which corners; arm curve', 'approximate'),
    ('Playhouse Square sign', f'{C}Playhouse_Square_sign_at_night.png (viewed {VIEW_DATE})', 'two rising lines of bulb letters on a purple-lit lattice above a low building', 'exact size; the bulbs look warm yellow in this photo, the record says white', 'approximate'),
    ('Playhouse marquees, gateway arches', 'text sources only (research/playhouse-square.md)', 'materials (bronze/gold, copper-coloured arches)', 'no photo seen of the 2023 marquees or the arches: shapes guessed', 'approximate'),
    ('Krenzler Field and dome', 'places.json source; one page for dome size (research/places.md)', '1,680 seats, FieldTurf, winter dome', 'grandstand side and length, dome seams', 'approximate'),
    ('Downtown skyline', 'OSM positions and heights (old data/setting.json)', 'where the towers stand and how tall', 'shapes: plain blocks; Key Tower, Terminal Tower and others get a simple massing from the old game, not re-checked against photos', 'approximate'),
    ('Innerlink sky bridges (9)', 'CSU route list (research/classrooms.md, old repo); OSM maps only the Law - Music & Communication bridge', 'that the Innerlink runs on the 2nd level with sky bridges between those buildings; one bridge position', 'the other 8 positions are interpreted; glass, slab, posts and colours are the old game\'s guess; no photo viewed', 'approximate'),
    ('Lake Erie', 'OSM coastline', 'the shore', 'water colour', 'verified (shore position)'),
    ('Sky, clouds, weather, seasons, snow', 'Open-Meteo (live weather); sun position computed', 'weather state, sun direction', 'the painted look is the old game\'s, not a measurement', 'approximate'),
]

out = [f'# Reference index (generated by tools/reference_index.py, {VIEW_DATE})', '',
       'One row per building in data/world.json and per outdoor feature. Labels (owner\'s rule, 3 Dec 2026): '
       '**verified** (every street-facing side matches photos that were viewed; unseen sides are noted), '
       '**approximate** (sourced, but something on a street-facing side is unmodelled, estimated or generic: see '
       '"Does not show / guessed"), **no reference** (no photo or plan: footprint and height only; the look is placed '
       'by rule, generic windows and wall material only). '
       'The reference wins over the old game; differences are noted.', '',
       f'Buildings: {sum(counts.values())} — verified {counts["verified"]}, approximate {counts["approximate"]}, '
       f'no reference {counts["no reference"]}. Audit of 3 Dec 2026: no sourced building is verified yet, because each '
       f'still has a street-facing gap (generic window grids on rule-built fronts; unmodelled or estimated features '
       f'on the campus recipes).', '',
       '## Outdoor features', '', '| Feature | Source | Shows | Does not show / guessed | Label |', '|---|---|---|---|---|']
out += [f'| {a} | {b} | {c} | {d} | **{e}** |' for a, b, c, d, e in FEATURES]
out += ['', '## Buildings (campus first, then named, then the rest)', '',
        '| OSM id | Name | Campus | Height | Model | Source | Shows | Does not show / guessed | Label |',
        '|---|---|---|---|---|---|---|---|---|'] + rows
open(os.path.join(ROOT, 'research', 'reference-index.md'), 'w').write('\n'.join(out) + '\n')
json.dump(labels, open(os.path.join(ROOT, 'data', 'building_labels.json'), 'w'), sort_keys=True)
print(dict(counts))
