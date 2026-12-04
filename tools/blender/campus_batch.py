"""The remaining named campus buildings, built from their baked footprints by recipe, in one model.

Each row says how the building was styled and on what evidence: 'photo' = a photo was viewed (Wikimedia Commons:
research/landmarks.md; others: the URL in the row and research/campus-photos-2026-12-02.md), 'type' = no photo
viewed, styled from the building's type and mapped data only.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model, footprints, offset, edges

m = Model('campus-buildings', {
    'brick_red': (0.50, 0.24, 0.19), 'brick_dark': (0.36, 0.19, 0.16), 'brick_tan': (0.66, 0.52, 0.38),
    'brick_brown': (0.45, 0.33, 0.26), 'stone': (0.82, 0.78, 0.69), 'concrete': (0.76, 0.73, 0.67),
    'precast': (0.80, 0.75, 0.66), 'panel_grey': (0.62, 0.64, 0.66), 'panel_white': (0.86, 0.86, 0.84),
    'metal_dark': (0.28, 0.30, 0.32), 'zinc': (0.45, 0.48, 0.50), 'buff': (0.78, 0.66, 0.46), 'void': (0.07, 0.07, 0.08),
    'roof': (0.35, 0.35, 0.36), 'slate': (0.20, 0.21, 0.23),
    'glass': (0.04, 0.05, 0.06), 'glass_blue': (0.05, 0.11, 0.19), 'glass_green': (0.07, 0.13, 0.13),
    # Added 2026-12-02 for the photo-based rebuilds below (colours read off the photos, so approximate).
    'brick_orange': (0.60, 0.30, 0.21), 'siding_cream': (0.86, 0.82, 0.70), 'siding_blue': (0.43, 0.53, 0.64),
    'metal_silver': (0.72, 0.73, 0.74), 'paint_blue': (0.16, 0.28, 0.60), 'pv': (0.08, 0.11, 0.20),
    # Added 2026-12-03 for the garages (research/campus-photos-2026-12-03.md; colours read off photos, approximate).
    'maroon': (0.48, 0.19, 0.22), 'stair_grey': (0.77, 0.76, 0.73), 'concrete_beige': (0.71, 0.66, 0.56),
    'brick_buff': (0.79, 0.66, 0.40), 'spandrel_pale': (0.77, 0.74, 0.68),
})


def punched(R, H, wall, bay=3.6, fh=3.8, win_w=1.8, win_h=1.8, sill=1.0, spandrel=None, base=None, trim=None,
            glass='glass'):
    """Solid walls with a regular grid of windows, optional plinth and cornice."""
    m.prism(R, 0, H, wall, top_mat='roof')
    if base:
        m.prism(offset(R, 0.12), 0, 0.9, base)
    m.facade(R, 0.2, H - 0.6, bay=bay, fh=fh, min_len=5, win_w=win_w, win_h=win_h, sill=sill, floor_marks=spandrel,
             glass=glass)
    m.prism(offset(R, 0.2), H - 0.45, H + 0.35, trim or wall, bottom=True, top_mat='roof')


def banded(R, H, wall, fh=3.9, band_h=1.3, glass='glass', trim=None):
    """Horizontal ribbon windows running the length of each wall."""
    m.prism(R, 0, H, wall, top_mat='roof')
    floors = max(1, round(H / fh))
    for o, f, w in edges(R):
        if w >= 5:
            for k in range(floors):
                z = k * H / floors + 1.1
                m.panel(o, f, 0.6, w - 0.6, z, z + band_h, glass)
    m.prism(offset(R, 0.2), H - 0.45, H + 0.35, trim or wall, bottom=True, top_mat='roof')


def glassbox(R, H, glass='glass_blue', mull='metal_dark', base='stone', fh=3.9):
    """A curtain-walled volume on a low solid base."""
    m.prism(R, 0, H, mull, top_mat='roof')
    m.prism(offset(R, 0.1), 0, 0.7, base)
    for o, f, w in edges(R):
        if w >= 3:
            m.curtain(o, f, 0.15, w - 0.15, 0.7, H - 0.5, glass, mull, du=1.7, dz=fh)
    m.prism(offset(R, 0.5), H - 0.1, H + 0.3, mull, bottom=True, top_mat='roof')


def mixed(R, H, wall, glass='glass_green', mull='metal_dark', accent=None, **kw):
    """Recent buildings: solid walls with punched windows, and a curtain wall on the middle of each long wall."""
    m.prism(R, 0, H, wall, top_mat='roof')
    for o, f, w in edges(R):
        if w < 5:
            continue
        if w >= 24:
            c0, c1 = w * 0.25, w * 0.75
            m.curtain(o, f, c0, c1, 0.5, H - 0.9, glass, mull)
            for u0, u1 in ((0, c0 - 0.8), (c1 + 0.8, w)):
                m.bays(m.wall_point(o, f, u0, 0, 0)[:2], f, u1 - u0, 0.3, H - 0.7, max(1, round((u1 - u0) / 3.6)),
                       max(1, round(H / 3.9)), win_w=1.9, win_h=1.8, floor_marks=accent)
        else:
            m.bays(o, f, w, 0.3, H - 0.7, max(1, round(w / 3.6)), max(1, round(H / 3.9)), win_w=1.9, win_h=1.8,
                   floor_marks=accent)
    m.prism(offset(R, 0.25), H - 0.3, H + 0.35, mull, bottom=True, top_mat='roof')


def garage(R, H, wall='concrete'):
    """Open parking decks: a spandrel band per level over dark voids, with columns."""
    levels = max(2, round(H / 3.2))
    m.prism(offset(R, -0.7), 0, H, 'void', top_mat='roof')
    for k in range(levels + 1):
        z = k * H / levels
        m.prism(R, max(0, z - 0.15) if k else 0, z + 1.1 if k < levels else z + 1.1, wall, bottom=True, top_mat='roof')
    for o, f, w in edges(R):
        n = max(1, round(w / 9.0))
        for k in range(n + 1):
            u = min(max(w * k / n, 0.4), w - 0.4)
            m.rib(o, f, u - 0.4, u + 0.4, 0, H, -0.75, wall)


def edge_tower(R, H):
    """The Edge: two-storey pale precast base with shopfronts, one dark storey, red-orange brick with punched windows."""
    base, band = 7.6, 10.8
    m.prism(R, 0, base, 'precast', top=False)
    m.prism(R, base, band, 'metal_dark', top=False)
    m.prism(R, band, H, 'brick_orange', top_mat='roof')
    for o, f, w in edges(R):
        if w < 4:
            continue
        m.bays(o, f, w, 0, base, max(1, round(w / 4.5)), 2, win_w=3.4, sill=0.5, win_h=2.9)
        m.bays(o, f, w, base, band, max(1, round(w / 3.2)), 1, win_w=1.6, sill=0.8, win_h=1.7)
        m.bays(o, f, w, band, H - 0.6, max(1, round(w / 3.2)), max(1, round((H - band) / 3.6)), win_w=1.5, sill=0.9,
               win_h=1.75)
    m.prism(offset(R, 0.15), H - 0.4, H + 0.3, 'brick_orange', bottom=True, top_mat='roof')


def siding(R, H, colours, base_h=3.6, seg=11.0, fh=3.2, bay=3.0):
    """Euclid Commons / Langston: a red brick ground storey, upper walls in vertical blocks of coloured siding
    ('brick_red' in `colours` = a block left in brick), small white-framed punched windows."""
    m.prism(R, 0, H, 'brick_red', top_mat='roof')
    floors, k = max(1, round(H / fh)), 0
    for o, f, w in edges(R):
        if w < 2.5:
            continue
        nseg = max(1, round(w / seg))
        sw = w / nseg
        for s in range(nseg):
            col = colours[k % len(colours)]
            k += 1
            if col != 'brick_red':
                m.panel(o, f, s * sw, (s + 1) * sw, base_h, H - 0.5, col, d=0.03)
            m.bays(m.wall_point(o, f, s * sw, 0, 0)[:2], f, sw, 0, H - 0.5, max(1, round(sw / bay)), floors,
                   win_w=1.3, win_h=1.6, sill=0.9)
    m.prism(offset(R, 0.2), H - 0.5, H + 0.2, 'panel_white', bottom=True, top_mat='roof')


def school(R, H):
    """Campus International School: silver ribbed metal walls, a glazed ground storey, staggered dark-framed windows
    and thin white floor bands."""
    m.prism(R, 0, H, 'metal_silver', top_mat='roof')
    g = 4.4
    floors = max(1, round((H - g) / 4.0))
    fh = (H - g - 0.6) / floors
    for o, f, w in edges(R):
        if w < 4:
            continue
        m.curtain(o, f, 0.3, w - 0.3, 0.2, g - 0.3, 'glass', 'metal_dark', du=3.0, dz=g)
        n = max(1, round(w / 3.4))
        bw = w / n
        for fl in range(floors):
            z0 = g + fl * fh
            m.rib(o, f, 0, w, z0 - 0.12, z0 + 0.12, 0.08, 'panel_white')
            for k in range(n):
                if (k + fl) % 3 == 2:            # the photos show window groups staggered between solid panels
                    continue
                uc = (k + 0.5) * bw
                m.panel(o, f, uc - 1.25, uc + 1.25, z0 + 0.7, z0 + 3.2, 'metal_dark', d=0.03)
                m.panel(o, f, uc - 1.05, uc + 1.05, z0 + 0.9, z0 + 3.0, 'glass', d=0.05)
    m.prism(offset(R, 0.1), H - 0.3, H + 0.3, 'panel_white', bottom=True, top_mat='roof')


def garage_south(R, H):
    """South Garage: brick corner piers and top band, silver vertical screens on the decks, a glazed ground storey,
    a green glazed bay, and a solar canopy on white posts above the roof deck."""
    m.prism(offset(R, -0.7), 0, H, 'void', top_mat='roof')
    m.prism(R, H - 1.3, H, 'brick_red', bottom=True, top_mat='roof')
    m.prism(R, 4.2, 5.0, 'brick_red', bottom=True, top=False)
    es = edges(R)
    longest = max(es, key=lambda e: e[2])
    for o, f, w in es:
        pier = min(6.0, w * 0.2)
        for u0, u1 in ((0, pier), (w - pier, w)):
            m.rib(o, f, u0, u1, 0, H, -0.8, 'brick_red')
        if w > 2 * pier + 3:
            m.curtain(o, f, pier, w - pier, 0.2, 4.2, 'glass', 'concrete', du=9.0, dz=4.2)
            m.curtain(o, f, pier, w - pier, 5.0, H - 1.3, 'metal_silver', 'zinc', du=1.6, dz=H)
            if (o, f, w) == longest:
                m.curtain(o, f, pier + 0.3, pier + 10, 5.0, H - 1.3, 'glass_green', 'metal_dark', d=0.2, du=1.5,
                          dz=3.0)
    canopy = offset(R, -4)
    m.prism(canopy, H + 2.6, H + 2.9, 'pv', bottom=True)
    for x, y in canopy:
        m.box(x - 0.25, x + 0.25, y - 0.25, y + 0.25, H, H + 2.6, 'panel_white')


def garage_east(R, H):
    """East Garage: pale concrete deck bands, red brick end blocks, a glass stair tower with a white cap.
    H is the roof deck (9.0 m, data/height_refs.json: four levels at 0/3/6/9 m, as tools/interiors/garages.gd).
    In the barberhoffman.com photos (viewed 2026-12-03, research/library-garages-2026-12-03.md G5/G8) the brick end
    blocks rise about half a level above the roof parapet and the glass stair towers a little higher: approximate."""
    garage(R, H, wall='precast')
    es = edges(R)
    for o, f, w in es:
        if w >= 12:
            m.rib(o, f, 0, 6, 0, H + 2.6, -6, 'brick_red')
            m.rib(o, f, w - 6, w, 0, H + 2.6, -6, 'brick_red')
    o, f, w = max(es, key=lambda e: e[2])
    m.rib(o, f, 6.5, 11.5, 0, H + 3.2, 4.0, 'glass_blue')
    m.rib(o, f, 6.2, 11.8, H + 3.2, H + 3.7, 4.3, 'panel_white')
    m.curtain(m.wall_point(o, f, 6.5, 4.0, 0)[:2], f, 0, 5, 0, H + 3.2, 'glass_blue', 'panel_white', du=1.25, dz=1.6)


def facing(R, nx, ny):
    """The longest wall whose outward normal points roughly along (nx, ny) (Blender x, y = world x, -z)."""
    es = [e for e in edges(R) if e[1][1][0] * nx + e[1][1][1] * ny > 0.7 and e[2] > 5]
    return max(es, key=lambda e: e[2]) if es else max(edges(R), key=lambda e: e[2])


def garage_west(R, H):
    """West Garage (Mapillary, E 17th St 2016 and E 18th St 2024, viewed 2026-12-03): pale precast deck spandrels,
    tan brick piers at the ends, a silver horizontal louvre screen across the decks on the E 17th face, a maroon
    steel beam round the top, a deep flat canopy over the vehicle entrance on E 17th, a pale grey stair tower on
    the E 18th side. Not seen: the Chester and south ends, how far the screen runs (taken as the whole face)."""
    garage(R, H, wall='spandrel_pale')
    for o, f, w in edges(R):
        m.rib(o, f, 0, min(5, w * 0.2), 0, H + 0.6, -0.6, 'brick_tan')
        m.rib(o, f, w - min(5, w * 0.2), w, 0, H + 0.6, -0.6, 'brick_tan')
    m.prism(offset(R, 0.15), H + 0.6, H + 1.2, 'maroon', bottom=True, top_mat='maroon')
    o, f, w = facing(R, -1, 0)                       # E 17th St (west)
    m.curtain(o, f, 5.5, w - 5.5, 3.6, H - 0.2, 'metal_silver', 'zinc', du=w, dz=0.45, d=0.6)
    c = w * 0.5
    m.rib(o, f, c - 6, c + 6, 4.2, 4.7, 4.0, 'concrete')
    o, f, w = facing(R, 1, 0)                        # E 18th St (east)
    m.rib(o, f, w * 0.5 - 3, w * 0.5 + 3, 0, H + 3.0, 3.5, 'stair_grey')


def garage_central(R, H):
    """Central Garage (Mapillary, E 21st St 2025, ground level; Waze venue photos; viewed 2026-12-03): heavy
    cast-in-place beige-grey concrete decks, the upper deck overhanging deeply on square columns on the E 21st face.
    Not seen: the full elevations, openings per level, the roof."""
    garage(R, H, wall='concrete_beige')
    o, f, w = facing(R, 1, 0)                        # E 21st St (east)
    m.rib(o, f, 0, w, H - 1.4, H + 0.3, 3.0, 'concrete_beige')
    n = max(2, round(w / 8.5))
    for k in range(n + 1):
        u = min(max(w * k / n, 0.4), w - 0.4)
        m.rib(o, f, u - 0.35, u + 0.35, 0, H - 1.4, 2.6, 'concrete_beige')


def garage_prospect(R, H):
    """Prospect Garage (Waze venue photos with its own sign, viewed 2026-12-03): pale precast deck spandrels, a red
    brick ground storey, a tan/buff brick corner tower with punched windows and a vertical glazed strip, white
    louvred sunshades over the doors. Not seen: which street it faces (Prospect taken, unconfirmed), which corner
    the tower stands on (taken at the Prospect face's west end), the far walls, the roof. Sign lettering left out."""
    garage(R, H, wall='spandrel_pale')
    m.prism(offset(R, 0.05), 0, 3.6, 'brick_red', top=False)
    o, f, w = facing(R, 0, -1)                       # Prospect Ave (south: world +z is Blender -y)
    m.rib(o, f, 0, 8, 0, H + 3.5, -8, 'brick_buff')
    m.bays(o, f, 8, 3.8, H + 3.0, 2, max(1, round((H - 0.8) / 3.2)), win_w=1.4, win_h=1.6)
    m.panel(o, f, 3.4, 4.6, 0.3, H + 3.0, 'glass_blue', d=0.06)
    m.rib(o, f, 10, 14, 2.8, 3.0, 1.4, 'panel_white')


def police(R, H):
    """Campus Safety Building: tan brick, few small windows, a blue-painted wall panel and a glazed entrance."""
    punched(R, H, 'brick_tan', bay=4.2, win_w=1.4, win_h=1.6)
    o, f, w = max(edges(R), key=lambda e: e[2])
    c = w * 0.5
    m.panel(o, f, max(0.3, c - 9), c - 4, 0.9, H - 0.5, 'paint_blue', d=0.08)
    m.rib(o, f, c - 4, c + 4, 0, H - 1.0, 3.0, 'glass_green')
    m.curtain(m.wall_point(o, f, c - 4, 3.0, 0)[:2], f, 0, 8, 0.1, H - 1.1, 'glass_green', 'panel_white', du=1.6,
              dz=1.8)


def admin_center(R, H):
    """Parker Hannifin Administration Center: red brick, stone base, string courses and cornice, white-framed
    punched windows, a glazed bay on one wall."""
    punched(R, H, 'brick_red', bay=3.4, fh=3.8, win_w=1.7, win_h=2.1, base='stone', trim='stone')
    floors = max(1, round((H - 0.8) / 3.8))
    for k in range(1, floors):
        z = 0.2 + k * (H - 0.8) / floors
        m.prism(offset(R, 0.06), z - 0.1, z + 0.15, 'stone', top=False)
    o, f, w = max(edges(R), key=lambda e: e[2])
    if w > 12:
        m.rib(o, f, w - 10, w - 3, 0.9, H - 0.6, 1.2, 'glass')
        m.curtain(m.wall_point(o, f, w - 10, 1.2, 0)[:2], f, 0, 7, 0.9, H - 0.6, 'glass', 'panel_white', du=1.4,
                  dz=(H - 1.5) / 3)


def business(R, H):
    # The main curved glass volume faces E 18th. The pale block occupies the
    # narrower rear section of the footprint. Its setbacks are estimated.
    glassbox(R, H - 3.5)
    upper = [(-386, -55), (-360, -52), (-363, -28), (-390, -33)]
    m.prism(upper, H - 3.5, H, 'precast', top_mat='roof')
    for o, f, w in edges(upper):
        m.bays(o, f, w, H - 3.3, H, max(1, round(w / 4)), 1, win_w=1.85, win_h=1.4, sill=0.7)


def recreation(R, H):
    mixed(R, H, 'brick_red', glass='glass_blue', mull='zinc', accent='buff')
    # Raised glass stair volume on the Chester frontage. Its dimensions are inferred.
    tower = [(297, 60.2), (307.8, 61.8), (306.4, 71), (295.6, 69.4)]
    m.prism(tower, H, H + 3.5, 'buff', top_mat='roof')
    for o, f, w in edges(tower):
        m.curtain(o, f, 0.2, w - 0.2, H + 0.12, H + 3.2, 'glass_blue', 'zinc')
    o, f, w = min(edges(R), key=lambda side: abs(side[0][0] - 294) + abs(side[0][1] - 59.4))
    if w > 8:
        m.curtain(o, f, 1.5, w - 1, 0.4, H - 0.5, 'glass_blue', 'buff', d=0.22)


def mansion(R, H):
    """Mather Mansion: dark brick, stone-framed windows and bands, hipped slate roof, tall chimneys."""
    eave = H - 3.2
    m.prism(R, 0, eave, 'brick_dark')
    m.prism(offset(R, 0.12), 0, 0.8, 'stone')
    for o, f, w in edges(R):
        if w >= 3.5:
            n, floors = max(1, round(w / 3.4)), 3
            for k in range(n):
                uc = (k + 0.5) * w / n
                for fl in range(floors):
                    z = 1.1 + fl * (eave - 1.0) / floors
                    m.panel(o, f, uc - 0.95, uc + 0.95, z - 0.2, z + 2.25, 'stone', d=0.03)       # stone surround
                    m.panel(o, f, uc - 0.7, uc + 0.7, z, z + 2.0, 'glass', d=0.06)
    # Projecting, stone-framed bays on the Euclid-facing elevation.
    o, f, w = min((side for side in edges(R) if side[2] > 10),
                  key=lambda side: side[0][1] + side[1][0][1] * side[2] / 2)
    for center in (w * 0.25, w * 0.75):
        profile = [(-1.7, 0), (-1.15, 0.95), (1.15, 0.95), (1.7, 0)]
        bay = [m.wall_point(o, f, center + u, d, 0)[:2] for u, d in profile]
        m.prism(bay, 2.9, 6.2, 'stone', bottom=True)
        for origin, face, width in edges(bay):
            if face[1][0] * f[1][0] + face[1][1] * f[1][1] > 0.1:
                m.curtain(origin, face, 0.12, width - 0.12, 3.3, 5.8, 'glass', 'stone', du=0.7, dz=1.35)
    m.prism(offset(R, 0.35), eave - 0.4, eave + 0.25, 'stone', bottom=True)                       # cornice
    base, top = offset(R, 0.35), offset(R, -2.4)                                                  # hipped roof
    i, n = len(m.V), len(base)
    m.V += [(x, y, eave + 0.25) for x, y in base] + [(x, y, H) for x, y in top]
    for k in range(n):
        j = (k + 1) % n
        m.F.append((i + k, i + j, i + n + j, i + n + k)); m.M.append(m.idx['slate'])
    m.F.append(tuple(i + n + k for k in range(n))); m.M.append(m.idx['slate'])
    xs, ys = [p[0] for p in R], [p[1] for p in R]
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    for dx, dy in ((-0.55, 0.3), (0.5, 0.35), (0.6, -0.3)):                                       # chimneys
        x, y = cx + dx * (max(xs) - min(xs)) / 2, cy + dy * (max(ys) - min(ys)) / 2
        m.box(x - 0.8, x + 0.8, y - 0.6, y + 0.6, eave - 1, H + 2.4, 'brick_dark')


# id: (name, evidence, recipe, kwargs). Julka Hall and the Center for Innovation in Medical Professions moved to
# tools/blender/class_buildings.py, where they are modelled from photos.
B = {
    353119328: ('Law Library / Law Building', 'photo', punched, dict(wall='brick_brown', win_w=2.9, win_h=2.0, bay=4.6, base='stone', trim='stone')),
    353119166: ('Music & Communication', 'photo', banded, dict(wall='precast', band_h=1.1)),
    353119810: ('Science & Research Center', 'photo', banded, dict(wall='precast', band_h=1.5)),
    353118744: ('Levin College', 'photo', glassbox, dict(glass='glass_blue', base='stone')),
    353118869: ('Monte Ahuja College of Business', 'photo', business, {}),
    353120253: ('Mather Mansion', 'photo', mansion, {}),
    353119884: ('Washkewicz Hall', 'photo (archdaily.com/941107, viewed 2026-12-02: glass curtain walls in pale frame bands, thin projecting roof)', glassbox, dict(glass='glass_blue', mull='panel_white', base='concrete', fh=4.0)),
    353120090: ('Recreation Center', 'contractor photo', recreation, {}),
    # Rebuilt 2026-12-02 from photos viewed that day (sources, and what each photo does not show, in
    # research/campus-photos-2026-12-02.md and data/campus_refs.json). All 'approximate': colours, window counts
    # and unseen walls are estimated. 'type' rows below them: no photo found, still styled from type.
    443870878: ('Campus International School', 'photo (architectmagazine.com/?p=198934, Perkins+Will, viewed 2026-12-02: silver metal panels, glazed ground storey, staggered dark-framed windows)', school, {}),
    353119811: ('Fenn Hall', 'photo (clevelandhistorical.org/items/show/529, 1959-62 archive photos, viewed 2026-12-02: pale 4-storey block, rows of framed windows; pre-renovation, no current photo found)', punched, dict(wall='stone', bay=3.3, fh=3.9, win_w=2.5, win_h=2.1, trim='concrete')),
    510784003: ('Parker Hannifin Administration Center', 'photo (CSU Perspective Fall/Winter 2007 p.27, issuu.com/csuperspective/docs/fallwinter2007/29, viewed 2026-12-02: red brick, white trim, glazed bay)', admin_center, {}),
    353119165: ('CSU Police Department (Campus Safety Building)', 'photo (thebluebook.com project 189291, viewed 2026-12-02: tan brick, blue panel, glazed entrance)', police, {}),
    353120409: ('Euclid Commons', 'photo (wmf-inc.com/?p=1029, viewed 2026-12-02: brick ground storey, multicoloured siding blocks above)', siding, dict(colours=['siding_cream', 'panel_grey', 'buff', 'siding_blue', 'siding_cream', 'panel_white'])),
    5406168: ('The Langston', 'photo (csoinc.net/projects/the-langston, viewed 2026-12-02: brick base and blocks, cream/tan/blue siding)', siding, dict(colours=['brick_red', 'siding_cream', 'buff', 'siding_blue', 'siding_cream'], fh=3.1)),
    387414102: ('The Edge', 'photo (claycorp.com/project/the-edge-at-cleveland-state-university, viewed 2026-12-02: red-orange brick, precast base, dark 3rd storey)', edge_tower, {}),
    120933098: ('East Garage', 'photo (barberhoffman.com/project/cleveland-state-university-east-parking-garage, viewed 2026-12-02: concrete deck bands, brick end blocks, glass stair tower)', garage_east, {}),
    53639569: ('South Garage', 'photo (osborn-eng.com South Parking Garage project page, viewed 2026-12-02: brick piers, silver screens, solar canopy)', garage_south, {}),
    104247593: ('Ceramics and Manufacturing (former Magnet Building)', 'type', punched, dict(wall='brick_red', win_w=2.4, win_h=2.2, base='stone')),
    104247603: ('Plant Services', 'type', punched, dict(wall='brick_red', win_w=2.4, win_h=2.2, fh=4.3)),
    451583936: ('Wallingford Building', 'type', punched, dict(wall='brick_red', win_w=1.5, win_h=2.0, trim='stone')),
    137993275: ('Central Garage', 'photo (Mapillary E 21st St 2025 + Waze venue photos, viewed 2026-12-03)', garage_central, {}),
    116620435: ('West Garage', 'photo (Mapillary E 17th St 2016 and E 18th St 2024, viewed 2026-12-03)', garage_west, {}),
    363490981: ('Prospect Garage', 'photo (Waze venue photos showing its sign, viewed 2026-12-03)', garage_prospect, {}),
}

for osm_id, (name, evidence, recipe, kw) in B.items():
    parts = footprints(osm_id)
    if not parts:
        raise SystemExit(f'no footprint for {name} ({osm_id})')
    m.begin_building(osm_id)
    before = len(m.F)
    for R, H in parts:
        recipe(R, H, **kw)
    print(f'  {name}: {len(parts)} part(s), {len(m.F) - before} faces, evidence={evidence}')
print('IDS', ','.join(str(i) for i in B))
m.finish()
