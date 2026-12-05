extends SceneTree
## Step 4: the Student Center (SC) floors 1 to 3 and its atrium, baked into one streamed interior chunk,
## world/chunks/in_SC_hall.scn (kind "interior", listed in world/manifest_parts/studentcenter.json).
##     godot --headless --path . --script res://tools/interiors/student_center.gd
## The Innerlink corridor through SC (floor 2, 4.6 m) is NOT built here: it is the in_SC chunk from
## tools/build_interiors.gd. This chunk joins it: its floor-2 concourse starts at that corridor's south edge, and
## the corridor's south wall is opened along meta "join" at runtime by scripts/features/sc_join.gd (until the
## integration request in docs/parts/studentcenter.md lands in build_interiors.gd).
##
## Sources: research/student-center-2026-12-03.md (SC-P1..P4 floor plans, SC-F1..F10 photos, SC-T1..T3 texts) and
## the hours agent's data/hours.json. Layout: CSU's undated floor plans (SC-P1..P3) and the architects' 2010 plans
## (SC-P4), scaled to the OSM footprint (about 11.1 px/m) and drawn square to the building, which stands about
## 7.2 degrees off north. So room names and their arrangement are verified (for the plan's date); positions are
## approximate (1-2 m); finishes come from the photos where one exists (atrium, cafe, lounge) and the CSU house
## style (research/interior-style-2026-12-03.md, tools/interiors/kit.gd) where none does (dining hall, offices).
## Every zone's text says which. Floors: 1 at 0 m, 2 at 4.6 m (the Innerlink level), 3 at 9.2 m (assumed).
##
## Meta on the chunk root (scripts/world/interiors.gd contract, plus):
##   zones, entrances (the Euclid Avenue entrance: an Innerlink access point, walked in), rooms (SGA, lounges,
##   dining, SC 343, ...), hours_key "student_center" (scripts/features/hours.gd dims it after hours),
##   dining [{key, name, at, floor, shutters, gates, boards}] (scripts/features/dining.gd opens and shuts the
##   counters at their real hours), loose [paths] (scripts/features/sc_physics.gd: pushable chairs and bins in the
##   atrium), join {chunk, y0, y1, tol, segs} (scripts/features/sc_join.gd).
const Kit := preload("res://tools/interiors/kit.gd")
const PropKit := preload("res://tools/outdoor/prop_kit.gd")
const ELEVATOR := preload("res://scripts/world/elevator.gd")
const ID := "in_SC_hall"
const LAYER := 4
const LOOSE_LAYER := 16          # pushable props: scripts/features/sc_physics.gd adds this to the player's mask near them

const FY := [0.0, 4.6, 9.2]      # floor levels (floor 2 = the Innerlink level, step 3)
const CEIL := [4.4, 7.6, 12.6]   # ceilings of the low parts of each floor
const ROOF := 15.0               # atrium roof (the modelled shell's roof is 15.9 m)
const SOUTH_CEIL := 8.6          # the double-height entry band along the south curve
const HALL_CEIL := 8.8           # Viking Marketplace: a taller hall, its ceiling closed just under the floor-3 slab

const C_WALL := 0xe8e6e0         # SC-F1..F3: white walls
const C_FRONT := 0xf2f1ec        # SC-F1: white balcony fronts
const C_CORE := 0xd8d4cc
const C_RAIL := 0x8e9296         # SC-F2/F3: perforated metal balustrade
const C_CAP := 0xb88a58          # SC-F2/F3: wood handrail cap
const C_DARK := 0x2c2e30
const C_STONE := 0x8a8a86        # SC-F7: grey stone fireplace wall
const C_COUNTER := 0x5c4e44      # house style: dark laminate counter fronts
const C_STEEL := 0xb4b8bb

var O := Vector2(-50.7, 7.3)     # building frame origin: the Innerlink corridor's west end on the west wall
var U: Vector2                   # local a: along the north wall (east-ish)
var V: Vector2                   # local b: into the building (south-ish)
var FR: Transform3D              # local (a, y, b) -> world
var K: Kit
var foot: PackedVector2Array     # OSM footprint, local, 0.3 m inset
var band: PackedVector2Array     # the Innerlink corridor (in_SC), local
var cline: Array = []            # its centre line, local Vector2s
var zones: Array = []
var rooms: Array = []
var dining: Array = []
var loose: Array = []
var nodes: Array = []            # extra nodes for the root (lifts, shutters, gates, loose props)
var entrances: Array = []
var _n := 0

var VOID2: PackedVector2Array    # the atrium void at floor 2, with a neck to the south band
var VOID3: PackedVector2Array    # the atrium void at floor 3
var SOUTH: PackedVector2Array    # floor 2 stops at this curve (the south band below is double height)
var CORE := PackedVector2Array()
var TERRACE := PackedVector2Array()
var EB := PackedVector2Array()   # floor 1 closed band: Pub, Conference Services, Print Shop, Mobile Campus (plan)
const LIFTS := [Vector2(37.0, 16.9), Vector2(37.0, 19.5)]


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	U = Vector2(30.0, -3.8).normalized()          # OSM north wall, (-12.0, 1.1) to (18.0, -2.7)
	V = Vector2(-U.y, U.x)
	FR = Transform3D(Basis(Vector3(U.x, 0, U.y), Vector3.UP, Vector3(V.x, 0, V.y)), Vector3(O.x, 0, O.y))
	K = Kit.new()
	_shapes()
	_level1()
	_level2()
	_level3()
	_atrium()
	_stair()
	for i in LIFTS.size():
		_lift(i, LIFTS[i])
	_euclid()
	var entry := _save()
	var part := {"about": "Student Center interior (tools/interiors/student_center.gd, docs/parts/studentcenter.md)", "chunks": [entry]}
	var f := FileAccess.open("res://world/manifest_parts/studentcenter.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(part, "\t"))
	f.close()
	print("student_center: baked in %d ms" % (Time.get_ticks_msec() - t0))
	quit()


# --- frame helpers --------------------------------------------------------------------------------------------------

func W(p: Vector2) -> Vector2:
	return O + U * p.x + V * p.y


func L(p: Vector2) -> Vector2:
	var d := p - O
	return Vector2(d.dot(U), d.dot(V))


func WP(poly) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in poly:
		out.append(W(p))
	return out


func W3(a: float, y: float, b: float) -> Vector3:
	return FR * Vector3(a, y, b)


static func R(a0: float, b0: float, a1: float, b1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(a0, b0), Vector2(a1, b0), Vector2(a1, b1), Vector2(a0, b1)])


