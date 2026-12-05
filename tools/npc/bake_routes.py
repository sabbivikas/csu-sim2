"""Bake walkable paths from the streamed world. Run read_geometry.gd first (docs/npc/report.md)."""

import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra, connected_components
from scipy.spatial import cKDTree
from shapely.geometry import LineString, Point, Polygon
from shapely.strtree import STRtree

ROOT = Path(__file__).resolve().parents[2]


def read(path):
    return json.loads((ROOT / path).read_text())


def compact(path, data):
    # Keep each room or street on its own line, without expanding every coordinate.
    def encode(value):
        return json.dumps(value, separators=(",", ":"))

    def section(value):
        if isinstance(value, dict):
            return (
                "{\n"
                + ",\n".join(
                    "    " + encode(k) + ": " + encode(v) for k, v in value.items()
                )
                + "\n  }"
            )
        return "[\n" + ",\n".join("    " + encode(v) for v in value) + "\n  ]"

    content = ",\n".join("  " + encode(k) + ": " + section(v) for k, v in data.items())
    (ROOT / path).write_text("{\n" + content + "\n}\n")


def xyz(p, y=0):
    return [round(float(p[0]), 2), round(float(y), 2), round(float(p[-1]), 2)]


class Grid:
    """Eight-way shortest paths. Diagonals may only pass between two clear cardinal cells."""

    def __init__(self, free, cost, origin, step):
        self.step = step
        self.origin = np.array(origin)
        ids = np.full(free.shape, -1, dtype=int)
        z, x = np.where(free)
        ids[z, x] = np.arange(len(x))
        self.points = np.column_stack((x, z)) * step + self.origin
        self.tree = cKDTree(self.points)
        a, b, weights = [], [], []
        for dx, dz in [(1, 0), (0, 1), (1, 1), (-1, 1)]:
            nz, nx = z + dz, x + dx
            ok = (nz >= 0) & (nz < free.shape[0]) & (nx >= 0) & (nx < free.shape[1])
            nz, nx, oz, ox = nz[ok], nx[ok], z[ok], x[ok]
            ok = free[nz, nx] & free[oz, nx] & free[nz, ox]
            nz, nx, oz, ox = nz[ok], nx[ok], oz[ok], ox[ok]
            a.extend(ids[oz, ox])
            b.extend(ids[nz, nx])
            weights.extend((cost[oz, ox] + cost[nz, nx]) * (0.5 * math.hypot(dx, dz)))
        half = coo_matrix((weights, (a, b)), shape=(len(x), len(x))).tocsr()
        self.graph = half + half.T

    def start(self, point):
        if not hasattr(self, "labels"):
            _, self.labels = connected_components(self.graph, directed=False)
            self.sizes = np.bincount(self.labels)
        nearby = self.tree.query_ball_point(point, 3.5)
        self.start_id = (
            min(
                nearby,
                key=lambda i: (
                    -self.sizes[self.labels[i]],
                    math.dist(point, self.points[i]),
                ),
            )
            if nearby
            else self.tree.query(point)[1]
        )
        dist, self.pred = dijkstra(
            self.graph, indices=self.start_id, return_predecessors=True
        )
        self.usable = np.flatnonzero(np.isfinite(dist))
        self.connected = cKDTree(self.points[self.usable])

    def path(self, point, limit):
        distance, idx = self.connected.query(point)
        if distance > limit:
            return []
        end = self.usable[idx]
        line = [self.points[end]]
        while end != self.start_id:
            end = self.pred[end]
            line.append(self.points[end])
        line.reverse()
        if len(line) < 2:
            return [point]
        return list(LineString(line).simplify(self.step * 0.38).coords)


def inside_grid(rows):
    coords = [(x, z) for z, first, last in rows for x in range(first, last + 1)]
    x, z = np.array(coords).T
    lo = [x.min(), z.min()]
    free = np.zeros((z.max() - lo[1] + 1, x.max() - lo[0] + 1), bool)
    free[z - lo[1], x - lo[0]] = True
    return Grid(free, np.ones(free.shape), np.array(lo) * 0.8, 0.8)


