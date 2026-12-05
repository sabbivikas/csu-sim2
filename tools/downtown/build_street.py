#!/usr/bin/env python3
"""Downtown stage 4: what traffic, transit and walkers need, worked out once from the map.

    python3 tools/downtown/build_street.py          # writes data/downtown/street.json
    tools/downtown/bake_street.sh                   # packs it into scripts/downtown/street.res (the web export
                                                    # ships no data/downtown/*.json)

The game's own traffic network (tools/traffic/build_network.gd -> scripts/traffic/network.res) stops 750 m from the
campus origin, and its walkers' paths (tools/crowds/build_nav.gd) stop at the campus outline. This makes the same
two things, in the same record shapes, for everything west and north of that: the streets of the downtown extract
(data/downtown/world.json) and the streets of the campus map that the campus network leaves out
(data/world.json, every point 750 m or more from the origin). The game's own simulation classes then run on it
unchanged (scripts/traffic/sim.gd, scripts/crowds/outdoor.gd; see scripts/downtown/street_*.gd).

  net    roads cut at every junction (so a vehicle can turn at each one, not only where a mapped way ends),
         links, signals with the campus rule's phase offsets, where footways cross them, kerbside and car-park spots,
         HealthLine stations; per road: "euclid" = on the mapped HealthLine route, "chester" = on a mapped RTA bus
         route, "routes" = which ones
  nav    footways clear of buildings, cut where another footway meets them, links, gates at signal crossings
  rail   the rapid transit tracks as one line per mapped route and direction, with the tunnelled stretches
         (not drawn) and the stations along them
Labels: streets, signals, routes and tracks are verified as mapped (OpenStreetMap, extract of 4 Dec 2026).
Parked cars are placed by the campus rule. Map data (c) OpenStreetMap contributors, ODbL.
"""
import json, math, os, random, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
D = os.path.join(ROOT, "data")
DT = os.path.join(D, "downtown")
RANGE = 750.0            # tools/traffic/build_network.gd: a campus road with a point nearer than this is its own
WEST = -560.0            # campus-map roads east of this stay with the campus network


def load(p):
    with open(p) as f:
        return json.load(f)


def pts_of(flat):
    return [(flat[i] / 10.0, flat[i + 1] / 10.0) for i in range(0, len(flat) - 1, 2)]


def dist(a, b):
    return math.hypot(a[0] - b[0], a[1] - b[1])


def length(p):
    return sum(dist(p[i], p[i + 1]) for i in range(len(p) - 1))


def cum_of(p):
    c = [0.0]
    for i in range(len(p) - 1):
        c.append(c[-1] + dist(p[i], p[i + 1]))
    return c


def at(p, cum, d, side=0.0):
    d = max(0.0, min(cum[-1], d))
    i = 0
    while i < len(cum) - 2 and d > cum[i + 1]:
        i += 1
    a, b = p[i], p[i + 1]
    l = cum[i + 1] - cum[i] or 1.0
    t = (d - cum[i]) / l
    dx, dz = (b[0] - a[0]) / l, (b[1] - a[1]) / l
    return (a[0] + (b[0] - a[0]) * t - dz * side, a[1] + (b[1] - a[1]) * t + dx * side)


def project(p, cum, q):
    """(distance along, distance off) of the point of polyline p nearest q."""
    best = (0.0, 1e18)
    for i in range(len(p) - 1):
        a, b = p[i], p[i + 1]
        dx, dz = b[0] - a[0], b[1] - a[1]
        l2 = dx * dx + dz * dz or 1e-9
        t = max(0.0, min(1.0, ((q[0] - a[0]) * dx + (q[1] - a[1]) * dz) / l2))
        c = (a[0] + dx * t, a[1] + dz * t)
        o = dist(c, q)
        if o < best[1]:
            best = (cum[i] + math.sqrt(l2) * t, o)
    return best


def cut(p, cum, d0, d1):
    """The part of polyline p from d0 to d1 metres along it."""
    out = [at(p, cum, d0)]
    for i in range(1, len(p) - 1):
        if d0 + 0.05 < cum[i] < d1 - 0.05:
            out.append(p[i])
    out.append(at(p, cum, d1))
    return out


def inside(q, ring):
    x, z = q
    c = False
    j = len(ring) - 1
    for i in range(len(ring)):
        xi, zi = ring[i]
        xj, zj = ring[j]
        if (zi > z) != (zj > z) and x < (xj - xi) * (z - zi) / (zj - zi) + xi:
            c = not c
        j = i
    return c


class Near:
    """Polylines in a 25 m grid: is a point within r of any of them?"""

    def __init__(self, cell=25.0):
        self.cell = cell
        self.g = {}

    def add(self, p, tag=0):
        for i in range(len(p) - 1):
            a, b = p[i], p[i + 1]
            x0, x1 = sorted((a[0], b[0]))
            z0, z1 = sorted((a[1], b[1]))
            for cx in range(int(math.floor((x0 - 6) / self.cell)), int(math.floor((x1 + 6) / self.cell)) + 1):
                for cz in range(int(math.floor((z0 - 6) / self.cell)), int(math.floor((z1 + 6) / self.cell)) + 1):
                    self.g.setdefault((cx, cz), []).append((a, b, tag))

    def tags(self, q, r):
        out = set()
        for a, b, tag in self.g.get((int(math.floor(q[0] / self.cell)), int(math.floor(q[1] / self.cell))), ()):
            dx, dz = b[0] - a[0], b[1] - a[1]
            l2 = dx * dx + dz * dz or 1e-9
            t = max(0.0, min(1.0, ((q[0] - a[0]) * dx + (q[1] - a[1]) * dz) / l2))
            if math.hypot(a[0] + dx * t - q[0], a[1] + dz * t - q[1]) <= r:
                out.add(tag)
        return out


