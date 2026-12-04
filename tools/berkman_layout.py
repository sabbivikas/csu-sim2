#!/usr/bin/env python3
"""Berkman Hall, floors 1 to 4: where each real room, corridor, stair and elevator goes -> data/berkman_layout.json,
read by tools/build_interiors.gd.

    python3 tools/berkman_layout.py [--plan shots/step3b/berkman_plan.svg]

What is real and what is not (research/step3b-berkman-floors-2026-12-03.md):
  * The rooms: every Berkman room in CSU's Fall 2026 timetable (the old game's data/courses.json, "CSU CampusNet
    public Class Search, collected 2026-12-02"), with its number, so its floor (the hundreds digit). Verified.
  * Seats: CSU's own capacity tables where they list the room (BH 201/202 228 fixed seats; BH 134 73 fixed seats;
    the auditorium 503); otherwise the largest section cap the timetable puts in the room, which is what the old
    game used (data/innerlink.json). A section cap is the most students CSU enrols, not a count of chairs: labelled so.
    Where CSU's sources disagree (BH 134: 73 fixed seats in the 2020 table, a 125-cap section in the timetable) both
    are kept and the room says so.
  * Floor heights: floor 2 is the Innerlink floor (4.6 m, step 3); 4.2 m a floor above it (the old game's
    figure): approximate. No section drawing of Berkman was found.
  * Everything about where things are on each floor: no reference. No floor plan of Berkman's floors 1, 3 and 4
    was found, and the 2014 plan of the Innerlink floor is unscaled. The layout is a rule: a main corridor down the
    long axis (on the Innerlink corridor's line), a second corridor in the wide north part of floors 3 and 4, rooms
    off both sides of each corridor, sized from their seats, in number order; two stair-and-elevator cores.
"""
import json, math, os, re, sys, collections

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
OLD = os.path.expanduser('~/projects/csu-sim/data')      # read only

FLOORS = {1: 0.0, 2: 4.6, 3: 8.8, 4: 13.0}
CEIL = 3.0
SPINE_X = 70.2           # the Innerlink corridor's north-south line through Berkman (step 3)
SPINE_W = 3.6
SPINE_Z = (-108.0, 38.0)
CORR_W = 3.0
DEPTH = 8.0              # room depth off a corridor
GAP = 0.25               # between neighbouring rooms (each room has its own walls)
# Rooms: chairs in rows facing a board on one end wall: 0.95 m a row, 0.65 m a seat, aisles at both sides.
ROW = 0.95
SEAT = 0.65

# Fixed pieces from step 3 (tools/build_interiors.gd), [x0, z0, x1, z1] and the floors they take up.
AUD = [45.0, -95.4, 63.0, -60.05]            # auditorium, floors 1-3 (stage on 1, cross-aisle on 2, row V on 3)
LOBBY = [33.2, -92.0, 45.0, -79.0]           # floor 1
HALL_201 = [55.0, 5.5, 68.0, 20.5]           # floor 2, tiered down into floor 1's height
HALL_202 = [72.4, -49.5, 84.9, -34.5]
INNERLINK_IN = (52.59, 3.34)                 # the Student Center bridge meets Berkman's west wall (step 3)
INNERLINK_OUT = (87.76, -32.0)               # the Science and Research link leaves the east wall

# Two cores, east of the main corridor (no reference): a switchback stair and an elevator in each.
STAIR_W, STAIR_LAND, STAIR_MID, TREAD = 2.8, 1.5, 1.3, 0.28
MAX_EXT = 7.0            # step 3c: a room is deepened by up to this to reach the outside wall
OUTER_MARGIN = 0.35      # its outside wall stops this far inside the footprint
OUTER_REACH = 2.3        # ...and counts as an outside wall (windows) if both its ends are within this of the footprint
                         # (the east and west walls slant, so one end of a square room stops short of them)


def stair_len(rise):
    n = math.ceil(rise / 2 / 0.18)           # risers per flight, at most 18 cm
    return (n - 1) * TREAD