static func _area(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size():
		s += p[i].cross(p[(i + 1) % p.size()])
	return absf(s) * 0.5


static func _centroid(p: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for q in p:
		c += q
	return c / maxf(1.0, p.size())


## Keep outer polygons only (a result polygon lying inside another is a hole: reported, and dropped).
func _solid(res: Array) -> Array:
	var out := []
	for i in res.size():
		var hole := false
		for j in res.size():
			if i != j and _area(res[j]) > _area(res[i]) and Geometry2D.is_point_in_polygon(res[i][0], res[j]):
				hole = true
		if hole:
			push_warning("student_center: a floor piece came out with a hole; dropped it")
		elif _area(res[i]) > 0.2:
			out.append(res[i])
	return out


## A floor plate: base minus cuts, split at b = 27 first so that no cut (core, voids) leaves a hole.
func _plate(base: PackedVector2Array, cuts: Array) -> Array:
	var pieces := []
	for half in [R(-20, -20, 100, 27), R(-20, 27, 100, 100)]:
		pieces.append_array(_solid(Geometry2D.intersect_polygons(base, half)))
	for c in cuts:
		var nxt := []
		for p in pieces:
			nxt.append_array(_solid(Geometry2D.clip_polygons(p, c)))
		pieces = nxt
	return pieces


func _inter(a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array:
	var r := _solid(Geometry2D.intersect_polygons(a, b))
	var best := PackedVector2Array()
	for p in r:
		if best.is_empty() or _area(p) > _area(best):
			best = p
	return best


## The corridor's centre line b at a (local).
func _cb(a: float) -> float:
	for i in cline.size() - 1:
		var p: Vector2 = cline[i]
		var q: Vector2 = cline[i + 1]
		if a >= p.x and a <= q.x:
			return lerpf(p.y, q.y, (a - p.x) / maxf(q.x - p.x, 0.001))
	return cline[0].y if a < cline[0].x else cline[cline.size() - 1].y


# --- kit wrappers (local coordinates) -------------------------------------------------------------------------------

func wl(a: Vector2, b: Vector2, y0: float, y1: float, col, opens := [], collide := true, fin := 1.0) -> void:
	K.wall(W(a), W(b), y0, y1, col, opens, collide, fin)


func onw(a: Vector2, b: Vector2, t: float, y: float, face: Vector2) -> Transform3D:
	return Kit.on_wall(W(a), W(b), t, y, W(face))


func floor_l(poly: PackedVector2Array, y: float, fin: String, col, collide := true, contrast := -1.0) -> void:
	K.flooring(WP(poly), y, fin, col, collide, contrast)


func ceil_l(poly: PackedVector2Array, y: float, fin := "lay_in_led", col = Kit.CEILING) -> void:
	K.ceiling(WP(poly), y, fin, col)


## A prop facing local direction d (a, b), standing at local (a, b) on y.
func xf(a: float, b: float, y: float, d := Vector2(0, 1)) -> Transform3D:
	var w := U * d.x + V * d.y
	return Transform3D(Basis(Vector3.UP, atan2(w.x, w.y)), Vector3(W(Vector2(a, b)).x, y, W(Vector2(a, b)).y))


func put(name: String, a: float, b: float, y: float, d := Vector2(0, 1), collide = null) -> void:
	K.place(name, xf(a, b, y, d), collide)


## Own props (not in the kit): MultiMesh copies through the kit's multi table.
var _own_meshes := {}
func put_own(name: String, a: float, b: float, y: float, d := Vector2(0, 1), collide := false) -> void:
	if not _own_meshes.has(name):
		_own_meshes[name] = _prop(name)
	var m: ArrayMesh = _own_meshes[name]
	if not K.multi.has(name):
		K.multi[name] = [m, []]
	var x := xf(a, b, y, d)
	K.multi[name][1].append(x)
	if collide:
		var bb := m.get_aabb()
		K._box_faces(x, bb.position, bb.end)


func _prop(name: String) -> ArrayMesh:
	var p := PropKit.new()
	match name:
		"chair_lime":      # SC-F5/F6: lime-green cafe chair, white shell feel, dark legs
			for x in [-0.19, 0.19]:
				for z in [-0.18, 0.18]:
					p.add_aabb(Vector3(x - 0.012, 0, z - 0.012), Vector3(x + 0.012, 0.45, z + 0.012), 0x3a3c3e)
			p.add_aabb(Vector3(-0.22, 0.45, -0.21), Vector3(0.22, 0.49, 0.21), Kit.LOUNGE_GREEN)
			p.add_aabb(Vector3(-0.21, 0.55, -0.24), Vector3(0.21, 0.86, -0.2), Kit.LOUNGE_GREEN)
		"chair_banquet":   # SC-F10: maroon banquet chair
			for x in [-0.2, 0.2]:
				for z in [-0.19, 0.19]:
					p.add_aabb(Vector3(x - 0.012, 0, z - 0.012), Vector3(x + 0.012, 0.45, z + 0.012), 0x9a8a5a)
			p.add_aabb(Vector3(-0.22, 0.45, -0.21), Vector3(0.22, 0.51, 0.21), 0x6a1e2a)
			p.add_aabb(Vector3(-0.21, 0.55, -0.24), Vector3(0.21, 0.92, -0.19), 0x6a1e2a)
		"ottoman":         # SC-F1: round black ottoman
			p.add_cyl(Vector3(0, 0, 0), Vector3(0, 0.42, 0), 0.45, 0.45, 0x1e1f21, 14)
		"tub_chair":       # SC-F7: brown tub chair
			p.add_cyl(Vector3(0, 0, 0), Vector3(0, 0.44, 0), 0.38, 0.4, Kit.LOUNGE_BROWN, 12)
			p.add_cyl(Vector3(0, 0.44, -0.1), Vector3(0, 0.78, -0.12), 0.38, 0.4, Kit.LOUNGE_BROWN, 12, 0.0, 1.0, false)
		"low_table":       # SC-F7: low round coffee table, dark top
			p.add_cyl(Vector3(0, 0.36, 0), Vector3(0, 0.4, 0), 0.45, 0.45, 0x3a332e, 14)
			p.add_cyl(Vector3(0, 0, 0), Vector3(0, 0.36, 0), 0.05, 0.05, 0x2a2a2a, 6, 0.0, 1.0, false)
		"table_high":      # SC-F8: white high table
			p.add_aabb(Vector3(-0.6, 1.0, -0.4), Vector3(0.6, 1.04, 0.4), 0xeeeeea)
			p.add_cyl(Vector3(0, 0, 0), Vector3(0, 1.0, 0), 0.05, 0.05, 0xc8c8c8, 6, 0.0, 1.0, false)
			p.add_cyl(Vector3(0, 0, 0), Vector3(0, 0.03, 0), 0.3, 0.3, 0xc8c8c8, 10)
		"tray_stack":      # house style: a stack of brown cafeteria trays on a steel stand
			p.add_aabb(Vector3(-0.3, 0, -0.2), Vector3(0.3, 0.8, 0.2), C_STEEL)
			p.add_aabb(Vector3(-0.27, 0.8, -0.19), Vector3(0.27, 1.05, 0.19), 0x6a4a34)
			for i in 6:
				p.add_aabb(Vector3(-0.275, 0.82 + i * 0.04, -0.195), Vector3(0.275, 0.825 + i * 0.04, 0.195), 0x4a3426)
		"desk_office":     # house style: office desk with a monitor
			p.add_aabb(Vector3(-0.75, 0.72, -0.35), Vector3(0.75, 0.75, 0.35), Kit.WOOD_LIGHT)
			p.add_aabb(Vector3(-0.73, 0, -0.33), Vector3(-0.68, 0.72, 0.33), 0x6a6c6e)
			p.add_aabb(Vector3(0.68, 0, -0.33), Vector3(0.73, 0.72, 0.33), 0x6a6c6e)
			p.add_aabb(Vector3(-0.25, 0.75, -0.25), Vector3(0.25, 1.08, -0.22), 0x1a1a1c)
			p.add_aabb(Vector3(-0.03, 0.75, -0.24), Vector3(0.03, 0.85, -0.2), 0x2a2a2a)
		"cooler":          # house style: grab-and-go cooler, lit glass front
			p.add_aabb(Vector3(-0.6, 0, -0.35), Vector3(0.6, 2.0, 0.35), 0x2e3236)
			p.add_aabb(Vector3(-0.55, 0.15, 0.351), Vector3(0.55, 1.9, 0.36), 0xdfe8ee, 1.6)
			for i in 4:
				p.add_aabb(Vector3(-0.53, 0.4 + i * 0.4, 0.36), Vector3(0.53, 0.42 + i * 0.4, 0.365), 0x8a9094)
		"bin_loose", "chair_loose":
			pass
		_:
			push_error("student_center: no prop " + name)
	return p.mesh(Kit.material())


# --- shapes -----------------------------------------------------------------------------------------------------------

func _shapes() -> void:
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	for b in world.buildings:
		if int(b.id) == 353119400:
			var loc := PackedVector2Array()
			for p in Geo.ring2d(b.r):
				loc.append(L(p))
			var g := Geometry2D.offset_polygon(loc, -0.3)
			foot = g[0] if not g.is_empty() else loc
	var route: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/innerlink_route.json"))
	var pts := []
	for p in route.corridors["SC"][0]:
		pts.append(L(Vector2(p[0], p[1])))
	var d: Vector2 = (pts[0] - pts[1]).normalized()
	pts[0] = pts[0] + d * 0.6                     # as tools/build_interiors.gd _corridors(): overlap the link
	cline = pts
	var off := Geometry2D.offset_polyline(PackedVector2Array(pts), float(route.width) / 2.0, Geometry2D.JOIN_MITER, Geometry2D.END_BUTT)
	band = off[0]
	CORE = R(22.0, 14.0, 28.5, 40.0)
	VOID2 = PackedVector2Array([Vector2(35.5, 12.5), Vector2(46.0, 12.5), Vector2(47.8, 18.0), Vector2(48.0, 24.0),
		Vector2(46.8, 31.0), Vector2(44.0, 38.0), Vector2(40.0, 44.0), Vector2(37.6, 47.5), Vector2(37.6, 58.0), Vector2(35.5, 58.0)])
	VOID3 = PackedVector2Array([Vector2(35.5, 12.5), Vector2(46.0, 12.5), Vector2(47.8, 18.0), Vector2(48.0, 24.0),
		Vector2(46.8, 31.0), Vector2(44.0, 38.0), Vector2(40.0, 44.0), Vector2(37.6, 47.5), Vector2(35.5, 47.5)])
	SOUTH = PackedVector2Array([Vector2(-20, -20), Vector2(100, -20), Vector2(100, 100), Vector2(50.0, 100), Vector2(44.9, 46.7),
		Vector2(39.5, 49.5), Vector2(26.8, 51.3), Vector2(12.4, 49.9), Vector2(2.5, 46.7), Vector2(-20, 45.5)])
	TERRACE = PackedVector2Array([Vector2(-20, 46.0), Vector2(26.0, 46.0), Vector2(26.0, 100), Vector2(-20, 100)])
	EB = PackedVector2Array([Vector2(48.5, 11.5), Vector2(100, 11.5), Vector2(100, 100), Vector2(34.0, 100), Vector2(35.4, 57.0),
		Vector2(37.0, 50.5), Vector2(41.3, 38.3), Vector2(45.8, 29.3), Vector2(48.5, 18.5)])


func _zone(poly_local: PackedVector2Array, y0: float, y1: float, text: String, open := false) -> void:
	zones.append({"poly": WP(poly_local), "y0": y0, "y1": y1, "text": text, "open": open})


func _room(num: String, name: String, poly_local: PackedVector2Array, f: int, seats: int, kind: String) -> void:
	rooms.append({"num": num, "name": name, "building": "SC", "poly": WP(poly_local), "y0": FY[f], "y1": CEIL[f], "seats": seats, "kind": kind})


## Exterior walls of one floor along the footprint, with curtain-wall windows (SC-F5/F6: tall glazing, light mullions).
func _facade(f: int, skip: Callable, door := {}) -> void:
	var y: float = FY[f]
	var top: float = FY[f] + 4.6 if f < 2 else CEIL[2] + 0.4
	var h := 3.8 if f < 2 else 2.9
	for i in foot.size():
		var a: Vector2 = foot[i]
		var b: Vector2 = foot[(i + 1) % foot.size()]
		var m := (a + b) / 2.0
		if skip.call(m):
			continue
		var len := a.distance_to(b)
		var opens := []
		var inner := _centroid(foot)
		if not door.is_empty() and Geometry2D.get_closest_point_to_segment(door.p, a, b).distance_to(door.p) < 0.6:
			var t: float = a.distance_to(Geometry2D.get_closest_point_to_segment(door.p, a, b))
			opens.append(Kit.opening(t, door.w, y, 2.7))
			wl(a, b, y, top, C_WALL, opens)
			continue
		if len > 1.6:
			var w := len - 0.5
			opens.append(Kit.opening(len / 2.0, w, y + 0.15, h))
			wl(a, b, y, top, C_WALL, opens)
			K.window(onw(a, b, len / 2.0, y, inner), w, {"sill": 0.15, "h": h, "mullions": maxi(1, int(w / 1.6)),
				"frame": Kit.MULLION_LIGHT, "ledge": false, "reveal": C_WALL, "depth": 0.1, "transom": 2.6 if h > 3 else 0.0})
		else:
			wl(a, b, y, top, C_WALL)


## The edge of a floor opening: fascia from `below` up to the floor, then a balustrade with a wood cap.
## solid: a white parapet (SC-F1, floor 3); else perforated metal (SC-F2/F3, floor 2). gaps: [[t0, t1]] left open.
func _rail(a: Vector2, b: Vector2, y: float, below: float, solid: bool, gaps := []) -> void:
	var len := a.distance_to(b)
	if len < 0.05:
		return
	wl(a, b, below, y, C_FRONT, [], false)
	var opens := []
	for g in gaps:
		opens.append([g[0], g[1], y - 0.1, y + 2.0])
	wl(a, b, y, y + 1.07, C_FRONT if solid else C_RAIL, opens, true, 1.0)
	var spans := [[0.0, len]]
	for g in gaps:
		var nxt := []
		for s in spans:
			if g[1] <= s[0] or g[0] >= s[1]:
				nxt.append(s)
			else:
				if g[0] > s[0]: nxt.append([s[0], g[0]])
				if g[1] < s[1]: nxt.append([g[1], s[1]])
		spans = nxt
	for s in spans:
		var w: float = s[1] - s[0]
		if w < 0.05:
			continue
		var at := Kit.on_wall(W(a), W(b), (s[0] + s[1]) / 2.0, y, 1)
		K.box(at, Vector3(-w / 2.0, 1.07, -0.05), Vector3(w / 2.0, 1.12, 0.05), C_CAP)


## Railings along the parts of `hole`'s edges that border the floor `pieces` at y (sampled every 0.25 m).
func _hole_rails(hole: PackedVector2Array, pieces: Array, y: float, below: float, solid: bool) -> void:
	for i in hole.size():
		var a: Vector2 = hole[i]
		var b: Vector2 = hole[(i + 1) % hole.size()]
		var len := a.distance_to(b)
		if len < 0.3:
			continue
		var u := (b - a) / len
		var nrm := u.orthogonal() * 0.2
		var steps := int(ceil(len / 0.25))
		var runs := []
		var start := -1.0
		var last := 0.0
		var prev := a
		for s in steps + 1:
			var t := minf(s * 0.25, len)
			var m := a + u * t
			var on := false
			# not across the facade (a step in it can leave both sides inside the footprint)
			var crosses := false
			for j in foot.size():
				if s > 0 and Geometry2D.segment_intersects_segment(prev, m, foot[j], foot[(j + 1) % foot.size()]) != null:
					crosses = true
					break
			prev = m
			# stop short of the facade (its walls run along foot)
			var in_foot := Geometry2D.is_point_in_polygon(m, foot)
			if in_foot:
				for j in foot.size():
					if Geometry2D.get_closest_point_to_segment(m, foot[j], foot[(j + 1) % foot.size()]).distance_to(m) < 0.1:
						in_foot = false
						break
			for p in (pieces if in_foot and not crosses else []):
				if Geometry2D.is_point_in_polygon(m + nrm, p) or Geometry2D.is_point_in_polygon(m - nrm, p):
					on = true
					break
			if on:
				if start < 0.0:
					start = t
				last = t
			if (not on or s == steps) and start >= 0.0:
				runs.append([start, last])
				start = -1.0
		for r in runs:
			if r[1] - r[0] < 0.3:
				continue
			var pa := a + u * float(r[0])
			var pb := a + u * float(r[1])
			var gaps := []
			if absf(u.x) < 0.01 and absf(a.x - 35.5) < 0.01:       # the elevator doors on the west edge
				for c in LIFTS:
					var t: float = (Vector2(c) - pa).dot(u)
					if t > 0.0 and t < pa.distance_to(pb):
						gaps.append([t - 0.65, t + 0.65])
			_rail(pa, pb, y, below, solid, gaps)


# --- floor 1 ----------------------------------------------------------------------------------------------------------

func _level1() -> void:
	var y: float = FY[0]
	# Public floor: atrium, entry band, north lounges. SC-F1..F3: warm wood (Kit.WOOD_FLOOR); SC-F5: polished grey
	# by the cafe on the south curve.
	var r1 := PackedVector2Array([Vector2(28.5, -10), Vector2(90, -10), Vector2(90, 90), Vector2(-10, 90), Vector2(-10, 44),
		Vector2(22, 44), Vector2(22, 40), Vector2(28.5, 40)])
	var pub := _plate(_inter(foot, r1), [EB])
	var south_band: Array = []
	for p in pub:
		for q in _solid(Geometry2D.clip_polygons(p, SOUTH)):
			south_band.append(q)
	var north_part := []
	for p in pub:
		north_part.append_array(_solid(Geometry2D.intersect_polygons(p, SOUTH)))
	for p in north_part:
		floor_l(p, y, "wood", Kit.WOOD_FLOOR)
	for p in south_band:
		floor_l(p, y, "terrazzo", 0xa9aaa8, true, 0.15)
	# Ceilings: 4.4 m under floor 2 (not under the atrium void), 8.6 m over the double-height south band.
	for p in _plate(_inter(foot, r1), [EB, VOID2, SOUTH_INV()]):
		ceil_l(p, CEIL[0], "plain", 0xf4f3ef)
		_downlights(p, CEIL[0] - 0.01, 4.0)
	for p in south_band:
		ceil_l(p, SOUTH_CEIL, "plain", 0xf4f3ef)
		_downlights(p, SOUTH_CEIL - 0.01, 4.5)
	# Floor-2 slab edge over the south band and the neck (fascia from 4.4 down to the band's ceiling side).
	_zone_pieces(north_part, y - 0.5, FY[1] - 0.45, "Student Center floor 1: the atrium and its lounges. Layout from CSU's floor plan and the architects' 2010 plan (verified names, approximate positions). Wood floor, white walls, galleries above: from the architects' photos (SC-F1..F3).", true)
	_zone_pieces(south_band, y - 0.5, SOUTH_CEIL, "Student Center floor 1: the entry atrium and cafe atrium along the Euclid Avenue glass (plans SC-P1/P4: verified names; positions approximate). Tall curtain wall, round white columns, lime chairs: from photos SC-F5/F6. The cafe counter's use today: not found.", true)
	_facade(0, func(m: Vector2) -> bool: return m.x < 21.5 and m.y < 12.5, {"p": Vector2(30.0, 64.4), "w": 2.8})
	# Back of house (north-west): a wall with a shut staff door. No reference inside.
	wl(Vector2(28.5, -0.6), Vector2(28.5, 14.0), y, CEIL[0], C_WALL, [Kit.opening(9.0, 0.91, y, 2.13)])
	K.door(onw(Vector2(28.5, -0.6), Vector2(28.5, 14.0), 9.0, y, Vector2(40, 7)), {"number": "Staff only"})
	K.wall_finish(W(Vector2(28.5, -0.6)), W(Vector2(28.5, 14.0)), y, W(Vector2(40, 7)), {"skip": [[8.5, 9.5]]})
	wl(Vector2(22.0, 14.0), Vector2(28.5, 14.0), y, CEIL[0], C_WALL)
	# Bookstore (SC-P1 "Book Store"; S8: the campus store is in the SC, floor not found). Glass front on the south
	# with double doors, plain shelves, a counter; no store name.
	var bk := _inter(foot, R(-5, 13.0, 22.0, 44.0))
	floor_l(bk, y + 0.008, "carpet", Kit.CARPET_CHARCOAL)
	ceil_l(bk, CEIL[0] - 0.01, "lay_in_led")
	wl(Vector2(0.0, 13.0), Vector2(22.0, 13.0), y, CEIL[0], C_WALL)
	wl(Vector2(22.0, 13.0), Vector2(22.0, 44.0), y, CEIL[0], C_WALL)
	var sb0 := Vector2(0.2, 44.0)
	var sb1 := Vector2(22.0, 44.0)
	var sl := sb0.distance_to(sb1)
	wl(sb0, sb1, y, CEIL[0], C_WALL, [Kit.opening(sl / 2.0, sl - 1.0, y + 0.05, 2.9)])
	K.window(onw(sb0, sb1, 5.6, y, Vector2(10, 50)), 9.0, {"sill": 0.05, "h": 2.9, "mullions": 5, "frame": Kit.MULLION_LIGHT, "ledge": false, "transom": 2.3})
	K.window(onw(sb0, sb1, 16.6, y, Vector2(10, 50)), 7.8, {"sill": 0.05, "h": 2.9, "mullions": 4, "frame": Kit.MULLION_LIGHT, "ledge": false, "transom": 2.3})
	K.door(onw(sb0, sb1, 11.4, y, Vector2(10, 50)), {"w": 1.8, "double": true, "glass_door": true, "leaf": Kit.MULLION_LIGHT, "open": 80})
	for i in 6:
		for j in 4:
			put("shelf", 3.0 + i * 2.8, 18.0 + j * 6.0, y + 0.008, Vector2(0, 1))
			put("shelf", 3.0 + i * 2.8, 18.0 + j * 6.0 - 0.02, y + 0.008, Vector2(0, -1))
	K.box(FR, Vector3(15.0, y, 40.0), Vector3(19.0, y + 1.0, 41.0), C_COUNTER, 1.0, 0.0, true)
	K.box(FR, Vector3(14.9, y + 1.0, 39.9), Vector3(19.1, y + 1.04, 41.1), Kit.WOOD_LIGHT)
	_zone(bk, y - 0.5, CEIL[0], "Student Center floor 1: the plan's Book Store (SC-P1, SC-P4). The campus store (Viking Outfitters) is inside the Student Center (S8), floor not found: this room is the plan's, not confirmed as today's store. Shelves and finishes: house style.", true)
	_room("SC Book Store", "Book Store (plan)", bk, 0, 0, "shop")
	# Core walls, floor 1 (the stair, restrooms, a fountain): see _core().
	_core(0)
	# The closed east band: Pub (former Chili's, closed: S19), Conference Services, Print Shop, Mobile Campus. Its inner
	# edge with shut doors and a glass front; nothing inside (no reference for today's use).
	var edge := [Vector2(69.3, 11.5), Vector2(48.5, 11.5), Vector2(48.5, 18.5), Vector2(45.8, 29.3), Vector2(41.3, 38.3), Vector2(37.0, 50.5), Vector2(35.4, 57.0), Vector2(34.9, 63.9)]
	for i in edge.size() - 1:
		var a: Vector2 = edge[i]
		var b: Vector2 = edge[i + 1]
		var len := a.distance_to(b)
		if i in [0, 2, 3, 5]:
			wl(a, b, y, CEIL[0], C_WALL, [Kit.opening(len * 0.5, 0.91, y, 2.13)])
			K.door(onw(a, b, len * 0.5, y, Vector2(40, 25)), {})
			K.wall_finish(W(a), W(b), y, W(Vector2(40, 25)), {"skip": [[len * 0.5 - 0.6, len * 0.5 + 0.6]]})
		else:
			wl(a, b, y, CEIL[0], C_WALL)
			# the last piece runs into the facade: its skirting stops short of it
			K.wall_finish(W(a), W(b), y, W(Vector2(40, 25)), {"skip": [[len - 0.5, len]] if i == edge.size() - 2 else []})
	# The info desk (SC-F4): round, light wood, a ring of wood fins above (its LED ticker and the floor seal are not
	# modelled). Where it stands: approximate.
	var dc := Vector2(33.0, 49.0)
	for i in 14:
		var t0 := -PI * 0.15 + i * PI * 1.3 / 14.0
		var t1 := t0 + PI * 1.3 / 14.0
		var p0 := dc + Vector2(cos(t0), sin(t0)) * 1.6
		var p1 := dc + Vector2(cos(t1), sin(t1)) * 1.6
		var at := Kit.on_wall(W(p0), W(p1), p0.distance_to(p1) / 2.0, y, W(dc))
		var hw := p0.distance_to(p1) / 2.0 + 0.02
		K.box(at, Vector3(-hw, 0, -0.5), Vector3(hw, 1.05, 0.0), 0xd8c6a0, 1.0, 0.0, true)
		K.box(at, Vector3(-hw, 1.05, -0.55), Vector3(hw, 1.09, 0.05), 0xf0eee8)
	for i in 28:
		var t := TAU * i / 28.0
		var p := dc + Vector2(cos(t), sin(t)) * 2.1
		K.box(xf(p.x, p.y, y, (p - dc).normalized()), Vector3(-0.03, 3.0, -0.12), Vector3(0.03, CEIL[0] - y, 0.12), 0xc9a978)
	# A hoop along the fins' tops ties them into one ring (part of it is under the open south band, no ceiling there).
	for i in 28:
		var q0 := dc + Vector2(cos(TAU * i / 28.0), sin(TAU * i / 28.0)) * 2.1
		var q1 := dc + Vector2(cos(TAU * (i + 1) / 28.0), sin(TAU * (i + 1) / 28.0)) * 2.1
		var hat := Kit.on_wall(W(q0), W(q1), q0.distance_to(q1) / 2.0, y, W(dc))
		K.box(hat, Vector3(-q0.distance_to(q1) / 2.0, CEIL[0] - y - 0.08, -0.03), Vector3(q0.distance_to(q1) / 2.0, CEIL[0] - y, 0.03), 0xc9a978)
	put("desk_instructor", dc.x - 0.6, dc.y + 0.4, y, Vector2(1, 0), false)
	# Atrium furniture (SC-F1/F2): rings of round black ottomans, a big round column clad in light wood.
	for c in [Vector2(41.0, 24.0), Vector2(40.0, 33.0), Vector2(30.5, 31.0)]:
		for k in 5:
			var t := TAU * k / 5.0
			put_own("ottoman", c.x + cos(t) * 1.1, c.y + sin(t) * 1.1, y, Vector2(1, 0), true)
	var col := W(Vector2(35.0, 11.6))
	K.k.add_cyl(Vector3(col.x, y, col.y), Vector3(col.x, CEIL[2], col.y), 0.75, 0.75, 0xd9c19a, 18)
	K._box_faces(Transform3D(Basis(), Vector3(col.x, y, col.y)), Vector3(-0.7, 0, -0.7), Vector3(0.7, CEIL[2], 0.7))
	# Round white columns along the south curve (SC-F6).
	for p in [Vector2(6.0, 52.0), Vector2(13.0, 55.6), Vector2(20.5, 57.6), Vector2(27.5, 58.0)]:
		var w := W(p)
		K.k.add_cyl(Vector3(w.x, y, w.y), Vector3(w.x, SOUTH_CEIL, w.y), 0.3, 0.3, 0xf2f1ec, 12)
		K._box_faces(Transform3D(Basis(), Vector3(w.x, y, w.y)), Vector3(-0.3, 0, -0.3), Vector3(0.3, SOUTH_CEIL, 0.3))
	# Cafe atrium seating (SC-F5/F6): white tables and lime chairs along the glass.
	var cafe_seats := 0
	for p in [Vector2(5.0, 48.0), Vector2(8.0, 51.5), Vector2(12.5, 53.2), Vector2(17.0, 54.6), Vector2(21.5, 55.4), Vector2(9.5, 47.3), Vector2(14.5, 49.2), Vector2(19.0, 50.3)]:
		put("table_round", p.x, p.y, y)
		for k in 3:
			var d := Vector2(cos(TAU * k / 3.0), sin(TAU * k / 3.0))
			put_own("chair_lime", p.x + d.x * 0.75, p.y + d.y * 0.75, y, -d)
			cafe_seats += 1
	# The cafe counter (SC-P1 "Cafe", SC-F5); today's use not found: kept shut.
	K.box(FR, Vector3(22.0, y, 44.4), Vector3(26.0, y + 1.05, 45.3), C_COUNTER, 1.0, 0.0, true)
	K.box(FR, Vector3(21.9, y + 1.05, 44.3), Vector3(26.1, y + 1.1, 45.4), 0xeeeeea)
	_room("SC Cafe Atrium", "Cafe Atrium (lounge)", R(0, 46, 27, 60), 0, cafe_seats, "lounge")
	# North lounges (SC-P1: Game Area, Living Room, Campus Connection Lounge): sofas and chairs, house style.
	var nl := _inter(foot, R(36.0, -2.0, 69.5, 11.0))
	floor_l(nl, y + 0.008, "carpet", Kit.CARPET_SC)
	var lounge_seats := 0
	for i in 4:
		var a := 41.0 + i * 7.0
		put("sofa", a, 2.6, y, Vector2(0, 1))
		put_own("low_table", a, 4.4, y)
		put("chair_lounge", a - 1.4, 6.0, y, Vector2(0.3, -1))
		put("chair_lounge", a + 1.4, 6.0, y, Vector2(-0.3, -1))
		lounge_seats += 4
	_zone(nl, y - 0.5, CEIL[0], "Student Center floor 1, north: the plan's Game Area, Living Room and Campus Connection Lounge (SC-P1). Positions approximate; furniture: Student Center lounge style from photo SC-F7.", true)
	_room("SC Lounge 1", "Campus Connection Lounge (plan)", nl, 0, lounge_seats, "lounge")
	# Notice boards, a clock, bins, a fountain, signs (house style: none of these has a photo).
	var nb0 := Vector2(28.5, 40.0)
	K.notice_board(onw(Vector2(28.5, 14.0), nb0, 22.5, y, Vector2(32, 30)), {"seed": 3})
	K.clock(onw(Vector2(28.5, 14.0), nb0, 10.5, y, Vector2(32, 30)), {"y": 2.6, "live": true})
	put("bin", 30.0, 42.0, y)
	put("bin_recycle", 30.8, 42.0, y)
	put("bin", 47.0, 9.5, y)
	K.wall_sign(xf(33.6, 18.2, y, Vector2(1, 0)), ["Elevators", "Innerlink: floor 2"], {"y": 2.6, "w": 1.1, "hang": true, "to": CEIL[0] - y})
	loose.append_array([["bin", Vector2(43.0, 27.8)], ["bin", Vector2(31.5, 36.5)], ["chair", Vector2(42.6, 20.4)],
		["chair", Vector2(43.4, 21.4)], ["chair", Vector2(37.8, 36.0)]])


func SOUTH_INV() -> PackedVector2Array:
	# the part of the plane south of the SOUTH curve (where floor 2 has no floor)
	var r := _solid(Geometry2D.clip_polygons(R(-20, -20, 100, 100), SOUTH))
	return r[0] if not r.is_empty() else PackedVector2Array()


func _zone_pieces(pieces: Array, y0: float, y1: float, text: String, open: bool) -> void:
	for p in pieces:
		_zone(p, y0, y1, text, open)


func _downlights(p: PackedVector2Array, y: float, step: float) -> void:
	var bb := Rect2(p[0], Vector2.ZERO)
	for q in p:
		bb = bb.expand(q)
	var a := bb.position.x + step / 2.0
	while a < bb.end.x:
		var b := bb.position.y + step / 2.0
		while b < bb.end.y:
			if Geometry2D.is_point_in_polygon(Vector2(a, b), p):
				var w := W(Vector2(a, b))
				K.k.add_cyl(Vector3(w.x, y - 0.01, w.y), Vector3(w.x, y, w.y), 0.16, 0.16, 0xfff8ea, 10, 1.9)
			b += step
		a += step


# --- the core (stair 2, restrooms, fountain), on every floor --------------------------------------------------------

func _core(f: int) -> void:
	var y: float = FY[f]
	var top: float = CEIL[f]
	var e0 := Vector2(28.5, 14.0)
	var e1 := Vector2(28.5, 40.0)
	var face := Vector2(32.0, 27.0)
	var opens := [Kit.opening(6.0, 1.2, y, 2.2), Kit.opening(16.0, 0.91, y, 2.13), Kit.opening(19.5, 0.91, y, 2.13)]
	wl(e0, e1, y, FY[f] + 4.6 if f < 2 else ROOF, C_CORE, opens, true, Kit.FINISH.block)
	K.wall_finish(W(e0), W(e1), y, W(face), {"skip": [[5.3, 6.7], [15.4, 16.6], [18.9, 20.1]]})
	K.door(onw(e0, e1, 6.0, y, face), {"w": 1.2, "open": 95, "number": "Stair"})
	K.exit_sign(onw(e0, e1, 6.0, y, face), {"y": 2.3})
	for t in [16.0, 19.5]:
		K.door(onw(e0, e1, t, y, face), {})
	K.wall_sign(onw(e0, e1, 17.75, y, face), ["Restrooms"], {"y": 2.25, "w": 1.0})
	K.water_fountain(onw(e0, e1, 22.5, y, face))
	K.notice_board(onw(e0, e1, 12.0, y, face), {"seed": 11 + f})
	wl(Vector2(22.0, 40.0), Vector2(28.5, 40.0), y, FY[f] + 4.6 if f < 2 else ROOF, C_CORE, [], true, Kit.FINISH.block)
	wl(Vector2(22.0, 14.0), Vector2(28.5, 14.0), y, FY[f] + 4.6 if f < 2 else ROOF, C_CORE, [], true, Kit.FINISH.block)
	wl(Vector2(22.0, 14.0), Vector2(22.0, 40.0), y, FY[f] + 4.6 if f < 2 else ROOF, C_CORE, [], true, Kit.FINISH.block)
	K.wall_sign(onw(e0, e1, 3.0, y, face), ["Floor %d" % (f + 1)], {"y": 2.3, "w": 0.6})


# --- floor 2 ------------------------------------------------------------------------------------------------------

func _level2() -> void:
	var y: float = FY[1]
	var base := _inter(foot, SOUTH)
	var pieces := _plate(base, [band, VOID2, CORE])
	var plate := []
	for p in pieces:
		var c := _centroid(p)
		if c.y > _cb(c.x):                      # south of the Innerlink corridor (the north sliver is outside)
			plate.append(p)
	for p in plate:
		floor_l(p, y, "terrazzo", 0xbdb6a8, true, 0.2)
	var cpieces := []
	for p in _plate(base, [band, VOID3, CORE, _inter(_inter(foot, R(-5, 14.0, 22.0, 70)), SOUTH)]):
		if _centroid(p).y > _cb(_centroid(p).x):
			cpieces.append(p)
	for p in cpieces:
		ceil_l(p, CEIL[1], "plain", 0xf4f3ef)
		_downlights(p, CEIL[1] - 0.01, 4.0)
	_hole_rails(VOID2, plate, y, CEIL[0], false)
	_hole_rails(SOUTH, plate, y, CEIL[0], false)
	_zone_pieces(plate, y - 0.45, FY[2] - 0.45, "Student Center floor 2 (the Innerlink level): concourse and galleries round the atrium. Layout from CSU's floor plan SC-P2 and the 2010 plan SC-P4 (names verified, positions approximate). Balustrades with a wood cap: photos SC-F2/F3. Floor and ceiling: house style.", true)
	_facade(1, func(m: Vector2) -> bool: return m.y < _cb(m.x) + 2.5, {})
	_core(1)
	# Student Government (SC-P2 "Student Government", SC-P4 "STUDENT GOV'T"; SC-T3: no room given today).
	var sga := R(5.5, 4.6, 18.0, 10.6)
	floor_l(sga, y + 0.008, "carpet", Kit.CARPET_CHARCOAL)
	ceil_l(sga, CEIL[1] - 0.01, "lay_in_led")
	wl(Vector2(5.5, 4.6), Vector2(18.0, 4.6), y, CEIL[1], Kit.WALL_PAINT)
	wl(Vector2(5.5, 4.6), Vector2(5.5, 10.6), y, CEIL[1], Kit.WALL_PAINT)
	wl(Vector2(18.0, 4.6), Vector2(18.0, 10.6), y, CEIL[1], Kit.WALL_PAINT)
	var s0 := Vector2(5.5, 10.6)
	var s1 := Vector2(18.0, 10.6)
	wl(s0, s1, y, CEIL[1], Kit.WALL_PAINT, [Kit.opening(6.25, 1.8, y, 2.2), Kit.opening(10.5, 3.0, y + 0.9, 1.4)])
	K.door(onw(s0, s1, 6.25, y, Vector2(11, 14)), {"w": 1.8, "double": true, "glass_door": true, "leaf": Kit.MULLION_LIGHT, "open": 70, "number": "Student Government"})
	K.window(onw(s0, s1, 10.5, y, Vector2(11, 14)), 3.0, {"sill": 0.9, "h": 1.4, "mullions": 1, "blinds": 0.3})
	K.wall_finish(W(s0), W(s1), y, W(Vector2(11, 8)), {"skip": [[5.3, 7.2]]})
	K.wall_finish(W(Vector2(5.5, 4.6)), W(Vector2(18.0, 4.6)), y, W(Vector2(11, 8)))
	put("desk_instructor", 8.0, 9.2, y, Vector2(0, 1))                       # reception desk
	put("chair_class", 8.0, 8.2, y, Vector2(0, 1))
	put("table_team", 13.0, 7.2, y)
	for k in 3:
		put("chair_class", 12.3 + k * 0.7 - 0.7 + 0.35, 6.3, y, Vector2(0, 1))
		put("chair_class", 12.3 + k * 0.7 - 0.7 + 0.35, 8.1, y, Vector2(0, -1))
	put_own("desk_office", 16.6, 5.6, y, Vector2(0, 1))
	put_own("desk_office", 7.0, 5.6, y, Vector2(0, 1))
	put("chair_class", 16.6, 6.4, y, Vector2(0, -1))
	put("chair_class", 7.0, 6.4, y, Vector2(0, -1))
	K.notice_board(onw(Vector2(5.5, 4.6), Vector2(5.5, 10.6), 3.0, y, Vector2(11, 8)), {"seed": 21, "w": 1.6})
	K.clock(onw(Vector2(18.0, 4.6), Vector2(18.0, 10.6), 3.0, y, Vector2(11, 8)), {"live": true})
	put("bin", 17.4, 10.0, y)
	_zone(sga, y - 0.45, CEIL[1], "Student Government (SGA), floor 2: where SC-P2 and SC-P4 put it (names verified on those plans; SGA's own pages give no room today, SC-T3: so approximate). Furniture: house style.", false)
	_room("SC SGA", "Student Government", sga, 1, 9, "office")
	# Viking Express (S3: grab-and-go, floor 2) in the plan's Convenience Store room (SC-P2): approximate.
	var ve := R(18.0, 5.8, 27.0, 12.5)
	floor_l(ve, y + 0.008, "vct", Kit.VCT)
	ceil_l(ve, CEIL[1] - 0.01, "lay_in_led")
	wl(Vector2(18.0, 5.8), Vector2(27.0, 5.8), y, CEIL[1], Kit.WALL_PAINT)
	wl(Vector2(27.0, 5.8), Vector2(27.0, 12.5), y, CEIL[1], Kit.WALL_PAINT)
	wl(Vector2(18.0, 10.6), Vector2(18.0, 12.5), y, CEIL[1], Kit.WALL_PAINT)
	var v0 := Vector2(18.0, 12.5)
	var v1 := Vector2(27.0, 12.5)
	wl(v0, v1, y, CEIL[1], Kit.WALL_PAINT, [Kit.opening(4.5, 8.0, y, 2.6)])
	K.window(onw(v0, v1, 2.3, y, Vector2(22, 15)), 3.4, {"sill": 0.0, "h": 2.6, "mullions": 2, "frame": Kit.MULLION_LIGHT, "ledge": false})
	K.window(onw(v0, v1, 7.1, y, Vector2(22, 15)), 2.6, {"sill": 0.0, "h": 2.6, "mullions": 1, "frame": Kit.MULLION_LIGHT, "ledge": false})
	for i in 4:
		put_own("cooler", 19.2 + i * 1.3, 6.25, y, Vector2(0, 1), true)
	K.box(FR, Vector3(24.0, y, 9.0), Vector3(26.5, y + 1.0, 9.8), C_COUNTER, 1.0, 0.0, true)
	var vexp := _service("viking_express", "Viking Express", Vector2(22.5, 12.5), 1, [[Vector2(18.0 + 4.5 - 4.0, 12.5), Vector2(18.0 + 4.5 + 4.0, 12.5)]], true)
	K.wall_sign(xf(22.5, 12.48, y, Vector2(0, 1)), ["Viking Express"], {"y": 2.65, "w": 1.6})
	vexp.boards.append(_board(xf(22.5, 12.46, y, Vector2(0, 1)), 2.45, 0.032))
	_zone(ve, y - 0.45, CEIL[1], "Viking Express (grab-and-go): on floor 2 (S3, verified); this room is the plan's Convenience Store (SC-P2), so where it is: approximate. Open at its posted hours (data/hours.json). Coolers and counter: house style.", false)
	_room("SC Viking Express", "Viking Express", ve, 1, 0, "dining")
	_marketplace()
	_retail()
	# The lounge strip along the south void (SC-P2 "Lounge"): sofas and chairs facing the atrium.
	var ls := 0
	for p in [Vector2(24.0, 47.8), Vector2(28.0, 49.4), Vector2(32.0, 49.6)]:
		put("sofa", p.x, p.y - 1.4, y, Vector2(0, 1))
		put_own("tub_chair", p.x + 1.6, p.y - 0.2, y, Vector2(-1, 0))
		ls += 3
	_room("SC Lounge 2", "Lounge (floor 2)", R(22.0, 44.0, 35.5, 51.0), 1, ls, "lounge")
	for p in [Vector2(30.0, 12.0), Vector2(46.0, 10.0), Vector2(34.0, 42.5)]:
		put("bin", p.x, p.y, y)
	K.wall_sign(xf(31.0, _cb(31.0) + 2.4, y, Vector2(0, 1)), ["Innerlink", "Music & Communication  ←   →  Berkman Hall"], {"y": 2.35, "w": 2.6, "hang": true})
	# The join with the Innerlink corridor (in_SC): its south wall opens from a = 27.2 to 66.5.
	var segs := []
	var poly := band
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		var m := (a + b) / 2.0
		if m.y < _cb(m.x) or absf(b.x - a.x) < 0.5:
			continue
		var lo := maxf(minf(a.x, b.x), 27.2)
		var hi := minf(maxf(a.x, b.x), 66.5)
		if hi <= lo:
			continue
		var pa := a.lerp(b, (lo - a.x) / (b.x - a.x))
		var pb := a.lerp(b, (hi - a.x) / (b.x - a.x))
		segs.append([W(pa), W(pb)])
	_join_segs = segs


var _join_segs := []


## A dining counter's service things for scripts/features/dining.gd: shutters (roll-down grilles shown when closed),
## gates (bodies that block a doorway when closed) and boards (Label3Ds whose second line shows the meal or hours).
func _service(key: String, name: String, at: Vector2, f: int, shutter_spans: Array, gate: bool) -> Dictionary:
	var d := {"key": key, "name": name, "at": Vector3(W(at).x, FY[f], W(at).y), "floor": f, "shutters": [], "gates": [], "boards": []}
	for s in shutter_spans:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var len := a.distance_to(b)
		var at3 := Kit.on_wall(W(a), W(b), len / 2.0, FY[f], 1)
		var pk := PropKit.new()
		pk.add_aabb(Vector3(-len / 2.0, 0.0, -0.03), Vector3(len / 2.0, 2.6, 0.03), 0x7a7e82)
		for i in 26:
			pk.add_aabb(Vector3(-len / 2.0, 0.05 + i * 0.1, 0.03), Vector3(len / 2.0, 0.07 + i * 0.1, 0.045), 0x5a5e62)
		_n += 1
		if gate:
			var body := StaticBody3D.new()
			body.name = "Gate%d" % _n
			body.collision_layer = LAYER
			body.collision_mask = 0
			body.transform = at3
			var mi := MeshInstance3D.new()
			mi.name = "Mesh"
			mi.mesh = pk.mesh(Kit.material())
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(mi)
			var cs := CollisionShape3D.new()
			cs.name = "Shape"
			var sh := BoxShape3D.new()
			sh.size = Vector3(len, 2.6, 0.1)
			cs.shape = sh
			cs.position = Vector3(0, 1.3, 0)
			body.add_child(cs)
			nodes.append(body)
			d.gates.append(String(body.name))
		else:
			var mi := MeshInstance3D.new()
			mi.name = "Shutter%d" % _n
			mi.mesh = pk.mesh(Kit.material())
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.transform = at3
			nodes.append(mi)
			d.shutters.append(String(mi.name))
	dining.append(d)
	return d


## A live text line (Label3D named Board<n>) at height y on frame at; dining.gd writes it.
func _board(at: Transform3D, y: float, h: float) -> String:
	_n += 1
	var l := K.text(at, Vector3(0, y, 0.02), "", h)
	l.name = "Board%d" % _n
	l.modulate = Color(1.0, 0.92, 0.6)
	return String(l.name)


## Viking Marketplace (S3: the all-you-care-to-eat dining hall, floor 2; SC-P2 "Board Dining", SC-P4 "Residential
## Dining"). Seating by the west windows, four serving stations (SC-T1: "four new serving stations") in front of
## the kitchen, trays, a swipe stand and a gate at the entrance. No photo of the hall: house style.
func _marketplace() -> void:
	var y: float = FY[1]
	var mp := _inter(_inter(foot, R(-5, 14.0, 22.0, 70)), SOUTH)
	floor_l(mp, y + 0.008, "vct", 0xcfc8b8, true, 0.25)
	# A closed, opaque ceiling over the whole hall, raised to HALL_CEIL (just under the floor-3 slab) so that no
	# camera in the hall sees past it to the floor-3 furniture: a lay-in ceiling facing down, a solid top facing up
	# (the slab), and a bulkhead from the floor-2 ceiling (CEIL[1]) up to it on every inner edge of the hall.
	ceil_l(mp, HALL_CEIL, "lay_in_led")
	K.flooring(WP(mp), HALL_CEIL + 0.03, "plain", 0xd8d4cc, false)
	_downlights(mp, HALL_CEIL - 0.01, 4.0)
	for i in mp.size():
		var e0: Vector2 = mp[i]
		var e1: Vector2 = mp[(i + 1) % mp.size()]
		var mid := (e0 + e1) / 2.0
		var on_facade := false
		for j in foot.size():
			if Geometry2D.get_closest_point_to_segment(mid, foot[j], foot[(j + 1) % foot.size()]).distance_to(mid) < 0.6:
				on_facade = true
		if not on_facade:
			wl(e0, e1, CEIL[1] - 0.02, HALL_CEIL + 0.03, C_WALL)
	var n0 := Vector2(0.2, 14.0)
	var n1 := Vector2(22.0, 14.0)
	wl(n0, n1, y, CEIL[1], Kit.WALL_PAINT, [Kit.opening(15.0, 4.0, y, 2.6)])
	# (skirting starts 0.45 m in: the west facade leans across the a = 0.2 line)
	K.wall_finish(W(n0), W(n1), y, W(Vector2(10, 20)), {"skip": [[0.0, 0.45], [12.9, 17.1]]})
	K.wall_finish(W(n0), W(n1), y, W(Vector2(10, 12)), {"skip": [[0.0, 0.45], [12.9, 17.1]]})
	K.wall_sign(onw(n0, n1, 15.0, y, Vector2(15, 12)), ["Viking Marketplace"], {"y": 2.65, "w": 2.2})
	var mkt := _service("viking_marketplace", "Viking Marketplace", Vector2(15.0, 14.0), 1, [[Vector2(13.0, 14.0), Vector2(17.0, 14.0)]], true)
	mkt.boards.append(_board(onw(n0, n1, 15.0, y, Vector2(15, 12)), 2.45, 0.035))
	K.notice_board(onw(n0, n1, 9.5, y, Vector2(10, 12)), {"seed": 31})
	put("bench", 6.0, 13.5, y, Vector2(0, -1))
	# Swipe stand and trays at the entrance; a tray return by the door.
	K.box(FR, Vector3(17.6, y, 15.0), Vector3(18.4, y + 1.05, 15.6), C_COUNTER, 1.0, 0.0, true)
	K.box(FR, Vector3(17.85, y + 1.05, 15.15), Vector3(18.15, y + 1.3, 15.3), C_DARK)
	put_own("tray_stack", 19.4, 15.2, y, Vector2(-1, 0), true)
	put_own("tray_stack", 19.4, 16.2, y, Vector2(-1, 0), true)
	K.box(FR, Vector3(9.0, y, 14.05), Vector3(12.0, y + 0.9, 14.8), C_STEEL, 1.0, 0.0, true)       # tray return
	K.box(FR, Vector3(9.0, y + 0.9, 14.05), Vector3(12.0, y + 2.0, 14.1), C_DARK)
	K.wall_sign(xf(10.5, 14.1, y, Vector2(0, 1)), ["Tray return"], {"y": 1.62, "w": 0.9})
	# Kitchen (back of house, shut) and the four serving stations along its west face.
	var k0 := Vector2(15.0, 22.0)
	var k1 := Vector2(15.0, 42.0)
	wl(k0, k1, y, HALL_CEIL, Kit.WALL_PAINT, [], true, Kit.FINISH.block)
	wl(Vector2(15.0, 22.0), Vector2(22.0, 22.0), y, HALL_CEIL, Kit.WALL_PAINT, [Kit.opening(3.5, 0.91, y, 2.13)])
	K.door(onw(Vector2(15.0, 22.0), Vector2(22.0, 22.0), 3.5, y, Vector2(18, 18)), {"number": "Staff only"})
	wl(Vector2(15.0, 42.0), Vector2(22.0, 42.0), y, HALL_CEIL, Kit.WALL_PAINT)
	wl(Vector2(22.0, 40.0), Vector2(22.0, 42.0), y, HALL_CEIL, Kit.WALL_PAINT)
	var face := Vector2(8.0, 32.0)
	for s in 4:
		var t := 2.5 + s * 5.0
		var at := onw(k0, k1, t, y, face)
		K.box(at, Vector3(-2.1, 0.0, 0.6), Vector3(2.1, 0.92, 1.4), C_COUNTER, 1.0, 0.0, true)        # counter
		K.box(at, Vector3(-2.15, 0.92, 0.55), Vector3(2.15, 0.96, 1.45), C_STEEL)
		K.box(at, Vector3(-1.9, 0.96, 0.75), Vector3(1.9, 1.0, 1.25), 0xd8a060, 1.0, 1.2)                # warm wells
		K.box(at, Vector3(-2.0, 1.35, 1.25), Vector3(2.0, 1.37, 1.45), 0xc8dde6)                       # sneeze guard
		for e: float in [-1.0, 1.0]:
			K.box(at, Vector3(e * 1.985 - 0.015, 0.96, 1.33), Vector3(e * 1.985 + 0.015, 1.35, 1.37), C_STEEL)
			K.box(at, Vector3(e * 1.985 - 0.015, 1.75, 0.0), Vector3(e * 1.985 + 0.015, 1.8, 0.6), C_STEEL)   # lamp arm to the wall
		K.box(at, Vector3(-2.0, 1.75, 0.6), Vector3(2.0, 1.8, 1.0), 0x3a3c3e, 1.0, 0.0)                 # heat lamp bar
		K.box(at, Vector3(-1.9, 1.74, 0.65), Vector3(1.9, 1.75, 0.95), 0xffb060, 1.0, 1.8)
		K.box(at, Vector3(-2.1, 0.0, 0.0), Vector3(2.1, 0.92, 0.6), C_STEEL)                           # back counter
		K.box(at, Vector3(-1.4, 2.0, 0.0), Vector3(1.4, 2.9, 0.04), 0x1c1d1f)                          # menu board
		K.text(at, Vector3(0, 2.72, 0.045), "Serving station %d" % (s + 1), 0.09)
		mkt.boards.append(_board(at, 2.35, 0.07))
		var sh0 := W(k0) + (W(k1) - W(k0)).normalized() * (t - 2.15)
		var sh1 := W(k0) + (W(k1) - W(k0)).normalized() * (t + 2.15)
		var mi_pk := PropKit.new()
		mi_pk.add_aabb(Vector3(-2.15, 0.96, 1.42), Vector3(2.15, 1.95, 1.47), 0x7a7e82)
		for i in 9:
			mi_pk.add_aabb(Vector3(-2.15, 1.0 + i * 0.1, 1.47), Vector3(2.15, 1.02 + i * 0.1, 1.49), 0x5a5e62)
		_n += 1
		var mi := MeshInstance3D.new()
		mi.name = "Shutter%d" % _n
		mi.mesh = mi_pk.mesh(Kit.material())
		mi.transform = at
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodes.append(mi)
		mkt.shutters.append(String(mi.name))
	K.clock(onw(k0, k1, 21.0 - 1.5, y, face), {"live": true, "y": 2.6})
	# Drinks and condiments (house style).
	K.box(FR, Vector3(1.0, y, 15.0), Vector3(1.8, y + 1.0, 19.0), C_COUNTER, 1.0, 0.0, true)
	K.box(FR, Vector3(1.0, y + 1.0, 15.2), Vector3(1.5, y + 1.8, 18.8), C_STEEL)
	K.water_fountain(onw(Vector2(0.4, 30), Vector2(0.4, 31), 0.5, y, Vector2(5, 30)))
	# Seating: white tables, lime chairs (as the Student Center's cafe, SC-F5/F6), in a grid clear of the counters.
	var seats := 0
	var a := 3.0
	while a < 12.5:
		var b := 21.0
		while b < 50.0:
			if Geometry2D.is_point_in_polygon(Vector2(a, b), mp) and Geometry2D.is_point_in_polygon(Vector2(a, b + 1.3), mp) and not (a > 11.5 and b < 43.0):
				put("table_team", a, b, y + 0.008)
				for s in [-1.0, 1.0]:
					for k in [-0.45, 0.45]:
						put_own("chair_lime", a + k, b + s * 0.95, y + 0.008, Vector2(0, -s))
						seats += 1
			b += 3.0
		a += 3.2
	for p in [Vector2(8.0, 18.0), Vector2(13.0, 44.5), Vector2(20.0, 45.0)]:
		put("bin", p.x, p.y, y + 0.008)
	_zone(mp, y - 0.45, HALL_CEIL, "Viking Marketplace (dining hall), floor 2: on floor 2 (S3, verified); the room is the plan's Board Dining (SC-P2; SC-T1 says the hall fills 'the entire' and also 'half of the' second floor: conflict). Four serving stations (SC-T1). Open at its posted hours and meal periods (data/hours.json). Counters, menu boards, trays, tables: house style (no photo of the hall found).", true)
	_room("SC Viking Marketplace", "Viking Marketplace", mp, 1, seats, "dining")


## Retail Dining (SC-P2): the east band. Starbucks and Chick-fil-A are in the Student Center (S3, S4), floors not
## found: their counters are placed here, in the plan's retail dining area (approximate). Plain names, no logos.
func _retail() -> void:
	var y: float = FY[1]
	var isl := R(54.0, 23.0, 60.0, 38.0)
	for e in [[Vector2(54, 23), Vector2(60, 23)], [Vector2(60, 23), Vector2(60, 38)], [Vector2(60, 38), Vector2(54, 38)], [Vector2(54, 38), Vector2(54, 23)]]:
		wl(e[0], e[1], y, CEIL[1], Kit.ACCENT_CHERRY if e[0].x == 54 and e[1].x == 54 else Kit.WALL_PAINT, [], true, Kit.FINISH.wood_panel if e[0].x == 54 and e[1].x == 54 else 1.0)
	ceil_l(isl, CEIL[1] - 0.01, "plain")
	var e0 := Vector2(54.0, 38.0)
	var e1 := Vector2(54.0, 23.0)
	var face := Vector2(48.0, 30.0)
	for sp in [["starbucks", "Starbucks", 3.5], ["chick_fil_a", "Chick-fil-A", 11.0]]:
		var t: float = sp[2]
		var at := onw(e0, e1, t, y, face)
		K.box(at, Vector3(-3.0, 0.0, 0.9), Vector3(3.0, 1.05, 1.6), C_COUNTER, 1.0, 0.0, true)
		K.box(at, Vector3(-3.05, 1.05, 0.85), Vector3(3.05, 1.09, 1.65), 0xe8e6e0)
		K.box(at, Vector3(-3.0, 0.0, 0.0), Vector3(3.0, 0.95, 0.6), C_STEEL)
		K.box(at, Vector3(-2.0, 0.95, 0.05), Vector3(-1.4, 1.5, 0.5), 0x2a2c2e)                    # machine
		K.box(at, Vector3(-2.6, 1.9, 0.0), Vector3(2.6, 2.75, 0.04), 0x1c1d1f)                    # menu board
		K.text(at, Vector3(0, 2.58, 0.045), sp[1], 0.1)
		var d := _service(sp[0], sp[1], Vector2.ZERO, 1, [], false)
		d.at = Vector3(W(Vector2(52.0, 38.0 - t)).x, y, W(Vector2(52.0, 38.0 - t)).y)
		d.boards.append(_board(at, 2.2, 0.06))
		var pk := PropKit.new()
		pk.add_aabb(Vector3(-3.05, 1.09, 1.6), Vector3(3.05, 2.4, 1.66), 0x7a7e82)
		for i in 12:
			pk.add_aabb(Vector3(-3.05, 1.12 + i * 0.1, 1.66), Vector3(3.05, 1.14 + i * 0.1, 1.68), 0x5a5e62)
		_n += 1
		var mi := MeshInstance3D.new()
		mi.name = "Shutter%d" % _n
		mi.mesh = pk.mesh(Kit.material())
		mi.transform = at
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodes.append(mi)
		d.shutters.append(String(mi.name))
	K.clock(onw(Vector2(54, 23), Vector2(60, 23), 3.0, y, Vector2(57, 18)), {"live": true, "y": 2.5})
	K.notice_board(onw(Vector2(60, 38), Vector2(54, 38), 3.0, y, Vector2(57, 44)), {"seed": 41})
	var seats := 0
	for p in [Vector2(50.0, 14.0), Vector2(54.0, 15.0), Vector2(58.0, 16.0), Vector2(62.0, 17.0), Vector2(66.0, 17.0),
			Vector2(51.0, 41.5), Vector2(55.0, 42.0), Vector2(49.5, 46.0), Vector2(62.5, 20.0)]:
		if not Geometry2D.is_point_in_polygon(p, foot):
			continue
		put("table_round", p.x, p.y, y)
		for k in 4:
			var d := Vector2(cos(TAU * k / 4.0 + 0.4), sin(TAU * k / 4.0 + 0.4))
			put_own("chair_lime", p.x + d.x * 0.75, p.y + d.y * 0.75, y, -d)
			seats += 1
	put("bin", 52.5, 21.0, y)
	put("bin_recycle", 52.5, 39.5, y)
	var rd := _inter(foot, PackedVector2Array([Vector2(47.0, _cb(47.0) + 1.9), Vector2(80, _cb(70.0) + 1.9), Vector2(80, 80), Vector2(44.0, 80), Vector2(44.0, 47.0), Vector2(48.5, 31.0)]))
	_zone(rd, y - 0.45, CEIL[1], "Retail Dining, floor 2 (SC-P2's name and place). Starbucks and Chick-fil-A are in the Student Center (S3, S4) but no source gives their floor: their counters are placed here (approximate). Open at their posted hours (data/hours.json). Counters and boards: house style; no logos.", true)
	_room("SC Retail Dining", "Retail Dining", rd, 1, seats, "dining")


# --- floor 3 --------------------------------------------------------------------------------------------------------

func _level3() -> void:
	var y: float = FY[2]
	var plate := _plate(foot, [VOID3, CORE, TERRACE])
	for p in plate:
		floor_l(p, y, "carpet", 0x55524c, true, 0.3)
		ceil_l(p, CEIL[2], "plain", 0xf4f3ef)
		_downlights(p, CEIL[2] - 0.01, 4.0)
	_hole_rails(VOID3, plate, y, CEIL[1], true)
	_zone_pieces(plate, y - 0.45, CEIL[2] + 0.5, "Student Center floor 3: galleries, offices, ballroom and lounge. Layout from CSU's floor plan SC-P3 and the 2010 plan SC-P4 (names verified, positions approximate). White solid balcony fronts: photo SC-F1. Carpet and ceilings: house style.", true)
	_facade(2, func(m: Vector2) -> bool: return Geometry2D.is_point_in_polygon(m, TERRACE), {})
	_core(2)
	# The terrace edge: glass with shut doors (the terrace itself is outdoors, not built).
	for e in [[Vector2(0.3, 46.0), Vector2(26.0, 46.0), [[0.3, 25.4]]], [Vector2(26.0, 46.0), Vector2(26.0, 63.0), [[0.3, 7.4], [12.6, 16.7]]]]:
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var ops := []
		for sp in e[2]:
			ops.append([sp[0], sp[1], y + 0.05, y + 2.95])
		wl(a, b, y, CEIL[2] + 0.4, C_WALL, ops)
		for sp in e[2]:
			var w: float = sp[1] - sp[0]
			K.window(onw(a, b, (sp[0] + sp[1]) / 2.0, y, Vector2(30, 40)), w, {"sill": 0.05, "h": 2.9, "mullions": int(w / 1.6), "frame": Kit.MULLION_LIGHT, "ledge": false, "transom": 2.3})
	# Student Life Administrative Offices (SC-P3), north row: a reception room and shut office doors.
	var c0 := Vector2(0.2, 9.5)
	var c1 := Vector2(66.0, 9.5)
	var opens := []
	var doors := []
	var t := 18.5
	while t < 64.0:
		if absf(t - 34.0) > 4.0:
			opens.append(Kit.opening(t - c0.x, 0.91, y, 2.13))
			doors.append(t)
		t += 5.0
	opens.append(Kit.opening(34.0 - c0.x, 1.8, y, 2.2))
	opens.append(Kit.opening(8.0 - c0.x, 1.8, y, 2.2))
	wl(c0, c1, y, CEIL[2], Kit.WALL_PAINT, opens)
	var skip := [[0.0, 0.45]]
	for o in opens:
		skip.append([o[0] - 0.1, o[1] + 0.1])
	K.wall_finish(W(c0), W(c1), y, W(Vector2(30, 12)), {"skip": skip, "rail": 0.9})
	for d in doors:
		K.door(onw(c0, c1, d - c0.x, y, Vector2(30, 12)), {})
	K.door(onw(c0, c1, 34.0 - c0.x, y, Vector2(30, 12)), {"w": 1.8, "double": true, "glass_door": true, "leaf": Kit.MULLION_LIGHT, "open": 75, "number": "Student Life"})
	var t2 := 21.0
	while t2 < 66.0:
		wl(Vector2(t2, -6.0), Vector2(t2, 9.5), y, CEIL[2], Kit.WALL_PAINT)
		t2 += 5.0
	wl(Vector2(16.0, -2.0), Vector2(16.0, 9.5), y, CEIL[2], Kit.WALL_PAINT)
	var rec := _inter(foot, R(31.0, -6.0, 36.0, 9.5))
	floor_l(rec, y + 0.008, "carpet", Kit.CARPET_CHARCOAL)
	ceil_l(rec, CEIL[2] - 0.01, "lay_in_led")
	put("desk_instructor", 33.5, 6.5, y, Vector2(0, 1))
	put("chair_lounge", 32.0, 2.0, y, Vector2(0, 1))
	put("chair_lounge", 35.0, 2.0, y, Vector2(0, 1))
	K.notice_board(onw(Vector2(31.0, -2), Vector2(31.0, 9.5), 6.0, y, Vector2(33, 4)), {"seed": 51})
	_zone(rec, y - 0.45, CEIL[2], "Student Life Administrative Offices reception, floor 3 (SC-P3's name and place: approximate). Offices behind shut doors: not built. House style.", false)
	# Meeting rooms (SC-P3), north-west.
	var mr := _inter(foot, R(-2, -2, 16.0, 9.5))
	floor_l(mr, y + 0.008, "carpet", Kit.CARPET_LOBBY)
	ceil_l(mr, CEIL[2] - 0.01, "lay_in_led")
	K.door(onw(c0, c1, 8.0 - c0.x, y, Vector2(8, 12)), {"w": 1.8, "double": true, "open": 70})
	put("table_team", 5.0, 4.0, y + 0.008)
	put("table_team", 7.0, 4.0, y + 0.008)
	put("table_team", 9.0, 4.0, y + 0.008)
	var ms := 0
	for k in 6:
		put("chair_class", 4.6 + k * 0.9, 2.9, y + 0.008, Vector2(0, 1))
		put("chair_class", 4.6 + k * 0.9, 5.1, y + 0.008, Vector2(0, -1))
		ms += 2
	K.clock(onw(Vector2(16, -2), Vector2(16, 9.5), 5.0, y, Vector2(8, 4)), {"live": true})
	_zone(mr, y - 0.45, CEIL[2], "Meeting Rooms, floor 3 (SC-P3's name and place: approximate). Tables and chairs: house style.", true)
	_room("SC Meeting Rooms", "Meeting Rooms", mr, 2, ms, "meeting")
	# Corridor zone C3 (b 9.5 to 13) is part of the plate zone.
	# Ballroom / Meeting Rooms (SC-P3; photo SC-F10: maroon banquet chairs; its mural is not reproduced).
	var br := _inter(foot, R(-2, 13.0, 22.0, 40.0))
	floor_l(br, y + 0.008, "carpet", 0x5a3a3a, true, 0.4)
	ceil_l(br, CEIL[2] - 0.01, "troffer")
	var b0 := Vector2(0.2, 13.0)
	var b1 := Vector2(22.0, 13.0)
	wl(b0, b1, y, CEIL[2], Kit.WALL_PAINT, [Kit.opening(6.0, 1.8, y, 2.2), Kit.opening(16.0, 1.8, y, 2.2)])
	K.door(onw(b0, b1, 6.0, y, Vector2(10, 11)), {"w": 1.8, "double": true, "open": 80, "number": "Ballroom"})
	K.door(onw(b0, b1, 16.0, y, Vector2(10, 11)), {"w": 1.8, "double": true})
	wl(Vector2(0.2, 40.0), Vector2(22.0, 40.0), y, CEIL[2], Kit.WALL_PAINT, [Kit.opening(11.0, 1.8, y, 2.2)])
	wl(Vector2(22.0, 13.0), Vector2(22.0, 14.0), y, CEIL[2], Kit.WALL_PAINT)
	K.door(onw(Vector2(0.2, 40.0), Vector2(22.0, 40.0), 11.0, y, Vector2(10, 43)), {"w": 1.8, "double": true})
	K.wall_finish(W(b0), W(b1), y, W(Vector2(10, 20)), {"skip": [[0.0, 0.45], [4.9, 7.1], [14.9, 17.1]], "rail": 0.95})
	var bs := 0
	for i in 3:
		for j in 4:
			var p := Vector2(5.0 + i * 5.5, 18.0 + j * 5.5)
			put("table_round", p.x, p.y, y + 0.008)
			for k in 6:
				var d := Vector2(cos(TAU * k / 6.0), sin(TAU * k / 6.0))
				put_own("chair_banquet", p.x + d.x * 0.85, p.y + d.y * 0.85, y + 0.008, -d)
				bs += 1
	_zone(br, y - 0.45, CEIL[2], "Ballroom / Meeting Rooms, floor 3 (SC-P3; names verified, size approximate). Maroon banquet chairs: photo SC-F10 (its mural is a real artwork: not reproduced). Set with round tables: house style.", true)
	_room("SC Ballroom", "Ballroom / Meeting Rooms", br, 2, bs, "meeting")
	# Student Involvement (SC-P3) as SC 343 (SC-T2: the Center for Campus Engagement is SC 343; its place here: approximate).
	var si := R(52.0, 12.5, 64.0, 20.0)
	floor_l(si, y + 0.008, "carpet", Kit.CARPET_CHARCOAL)
	ceil_l(si, CEIL[2] - 0.01, "lay_in_led")
	var w0 := Vector2(52.0, 20.0)
	var w1 := Vector2(52.0, 12.5)
	wl(w0, w1, y, CEIL[2], Kit.WALL_PAINT, [Kit.opening(4.0, 0.91, y, 2.13), Kit.opening(1.5, 1.6, y + 0.9, 1.3)])
	K.door(onw(w0, w1, 4.0, y, Vector2(49, 16)), {"number": "SC 343", "open": 60})
	K.window(onw(w0, w1, 1.5, y, Vector2(49, 16)), 1.6, {"sill": 0.9, "h": 1.3, "blinds": 0.3})
	wl(Vector2(52.0, 12.5), Vector2(64.0, 12.5), y, CEIL[2], Kit.WALL_PAINT)
	wl(Vector2(52.0, 20.0), Vector2(65.5, 20.0), y, CEIL[2], Kit.WALL_PAINT)
	put("desk_instructor", 56.0, 15.0, y + 0.008, Vector2(-1, 0))
	put("chair_class", 57.0, 15.0, y + 0.008, Vector2(-1, 0))
	put_own("desk_office", 61.0, 13.5, y + 0.008, Vector2(0, 1))
	put("chair_class", 61.0, 14.3, y + 0.008, Vector2(0, -1))
	put("chair_lounge", 54.0, 18.5, y + 0.008, Vector2(1, -1))
	K.notice_board(onw(Vector2(52, 20), Vector2(65.5, 20), 7.0, y, Vector2(58, 16)), {"seed": 61, "w": 1.8})
	_zone(si, y - 0.45, CEIL[2], "SC 343, floor 3: the Center for Campus Engagement's room number (SC-T2, verified); its place, in SC-P3's Student Involvement suite: approximate. House style.", false)
	_room("SC 343", "Center for Campus Engagement (Student Involvement)", si, 2, 3, "office")
	# Student Organizations (SC-P3, east curve): open office with desks (SC-P4 draws workstation clusters).
	var so := _inter(foot, PackedVector2Array([Vector2(51.0, 20.0), Vector2(80, 20.0), Vector2(80, 80), Vector2(42.0, 80), Vector2(42.5, 49.0), Vector2(47.0, 41.0), Vector2(49.8, 31.0)]))
	floor_l(so, y + 0.008, "carpet", Kit.CARPET_CHARCOAL, true, 0.5)
	var se := [Vector2(51.0, 20.0), Vector2(49.8, 31.0), Vector2(47.0, 41.0), Vector2(42.5, 49.0), Vector2(41.6, 52.0)]
	for i in se.size() - 1:
		var a: Vector2 = se[i]
		var b: Vector2 = se[i + 1]
		var len := a.distance_to(b)
		wl(a, b, y, CEIL[2], Kit.WALL_PAINT, [Kit.opening(len / 2.0, 1.8, y, 2.2)] if i % 2 == 0 else [Kit.opening(len / 2.0, len - 1.0, y + 0.9, 1.5)])
		if i % 2 == 0:
			K.door(onw(a, b, len / 2.0, y, Vector2(56, 34)), {"w": 1.8, "double": true, "glass_door": true, "leaf": Kit.MULLION_LIGHT, "open": 70})
		else:
			K.window(onw(a, b, len / 2.0, y, Vector2(56, 34)), len - 1.0, {"sill": 0.9, "h": 1.5, "mullions": 2})
	var os := 0
	for p in [Vector2(55.0, 25.0), Vector2(58.5, 25.0), Vector2(54.0, 31.0), Vector2(57.5, 31.0), Vector2(53.0, 37.0), Vector2(56.5, 37.0), Vector2(50.5, 43.0), Vector2(47.5, 48.0)]:
		if Geometry2D.is_point_in_polygon(p, so):
			put_own("desk_office", p.x, p.y, y + 0.008, Vector2(0, 1))
			put("chair_class", p.x, p.y + 0.85, y + 0.008, Vector2(0, -1))
			os += 1
	_zone(so, y - 0.45, CEIL[2], "Student Organizations, floor 3 (SC-P3's name and place; SC-T2: the student organization office suite is run by the Center for Campus Engagement). Positions approximate; desks: house style.", true)
	_room("SC Student Organizations", "Student Organizations", so, 2, os, "office")
	# Lounge (SC-P3 south; photo SC-F7: taupe carpet, lime sofas, brown tub chairs, a grey stone fireplace wall).
	var lg := _inter(foot, R(26.0, 47.6, 41.6, 70.0))
	floor_l(lg, y + 0.008, "carpet", Kit.CARPET_SC)
	ceil_l(lg, CEIL[2] - 0.01, "plain")
	var fw := onw(Vector2(26.0, 46.0), Vector2(26.0, 63.0), 10.0, y, Vector2(32, 56))
	K.box(fw, Vector3(-2.4, 0.0, 0.0), Vector3(2.4, CEIL[2] - y, 0.35), C_STONE, Kit.FINISH.block, 0.0, true)
	K.box(fw, Vector3(-0.9, 0.35, 0.3), Vector3(0.9, 0.95, 0.36), 0x1a1a1a)
	K.box(fw, Vector3(-0.8, 0.4, 0.33), Vector3(0.8, 0.5, 0.37), 0xff9a40, 1.0, 1.8)
	var lseats := 0
	for p in [Vector2(30.5, 51.5), Vector2(30.5, 57.0), Vector2(35.5, 54.0)]:
		put("sofa", p.x, p.y, y + 0.008, Vector2(-1, 0) if p.x < 33 else Vector2(1, 0))
		put_own("low_table", p.x + (1.2 if p.x < 33 else -1.2), p.y, y + 0.008)
		put_own("tub_chair", p.x + (2.4 if p.x < 33 else -2.4), p.y + 0.6, y + 0.008, Vector2(-1, 0) if p.x < 33 else Vector2(1, 0), true)
		lseats += 3
	put_own("table_high", 38.5, 60.0, y + 0.008)
	lseats += 2
	_zone(lg, y - 0.45, CEIL[2], "Lounge, floor 3 (SC-P3's name and place: approximate). Its look (lime sofas, brown tub chairs, a grey stone fireplace wall) follows photo SC-F7, which shows an upper-floor lounge by a terrace (which floor is not stated). The seal on that wall is not modelled.", true)
	_room("SC Lounge 3", "Lounge (floor 3)", lg, 2, lseats, "lounge")
	put("bin", 45.0, 11.0, y)
	put("bin", 30.0, 44.0, y)
	K.wall_sign(xf(33.0, 11.3, y, Vector2(0, 1)), ["Ballroom  ←", "Student Life  ↑", "SC 343  →"], {"y": 2.15, "w": 1.6, "hang": true, "to": CEIL[2] - y})


# --- the atrium above floor 3: clerestory and roof (SC-F1: clerestory band, round skylight discs) -------------------

func _atrium() -> void:
	for i in VOID3.size():
		var a: Vector2 = VOID3[i]
		var b: Vector2 = VOID3[(i + 1) % VOID3.size()]
		var len := a.distance_to(b)
		if len < 0.5:
			continue
		var inner := _centroid(VOID3)
		wl(a, b, CEIL[2], ROOF, C_WALL, [Kit.opening(len / 2.0, len - 0.4, CEIL[2] + 0.5, 1.6)], false)
		K.window(onw(a, b, len / 2.0, CEIL[2], inner), len - 0.4, {"sill": 0.5, "h": 1.6, "mullions": maxi(1, int(len / 1.4)), "frame": Kit.MULLION_LIGHT, "ledge": false})
	ceil_l(VOID3, ROOF, "plain", 0xf6f6f2)
	for p in [Vector2(39.0, 17.0), Vector2(43.0, 18.0), Vector2(40.0, 24.0), Vector2(44.5, 25.0), Vector2(40.0, 31.0), Vector2(43.0, 33.0), Vector2(39.0, 38.0)]:
		var w := W(p)
		K.k.add_cyl(Vector3(w.x, ROOF - 0.02, w.y), Vector3(w.x, ROOF, w.y), 0.9, 0.9, 0xffffff, 18, 2.2)
	_zone(VOID3, -0.5, ROOF + 0.5, "Student Center atrium: three storeys, open to the clerestory and a white roof with round skylights (photos SC-F1..F3, verified look). Its outline and size come from the plans (approximate).", true)
	zones.push_front(zones.pop_back())       # lowest priority: any floor zone over it wins


# --- stair 2 (in the core): floors 1-3. Position from the plans (approximate); a plain switchback (no reference). ----

func _stair() -> void:
	var a0 := 24.5
	var a1 := 28.5
	var am := 26.5
	var b0 := 14.0
	var b1 := 21.0
	var land := 2.0
	var midl := 1.6
	var bs := b1 - land
	var be := b0 + midl
	var nr := 13
	var col := 0xbdb8ae
	wl(Vector2(a0, b0), Vector2(a0, b1), 0.0, ROOF, C_CORE)
	wl(Vector2(a0, b1), Vector2(a1, b1), 0.0, ROOF, C_CORE)
	wl(Vector2(am, be), Vector2(am, bs), 0.0, CEIL[2], 0xd8d4cc)
	for f in 3:
		var fy: float = FY[f]
		floor_l(R(a0, bs, a1, b1), fy + 0.004, "rubber", Kit.RUBBER_FLOOR)
		K.box(FR, Vector3(a0, fy - 0.25, bs), Vector3(a1, fy, b1), col)
		floor_l(R(a1 - 0.05, 19.4, a1 + 0.3, 20.6), fy + 0.004, "rubber", Kit.RUBBER_FLOOR)
		var ly: float = (FY[f + 1] - 0.25) if f < 2 else CEIL[2] + 0.3      # under the landing slab above / the top ceiling
		K.box(FR, Vector3(am - 0.3, ly - 0.02, bs + 0.7), Vector3(am + 0.3, ly, bs + 1.3), 0xffffff, 1.0, 1.9)
		if f == 2:
			break
		var h: float = FY[f + 1] - fy
		var rise := h / 2.0 / nr
		var tread := (bs - be) / (nr - 1)
		K.tread = true
		for i in nr - 1:
			var ty := fy + (i + 1) * rise
			K.box(FR, Vector3(am + 0.02, ty - rise - 0.12, bs - (i + 1) * tread), Vector3(a1, ty, bs - i * tread), col)
		K.tread = false
		_ramp(am, a1, bs + tread, fy, be, fy + h / 2.0)       # through the noses
		var my := fy + h / 2.0
		floor_l(R(a0, b0, a1, be), my + 0.004, "rubber", Kit.RUBBER_FLOOR)
		K.box(FR, Vector3(a0, my - 0.25, b0), Vector3(a1, my, be), col)
		K.tread = true
		for i in nr - 1:
			var ty := my + (i + 1) * rise
			K.box(FR, Vector3(a0, ty - rise - 0.12, be + i * tread), Vector3(am - 0.02, ty, be + (i + 1) * tread), col)
		K.tread = false
		_ramp(a0, am, be - tread, my, bs, my + h / 2.0)
		for s: float in [-1.0, 1.0]:
			var ar := am + s * 0.07
			var ya := fy + 0.9 if s > 0 else my + 0.9
			var yb: float = my + 0.9 if s > 0 else float(FY[f + 1]) + 0.9
			var za := bs if s > 0 else be
			var zb := be if s > 0 else bs
			K.k.add_cyl(W3(ar, ya, za), W3(ar, yb, zb), 0.025, 0.025, 0x6a6a66, 6)
		K.box(FR, Vector3(a0, my + 2.3, b0 + 0.3), Vector3(a0 + 0.06, my + 2.4, b0 + 0.9), 0xffffff, 1.0, 1.9)    # on the end wall
	ceil_l(R(a0, b0, a1, b1), CEIL[2] + 0.3, "plain")
	_zone(R(a0, b0, a1, b1), -0.5, CEIL[2] + 0.5, "Student Center stair (one of the five stairs on the plans; this one by the core, SC-P2/P3: position approximate). Built as a plain switchback, floors 1 to 3: no reference for its form.", false)


func _ramp(x0: float, x1: float, z0: float, y0: float, z1: float, y1: float) -> void:
	var p := [W3(x0, y0, z0), W3(x1, y0, z0), W3(x1, y1, z1), W3(x0, y1, z1)]
	K.ramp(p[0], p[1], p[2], p[3])          # the invisible stair ramp (Kit.RAMP_LAYER)


# --- the atrium elevators (SC-P1..P3 draw an oval pair at the void's north-west corner; built square, no reference) -

func _lift(i: int, c: Vector2) -> void:
	var hw := 1.2
	var top := ROOF
	var corners := [Vector2(c.x - hw, c.y - hw), Vector2(c.x + hw, c.y - hw), Vector2(c.x + hw, c.y + hw), Vector2(c.x - hw, c.y + hw)]
	var opens := []
	for f in 3:
		opens.append([hw - 0.55, hw + 0.55, FY[f], FY[f] + 2.2])
		if f > 0:
			floor_l(R(35.3, c.y - 0.6, c.x - hw + 0.1, c.y + 0.6), FY[f] + 0.004, "plain", 0x9a9a98)
		var dirn := onw(Vector2(c.x - hw, c.y + hw), Vector2(c.x - hw, c.y - hw), hw, FY[f], Vector2(30, c.y))
		K.box(dirn, Vector3(-0.4, 2.3, 0), Vector3(0.4, 2.5, 0.02), 0x2a2d30)
		K.text(dirn, Vector3(0, 2.4, 0.021), "%d" % (f + 1), 0.08)
	wl(corners[3], corners[0], 0.0, top, 0xc4c8cc, opens)
	for e in [[corners[0], corners[1]], [corners[1], corners[2]], [corners[2], corners[3]]]:
		wl(e[0], e[1], 0.0, top, 0xc4c8cc, [Kit.opening(hw, 1.8, 0.6, top - 1.2)], true)
		K.window(onw(e[0], e[1], hw, 0.0, c), 1.8, {"sill": 0.6, "h": top - 1.2, "mullions": 0, "frame": Kit.MULLION_LIGHT, "ledge": false})
	var node := Node3D.new()
	node.name = "Lift_SC%d" % i
	node.set_script(ELEVATOR)
	var w := W(c)
	node.transform = Transform3D(FR.basis, Vector3(w.x, 0.0, w.y))
	node.set("stops", PackedFloat32Array(FY))
	node.set("names", PackedStringArray(["1", "2", "3"]))
	node.set("door_x", -hw)
	node.add_to_group("lift", true)
	var car := AnimatableBody3D.new()
	car.name = "Car"
	car.collision_layer = LAYER
	car.collision_mask = 0
	node.add_child(car)
	var ck := PropKit.new()
	var h := hw - 0.1
	ck.add_aabb(Vector3(-h, -0.12, -h), Vector3(h, 0.006, h), 0x6a6660)
	ck.add_aabb(Vector3(h - 0.05, 0.0, -h), Vector3(h, 2.5, h), 0xc8c4bc)
	ck.add_aabb(Vector3(-h, 0.0, -h), Vector3(h, 2.5, -h + 0.05), 0xc8c4bc)
	ck.add_aabb(Vector3(-h, 0.0, h - 0.05), Vector3(h, 2.5, h), 0xc8c4bc)
	ck.add_aabb(Vector3(-h, 2.5, -h), Vector3(h, 2.56, h), 0xd8d4cc)
	ck.add_aabb(Vector3(-0.35, 2.47, -0.35), Vector3(0.35, 2.5, 0.35), 0xffffff, 1.9)
	ck.add_aabb(Vector3(-h + 0.1, 1.0, h - 0.07), Vector3(-h + 0.4, 1.5, h - 0.05), 0x2a2d30)
	var cm := MeshInstance3D.new()
	cm.name = "Mesh"
	cm.mesh = ck.mesh(Kit.material())
	cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	car.add_child(cm)
	for bx in [[Vector3(0, -0.06, 0), Vector3(h, 0.06, h)], [Vector3(h - 0.025, 1.25, 0), Vector3(0.025, 1.25, h)],
			[Vector3(0, 1.25, -h + 0.025), Vector3(h, 1.25, 0.025)], [Vector3(0, 1.25, h - 0.025), Vector3(h, 1.25, 0.025)],
			[Vector3(0, 2.53, 0), Vector3(h, 0.03, h)]]:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = bx[1] * 2.0
		cs.shape = sh
		cs.position = bx[0]
		car.add_child(cs)
	for f in 3:
		var d := StaticBody3D.new()
		d.name = "Door%d" % f
		d.collision_layer = LAYER
		d.collision_mask = 0
		d.position = Vector3(-hw + 0.04, FY[f], 0.0)
		var dk := PropKit.new()
		dk.add_aabb(Vector3(-0.03, 0.0, -0.55), Vector3(0.03, 2.2, 0.55), 0x9ea3a6)
		dk.add_aabb(Vector3(-0.035, 0.0, -0.005), Vector3(0.035, 2.2, 0.005), 0x6e7376)
		var dm := MeshInstance3D.new()
		dm.name = "Mesh"
		dm.mesh = dk.mesh(Kit.material())
		dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.add_child(dm)
		var dcs := CollisionShape3D.new()
		dcs.name = "Shape"
		var dsh := BoxShape3D.new()
		dsh.size = Vector3(0.06, 2.2, 1.1)
		dcs.shape = dsh
		dcs.position = Vector3(0, 1.1, 0)
		d.add_child(dcs)
		node.add_child(d)
	nodes.append(node)
	_zone(R(c.x - hw - 0.2, c.y - hw, c.x + hw, c.y + hw), -0.5, top, "Student Center atrium elevator %d of 2, floors 1 to 3 (the plans draw an oval glass pair here: place approximate; built square and plain)." % (i + 1), true)


# --- the Euclid Avenue entrance: an Innerlink access point (R1, S1), walked in -------------------------------------

func _euclid() -> void:
	var y := 0.0
	var a0 := 28.6
	var a1 := 31.4
	var am := 30.0
	# The modelled shell's outer wall along +b from the vestibule (models/student-center.glb, as build_world places it).
	var wb := 64.6
	var tris := _shell()
	var far := W(Vector2(am, 90.0))
	var dir := -V
	var best := INF
	for i in range(0, tris.size(), 3):
		var h = Geometry3D.ray_intersects_triangle(Vector3(far.x, 1.0, far.y), Vector3(dir.x, 0, dir.y), tris[i], tris[i + 1], tris[i + 2])
		if h != null:
			var d := Vector2(h.x, h.z).distance_to(far)
			if d < best:
				best = d
				wb = L(Vector2(h.x, h.z)).y
	print("  Euclid entrance: shell wall at b = %.2f" % wb)
	var vb0 := 58.4
	floor_l(R(a0, vb0, a1, wb), y + 0.006, "rubber", Kit.RUBBER_FLOOR)
	ceil_l(R(a0, vb0, a1, wb), 3.0, "plain")
	wl(Vector2(a0, vb0), Vector2(a0, wb), y, 3.0, C_WALL)
	wl(Vector2(a1, vb0), Vector2(a1, wb), y, 3.0, C_WALL)
	for bb in [vb0 + 0.1, wb - 0.3]:
		for s: float in [-1.0, 1.0]:
			var p := Vector2(am + s * 1.3, bb)
			K.box(xf(p.x, p.y, y, Vector2(-s, 0)), Vector3(-0.45, 0, -0.02), Vector3(0.45, 2.3, 0.02), 0x88a0aa)    # leaves open flat to the sides
	K.box(FR, Vector3(am - 0.3, 2.97, (vb0 + wb) / 2.0 - 0.3), Vector3(am + 0.3, 2.99, (vb0 + wb) / 2.0 + 0.3), 0xfff6e8, 1.0, 1.6)
	K.exit_sign(xf(am, vb0 + 0.05, y, Vector2(0, -1)), {"y": 2.6, "hang": true, "to": 3.0 - y})
	K.wall_sign(xf(am, vb0 - 1.2, y, Vector2(0, -1)), ["Innerlink: floor 2, by the elevators", "Open 6 am to midnight"], {"y": 2.45, "w": 2.2, "hang": true, "to": SOUTH_CEIL - y})
	# The apron outside (interior collision at street level).
	var ap := R(a0 - 1.0, wb, a1 + 1.0, wb + 3.0)
	var ww := WP(ap)
	K.faces.append_array(PackedVector3Array([Vector3(ww[0].x, 0.0, ww[0].y), Vector3(ww[1].x, 0.0, ww[1].y), Vector3(ww[2].x, 0.0, ww[2].y),
		Vector3(ww[0].x, 0.0, ww[0].y), Vector3(ww[2].x, 0.0, ww[2].y), Vector3(ww[3].x, 0.0, ww[3].y)]))
	var near := WP(R(a0, wb - 4.0, a1, wb + 0.9))
	var farb := WP(R(a0 - 1.0, wb + 1.3, a1 + 1.0, wb + 2.8))
	_zone(R(a0, vb0, a1, wb + 0.9), -0.5, 3.5, "Student Center, Euclid Avenue entrance: one of the Innerlink's three access points (R1, S1: verified). Its place on the south curve: from SC-P4 (approximate). The door follows the Innerlink's hours (6 am to midnight, data/hours.json); the vestibule's look: house style.", true)
	var at := W(Vector2(am, wb + 1.6))
	var wp := W(Vector2(am, wb))
	var ax := V * 1.6
	entrances.append({"name": "Student Center, Euclid Avenue entrance", "near": near, "far": farb, "hours": "innerlink",
		"at": Vector3(at.x, 0.05, at.y), "portal": Vector4(wp.x, wp.y, ax.x, ax.y), "portal_y": Vector3(0.0, 2.6, 1.4)})


func _shell() -> PackedVector3Array:
	var tris := PackedVector3Array()
	var top: Node = load("res://models/student-center.glb").instantiate()
	_collect(top, Transform3D(), tris)
	top.free()
	return tris


static func _collect(n: Node, xf: Transform3D, out: PackedVector3Array) -> void:
	var here := xf
	if n is Node3D:
		here = xf * n.transform
	if n is MeshInstance3D and n.mesh:
		for si in n.mesh.get_surface_count():
			var a: Array = n.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var idx = a[Mesh.ARRAY_INDEX]
			if idx != null and idx.size() > 0:
				for i in idx:
					out.append(here * v[i])
			else:
				for p in v:
					out.append(here * p)
	for c in n.get_children():
		_collect(c, here, out)


# --- loose things (sc_physics.gd) and saving ------------------------------------------------------------------------

func _loose_body(kind: String, p: Vector2, i: int) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.name = "Loose%d" % i
	body.collision_layer = LOOSE_LAYER
	body.collision_mask = LAYER | LOOSE_LAYER
	body.freeze = true                       # sc_physics.gd wakes them when the player is near
	body.can_sleep = true
	body.linear_damp = 0.1
	body.angular_damp = 0.3
	var w := W(p)
	var pk := PropKit.new()
	var shapes := []
	if kind == "bin":                        # house style round bin, about 5 kg
		body.mass = 5.0
		pk.add_cyl(Vector3(0, 0, 0), Vector3(0, 0.62, 0), 0.18, 0.2, 0x5a5c5e, 12)
		pk.add_cyl(Vector3(0, 0.62, 0), Vector3(0, 0.66, 0), 0.205, 0.205, 0x2a2a2a, 12)
		var cy := CylinderShape3D.new()
		cy.radius = 0.2
		cy.height = 0.66
		shapes.append([cy, Vector3(0, 0.33, 0)])
		body.position = Vector3(w.x, 0.01, w.y)
	else:                                    # a lime cafe chair (SC-F5), about 6 kg
		body.mass = 6.0
		for x in [-0.19, 0.19]:
			for z in [-0.18, 0.18]:
				pk.add_aabb(Vector3(x - 0.015, 0, z - 0.015), Vector3(x + 0.015, 0.45, z + 0.015), 0x3a3c3e)
		pk.add_aabb(Vector3(-0.22, 0.45, -0.21), Vector3(0.22, 0.49, 0.21), Kit.LOUNGE_GREEN)
		pk.add_aabb(Vector3(-0.21, 0.55, -0.24), Vector3(0.21, 0.86, -0.2), Kit.LOUNGE_GREEN)
		var seat := BoxShape3D.new()
		seat.size = Vector3(0.44, 0.49, 0.42)
		shapes.append([seat, Vector3(0, 0.245, 0)])
		var back := BoxShape3D.new()
		back.size = Vector3(0.42, 0.33, 0.05)
		shapes.append([back, Vector3(0, 0.7, -0.22)])
		body.transform = Transform3D(Basis(Vector3.UP, 0.4 * i), Vector3(w.x, 0.01, w.y))
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = pk.mesh(Kit.material())
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	for s in shapes:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.position = s[1]
		body.add_child(cs)
	var pm := PhysicsMaterial.new()
	pm.friction = 0.6
	pm.bounce = 0.1
	body.physics_material_override = pm
	return body


func _save() -> Dictionary:
	var root := Node3D.new()
	root.name = ID
	root.visible = false
	K.attach(root)
	var loose_names := []
	for i in loose.size():
		var b := _loose_body(loose[i][0], loose[i][1], i)
		nodes.append(b)
		loose_names.append(String(b.name))
	for n in nodes:
		root.add_child(n)
		Kit._own(n, root)
		n.owner = root
	root.set_meta("zones", zones)
	root.set_meta("entrances", entrances)
	root.set_meta("doors", [])
	root.set_meta("rooms", rooms)
	root.set_meta("hours_key", "student_center")
	root.set_meta("dining", dining)
	root.set_meta("loose", loose_names)
	root.set_meta("join", {"chunk": "in_SC", "y0": FY[1] - 0.05, "y1": CEIL[1] + 0.1, "tol": 0.05, "segs": _join_segs})
	var ps := PackedScene.new()
	ps.pack(root)
	var path := "res://world/chunks/%s.scn" % ID
	ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
	var c := W(_centroid(foot))
	var r := 0.0
	for p in foot:
		r = maxf(r, W(p).distance_to(c))
	print("  %s: %d tris (%d multimesh kinds), %d collision faces, %d zones, %d rooms, %d dining, %d loose, %d labels, %.1f KB" % [ID, K.tris(), K.multi.size(),
		K.faces.size() / 3, zones.size(), rooms.size(), dining.size(), loose.size(), K.labels.size(), FileAccess.get_file_as_bytes(path).size() / 1024.0])
	root.free()
	return {"id": ID, "path": path, "kind": "interior", "cx": c.x, "cz": c.y, "r": r + 40.0, "top": ROOF}