def chain(segs):
    """Join a route's unordered way pieces end to end."""
    segs = [pts_of(s) for s in segs]
    used = [False] * len(segs)
    out = []
    for i, s in enumerate(segs):
        if used[i]:
            continue
        used[i] = True
        line = list(s)
        grew = True
        while grew:
            grew = False
            for j, t in enumerate(segs):
                if used[j]:
                    continue
                m = lambda a, b: abs(a[0] - b[0]) + abs(a[1] - b[1])
                if m(line[-1], t[0]) < 1:
                    line += t[1:]
                elif m(line[-1], t[-1]) < 1:
                    line += t[::-1][1:]
                elif m(line[0], t[-1]) < 1:
                    line = t[:-1] + line
                elif m(line[0], t[0]) < 1:
                    line = t[::-1][:-1] + line
                else:
                    continue
                used[j] = True
                grew = True
        out.append(line)
    return out


WATERFRONT = ("Settlers Landing", "Flats East Bank", "West 3rd", "East 9th–North Coast", "South Harbor")
ZONE_WEIGHT = {"public_square": 3, "euclid_e9_to_square": 2, "east_4th": 5, "gateway": 2, "lakefront": 1, "playhouse_square": 2}
# How an event fills the streets, by kind (research: streetlife event_patterns): seconds the crowd builds before
# the start, minutes it lasts, seconds the streets take to clear after, metres round the venue, and whether the
# crowd stays outdoors while it is on.
EVENT = {"nba": (7200, 140, 3600, 350, False), "ahl": (7200, 150, 3600, 350, False), "concert": (7200, 150, 3600, 350, False),
         "college_basketball": (5400, 480, 3600, 350, False), "nfl": (14400, 190, 6600, 520, False),
         "mlb": (7200, 165, 4200, 350, False), "theatre": (3600, 150, 2400, 230, False),
         "market": (1800, 0, 1800, 160, True), "expo": (3600, 420, 3600, 300, False), "parade": (5400, 120, 3600, 400, True)}


def life_rules(src):
    """The clock rules the run-time scripts read (scripts/downtown/street_life.gd, street_sim.gd, street_rail.gd),
    boiled down from data/downtown/streetlife.json. Times are America/New_York, written as Unix seconds."""
    if not src:
        return {}
    from datetime import datetime, timedelta
    from zoneinfo import ZoneInfo
    tz = ZoneInfo("America/New_York")

    def unix(date, hhmm="00:00"):
        y, m, d = [int(v) for v in date.split("-")]
        h, mi = [int(v) for v in hhmm.split(":")]
        return int(datetime(y, m, d, h, mi, tzinfo=tz).timestamp())

    def hours(hhmm, after=0.0):
        h, mi = [int(v) for v in hhmm.split(":")]
        v = h + mi / 60.0
        return round(v + 24.0 if v < after else v, 2)

    ped = src["pedestrians"]
    zones = []
    for z in ped["zones"]:
        o = {"k": z["key"], "n": z["name"], "base": z["zone_base"], "wd": z["weekday"], "sa": z["saturday"], "su": z["sunday"],
             "w": ZONE_WEIGHT.get(z["key"], 1)}
        if "x1" in z:
            o.update({"x": z["x1"], "z": z["z1"], "x2": z["x2"], "z2": z["z2"], "r": 45})
        else:
            o.update({"x": z["x"], "z": z["z"], "r": z["radius_m"]})
        zones.append(o)
    dm = ped["december_modifiers"]
    ALL = [0, 1, 2, 3, 4, 5, 6]
    mods = []                               # {z: [zone keys], t0, t1, h0, h1, dows, f}
    m = dm["holiday_fortnight_office"]
    mods.append({"z": ["euclid_e9_to_square", "gateway", "playhouse_square"], "t0": unix(m["from"]), "t1": unix(m["to"]) + 86400,
                 "h0": 7, "h1": 18, "dows": [1, 2, 3, 4, 5], "f": m["factor"]})
    m = dm["winterland_public_square"]      # evenings the rink is open: closed Mondays until 20 Dec, daily after
    mods.append({"z": ["public_square"], "t0": unix(m["from"]), "t1": unix("2026-12-21"), "h0": 17, "h1": 22,
                 "dows": [0, 2, 3, 4, 5, 6], "f": m["factor"]})
    mods.append({"z": ["public_square"], "t0": unix("2026-12-21"), "t1": unix(m["to"]) + 86400, "h0": 17, "h1": 22, "dows": ALL, "f": m["factor"]})
    m = dm["rink_after_new_year"]
    for dows, h0, h1 in (([3, 4, 5], 17, 22), ([6], 12, 22), ([0], 12, 20)):
        mods.append({"z": ["public_square"], "t0": unix(m["from"]), "t1": unix(m["to"]) + 86400, "h0": h0, "h1": h1, "dows": dows, "f": m["factor"]})
    wk = ped["day_of_week_modifier"]
    dow = [1.0, wk["mon"], wk["tue"], wk["wed"], wk["thu"], wk["fri"], 1.0]

    venues = {k: [v["x"], v["z"]] for k, v in src["venues"].items()}
    events = []

    def add(name, kind, venue, start, crowd, end=None):
        lead, mins, out, r, outdoors = EVENT[kind]
        x, z = venues[venue]
        t1 = end if end is not None else start + mins * 60
        c = round(min(1.0, math.sqrt(crowd / 20000.0)), 2)
        events.append({"n": name, "k": kind, "x": x, "z": z, "r": r, "start": start, "end": t1, "lead": lead, "out": out,
                       "crowd": c, "open": outdoors})
        # the streets people come and go by (event_patterns zone_boost): East 4th before and after an arena night,
        # Public Square (trains and buses) round a stadium game
        if kind in ("nba", "ahl", "concert"):
            events.append({"n": name, "k": kind, "x": -1250.0, "z": 365.0, "r": 110, "start": start, "end": t1, "lead": 10800,
                           "out": 5400, "crowd": round(c * 0.5, 2), "open": False})
        if kind == "nfl":
            events.append({"n": name, "k": kind, "x": -1542.0, "z": 315.0, "r": 170, "start": start, "end": t1, "lead": 10800,
                           "out": 7200, "crowd": 0.45, "open": False})

    game_days = []
    for e in src["events"]["rows"]:
        kind = "theatre" if e["kind"] == "theatre_run" else e["kind"]
        if kind not in EVENT or e["venue"] not in venues:
            continue                          # the WinterLand season is in mods
        d0 = datetime.strptime(e["date"], "%Y-%m-%d")
        d1 = datetime.strptime(e.get("end_date", e["date"]), "%Y-%m-%d")
        if kind == "nfl":
            game_days.append(e["date"])
        day = d0
        while day <= d1:
            ds = day.strftime("%Y-%m-%d")
            wd = day.weekday()                # 0 Monday
            if kind == "theatre":
                # show times were not captured: 7:30 pm (the research's default), a 2 pm matinee at the weekend,
                # dark on Mondays (a rule)
                if e["start"] or wd != 0:
                    add(e["name"], kind, e["venue"], unix(ds, e["start"] or e.get("default_start", "19:30")), e["expected_crowd"])
                if e["kind"] == "theatre_run" and wd >= 5:
                    add(e["name"], kind, e["venue"], unix(ds, "14:00"), e["expected_crowd"])
            elif kind == "market":
                add(e["name"], kind, e["venue"], unix(ds, e["start"]), e["expected_crowd"], unix(ds, e["end"]))
            elif kind == "expo":
                add(e["name"], kind, e["venue"], unix(ds, e["start"] or "10:00"), e["expected_crowd"] * 0.4)
            elif kind == "college_basketball":
                add(e["name"], kind, e["venue"], unix(ds, e["start"] or "11:00"), e["expected_crowd"])
            elif kind == "mlb":
                add(e["name"], kind, e["venue"], unix(ds, e["start"] or "16:10"), e["expected_crowd"])
            else:
                add(e["name"], kind, e["venue"], unix(ds, e["start"]), e["expected_crowd"])
            day += timedelta(days=1)
    events.sort(key=lambda e: e["start"])

    L = src["lines"]
    rail = {}
    for k in ("Red", "Blue", "Green"):
        wdy = L[k]["headway_min"]["weekday"]
        first = hours(wdy["first"])
        # one headway through the day (the midday band: the early and late bands differ by a minute or three on the
        # Red Line, and a train's place is worked out from one headway)
        rail[k] = {"headway": wdy["bands"][2] * 60.0, "first": first, "last": hours(wdy["last"], first)}
    rail["Waterfront"] = {"headway": 900.0, "first": 9.5, "last": 18.25, "dates": sorted(set(game_days))}
    flow = src["traffic"]["rush_hours"]
    hl = L["HealthLine"]["headway_min"]
    return {"zones": zones, "mods": mods, "dow": dow, "venues": venues, "events": events, "rail": rail,
            "flow": {"wd": flow["relative_car_flow_by_hour_weekday"], "sa": flow["relative_car_flow_by_hour_saturday"],
                     "su": flow["relative_car_flow_by_hour_sunday"]},
            "hl": {"wd": hl["weekday"]["bands"], "sa": hl["saturday"]["bands"], "su": hl["sunday"]["bands"]},
            "bands": [4, 6, 9, 15, 18, 22, 26]}