RUN = max(stair_len(FLOORS[2] - FLOORS[1]), stair_len(FLOORS[3] - FLOORS[2]))
STAIR_L = STAIR_LAND + RUN + STAIR_MID
CORES = [
    {'id': 'N', 'stair': [72.2, -104.6, 72.2 + STAIR_W, -104.6 + STAIR_L], 'lift': [72.2, -97.2, 74.6, -94.8]},
    {'id': 'S', 'stair': [72.2, 27.6, 72.2 + STAIR_W, 27.6 + STAIR_L], 'lift': [72.2, 24.6, 74.6, 27.0]},
]


def ring_bh():
    w = json.load(open(os.path.join(ROOT, 'data/world.json')))
    for b in w['buildings']:
        if int(b['id']) == 353119401:
            r = b['r']
            return [(r[i] / 10.0, r[i + 1] / 10.0) for i in range(0, len(r), 2)]
    raise SystemExit('Berkman not in world.json')


def inside(poly, x, z):
    c = False
    for i in range(len(poly)):
        (x1, z1), (x2, z2) = poly[i], poly[(i + 1) % len(poly)]
        if (z1 > z) != (z2 > z) and x < (x2 - x1) * (z - z1) / (z2 - z1) + x1:
            c = not c
    return c


def seg_dist(px, pz, a, b):
    ax, az = a; bx, bz = b
    dx, dz = bx - ax, bz - az
    t = max(0.0, min(1.0, ((px - ax) * dx + (pz - az) * dz) / (dx * dx + dz * dz or 1)))
    return math.hypot(px - ax - t * dx, pz - az - t * dz)


def fits(poly, r, margin=0.6):
    """Rect r inside the footprint with `margin` m to spare (corners and edge midpoints tested)."""
    x0, z0, x1, z1 = r
    pts = [(x0, z0), (x1, z0), (x1, z1), (x0, z1), ((x0 + x1) / 2, z0), ((x0 + x1) / 2, z1), (x0, (z0 + z1) / 2), (x1, (z0 + z1) / 2)]
    for x, z in pts:
        if not inside(poly, x, z):
            return False
        if min(seg_dist(x, z, poly[i], poly[(i + 1) % len(poly)]) for i in range(len(poly))) < margin:
            return False
    return True


def overlap(a, b, pad=0.0):
    return a[0] < b[2] + pad and b[0] < a[2] + pad and a[1] < b[3] + pad and b[1] < a[3] + pad


def rooms_from_timetable():
    c = json.load(open(os.path.join(OLD, 'courses.json')))
    cap, n = collections.defaultdict(int), collections.Counter()
    for row in c['rows']:
        if row[8].startswith('BH '):
            cap[row[8]] = max(cap[row[8]], int(row[5]))
            n[row[8]] += 1
    out = []
    for name in sorted(cap, key=lambda s: (int(re.match(r'BH (\d+)', s).group(1)), s)):
        num = name[3:]
        fl = int(re.match(r'(\d)', num).group(1))
        seats, src = cap[name], 'the largest section cap CSU\'s Fall 2026 timetable puts in it (a cap, not a chair count)'
        note = ''
        if num in ('201', '202'):
            seats, src = 228, 'CSU room capacity table (2020): 228 fixed seats'
            note = 'The Fall 2026 timetable caps its largest section at %d.' % cap[name]
        elif num == '134':
            seats, src = 73, 'CSU room capacity table (2020): 73 fixed seats'
            note = 'CSU\'s sources disagree: the Fall 2026 timetable has a section of up to %d in it.' % cap[name]
        out.append({'num': num, 'floor': fl, 'seats': seats, 'seats_src': src, 'note': note, 'sections': n[name]})
    return out, c['source']


def room_size(seats):
    per_row = int((DEPTH - 1.6) / SEAT)                  # 9 a row in an 8 m deep room
    rows = math.ceil(seats / per_row)
    return max(6.0, round(2.4 + rows * ROW + 0.9, 2)), rows, per_row


