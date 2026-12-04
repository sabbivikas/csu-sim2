"""Four class buildings off the main campus block, each modelled from photos of the real building, in one model.

    Blender --background --factory-startup --python tools/blender/class_buildings.py

Footprints and heights are the baked OpenStreetMap ones (absolute campus metres), so the game needs no placement.
What each photo showed, and what is still a guess, is in research/landmarks.md under "Class buildings (Dec 2)".
In this file y is north; the game's z is -y.
"""
import os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model, footprints, offset, edges

m = Model('class-buildings', {
    'cream': (0.87, 0.83, 0.73), 'tan': (0.80, 0.67, 0.42), 'rust': (0.55, 0.31, 0.19), 'amber': (0.82, 0.48, 0.15),
    'terra': (0.91, 0.89, 0.82), 'terra_trim': (0.80, 0.78, 0.70), 'party': (0.70, 0.66, 0.58),
    'base_dark': (0.24, 0.25, 0.26), 'metal_dark': (0.20, 0.21, 0.23), 'metal_light': (0.80, 0.81, 0.82), 'roof': (0.35, 0.35, 0.36),
    'glass': (0.04, 0.05, 0.06), 'glass_grey': (0.09, 0.11, 0.13), 'glass_blue': (0.05, 0.12, 0.22),
})
rnd = random.Random(11)


def facing(f):
    (tx, ty), (nx, ny) = f
    return 'N' if ny > 0.7 else 'S' if ny < -0.7 else 'E' if nx > 0.7 else 'W'


def wall(R, side, length, tol=1.5):
    """The wall of a footprint that faces `side` and is about `length` metres long."""
    best = min((e for e in edges(R) if facing(e[1]) == side), key=lambda e: abs(e[2] - length))
    assert abs(best[2] - length) < tol, (side, length, best[2])
    return best


def slots(o, f, w, z0, floors, fh, glass='glass', ww=0.75, wh=2.5, every=3.4, u0=0.8, u1=None):
    """Tall narrow windows at uneven spacing, the same on every floor."""
    u1 = w - 0.8 if u1 is None else u1
    u = u0 + rnd.uniform(0.2, 1.4)
    while u + ww < u1:
        for k in range(floors):
            z = z0 + k * fh + 0.5
            m.panel(o, f, u, u + ww, z, z + wh, glass)
        u += ww + every * rnd.uniform(0.55, 1.4)


def strip(o, f, w, z0, z1, glass, mull='metal_dark', u0=0.5, u1=None, du=2.4):
    m.curtain(o, f, u0, (w - 0.5) if u1 is None else u1, z0, z1, glass, mull, du=du, dz=z1 - z0)


def coping(R, H, mat, out=0.1):
    m.prism(offset(R, out), H - 0.2, H + 0.12, mat, bottom=True, top_mat='roof')


# ---- Center for Innovation in Medical Professions (College of Health), 2112 Euclid, 2015 -------------------------
# Seen: three storeys, flat roof; pale cream panelled box volumes; a recessed glass strip along the ground floor;
# tall narrow slot windows; a full-height glass corner entrance under a thin, far-projecting light metal roof, with a
# vertical amber panel beside it and a canopy at first-floor level. Read: it stands at Euclid and East 22nd.
# Guessed: that the glass entrance is the footprint's north-east corner (the one nearest Euclid and East 22nd).
def cimp(R, H):
    m.prism(R, 0, H, 'cream', top_mat='roof')
    north, east = wall(R, 'N', 13.6), wall(R, 'E', 21.3)
    for o, f, w in edges(R):
        if w < 4:
            continue
        if (o, w) == (north[0], north[2]):
            m.curtain(o, f, 0.2, w - 0.2, 0.3, H - 0.4, 'glass_grey', 'metal_light', du=1.9, dz=4.0)
            m.rib(o, f, -0.5, w + 2.6, H - 0.05, H + 0.2, 3.0, 'metal_light')                 # the roof plane, sailing out
            m.rib(o, f, 2.5, w - 2.5, 3.5, 3.72, 2.0, 'metal_light')                          # entrance canopy
        elif (o, w) == (east[0], east[2]):
            m.curtain(o, f, 9.0, w - 0.2, 0.3, H - 0.4, 'glass_grey', 'metal_light', du=1.9, dz=4.0)
            m.rib(o, f, 9.0, w + 0.5, H - 0.05, H + 0.2, 3.0, 'metal_light')
            m.panel(o, f, 6.6, 8.7, 0.3, H - 0.3, 'amber', d=0.12)
            strip(o, f, w, 0.4, 3.4, 'glass', u1=6.2)
        else:
            strip(o, f, w, 0.4, 3.4, 'glass')
            if w >= 8:
                slots(o, f, w, 4.1, 2, (H - 4.1) / 2, ww=0.8, wh=2.7)
    coping(R, H, 'metal_light')