def exterior_grid(world):
    low = np.array([-850, -360])
    step = 2
    shape = (680, 360)

    def layer():
        im = Image.new("L", shape)
        return im, ImageDraw.Draw(im)

    def project(r):
        return [tuple(v) for v in (np.array(r).reshape(-1, 2) / 10 - low) / step]

    buildings, solid = layer()
    walks, paths = layer()
    streets, asphalt = layer()
    for b in world["buildings"]:
        if len(b["r"]) >= 6:
            solid.polygon(project(b["r"]), fill=1)
    for road in world["roads"]:
        line = project(road["p"])
        if len(line) < 2:
            continue
        if road["k"] == "walk":
            paths.line(line, fill=1, width=2)
        else:
            asphalt.line(line, fill=1, width=max(2, round(road.get("w", 6) / step)))
    free = np.asarray(buildings) == 0
    dist = distance_transform_edt(np.asarray(walks) == 0)
    cost = 1 + np.minimum(dist * 0.8, 4) + np.asarray(streets) * (dist > 1) * 9
    return Grid(free, cost, low, step)


def bake(geometry):
    gates, places, tracks, hazards = {}, {}, {}, []
    forbidden = []
    school = {"BH", "CB_WH", "CB_FH", "CB_PE", "CB_JH"}
    for code in sorted(school | {"SC_hall", "LB_MSL"}):
        part = geometry[code]
        gate = part["entrances"][0]["at"]
        gates[code] = xyz(gate)
        key = {"SC_hall": "student_center"}.get(code, part["entrances"][0]["hours"])
        hazards += [{"p": gate, "kind": "door", "site": code}]
        for z in part["zones"]:
            text = z["text"].split(".")[0].lower()
            if ("stair" in text[:45] or "elevator" in text[:45]) and Polygon(
                z["poly"]
            ).area < 100:
                forbidden.append(
                    {"poly": z["poly"], "y0": z["y0"], "y1": z["y1"], "site": code}
                )
        for d in part["dining"]:
            hazards.append({"p": d["at"], "kind": "counter", "site": code})
        for r in part["rooms"]:
            if "door_out" in r or "door" in r:
                d = r.get("door_out", r.get("door"))
                hazards.append(
                    {
                        "p": xyz(
                            d, r["chairs"][0][0][1] if r["chairs"] else r["y0"] + 0.5
                        ),
                        "kind": "door",
                        "site": code,
                    }
                )
        lift_zone = next(
            (
                z
                for z in part["zones"]
                if "elevator" in z["text"][:45].lower()
                and "restroom" not in z["text"][:30].lower()
            ),
            None,
        )
        lift = np.mean(lift_zone["poly"], axis=0) if lift_zone else None
        grids = {
            float(y): inside_grid(rows)
            for y, rows in part["walk"].items()
            if rows and float(y) in (0, -4, -4.2, 4, 4.6, 8, 8.8, 12, 13)
        }
        base = grids[0]
        base.start([gate[0], gate[2]])
        to_lift = base.path(lift, 5) if lift is not None else []
        for y, grid in grids.items():
            if y != 0 and lift is not None:
                grid.start(lift)
        for room in part["rooms"]:
            name = room["num"]
            if code == "SC_hall" and name not in (
                "SC Viking Marketplace",
                "SC Cafe Atrium",
                "SC Lounge 1",
                "SC Retail Dining",
            ):
                continue
            if code == "LB_MSL" and name != "MSL study floor 1":
                continue
            if code in school and room["kind"] not in (
                "lecture hall",
                "classroom",
                "lab",
                "class",
                "lecture",
            ):
                continue
            name = {
                "MSL study floor 1": "library",
                "SC Viking Marketplace": "dining",
                "SC Cafe Atrium": "coffee",
                "SC Lounge 1": "lounge",
                "SC Retail Dining": "retail",
            }.get(name, name)
            slots = places.setdefault(name, {"site": code, "hours": key, "slots": []})[
                "slots"
            ]
            for chair, yaw in room["chairs"]:
                y = round(chair[1], 1)
                if y not in grids or (y and not to_lift):
                    continue
                if any(math.dist(chair, old["p"]) < 1.05 for old in slots):
                    continue
                if any(
                    v["site"] == code
                    and v["y0"] - 0.1 <= y <= v["y1"]
                    and Polygon(v["poly"])
                    .buffer(0.4)
                    .contains(Point(chair[0], chair[2]))
                    for v in forbidden
                ):
                    continue
                if any(
                    h["site"] == code and math.dist(chair, h["p"]) < 2.0
                    for h in hazards
                ):
                    continue
                path = grids[y].path([chair[0], chair[2]], 1.75)
                if not path:
                    continue
                leg = [gates[code]]
                if y:
                    leg += [xyz(q) for q in to_lift]
                    # The clear cell by the cab is the boarding point. Queue berths sit along its approach.
                    leg += [xyz(to_lift[-1], y)]
                leg += [xyz(q, y) for q in path] + [chair]
                slots.append({"p": chair, "yaw": yaw, "leg": leg})
                if len(slots) >= (
                    64
                    if name in ("library", "dining", "coffee", "lounge", "retail")
                    else 8
                ):
                    break
        # Work berths are free floor cells in the job's own department, back from the public counter.
        for job in read("data/jobs.json")["jobs"]:
            if (code, job["id"]) not in [
                ("LB_MSL", "lib_desk"),
                ("SC_hall", "sc_info"),
                ("SC_hall", "cfa"),
                ("SC_hall", "vm_food"),
            ]:
                continue
            at = job["at"]
            grid = grids[at[1]]
            reachable = grid.points[grid.usable]
            distance = np.linalg.norm(reachable - np.array([at[0], at[2]]), axis=1)
            slots = []
            for idx in np.argsort(abs(distance - 2.9)):
                pos = xyz(reachable[idx], at[1])
                if any(math.dist(pos, old["p"]) < 1.3 for old in slots) or any(
                    h["site"] == code and math.dist(pos, h["p"]) < 1.75 for h in hazards
                ):
                    continue
                if any(
                    v["site"] == code
                    and v["y0"] <= at[1] <= v["y1"]
                    and Polygon(v["poly"]).buffer(0.6).contains(Point(pos[0], pos[2]))
                    for v in forbidden
                ):
                    continue
                if code == "SC_hall" and math.dist(pos, [-35.2, 4.6, 22]) < 3:
                    continue
                leg = [gates[code]]
                if at[1]:
                    leg += [xyz(v) for v in to_lift] + [xyz(to_lift[-1], at[1])]
                leg += [xyz(v, at[1]) for v in grid.path(reachable[idx], 0.3)]
                slots.append(
                    {
                        "p": pos,
                        "leg": leg,
                        "yaw": math.atan2(at[0] - pos[0], at[2] - pos[2]),
                    }
                )
                if len(slots) == 4:
                    break
            places["work_" + job["id"]] = {
                "site": code,
                "hours": {
                    "lib_desk": "library",
                    "sc_info": "student_center_info_desk",
                    "vm_food": "viking_marketplace",
                    "cfa": "chick_fil_a",
                }[job["id"]],
                "slots": slots,
            }
        # If available, enter the Innerlink from the building's level-two corridor.
        if code in ("BH", "SC_hall", "CB_FH") and to_lift:
            key2 = {"SC_hall": "SC", "CB_FH": "FH"}.get(code, code)
            corridors = read("data/innerlink_route.json")["corridors"][key2]
            opts = [q for line in corridors for q in line]
            upper = grids[4.6]
            choices = [(q, upper.path(q, 5)) for q in opts]
            choices = [(q, p) for q, p in choices if p]
            if choices:
                q, p = min(choices, key=lambda opt: math.dist(opt[0], lift))
                tracks[code] = {
                    "key": key2,
                    "join": xyz(q, 4.6),
                    "leg": [gates[code]]
                    + [xyz(v) for v in to_lift]
                    + [xyz(to_lift[-1], 4.6)]
                    + [xyz(v, 4.6) for v in p]
                    + [xyz(q, 4.6)],
                }
    places = {k: v for k, v in places.items() if v["slots"]}
    dining = places["dining"]
    counter = next(
        d for d in geometry["SC_hall"]["dining"] if d["key"] == "viking_marketplace"
    )["at"]
    hazards.append({"p": counter, "kind": "counter", "site": "SC_hall"})
    # Walk-out side of the Marketplace serving counter. Use a checked walk path to its first free cell.
    gr = inside_grid(geometry["SC_hall"]["walk"]["4.6"])
    lift_end = next((i for i, p in enumerate(dining["slots"][0]["leg"]) if p[1] > 4), 0)
    prefix = dining["slots"][0]["leg"][: lift_end + 1]
    gr.start([prefix[-1][0], prefix[-1][2]])
    head = gr.path([counter[0], counter[2]], 5)
    line = LineString(head)
    queue = []
    for i in range(5):
        at = line.interpolate(max(0, line.length - 1.2 * i))
        p = xyz(at.coords[0], 4.6)
        queue.append(
            {
                "p": p,
                "yaw": math.atan2(counter[0] - p[0], counter[2] - p[2]),
                "leg": prefix + [xyz(q, 4.6) for q in gr.path(at.coords[0], 1)],
            }
        )
    places["queue"] = {"site": "SC_hall", "hours": "viking_marketplace", "slots": queue}
    dining["hours"] = "viking_marketplace"
    places["retail"]["hours"] = "chick_fil_a"
    for d in read("world/manifest_parts/housing.json")["doors"]:
        name = "home_" + d["building"]
        if name in gates or d["building"] not in (
            "fenn",
            "ec",
            "edge",
            "langston",
            "lumen",
        ):
            continue
        gates[name] = d["street"]
        # Each household is simulated privately once the resident has gone through their own entry.
        places[name] = {
            "site": name,
            "hours": "",
            "slots": [{"p": d["lobby"], "leg": [d["street"], d["lobby"]], "yaw": 0}],
        }
        hazards.append({"p": d["street"], "site": name, "kind": "door"})
    lawn = sorted(
        zip(*[iter(geometry["lawns"])] * 3), key=lambda v: math.hypot(v[0], v[1])
    )[:5]
    for i, (x, z, yaw) in enumerate(lawn):
        site = "lawn" + str(i)
        gates[site] = xyz([x, z])
        places[site] = {"site": site, "hours": "", "slots": []}
        for j in range(6):
            a = j * math.tau / 6
            p = xyz([x + 2.1 * math.cos(a), z + 2.1 * math.sin(a)])
            places[site]["slots"].append({"p": p, "yaw": -a, "leg": [gates[site], p]})
    # The gym itself is offstage beyond the modeled recreation corridor.
    rec = next(
        d for d in read("data/innerlink.json")["doors"] if d["n"] == "Recreation Center"
    )
    gates["RC"] = xyz([rec["x"], rec["z"]])
    places["gym"] = {
        "site": "RC",
        "hours": "rec_center",
        "slots": [{"p": gates["RC"], "leg": [gates["RC"]], "yaw": 0}],
    }
    outside = exterior_grid(read("data/world.json"))
    # A modeled lobby can lie inside an OSM shell. Connect its own door to the nearest
    # accessible pavement on the main outdoor component, including the Rec approach.
    outside.start([0, -30])
    for name, gate in gates.items():
        dist, idx = outside.connected.query([gate[0], gate[2]])
        if dist > 3 and name == "RC":
            gates[name] = xyz(outside.points[outside.usable[idx]])
            places["gym"]["slots"][0] = {
                "p": gates[name],
                "leg": [gates[name]],
                "yaw": 0,
            }
    streets = {}
    for a, ap in gates.items():
        outside.start([ap[0], ap[2]])
        for b, bp in gates.items():
            if a >= b:
                continue
            p = outside.path([bp[0], bp[2]], 20)
            if not p:
                raise ValueError((a, b))
            streets[a + "|" + b] = [ap] + [xyz(q) for q in p] + [bp]
    crossings = geometry["crossings"]
    stripes = [LineString([c[0], c[1]]) for c in crossings]
    index = STRtree(stripes)
    signals = {}
    for name, path in streets.items():
        road = LineString([(p[0], p[2]) for p in path])
        gates_on_path = []
        for i in index.query(road.buffer(3)):
            stripe = stripes[i]
            # Match walkers going across the street, within the painted band, on either heading.
            mid = stripe.interpolate(0.5, normalized=True)
            along = road.project(mid)
            if road.distance(mid) > 3:
                continue
            entry = road.interpolate(max(0, along - 2))
            exit = road.interpolate(min(road.length, along + 2))
            u = np.array(exit.coords[0]) - np.array(entry.coords[0])
            v = np.diff(np.asarray(stripe.coords), axis=0)[0]
            if abs(np.dot(u, v)) < 0.70 * np.linalg.norm(u) * np.linalg.norm(v):
                continue
            half = stripe.length / 2 + 1.1
            gates_on_path.append(
                [
                    round(max(0, along - half), 2),
                    round(min(road.length, along + half), 2),
                    round(crossings[i][2], 3),
                    crossings[i][3],
                    mid.x,
                    mid.y,
                ]
            )
        if gates_on_path:
            signals[name] = sorted(gates_on_path)
    compact(
        "data/npc/campus.json",
        {
            "places": places,
            "streets": streets,
            "links": tracks,
            "innerlink": read("data/innerlink_route.json")["corridors"],
            "bridges": [
                [l["p"], l["q"]] for l in read("data/innerlink_route.json")["links"]
            ],
            "clearances": hazards,
            "restricted": forbidden,
            "signals": signals,
        },
    )
    print(
        len(places),
        "places;",
        {
            k: len(places[k]["slots"])
            for k in ["library", "dining", "lounge", "coffee", "retail", "queue"]
        },
        "links",
        list(tracks),
    )


if __name__ == "__main__":
    bake(json.loads(Path(sys.argv[1]).read_text()))