def main():
    poly = ring_bh()
    rooms, src = rooms_from_timetable()
    corridors = {f: [] for f in FLOORS}      # [x0, z0, x1, z1, label]
    reserved = {f: [] for f in FLOORS}
    for f in FLOORS:
        corridors[f].append([SPINE_X - SPINE_W / 2, SPINE_Z[0], SPINE_X + SPINE_W / 2, SPINE_Z[1], 'main'])
        for c in CORES:
            reserved[f] += [c['stair'], c['lift']]
    for f in (1, 2, 3):
        reserved[f].append(AUD)
    reserved[1] += [LOBBY, HALL_201, HALL_202]
    reserved[2] += [HALL_201, HALL_202]
    # Floor 1: from the lobby round the stage end of the auditorium to the main corridor; a spur to the auditorium's
    # front east exit. Floor 2: the Innerlink's way in from the Student Center bridge and out to Science and
    # Research, and the auditorium's cross-aisle exit (step 3). Floor 3: the auditorium's row V exit.
    corridors[1] += [[34.0, -99.6, SPINE_X - SPINE_W / 2, -96.0, 'north'], [37.0, -96.0, 40.0, -92.0, 'to the lobby'],
                     [AUD[2], -84.6, SPINE_X - SPINE_W / 2, -82.6, 'to the auditorium']]
    corridors[2] += [[INNERLINK_IN[0] - 0.6, INNERLINK_IN[1] - 1.8, SPINE_X, INNERLINK_IN[1] + 1.8, 'Innerlink from the Student Center'],
                     [SPINE_X, INNERLINK_OUT[1] - 1.8, INNERLINK_OUT[0] + 0.6, INNERLINK_OUT[1] + 1.8, 'Innerlink to Science and Research'],
                     [AUD[2], -71.7, SPINE_X - SPINE_W / 2, -69.7, 'to the auditorium']]
    corridors[3] += [[AUD[2], -62.7, SPINE_X - SPINE_W / 2, -60.7, 'to the auditorium']]
    # Floors 3 and 4: a second corridor in the wide north part, joined to the main one at both ends (floor 3: only
    # north of the auditorium, which is under it).
    WX = 49.0
    corridors[4] += [[WX - CORR_W / 2, -106.0, WX + CORR_W / 2, -30.0, 'west'], [WX - CORR_W / 2, -33.0, SPINE_X - SPINE_W / 2, -30.0, 'west, south link'],
                     [WX - CORR_W / 2, -109.0, SPINE_X - SPINE_W / 2, -106.0, 'west, north link']]
    corridors[3] += [[WX - CORR_W / 2, -109.0, SPINE_X - SPINE_W / 2, -106.0, 'north link']]
    for f in FLOORS:
        reserved[f] += [c[:4] for c in corridors[f]]

    # Room slots: along each side of each corridor, in order, wherever a room of the needed width fits.
    def slots_along(f, c, side, need):
        """Rects of width `need` along corridor c's `side` ('w', 'e', 'n', 's'), first fit from the start."""
        x0, z0, x1, z1 = c[:4]
        vertical = (z1 - z0) > (x1 - x0)
        out = []
        if vertical:
            a, b = z0, z1
            t = a
            while t + need <= b:
                r = [x0 - GAP - DEPTH, t, x0 - GAP, t + need] if side == 'w' else [x1 + GAP, t, x1 + GAP + DEPTH, t + need]
                ok = fits(poly, r) and not any(overlap(r, q, GAP) for q in reserved[f])
                if ok:
                    return r
                t += 0.5
        else:
            a, b = x0, x1
            t = a
            while t + need <= b:
                r = [t, z0 - GAP - DEPTH, t + need, z0 - GAP] if side == 'n' else [t, z1 + GAP, t + need, z1 + GAP + DEPTH]
                ok = fits(poly, r) and not any(overlap(r, q, GAP) for q in reserved[f])
                if ok:
                    return r
                t += 0.5
        return None

    order = {   # which corridor sides each floor fills, in this order (room numbers ascending along them)
        1: [('north', 'n'), ('main', 'e'), ('main', 'w')],
        2: [('main', 'w'), ('main', 'e')],
        3: [('main', 'w'), ('main', 'e'), ('north link', 'n')],
        4: [('main', 'w'), ('main', 'e'), ('west', 'w'), ('west', 'e'), ('west, north link', 'n')],
    }
    placed, missing = [], []
    for r in rooms:
        if r['num'] in ('201', '202'):
            h = HALL_201 if r['num'] == '201' else HALL_202
            placed.append(dict(r, rect=h, kind='hall', door=None))
            continue
        w, rows, per_row = room_size(r['seats'])
        f = r['floor']
        got = None
        for cname, side in order[f]:
            c = next(c for c in corridors[f] if c[4] == cname)
            got = slots_along(f, c, side, w)
            if got:
                break
        if not got:
            missing.append(r['num'])
            continue
        reserved[f].append(got)
        # The door: on the corridor side, 1.2 m from the end away from the board (board at the slot's start end).
        placed.append(dict(r, rect=[round(v, 2) for v in got], kind='room', side=side, corridor=cname, rows=rows, per_row=per_row))

    # Step 3c (realism): a room whose far side can reach the outside wall (the OSM footprint) is deepened to it, so
    # it has an outside wall with windows; rooms that cannot reach the outside keep their size. Rule, no reference.
    for r in placed:
        if r['kind'] != 'room':
            continue
        f, side = r['floor'], r['side']
        same = lambda q: all(abs(a - b) < 0.02 for a, b in zip(q[:4], r['rect']))
        others = [q for q in reserved[f] if not same(q)]
        best, ext = None, 0.25
        while ext <= MAX_EXT + 1e-6:
            x0, z0, x1, z1 = r['rect']
            g = {'w': [x0 - ext, z0, x1, z1], 'e': [x0, z0, x1 + ext, z1], 'n': [x0, z0 - ext, x1, z1], 's': [x0, z0, x1, z1 + ext]}[side]
            if not fits(poly, g, OUTER_MARGIN) or any(overlap(g, q, GAP) for q in others):
                break
            best = g
            ext += 0.25
        if best:
            x0, z0, x1, z1 = best
            far = {'w': ((x0, z0), (x0, z1)), 'e': ((x1, z0), (x1, z1)), 'n': ((x0, z0), (x1, z0)), 's': ((x0, z1), (x1, z1))}[side]
            d = max(min(seg_dist(p[0], p[1], poly[i], poly[(i + 1) % len(poly)]) for i in range(len(poly))) for p in far)
            if d <= OUTER_REACH:
                reserved[f] = [best if same(q) else q for q in reserved[f]]
                r['rect'] = [round(v, 2) for v in best]
                r['outer'] = side
    # A lounge at the south end of the main corridor on every floor, out to the south wall (windows there). Rule.
    for f in FLOORS:
        others = [q for q in reserved[f] if not (len(q) > 4 and q[4] == 'main') and list(q[:4]) != corridors[f][0][:4]]
        best, z = None, SPINE_Z[1] + 0.25
        while z < SPINE_Z[1] + 12.0:
            g = [SPINE_X - SPINE_W / 2 - 1.5, SPINE_Z[1], SPINE_X + SPINE_W / 2 + 1.5, z]
            if not fits(poly, g, OUTER_MARGIN) or any(overlap(g, q[:4], 0.0) and q[3] > SPINE_Z[1] + 0.01 for q in others):
                break
            best = g
            z += 0.25
        if best and best[3] - best[1] >= 3.0:
            corridors[f].append([round(v, 2) for v in best] + ['south lounge'])
            reserved[f].append(best)

    stairs = [{'id': c['id'], 'rect': c['stair'], 'run': RUN, 'land': STAIR_LAND, 'mid': STAIR_MID} for c in CORES]
    lifts = [{'id': c['id'], 'rect': c['lift'], 'door_side': 'w'} for c in CORES]
    out = {
        'note': 'Berkman Hall floors 1-4, from tools/berkman_layout.py. Rooms, numbers, floors and seats: see seats_src. '
                'Positions of everything here: no reference (a rule; no floor plan of these floors was found).',
        'timetable_source': src,
        'floors': {str(f): {'y': y, 'ceil': CEIL} for f, y in FLOORS.items()},
        'corridors': {str(f): corridors[f] for f in FLOORS},
        'rooms': placed,
        'stairs': stairs,
        'lifts': lifts,
        'auditorium': AUD, 'lobby': LOBBY,
        'footprint': poly,
        'missing': missing,
    }
    json.dump(out, open(os.path.join(ROOT, 'data/berkman_layout.json'), 'w'), indent=1)
    per = collections.Counter(r['floor'] for r in placed)
    print('rooms placed: %d of %d; by floor %s; not placed: %s' % (len(placed), len(rooms), dict(sorted(per.items())), missing or 'none'))
    if '--plan' in sys.argv:
        svg_plan(out, sys.argv[sys.argv.index('--plan') + 1])
    return 1 if missing else 0