# ---- Middough Building (Theater Arts), 1901 East 13th, 1912 ---------------------------------------------------------
# Seen: five storeys, flat roof, a long block about eight bays long; white glazed terra cotta with ornamented piers
# and a modest parapet; dark storefront glass between the piers on a dark base; groups of narrow windows on the second
# floor; very wide dark-framed multi-pane industrial windows on floors three to five; a plainer second face with
# smaller windows. Guessed: that the long ornate face is the East 13th (west) side; the south and east walls.
def middough(R, H):
    m.prism(R, 0, H, 'terra', top_mat='roof')
    fh = H / 5
    for o, f, w in edges(R):
        if w < 6:
            continue
        side = facing(f)
        if side == 'W':
            n = 8; bay = w / n
            m.rib(o, f, 0, w, 0, 0.55, 0.12, 'base_dark')
            for k in range(n + 1):
                u = min(max(k * bay, 0.5), w - 0.5)
                m.rib(o, f, u - 0.5, u + 0.5, 0, H + 0.9, 0.32, 'terra')
                m.rib(o, f, u - 0.62, u + 0.62, H - 0.5, H + 0.05, 0.42, 'terra_trim')        # a cap on each pier
                m.rib(o, f, u - 0.62, u + 0.62, fh - 0.25, fh + 0.1, 0.42, 'terra_trim')
            m.rib(o, f, 0, w, fh - 0.2, fh + 0.05, 0.2, 'terra_trim')                         # band over the shopfronts
            for k in range(n):
                a, b = k * bay + 0.75, (k + 1) * bay - 0.75
                m.panel(o, f, a, b, 0.6, fh - 0.45, 'glass')                                  # shopfront
                for j in range(3):                                                           # second floor: three narrow windows
                    c = a + (b - a) * (j + 0.5) / 3
                    m.panel(o, f, c - 0.55, c + 0.55, fh + 0.9, 2 * fh - 0.5, 'glass')
                for fl in (2, 3, 4):                                                         # industrial sash filling the bay
                    z0, z1 = fl * fh + 0.75, (fl + 1) * fh - 0.35
                    m.panel(o, f, a, b, z0, z1, 'glass')
                    cols = max(3, round((b - a) / 1.25))
                    for j in range(1, cols):
                        c = a + (b - a) * j / cols
                        m.rib(o, f, c - 0.035, c + 0.035, z0, z1, 0.09, 'metal_dark')
                    for zz in (z0 + (z1 - z0) / 3, z0 + (z1 - z0) * 2 / 3):
                        m.rib(o, f, a, b, zz - 0.03, zz + 0.03, 0.09, 'metal_dark')
        elif side == 'N':
            m.rib(o, f, 0, w, 0, 0.55, 0.1, 'base_dark')
            m.bays(o, f, w, 0.3, H - 0.6, round(w / 4.8), 5, win_w=1.7, win_h=2.1, sill=1.0)
        else:
            m.bays(o, f, w, 0.3, H - 0.6, round(w / 5.5), 5, win_w=1.5, win_h=1.9, sill=1.1)
    m.prism(offset(R, 0.15), H - 0.45, H + 0.55, 'terra_trim', bottom=True, top_mat='roof')


# ---- Idea Center (Film & Media Arts), 1375 Euclid, 1912-13 ------------------------------------------------------------
# Seen (Euclid front only; it stands between party walls): six storeys, flat roof; white terra cotta; shopfront glass
# between cream piers at the ground; above, five wide near-square dark windows on each of five floors with flat
# spandrels; a projecting cornice with dentils. The full-front photo is from before the renovation.
# Not seen: the sides and the back (Dodge Court); they are left as plain walls.
def idea(R, H):
    m.prism(R, 0, H, 'party', top_mat='roof')
    o, f, w = wall(R, 'S', 30.4)
    fh, n = H / 6, 5
    bay = w / n
    m.panel(o, f, 0, w, 0, H, 'terra', d=0.1)
    m.rib(o, f, 0, w, 0, 0.5, 0.16, 'base_dark')
    for k in range(n + 1):
        u = min(max(k * bay, 0.45), w - 0.45)
        m.rib(o, f, u - 0.45, u + 0.45, 0, fh, 0.3, 'terra')
    m.rib(o, f, 0, w, fh - 0.3, fh + 0.15, 0.36, 'terra_trim')
    for k in range(n):
        a, b = k * bay + 0.7, (k + 1) * bay - 0.7
        m.panel(o, f, a, b, 0.6, fh - 0.5, 'glass', d=0.14)
        for fl in range(1, 6):
            z0 = fl * fh + 0.75
            m.panel(o, f, a + 0.35, b - 0.35, z0, z0 + fh - 1.25, 'glass', d=0.14)
            c = (a + b) / 2
            m.rib(o, f, c - 0.04, c + 0.04, z0, z0 + fh - 1.25, 0.2, 'metal_dark')            # a single mullion
    m.rib(o, f, -0.3, w + 0.3, H - 0.85, H - 0.25, 0.9, 'terra_trim')                         # cornice
    m.rib(o, f, -0.2, w + 0.2, H - 0.25, H + 0.45, 0.25, 'terra')
    u = 0.3
    while u < w - 0.5:                                                                        # dentils under it
        m.rib(o, f, u, u + 0.3, H - 1.2, H - 0.85, 0.55, 'terra')
        u += 0.75
    coping(R, H, 'party')