def main():
    campus = load(os.path.join(D, "world.json"))
    cstreets = load(os.path.join(D, "streets.json"))
    dt = load(os.path.join(DT, "world.json"))
    dstreets = load(os.path.join(DT, "streets.json"))
    routes = load(os.path.join(DT, "routes.json"))
    life = {}
    lp = os.path.join(DT, "streetlife.json")
    if os.path.exists(lp):
        life = load(lp)
    rng = random.Random(1900)

    # ---- transit routes as lines -----------------------------------------------------------------------------
    current = None                      # refs of the bus routes that run now (research), None = all mapped
    hw_of = {}                          # ref -> minutes between buses, [weekday, saturday, sunday] x 6 hour bands
    if isinstance(life.get("lines"), dict):
        current = set()
        for key, l in life["lines"].items():
            if l.get("kind") != "bus" or l.get("status") != "current" or key == "HealthLine":
                continue
            refs = [r for r in l.get("routes_json_refs", []) if r]
            hm = l.get("headway_min") or {}
            for ref in refs:                # one timetable mapped as several variants: share its buses among them
                current.add(ref)
                hw_of[ref] = [[(v or 0) * len(refs) for v in ((hm.get(k) or {}).get("bands") or [0] * 6)]
                              for k in ("weekday", "saturday", "sunday")]
    health = Near()
    busnear = Near()
    bus_routes = []                     # [{ref, n}]
    seen_ref = set()
    for r in routes:
        if r["k"] != "bus":
            continue
        if r["n"] == "HealthLine":
            for line in chain(r["segs"]):
                health.add(line)
            continue
        if r.get("net") != "RTA" and "RTA" not in str(r.get("op", "")) and not r["n"].startswith("RTA"):
            continue
        if r["n"].startswith("METRO") or r["ref"] in seen_ref:
            continue
        if current is not None and r["ref"] not in current:
            continue
        seen_ref.add(r["ref"])
        for line in chain(r["segs"]):
            busnear.add(line, len(bus_routes))
        bus_routes.append({"ref": r["ref"], "n": r["n"], "hw": hw_of.get(r["ref"], [[30] * 6] * 3)})

    def cover(p, near, r=4.0):
        """Per tag: the share of points every 5 m along p that lie on a line of `near`."""
        cum = cum_of(p)
        n = max(2, int(cum[-1] / 5.0) + 1)
        hit = {}
        for k in range(n):
            for tag in near.tags(at(p, cum, cum[-1] * k / (n - 1)), r):
                hit[tag] = hit.get(tag, 0) + 1
        return {t: c / n for t, c in hit.items()}

    # ---- roads -----------------------------------------------------------------------------------------------
    roads = []                          # whole mapped ways
    key = {}
    for src, world in ((0, campus), (1, dt)):
        for idx, r in enumerate(world["roads"]):
            if r["k"] != "road":
                continue
            p = pts_of(r["p"])
            if len(p) < 2:
                continue
            if src == 0:
                if min(math.hypot(*q) for q in p) < RANGE or min(q[0] for q in p) > WEST or max(abs(q[1]) for q in p) > 1500:
                    continue
            name = r.get("n") or ""
            w = float(r["w"])
            hl = cover(p, health).get(0, 0.0) >= 0.8
            br = [t for t, c in cover(p, busnear).items() if c >= 0.8]
            if w < 6.0 and not hl and not br and "euclid" not in name.lower():
                continue
            c = r.get("c") or ""
            if c == "service" and not hl and not br:
                continue
            cum = cum_of(p)
            if cum[-1] <= 8.0:
                continue
            main = c.startswith("primary") or c.startswith("secondary") or c.startswith("trunk")
            key[(src, idx)] = len(roads)
            roads.append({"src": src, "idx": idx, "p": p, "cum": cum, "len": cum[-1], "w": w, "o": int(r.get("o") or 0),
                          "lanes": int(r["l"]) if r.get("l") else max(1, int(math.floor(w / 3.4 + 0.5))), "c": c, "name": name,
                          "euclid": hl, "routes": sorted(br), "limit": 17.0 if "motorway" in c else (11.0 if main else 8.5),
                          "br": 1 if r.get("br") else 0, "cuts": []})

    # ---- junctions -------------------------------------------------------------------------------------------
    junctions = []
    for src, st in ((0, cstreets), (1, dstreets)):
        for j in st["junctions"]:
            arms = [(key[(src, int(a[0]))], float(a[1])) for a in j["r"] if (src, int(a[0])) in key]
            if arms:
                junctions.append({"x": float(j["x"]), "z": float(j["z"]), "sig": bool(j.get("sig", 0)), "arms": arms})
    # Where a way of one map ends on a way of the other (neither file knows that junction).
    def junction_at(q, r=3.0):
        for J in junctions:
            if abs(J["x"] - q[0]) + abs(J["z"] - q[1]) < r:
                return J
        return None
    n_cross = 0
    for ri, R in enumerate(roads):
        for d, e in ((0.0, R["p"][0]), (R["len"], R["p"][-1])):
            J = junction_at(e)
            if J is not None:
                if all(a[0] != ri for a in J["arms"]):
                    J["arms"].append((ri, d))
                    n_cross += 1
                continue
            arms = [(ri, d)]
            for oi, O in enumerate(roads):
                if oi == ri or O["src"] == R["src"]:
                    continue
                od, off = project(O["p"], O["cum"], e)
                if off < 2.0:
                    arms.append((oi, od))
            if len(arms) > 1:
                junctions.append({"x": e[0], "z": e[1], "sig": False, "arms": arms})
                n_cross += 1
    junctions = [J for J in junctions if len(J["arms"]) >= 2]
    signals = []
    for ji, J in enumerate(junctions):
        widest = J["arms"][0]
        euclid = None
        maxw = 0.0
        for a in J["arms"]:
            R = roads[a[0]]
            if R["w"] > roads[widest[0]]["w"]:
                widest = a
            if euclid is None and "euclid" in R["name"].lower():
                euclid = a
            maxw = max(maxw, R["w"])
        mainname = roads[(euclid or widest)[0]]["name"]
        J["rad"] = min(11.0, max(3.5, maxw / 2.0 + 1.5))
        J["i"] = ji
        J["sigi"] = -1
        if J["sig"]:
            J["sigi"] = len(signals)
            signals.append({"x": J["x"], "z": J["z"], "offset": (J["x"] + J["z"]) * 0.035, "rad": J["rad"]})
        J["axis"] = {}
        for a in J["arms"]:
            R = roads[a[0]]
            axis = 0 if mainname != "" and R["name"] == mainname else 1
            J["axis"][a[0]] = axis
            R["cuts"].append({"d": a[1], "J": ji, "axis": axis})
    for R in roads:
        R["cuts"].sort(key=lambda c: c["d"])

    # ---- cut every road at its junctions: the pieces vehicles drive ----------------------------------------
    pieces = []
    for ri, R in enumerate(roads):
        ds = [0.0] + [c["d"] for c in R["cuts"] if 4.0 < c["d"] < R["len"] - 4.0] + [R["len"]]
        ds = sorted(set(round(d, 2) for d in ds))
        keep = [ds[0]]
        for d in ds[1:]:
            if d - keep[-1] < 6.0 and d != ds[-1]:
                continue                          # two junctions a step apart: one cut
            keep.append(d)
        if len(keep) > 2 and keep[-1] - keep[-2] < 6.0:
            keep.pop(-2)
        for k in range(len(keep) - 1):
            d0, d1 = keep[k], keep[k + 1]
            p = cut(R["p"], R["cum"], d0, d1)
            ln = length(p)
            if ln < 2.0:
                continue
            stops = []
            for c in R["cuts"]:
                J = junctions[c["J"]]
                if not J["sig"] or c["d"] < d0 - 6.0 or c["d"] > d1 + 6.0:
                    continue
                stops.append({"d": max(0.0, min(ln, c["d"] - d0)), "rad": J["rad"], "sig": J["sigi"], "axis": c["axis"]})
            pieces.append({"road": ri, "p": p, "len": ln, "w": R["w"], "o": R["o"], "lanes": R["lanes"], "c": R["c"],
                           "name": R["name"], "euclid": R["euclid"], "chester": bool(R["routes"]), "routes": R["routes"],
                           "limit": R["limit"], "parked": False, "stops": stops, "stations": [], "br": R["br"]})
    # Superior Avenue through the middle of Public Square is a bus-only roadway (research: streetlife, S-rows of
    # public_square): cars go round on the one-way roadways.
    for P in pieces:
        P["busonly"] = P["name"] == "Superior Avenue" and P["c"] == "unclassified" and all(dist(q, (-1542.0, 315.0)) < 115.0 for q in P["p"])
    # Links: piece ends within 4 m (Manhattan) of another piece's end.
    ends = {}
    for pi, P in enumerate(pieces):
        for k, e in ((0, P["p"][0]), (1, P["p"][-1])):
            ends.setdefault((int(math.floor(e[0] / 8.0)), int(math.floor(e[1] / 8.0))), []).append((pi, k, e))
    links = []
    for pi, P in enumerate(pieces):
        pair = []
        for e in (P["p"][0], P["p"][-1]):
            out = []
            cx, cz = int(math.floor(e[0] / 8.0)), int(math.floor(e[1] / 8.0))
            for gx in (cx - 1, cx, cx + 1):
                for gz in (cz - 1, cz, cz + 1):
                    for bi, k, q in ends.get((gx, gz), ()):
                        if bi != pi and abs(q[0] - e[0]) + abs(q[1] - e[1]) < 4.0:
                            out += [bi, k]
            pair.append(out)
        links.append(pair)

    # ---- HealthLine stations ---------------------------------------------------------------------------------
    stops_in = [s for s in dstreets["stops"] if not s.get("rail")] + [s for s in cstreets["stops"] if not s.get("rail")]
    named = []
    for s in (life.get("stations") or {}).get("healthline", []):
        if "x" in s and "z" in s:
            way = str(s.get("dir", ""))
            named.append({"n": s.get("name", s.get("n", "")), "x": float(s["x"]), "z": float(s["z"]),
                          "way": -1 if way.startswith("westbound") else (1 if way.startswith("eastbound") else 0)})
    for s in stops_in:
        if not any(dist((s["x"], s["z"]), (m["x"], m["z"])) < 60.0 for m in named):
            named.append(s)
    n_st = 0
    for s in named:
        q = (float(s["x"]), float(s["z"]))
        got = []                         # (heading, piece, d)
        for pi, P in enumerate(pieces):
            if not P["euclid"]:
                continue
            cum = cum_of(P["p"])
            d, off = project(P["p"], cum, q)
            if off > 16.0 or d < 1.0 or d > P["len"] - 1.0:
                continue
            a, b = at(P["p"], cum, max(0.0, d - 1.0)), at(P["p"], cum, min(P["len"], d + 1.0))
            got.append((off, math.atan2(b[0] - a[0], b[1] - a[1]), pi, d))
        got.sort()
        took = []
        for off, h, pi, d in got:
            # a platform of one direction serves the buses going that way (the two directions' platforms of one
            # station are a few metres apart on a shared island), and a roadway gets one stop for a station
            if s.get("way") and pieces[pi]["o"] and pieces[pi]["name"].startswith("Euclid") and math.sin(h) * s["way"] * pieces[pi]["o"] < 0:
                continue
            if any(x["name"] == s["n"] and abs(x["d"] - d) < 60.0 for x in pieces[pi]["stations"]):
                continue
            if not pieces[pi]["o"]:
                if not took:
                    pieces[pi]["stations"].append({"d": d, "name": s["n"]})
                    took.append(None)
                    n_st += 1
                continue
            if any(t is not None and math.cos(t - h) > 0 for t in took):
                continue
            pieces[pi]["stations"].append({"d": d, "name": s["n"]})
            took.append(h)
            n_st += 1

    # ---- parked cars (the campus rule): mapped car parks and the kerbs of the wider two-way streets ---------
    parked = []
    lots = [(0, a) for a in campus["areas"] if a["k"] == "parking"] + [(1, a) for a in dt["areas"] if a["k"] == "parking"]
    for src, a in lots:
        ring = pts_of(a["r"])
        if len(ring) < 3:
            continue
        if src == 0 and (math.hypot(*ring[0]) < 640.0 or ring[0][0] > WEST):
            continue
        best, u = 0.0, (1.0, 0.0)
        for i in range(len(ring)):
            p0, p1 = ring[i], ring[(i + 1) % len(ring)]
            l = dist(p0, p1)
            if l > best:
                best, u = l, ((p1[0] - p0[0]) / l, (p1[1] - p0[1]) / l)
        v = (-u[1], u[0])
        dot = lambda q, w: q[0] * w[0] + q[1] * w[1]
        s0, s1 = min(dot(q, u) for q in ring), max(dot(q, u) for q in ring)
        t0, t1 = min(dot(q, v) for q in ring), max(dot(q, v) for q in ring)
        row, tt = 0, t0 + 3.2
        while tt < t1 - 2.8:
            ss = s0 + 2.0
            while ss < s1 - 1.5:
                if rng.random() <= 0.72:
                    q = (u[0] * ss + v[0] * tt, u[1] * ss + v[1] * tt)
                    if all(inside((q[0] + u[0] * c0 + v[0] * c1, q[1] + u[1] * c0 + v[1] * c1), ring)
                           for c0, c1 in ((1, 2.3), (-1, 2.3), (1, -2.3), (-1, -2.3))):
                        parked.append((q[0], q[1], math.atan2(v[0], v[1]) + (math.pi if row % 2 else 0.0), rng.random()))
                ss += 2.75
            tt += 11.5 if row % 2 else 5.6
            row += 1
    n_lot = len(parked)
    for P in pieces:
        if P["o"] or P["w"] < 10 or P["euclid"] or "primary" in P["c"] or "motorway" in P["c"] or "trunk" in P["c"] or P["br"]:
            continue
        P["parked"] = True
        d = 0.0
        for i in range(len(P["p"]) - 1):
            a, b = P["p"][i], P["p"][i + 1]
            l = dist(a, b) or 1.0
            dx, dz = (b[0] - a[0]) / l, (b[1] - a[1]) / l
            k = 3.0
            while k < l - 3.0:
                along = d + k
                if along < 14 or along > P["len"] - 14 or rng.random() > 0.5:
                    k += 6.3
                    continue
                for side in (1.0, -1.0):
                    if rng.random() > 0.6:
                        continue
                    off = side * (P["w"] / 2.0 - 1.05)
                    x, z = a[0] + dx * k - dz * off, a[1] + dz * k + dx * off
                    if all(math.hypot(J["x"] - x, J["z"] - z) >= J["rad"] + 7.0 for J in junctions if abs(J["x"] - x) < 25 and abs(J["z"] - z) < 25):
                        parked.append((x, z, math.atan2(dx * side, dz * side), rng.random()))
                k += 6.3
            d += l

    # ---- footways --------------------------------------------------------------------------------------------
    outline = pts_of(dt["campus"]) if isinstance(dt.get("campus"), list) and len(dt["campus"]) > 6 else []
    houses = {}
    def add_house(ring):
        x0, x1 = min(q[0] for q in ring), max(q[0] for q in ring)
        z0, z1 = min(q[1] for q in ring), max(q[1] for q in ring)
        for cx in range(int(x0 // 50), int(x1 // 50) + 1):
            for cz in range(int(z0 // 50), int(z1 // 50) + 1):
                houses.setdefault((cx, cz), []).append(ring)
    for b in dt["buildings"]:
        if isinstance(b.get("r"), list) and len(b["r"]) >= 6 and not b.get("y0"):
            add_house(pts_of(b["r"]))
    for b in campus["buildings"]:
        if isinstance(b.get("r"), list) and len(b["r"]) >= 6 and b["r"][0] / 10.0 < -250.0:
            add_house(pts_of(b["r"]))
    def indoors(q):
        return any(inside(q, ring) for ring in houses.get((int(q[0] // 50), int(q[1] // 50)), ()))
    walks = []
    for src, world in ((0, campus), (1, dt)):
        for r in world["roads"]:
            if r["k"] != "walk":
                continue
            p = pts_of(r["p"])
            if len(p) < 2:
                continue
            mid = p[len(p) // 2]
            if src == 0 and (mid[0] > -380.0 or abs(mid[1]) > 1500 or (outline and inside(mid, outline))):
                continue
            ok = True
            for i in range(len(p) - 1):
                for s in (0.25, 0.5, 0.75):
                    if indoors((p[i][0] + (p[i + 1][0] - p[i][0]) * s, p[i][1] + (p[i + 1][1] - p[i][1]) * s)):
                        ok = False
                        break
                if not ok:
                    break
            if ok and length(p) > 12.0:
                walks.append({"p": p, "w": float(r.get("w", 3)), "n": r.get("n") or ""})
    # Cut a footway where another one's end meets it part-way, so a walker can turn there.
    wends = {}
    for wi, W in enumerate(walks):
        for e in (W["p"][0], W["p"][-1]):
            wends.setdefault((int(e[0] // 20), int(e[1] // 20)), []).append((wi, e))
    paths = []
    for wi, W in enumerate(walks):
        p = W["p"]
        cum = cum_of(p)
        ds = set()
        x0, x1 = min(q[0] for q in p) - 2, max(q[0] for q in p) + 2
        z0, z1 = min(q[1] for q in p) - 2, max(q[1] for q in p) + 2
        for cx in range(int(x0 // 20), int(x1 // 20) + 1):
            for cz in range(int(z0 // 20), int(z1 // 20) + 1):
                for oi, e in wends.get((cx, cz), ()):
                    if oi == wi:
                        continue
                    d, off = project(p, cum, e)
                    if off < 1.5 and 6.0 < d < cum[-1] - 6.0:
                        ds.add(round(d, 1))
        keep = [0.0]
        for d in sorted(ds):
            if d - keep[-1] >= 6.0:
                keep.append(d)
        keep.append(cum[-1])
        for k in range(len(keep) - 1):
            q = cut(p, cum, keep[k], keep[k + 1])
            if length(q) > 4.0:
                paths.append({"p": q, "w": W["w"], "n": W["n"]})
    # Gates: where a path runs across a carriageway. At a signal the walker waits for that street's red (the gate
    # is tied to a crossing record, as tools/crowds/build_nav.gd ties it to a zebra); elsewhere they just cross,
    # and vehicles brake for them. No footway crosses a motorway or an open railway track: in the real city those
    # are bridges (the game's ground is flat), so a path stops short of one.
    lanes_near = Near()
    for pi, P in enumerate(pieces):
        lanes_near.add(P["p"], pi)
    pcum = [cum_of(P["p"]) for P in pieces]
    def on_road(q):
        best = (-1, 1e9)
        for pi in lanes_near.tags(q, 6.0):
            P = pieces[pi]
            d, off = project(P["p"], pcum[pi], q)
            if off <= P["w"] / 2.0 - 0.5 and off < best[1]:
                best = (pi, off)
        return best[0]
    tracks = Near()                      # open railway track: no footway crosses it (bridges, in the real city)
    for r in dt["rails"]:
        if not r.get("tu"):
            tracks.add(pts_of(r["p"]))
    def barrier(pi):
        return pi == -2 or "motorway" in pieces[pi]["c"]
    crossings = []                       # replaces the zebra list: one record per place a path crosses a street
    cross_at = {}
    n_gates = 0
    n_sig_gates = 0
    cutpaths = []
    for P in paths:
        p = P["p"]
        cum = cum_of(p)
        L = cum[-1]
        runs = []                        # [from, to, piece]
        frm, tags, d = -1.0, {}, 0.0
        while d <= L + 1.0:
            pi = -1
            if d <= L:
                q = at(p, cum, min(d, L))
                pi = -2 if tracks.tags(q, 1.7) else on_road(q)
            if pi != -1:
                if frm < 0.0:
                    frm, tags = d, {}
                tags[pi] = tags.get(pi, 0) + 1
            elif frm >= 0.0:
                runs.append([frm, min(L, d - 1.0), max(tags, key=tags.get)])
                frm = -1.0
            d += 1.0
        # motorways: keep only the parts of the path clear of them
        spans = [[0.0, L]]
        for f, t, pi in runs:
            if barrier(pi):
                nxt = []
                for s0, s1 in spans:
                    if t + 8.0 <= s0 or f - 8.0 >= s1:
                        nxt.append([s0, s1])
                        continue
                    if f - 8.0 - s0 > 12.0:
                        nxt.append([s0, f - 8.0])
                    if s1 - (t + 8.0) > 12.0:
                        nxt.append([t + 8.0, s1])
                spans = nxt
        for s0, s1 in spans:
            g = []
            for f, t, pi in runs:
                if f < s0 or t > s1 or barrier(pi) or t - f < 2.0 or t - f > 40.0:
                    continue
                R = pieces[pi]
                qa, qb = at(p, cum, f), at(p, cum, t)
                mid = ((qa[0] + qb[0]) / 2, (qa[1] + qb[1]) / 2)
                sig, axis = -1, 0
                dm, _ = project(R["p"], pcum[pi], mid)
                for st in R["stops"]:
                    if abs(st["d"] - dm) < st["rad"] + 14.0:
                        sig, axis = st["sig"], st["axis"]
                k = (round(mid[0]), round(mid[1]))
                if k not in cross_at:
                    cross_at[k] = len(crossings)
                    crossings.append({"x": mid[0], "z": mid[1], "a": qa, "b": qb, "sig": sig, "axis": axis, "road": R["name"]})
                c = crossings[cross_at[k]]
                g += [max(0.0, f - 1.0 - s0), t - s0, c["x"], c["z"]]
                n_gates += 1
                n_sig_gates += 1 if sig >= 0 else 0
            q = cut(p, cum, s0, s1) if (s0 > 0.0 or s1 < L) else p
            cutpaths.append({"p": q, "w": P["w"], "n": P["n"], "gates": g})
    paths = cutpaths
    pe = {}
    for pi, P in enumerate(paths):
        for k, e in ((0, P["p"][0]), (1, P["p"][-1])):
            pe.setdefault((int(e[0] // 6), int(e[1] // 6)), []).append((pi, k, e))
    plinks = []
    for pi, P in enumerate(paths):
        both = []
        for e in (P["p"][0], P["p"][-1]):
            out = []
            cx, cz = int(e[0] // 6), int(e[1] // 6)
            for gx in (cx - 1, cx, cx + 1):
                for gz in (cz - 1, cz, cz + 1):
                    for bi, k, q in pe.get((gx, gz), ()):
                        if bi != pi and abs(q[0] - e[0]) + abs(q[1] - e[1]) < 3.0:
                            out.append(bi * 2 + k)
            both.append(out)
        plinks.append(both)

    # ---- rapid transit ---------------------------------------------------------------------------------------
    tunnels = Near()
    for r in dt["rails"]:
        if r.get("tu"):
            tunnels.add(pts_of(r["p"]))
    rail_stops = {}
    for s in dstreets["stops"]:
        if s.get("rail") and s.get("net") == "RTA" and s["n"] != "Amtrak":
            rail_stops.setdefault(s["n"], []).append((s["x"], s["z"]))
    rail = []
    for r in routes:
        if r["k"] not in ("subway", "light_rail"):
            continue
        line_name = "Red" if "Red Line" in r["n"] else ("Blue" if "Blue Line" in r["n"] else ("Green" if "Green Line" in r["n"] else r["n"]))
        for line in chain(r["segs"]):
            cum = cum_of(line)
            if cum[-1] < 300.0:
                continue
            hidden = []                  # [from, to] metres along: in tunnel
            frm = -1.0
            d = 0.0
            while d <= cum[-1] + 2.0:
                tun = d <= cum[-1] and bool(tunnels.tags(at(line, cum, d), 2.5))
                if tun and frm < 0.0:
                    frm = d
                if not tun and frm >= 0.0:
                    hidden.append([round(frm, 1), round(d, 1)])
                    frm = -1.0
                d += 2.0
            stations = []
            for n, spots in rail_stops.items():
                best = (1e9, 0.0)
                for q in spots:
                    dd, off = project(line, cum, q)
                    if off < best[0]:
                        best = (off, dd)
                if best[0] < 12.0:
                    stations.append({"d": round(best[1], 1), "name": n})
            stations.sort(key=lambda s: s["d"])
            # The Blue and Green lines end at Tower City; the track on through the Flats to South Harbor is the
            # Waterfront Line, which since 16 Aug 2026 runs on event days only (research: streetlife). The mapped
            # routes still run through, so each is cut at Tower City and the far part becomes "Waterfront" (once:
            # the Blue and Green routes share that track).
            def part(name, tag, d0, d1):
                sub = cut(line, cum, d0, d1)
                hid = [[round(max(a, d0) - d0, 1), round(min(b, d1) - d0, 1)] for a, b in hidden if b > d0 and a < d1]
                st = [{"d": round(s["d"] - d0, 1), "name": s["name"]} for s in stations if d0 - 1.0 <= s["d"] <= d1 + 1.0]
                rail.append({"line": name, "name": tag, "p": [round(v, 2) for q in sub for v in q], "len": round(d1 - d0, 1),
                             "hidden": hid, "stations": st})
            if line_name in ("Blue", "Green"):
                tc = [s["d"] for s in stations if s["name"] == "Tower City"]
                wf = [s["d"] for s in stations if s["name"] in WATERFRONT]
                out_bound = r["n"].rstrip().endswith("South Harbor")
                wname = "Waterfront Line: Tower City → South Harbor" if out_bound else "Waterfront Line: South Harbor → Tower City"
                if tc:
                    far_after = bool(wf) and min(wf) > tc[0]
                    a, b = ((0.0, tc[0]), (tc[0], cum[-1])) if far_after else ((tc[0], cum[-1]), (0.0, tc[0]))
                    if far_after:
                        part(line_name, r["n"], a[0], a[1])
                        if line_name == "Blue":
                            part("Waterfront", wname, b[0], b[1])
                    else:
                        if line_name == "Blue":
                            part("Waterfront", wname, b[0], b[1])
                        part(line_name, r["n"], a[0], a[1])
                elif wf:
                    if line_name == "Blue":
                        part("Waterfront", wname, 0.0, cum[-1])
                else:
                    part(line_name, r["n"], 0.0, cum[-1])
            else:
                part(line_name, r["n"], 0.0, cum[-1])

    # ---- write -----------------------------------------------------------------------------------------------
    flat = lambda p: [round(v, 2) for q in p for v in q]
    out = {
        "net": {
            "roads": [{"p": flat(P["p"]), "w": P["w"], "o": P["o"], "lanes": P["lanes"], "c": P["c"], "name": P["name"],
                       "euclid": P["euclid"], "chester": P["chester"], "routes": P["routes"], "limit": P["limit"],
                       "parked": P["parked"], "br": P["br"], "busonly": P["busonly"],
                       "stops": [{"d": round(s["d"], 2), "rad": s["rad"], "sig": s["sig"], "axis": s["axis"]} for s in P["stops"]],
                       "stations": [{"d": round(s["d"], 2), "name": s["name"]} for s in P["stations"]]} for P in pieces],
            "links": links,
            "signals": [{"x": s["x"], "z": s["z"], "offset": round(s["offset"], 4), "rad": s["rad"]} for s in signals],
            "crossings": [{"x": round(c["x"], 2), "z": round(c["z"], 2), "a": [round(v, 2) for v in c["a"]],
                           "b": [round(v, 2) for v in c["b"]], "sig": c["sig"], "axis": c["axis"], "road": c["road"]} for c in crossings],
            "parked": [round(v, 3) for c in parked for v in c],
            "bus_routes": bus_routes,
        },
        "nav": {"paths": [flat(P["p"]) for P in paths], "widths": [P["w"] for P in paths], "names": [P["n"] for P in paths],
                "links": plinks, "gates": [[round(v, 2) for v in P["gates"]] for P in paths]},
        "rail": rail,
        "life": life_rules(life),
    }
    # Where people stand in twos and threes: outside the doors of the open restaurants, bars, cafes and venues
    # (data/downtown/shops.json), a step or two out from the door towards the footway. A rule.
    sp = os.path.join(DT, "shops.json")
    if os.path.exists(sp) and out["life"]:
        stands = []
        for s in load(sp)["shops"]:
            if s["status"] != "open" or s["kind"] not in ("restaurant", "bar", "cafe", "venue"):
                continue
            q = (s["x"], s["z"])
            best = None
            for P in paths:
                cum = cum_of(P["p"])
                d, off = project(P["p"], cum, q)
                if off < 14.0 and (best is None or off < best[0]):
                    best = (off, at(P["p"], cum, d))
            if best is None or best[0] < 1.2:
                continue
            k = min(2.2, best[0] - 0.4) / best[0]
            stands += [round(q[0] + (best[1][0] - q[0]) * k, 2), round(q[1] + (best[1][1] - q[1]) * k, 2)]
        out["life"]["stands"] = stands
        print("street: %d door groups" % (len(stands) // 2))
    with open(os.path.join(DT, "street.json"), "w") as f:
        json.dump(out, f, separators=(",", ":"))
    dead = sum(1 for pi, P in enumerate(pieces) for k in (0, 1) if not links[pi][k])
    print("street: %d mapped roads (%d from the campus map) cut into %d pieces, %.1f km; %d junctions (%d joining the two maps), "
          "%d signals; %d piece ends with no way on; HealthLine on %d pieces with %d station platforms; "
          "%d bus routes on %d pieces; %d parked spots (%d in car parks)" % (
              len(roads), sum(1 for R in roads if R["src"] == 0), len(pieces), sum(P["len"] for P in pieces) / 1000.0,
              len(junctions), n_cross, len(signals), dead, sum(1 for P in pieces if P["euclid"]), n_st,
              len(bus_routes), sum(1 for P in pieces if P["chester"]), len(parked), n_lot))
    lr = out["life"]
    if lr:
        print("street: life: %d zones, %d events (%s .. ), %d bus-only pieces, Waterfront days %s" % (
            len(lr["zones"]), len(lr["events"]), lr["events"][0]["n"] if lr["events"] else "-",
            sum(1 for P in pieces if P["busonly"]), lr["rail"]["Waterfront"]["dates"]))
    print("street: %d footways cut into %d paths, %.1f km; they cross a street at %d places (%d gates, %d at a signal); %d paths with a dead end" % (
        len(walks), len(paths), sum(length(P["p"]) for P in paths) / 1000.0, len(crossings), n_gates, n_sig_gates,
        sum(1 for pi in range(len(paths)) if not plinks[pi][0] or not plinks[pi][1])))
    for R in rail:
        print("street: rail %-6s %5.0f m, tunnel %s, stations %s  (%s)" % (
            R["line"], R["len"], R["hidden"], [(s["name"], s["d"]) for s in R["stations"]], R["name"]))
    print("street: wrote data/downtown/street.json, %d bytes" % os.path.getsize(os.path.join(DT, "street.json")))


if __name__ == "__main__":
    main()