def svg_plan(L, path):
    """Top-down plan of each floor, side by side (north up), for checking the layout by eye."""
    poly = L['footprint']
    xs = [p[0] for p in poly]; zs = [p[1] for p in poly]
    X0, X1, Z0, Z1 = min(xs) - 4, max(xs) + 4, min(zs) - 4, max(zs) + 4
    S = 4.0
    W = (X1 - X0) * S
    parts = []
    for i, f in enumerate(['1', '2', '3', '4']):
        ox = i * (W + 20)
        T = lambda x, z: ((x - X0) * S + ox, (z - Z0) * S + 30)
        pts = ' '.join('%.1f,%.1f' % T(x, z) for x, z in poly)
        parts.append('<polygon points="%s" fill="#f4f1ea" stroke="#555" stroke-width="1.5"/>' % pts)
        def rect(r, fill, stroke='#333'):
            a = T(r[0], r[1]); b = T(r[2], r[3])
            return '<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="%s" stroke="%s" stroke-width="0.8"/>' % (a[0], a[1], b[0] - a[0], b[1] - a[1], fill, stroke)
        for c in L['corridors'][f]:
            parts.append(rect(c, '#d9d4c8', '#999'))
        if f in '123':
            parts.append(rect(L['auditorium'], '#c9a27a'))
        if f == '1':
            parts.append(rect(L['lobby'], '#e6dcc0'))
        for s in L['stairs']:
            parts.append(rect(s['rect'], '#9fb7c9'))
        for l in L['lifts']:
            parts.append(rect(l['rect'], '#6f8fa8'))
        for r in L['rooms']:
            if str(r['floor']) != f:
                continue
            parts.append(rect(r['rect'], '#ffffff' if r['kind'] == 'room' else '#e8d8f0'))
            cx, cz = T((r['rect'][0] + r['rect'][2]) / 2, (r['rect'][1] + r['rect'][3]) / 2)
            parts.append('<text x="%.1f" y="%.1f" font-size="9" text-anchor="middle" font-family="Helvetica">%s</text>' % (cx, cz, r['num']))
            parts.append('<text x="%.1f" y="%.1f" font-size="7" text-anchor="middle" fill="#666" font-family="Helvetica">%d</text>' % (cx, cz + 9, r['seats']))
        parts.append('<text x="%.1f" y="18" font-size="16" font-family="Helvetica">Floor %s</text>' % (ox + 10, f))
    Ht = max((Z1 - Z0) * S + 60, 4 * (W + 20))     # square, so a thumbnailer shows all four floors
    svg = '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" style="background:#fff"><rect width="100%%" height="100%%" fill="#fff"/>%s</svg>' % (4 * (W + 20), Ht, ''.join(parts))
    os.makedirs(os.path.dirname(os.path.join(ROOT, path)), exist_ok=True)
    open(os.path.join(ROOT, path), 'w').write(svg)
    print('plan:', path)


if __name__ == '__main__':
    sys.exit(main())