# ---- Julka Hall (Education and Nursing; Health Sciences rooms are placed here too), 2485 Euclid, 2010 -------------
# Seen: three storeys, flat roof; flat cream fibre-cement panels, some volumes in a warm yellow-tan, some dark grey
# metal, one small rust-brown area; tall narrow dark slot windows at uneven spacing; a mostly continuous glass strip
# at the ground; a glass stair tower at one corner that rises above the roof; dark metal canopies; a large
# blue-tinted glass box on the courtyard side under a thin overhanging roof.
# Guessed: which walls are tan, grey or rust; that the stair tower is at the south-east corner; that the blue glass
# box is the long north wall.
def julka(R, H):
    m.prism(R, 0, H, 'cream', top_mat='roof')
    euclid, court = wall(R, 'S', 44.1), wall(R, 'N', 40.3)
    rust_done = False
    for o, f, w in edges(R):
        if w < 4:
            continue
        if (o, w) == (court[0], court[2]):
            m.curtain(o, f, 0.3, w - 0.3, 0.3, H - 0.5, 'glass_blue', 'metal_dark', du=2.0, dz=(H - 0.8) / 3)
            m.rib(o, f, -0.6, w + 0.6, H - 0.05, H + 0.18, 2.2, 'metal_light')
            continue
        if w < 8:                                                                             # the short returns: dark metal, one rust
            mat = 'rust' if (not rust_done and facing(f) == 'E') else 'metal_dark'
            rust_done = rust_done or mat == 'rust'
            m.panel(o, f, 0.15, w - 0.15, 3.9, H - 0.3, mat, d=0.05)
            strip(o, f, w, 0.4, 3.4, 'glass')
            continue
        if facing(f) == 'S' and w > 20:
            m.panel(o, f, 0.2, w - 0.2, 3.9, H - 0.3, 'tan', d=0.03)                          # the Euclid wing's upper floors
        strip(o, f, w, 0.4, 3.4, 'glass')
        slots(o, f, w, 4.2, 2, (H - 4.2) / 2, ww=0.7, wh=2.9, every=3.0)
        if (o, w) == (euclid[0], euclid[2]):
            m.rib(o, f, 6, 20, 3.5, 3.7, 1.8, 'metal_dark')                                   # canopy over the doors
    o, f, w = euclid                                                                          # stair tower at the wing's east end
    p0, p1 = m.wall_point(o, f, w - 5.2, -4.6, 0)[:2], m.wall_point(o, f, w + 0.25, 0.25, 0)[:2]
    T = [m.wall_point(o, f, w - 5.2, 0.25, 0)[:2], p1, m.wall_point(o, f, w + 0.25, -4.6, 0)[:2], p0]
    m.prism(T, 0, H + 2.6, 'metal_dark', top_mat='roof')
    for o2, f2, w2 in edges(T):
        m.curtain(o2, f2, 0.2, w2 - 0.2, 0.3, H + 2.3, 'glass_grey', 'metal_dark', du=1.3, dz=(H + 2.0) / 4)
    m.prism(offset(T, 0.5), H + 2.6, H + 2.8, 'metal_dark', bottom=True, top_mat='roof')
    coping(R, H, 'metal_light')


B = {363490995: ('Center for Innovation in Medical Professions', cimp), 133048099: ('Middough Building', middough),
     367473901: ('Idea Center', idea), 353119791: ('Julka Hall', julka)}
for osm_id, (name, build) in B.items():
    parts = footprints(osm_id)
    if not parts:
        raise SystemExit(f'no footprint for {name} ({osm_id})')
    m.begin_building(osm_id)
    before = len(m.F)
    for R, H in parts:
        build(R, H)
    print(f'  {name}: {len(parts)} part(s), {len(m.F) - before} faces')
print('IDS', ','.join(str(i) for i in B))
m.finish()
