extends SceneTree
## Michael Schwartz Library (Rhodes Tower podium, floors 1 to 4) as one interior chunk, in_LB_MSL.
##   godot --headless --path . --script res://tools/interiors/library.gd
## Writes world/chunks/in_LB_MSL.scn and world/manifest_parts/library.json. Sources: research/library-garages-2026-12-03.md
## (L1..L11). What is on each floor comes from the library's own floor pages and plans (verified, viewed 3 Dec 2026);
## where each thing sits is read off the unscaled plans and fitted round the modelled core (approximate); the look
## follows the library's photos (L6/L7 c. 2013; L8 the group study center and L9 a group project room, undated) or the
## house kit (placed by rule). Floor 4 is closed for construction July to December 2026 (L2): the elevator stops at 1
## to 3 and the stair door on 4 opens onto a hoarding.
## The floors are filled the way the plans draw them (stacks, carrels, labs, glass study rooms, desks, lounges), with
## square columns on a 9 m grid and downstand beams between them (L8 shows both), so no floor reads as one open hall.
## Floor 2 opens east through a library-hours door into a passage that joins Berkman Hall's floor 2 Innerlink corridor
## (the Berkman side is in tools/build_interiors.gd).
## Parts: F1..F4 (scripts/features/library.gd shows only the floor the player is on), Core (stair, lift shaft).
## Labels (verified / approximate / no reference / placed by rule) go in the zone text.

const Parts := preload("res://tools/interiors/lg_parts.gd")
const Kit := preload("res://tools/interiors/kit.gd")
const PropKit := preload("res://tools/outdoor/prop_kit.gd")

const ORIGIN := Vector2(-27.0, -76.45)     # Rhodes Tower centre (OSM outline 353119402, local frame)
const ANGLE := 0.14395
const LV := [0.0, 4.6, 8.6, 12.6, 16.6]    # floor 1..4 and the roof slab (podium model storeys)
# Local footprint (u east along the podium, v south; from the OSM outline, simplified to rects inside it).
const MAIN := [-61.2, -25.4, 41.7, 25.4]
const INSET_1 := 1.6                       # floor 1 sits behind the glass line of the podium model
const INSET := 0.35
const CORE := [-4.2, -1.4, 4.0, 6.4]       # tower core: the elevators on its west face
const LIFT := [-4.2, -1.2, -1.6, 1.4]
const RT_LIFT_TOP := 0.2                    # see _core(): the floor 1 core faces with the Rhodes Tower doorways stop 0.2 m up floor 2
const LIFT_B := [-4.2, 1.8, -1.6, 4.4]     # the second car, drawn shut (tower floors above 4 are not modelled)
const STAIR := [13.0, -1.0, 17.6, 7.0]     # the library stair, ~18 m east of the elevators (plans)
const DOOR := Vector2(6.5, 25.4 - INSET_1)  # the library entrance from the south plaza (plan, approximate)
# The floor 2 Innerlink doorway in the east partition and the passage east to Berkman Hall's west wall (local x ~60.3,
# OSM: the two outlines share that wall). Its far end overlaps the Berkman corridor tools/build_interiors.gd adds.
const IL_Z := 23.2
const IL_END := 60.0
const IL_HALF := 1.5

# Column grid (L8: square columns and a coffered ceiling in the group study center; the grid itself placed by rule).
const COL_X := [-52.0, -43.0, -34.0, -25.0, -16.0, -7.0, 2.0, 11.0, 20.0, 29.0, 38.0]
const COL_Z := [-17.0, -8.5, 0.0, 8.5, 17.0]
const COL_HALF := 0.3

const CARPET_F1 := 0x8a8478                # L8: grey-taupe carpet tile round the group study center
const CARPET_LIB := 0x9a8f7a               # L7: beige carpet (photo c. 2013)
const WALL_YG := 0xc8c88a                  # L7/L8: yellow-green walls
const WOOD := 0xc9a978                     # L7: light wood tables
const CHERRY := 0x9a5530                   # L9: the group project room's cherry oval table
const CHAIR_WOOD := 0x9a6a3c
const SEATS := {"m": 0x6a1e2a, "o": 0x6b6a2a, "b": 0x2a3a5a, "y": 0xb8a850}   # L6/L7 maroon, olive, dark blue; L9 yellow check
const OPEN_FLOORS := false               # floor zones: draw the outdoors through the windows (costly: see docs/parts/library.md)
const LBL_RANGE := 12.0                  # range-end and door labels are drawn only within this distance (draw calls)

const LC_A_F := ["A", "AC", "AE", "AG", "AI", "AM", "AN", "AP", "AS", "AY", "AZ", "B", "BC", "BD", "BF", "BH", "BJ", "BL",
	"BM", "BP", "BQ", "BR", "BS", "BT", "BV", "BX", "C", "CB", "CC", "CD", "CE", "CJ", "CN", "CR", "CS", "CT", "D", "DA", "DAW",
	"DB", "DC", "DD", "DE", "DF", "DG", "DH", "DJ", "DJK", "DK", "DL", "DP", "DQ", "DR", "DS", "DT", "DU", "DX", "E", "F"]
const LC_G_HD := ["G", "GA", "GB", "GC", "GE", "GF", "GN", "GR", "GT", "GV", "H", "HA", "HB", "HC", "HD"]
const LC_M_N := ["M", "ML", "MT", "N", "NA", "NB", "NC", "ND", "NE", "NK", "NX", "XX oversize"]

var P
var homework := 0
var shelves := 0
var _rt_baked: Array = []   # the joins file's RT spans this bake left open (chunk meta "doorways_baked")
var _keep: Array = []        # Rect2 (local) per floor where no column stands (rooms, lounges, desks)


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	P = Parts.new(ORIGIN, ANGLE)
	for f in 3:
		P.begin("F%d" % (f + 1))
		_floor(f)
	P.begin("F4")
	_floor4()
	P.begin("Core")
	_core()
	P.begin("F1")
	_entrance()
	_report()
	var entry: Dictionary = P.save("in_LB_MSL", "res://world/chunks/in_LB_MSL.scn",
		{"lg_kind": "library", "levels": LV.slice(0, 4), "hours_key": "library", "building": "Michael Schwartz Library", "shell_box": _hide_box(), "doorways_baked": {"RT": _rt_baked}})
	var f := FileAccess.open("res://world/manifest_parts/library.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"about": "Michael Schwartz Library floors 1 to 4 (tools/interiors/library.gd)", "chunks": [entry]}, "\t"))
	f.close()
	print("library: %d shelf units, %d homework seats, %d ms" % [shelves, homework, Time.get_ticks_msec() - t0])
	quit()


func _report() -> void:
	for name in P.order:
		var kit = P.parts[name]
		var line := "  %s: kit %d tris, %d labels" % [name, (kit.k.v.size() + kit.g.v.size()) / 3, kit.labels.size()]
		var all: int = kit.tris()
		for m in kit.multi:
			var mesh: ArrayMesh = kit.multi[m][0]
			var n := 0
			for s in mesh.get_surface_count():
				n += mesh.surface_get_array_len(s) / 3
			line += ", %s %d x %d" % [m, kit.multi[m][1].size(), n]
		print(line + "  => %d tris in all" % all)


## While the player is inside, scripts/features/library.gd discards the podium and tower models (their solid
## storeys and the tower's structure would show through the floors as grey slabs) inside this box, through the
## street-door portal (look_portal_c): centre, half-length axis, y range and half width. The roof slab stays.
func _hide_box() -> Dictionary:
	var c: Vector2 = P.w2(Vector2(-0.25, 1.2))
	var ax: Vector2 = P.w2(Vector2(-0.25 + 61.6, 1.2)) - c
	return {"portal": Vector4(c.x, c.y, ax.x, ax.y), "portal_y": Vector3(0.25, LV[4] - 0.2, 31.0)}


# --- the floor plate ------------------------------------------------------------------------------------------------

func _ins(f: int) -> float:
	return INSET_1 if f == 0 else INSET


## The floor's rect (local x0, z0, x1, z1): the main block inside the outer wall; the east wing is staff space.
func _plate(f: int) -> Array:
	var i := _ins(f)
	return [MAIN[0] + i, MAIN[1] + i, MAIN[2], MAIN[3] - i]


## The plate less the core and the stair, as hole-free rects.
func _pieces(f: int) -> Array:
	var r := _plate(f)
	var za: float = CORE[1]
	var zb: float = STAIR[3]
	return [Parts.rect(r[0], r[1], r[2], za), Parts.rect(r[0], zb, r[2], r[3]),
		Parts.rect(r[0], za, CORE[0], zb), Parts.rect(CORE[2], za, STAIR[0], zb), Parts.rect(STAIR[2], za, r[2], zb),
		Parts.rect(CORE[0], CORE[3], CORE[2], zb), Parts.rect(STAIR[0], za, STAIR[2], STAIR[1])]


func _floor(f: int) -> void:
	var y: float = LV[f]
	var yc: float = LV[f + 1] - 0.6
	var r := _plate(f)
	_keep = [Rect2(-12.6, -1.6, 8.6, 8.2), Rect2(4.0, -1.6, 9.0, 11.2)]     # the lift lobby, the stair approach
	if f == 0:
		_keep.append(Rect2(-2.6, 6.4, 4.8, 3.2))     # the approach to the Rhodes Tower doorway in the core's south wall
	for pc in _pieces(f):
		P.K.flooring(pc, y, "carpet", [CARPET_F1, 0x8a8478, CARPET_LIB][f])
		P.K.ceiling(pc, yc, "lay_in_led")
	# Outer walls with windows: floor 1 floor-to-ceiling dark-framed glass (L6), above a ribbon of windows.
	var doors_s := [[DOOR.x - r[0] - 1.1, DOOR.x - r[0] + 1.1]] if f == 0 else []
	_outer(Vector2(r[0], r[3]), Vector2(r[2], r[3]), f, doors_s)
	_outer(Vector2(r[0], r[1]), Vector2(r[2], r[1]), f)
	_outer(Vector2(r[0], r[1]), Vector2(r[0], r[3]), f)
	# The east wing (staff offices and processing): a partition with shut staff doors, where the plans leave wall.
	var pa := Vector2(r[2], r[1])
	var pb := Vector2(r[2], r[3])
	var staff_z: Array = [[3.0], [-15.0, 0.0], [-14.0, 3.0]][f]
	var staff_n: Array = [["RT 122D"], ["RT 211", "RT 214"], ["RT 322", "RT 326"]][f]
	var ops := []
	for z: float in staff_z:
		ops.append(Kit.opening(z - r[1], 0.91, y, 2.13))
	if f == 1:
		ops.append(Kit.opening(IL_Z - r[1], 1.8, y, 2.3))
	P.K.wall(pa, pb, y, LV[f + 1], Kit.WALL_PAINT, ops)
	P.K.wall_finish(pa, pb, y, Vector2(0, 0), {"skip": ops.map(func(o): return [o[0] - 0.1, o[1] + 0.1])})
	for k in staff_z.size():
		var at := Kit.on_wall(pa, pb, staff_z[k] - r[1], y, Vector2(0, 0))
		_vis(P.K.door(at, {"number": staff_n[k] + " · Staff only", "open": 0}))
	P.zone(Parts.rect(r[0], r[1], r[2], r[3]), y - 0.5, LV[f + 1] - 0.3, _floor_text(f), OPEN_FLOORS, {"shell": true, "floor": f + 1})
	match f:
		0: _f1(y)
		1: _f2(y)
		2: _f3(y)
	if f > 0:
		_restrooms(y, ["", "floor 2: restrooms west of the elevators (plan, L4: verified)", "floor 3: restrooms west of the elevators (plan, L5: verified)"][f])
	_fixtures(f)
	_structure(f)


func _floor_text(f: int) -> String:
	var what := [
		"floor 1 ('Connect on 1'): Library Help Desk, Learning Commons computers and help desk, the LCLC lab, print stations, quick look-up terminals, the Library Connection Lounge (two, with colourful carpet squares), group study rooms RT 100A to 100E, group project rooms RT 105A to 105E, group study cubicles, the Writing Center, Textbook Center, RT 102, Assistive Technology RT 103, quiet study, staff offices 110A to G and 122A to C",
		"floor 2 ('Concentrate on 2', quiet): books A to F (general works, philosophy, psychology, religion, history) and G to HD (geography, anthropology, recreation, business and economics), individual quiet study with carrels along the north side and two carrel islands, locked individual carrels, large tables, Math Emporium RT 230 and its quiet lounge, Center for eLearning RT 201 and RT 203, restrooms west of the elevators",
		"floor 3 ('Create & Collaborate on 3'): Archives RT 310, microforms, books M to N and XX (music scores and books, fine arts, oversize), video conference rooms RT 305 I, F, E and B, Presentation Practice RT 304, Writers' Lab RT 302, Special Collections RT 321, Collections and Resource Management RT 324, Viewing Room RT 325, Quiet Reflection RT 331, curriculum materials and juvenile books, CDs, DVDs and videos, quiet study zones with carrels, large tables and whiteboards. Sources disagree: the library's spaces page calls floor 3 group study while its floor 3 plan marks quiet study zones; both are kept"]
	return "Michael Schwartz Library (Rhodes Tower), %s. What is on this floor: verified (library floor pages and plans, L3 to L5, viewed again 3 Dec 2026). Where each space sits: approximate (read off the unscaled plans and fitted round the modelled elevators and stair). Columns and ceiling beams: their look from the group study center photo (L8), their 9 m grid placed by rule. Floor heights: approximate (the podium model). Furniture, carpet and walls: library photos (L6 to L9) where they show it, else placed by rule. Open on the library's hours (L1)." % what[f]


## An outer wall a->b on floor f with windows in 3 m bays; skip: [[t0, t1]] spans with no window (doors).
func _outer(a: Vector2, b: Vector2, f: int, skip := []) -> void:
	var y: float = LV[f]
	var L := a.distance_to(b)
	var n := maxi(1, int(L / 3.0))
	var bay := L / n
	var sill := 0.12 if f == 0 else 0.85
	var h := (LV[1] - 0.6 - 0.12 - 0.15) if f == 0 else 1.9
	var ops := []
	var wins := []
	for i in n:
		var t := (i + 0.5) * bay
		var w := bay - (0.25 if f == 0 else 0.6)
		var hit := false
		for s in skip:
			if t + w / 2.0 > s[0] - 0.2 and t - w / 2.0 < s[1] + 0.2:
				hit = true
		if hit:
			continue
		ops.append(Kit.opening(t, w, y + sill, h))
		wins.append([t, w])
	for s in skip:
		ops.append([s[0], s[1], y, y + 2.45])
	P.K.wall(a, b, y, LV[f + 1], Kit.WALL_PAINT, ops)
	for wv in wins:
		P.K.window(Kit.on_wall(a, b, wv[0], y, Vector2(0, 0)), wv[1], {"sill": sill, "h": h, "mullions": 1 if f == 0 else 2,
			"transom": 2.3 if f == 0 else 0.0, "ledge": f != 0})
	if f != 0:
		P.K.wall_finish(a, b, y, Vector2(0, 0), {"skip": skip})


## Square columns on the grid (skipping rooms, desks, lounges, the lift lobby and the stair approach) and downstand
## beams along the grid lines under the lay-in ceiling (L8: a coffered ceiling between deep beams).
func _structure(f: int) -> void:
	var y: float = LV[f]
	var yc: float = LV[f + 1] - 0.6
	var r := _plate(f)
	var n := 0
	for x: float in COL_X:
		for z: float in COL_Z:
			var p := Vector2(x, z)
			if _in_core(p, 0.6) or _in_keep(p, 0.4) or x > r[2] - 1.0:
				continue
			P.box(Vector3(x - COL_HALF, y, z - COL_HALF), Vector3(x + COL_HALF, yc, z + COL_HALF), 0xe4e0d4, true)
			P.box(Vector3(x - COL_HALF - 0.01, y, z - COL_HALF - 0.01), Vector3(x + COL_HALF + 0.01, y + 0.1, z + COL_HALF + 0.01), Kit.BASE_RUBBER)
			n += 1
	var bw := 0.22
	var bd := 0.42
	for x: float in COL_X:
		for seg in _cut_span(r[1], r[3], x, true):
			P.box(Vector3(x - bw, yc - bd, seg[0]), Vector3(x + bw, yc - 0.002, seg[1]), 0xeeece6)
	for z: float in COL_Z:
		for seg in _cut_span(r[0], r[2], z, false):
			P.box(Vector3(seg[0], yc - bd, z - bw), Vector3(seg[1], yc - 0.002, z + bw), 0xeeece6)


## The span a..b along a beam line at `at` (x line if along_z), less the core and the stair.
func _cut_span(a: float, b: float, at: float, along_z: bool) -> Array:
	var out := [[a, b]]
	for c in [CORE, STAIR]:
		var lo: float = c[0] if along_z else c[1]
		var hi: float = c[2] if along_z else c[3]
		var s0: float = c[1] if along_z else c[0]
		var s1: float = c[3] if along_z else c[2]
		if at < lo - 0.3 or at > hi + 0.3:
			continue
		var nxt := []
		for sp in out:
			if s1 <= sp[0] or s0 >= sp[1]:
				nxt.append(sp)
				continue
			if s0 > sp[0]:
				nxt.append([sp[0], s0])
			if s1 < sp[1]:
				nxt.append([s1, sp[1]])
		out = nxt
	return out


func _in_core(p: Vector2, m: float) -> bool:
	for c in [CORE, STAIR]:
		if p.x > c[0] - m and p.x < c[2] + m and p.y > c[1] - m and p.y < c[3] + m:
			return true
	return false


func _in_keep(p: Vector2, m: float) -> bool:
	for k: Rect2 in _keep:
		if k.grow(m).has_point(p):
			return true
	return false


## Whether a local rect hits the core, the stair or a column of the grid.
func _rect_hit(rc: Rect2) -> bool:
	if _in_core(rc.get_center(), 0.0) or rc.intersects(Rect2(CORE[0], CORE[1], CORE[2] - CORE[0], CORE[3] - CORE[1])) \
			or rc.intersects(Rect2(STAIR[0], STAIR[1], STAIR[2] - STAIR[0], STAIR[3] - STAIR[1])):
		return true
	for x: float in COL_X:
		for z: float in COL_Z:
			if rc.intersects(Rect2(x - COL_HALF, z - COL_HALF, COL_HALF * 2.0, COL_HALF * 2.0)):
				return true
	return false


# --- floor 1 ("Connect on 1", L3 plan) --------------------------------------------------------------------------------

func _f1(y: float) -> void:
	var r := _plate(0)
	var N: float = r[1]
	var S: float = r[3]
	var W: float = r[0]
	# North-west: the Writing Center.
	_room(Parts.rect(W, N, W + 8.6, N + 6.8), y, "s", 4.3, "Writing Center", "office", 8, "band", "tables",
		"Writing Center spaces, floor 1 north-west: that they are here verified (floor 1 plan, L3); size and look approximate.")
	# Learning Commons computers (a grid of about 40 on the plan, west side) and its help desk; print stations.
	_computer_rows(Vector2(-50.8, -15.5), 8, 4, y, 3.0)
	_keep.append(Rect2(-51.0, -16.5, 13.0, 22.0))
	_counter(Vector2(-33.0, -4.0), 4.4, 0.7, y, "Learning Commons Help Desk")
	_keep.append(Rect2(-35.7, -5.2, 5.4, 2.6))
	for i in 2:
		_print_station(Vector2(-33.0 + i * 1.3, 3.5), y)
	_keep.append(Rect2(-33.6, 3.0, 2.4, 1.0))
	_homework(Parts.rect(-31.0, -13.0, -12.5, 6.5), y, "floor 1 study tables by the Learning Commons, placed by rule")
	P.zone(Parts.rect(-52.0, -17.0, -36.0, 6.0), y - 0.5, y + 4.0, "Learning Commons computers (about 40 single computers on the floor 1 plan, L3; 64 here) and the LC Help Desk: verified that they are here; the rows and the desk: placed by rule.", OPEN_FLOORS)
	# The quiet study zone along the west wall: carrels facing the glass.
	_carrel_row(Vector2(W + 0.75, -15.0), 22, Vector2(0, 1.05), PI / 2.0, y)
	P.zone(Parts.rect(W, -16.0, W + 3.0, 8.5), y - 0.5, y + 4.0, "Quiet study zone along the west wall (floor 1 plan, L3: verified that it is here); the carrels placed by rule.", OPEN_FLOORS)
	# South-west: the LCLC lab (Library Computers @ the Learning Commons), a glass-fronted room.
	_room(Parts.rect(W, 16.0, -38.0, S), y, "n", 18.0, "LCLC lab", "computers", 40, "full", "computers",
		"Library Computers @ the Learning Commons (LCLC) lab, floor 1 south-west: that it is here verified (floor 1 plan, L3); its size, the glass front and the desks approximate.")
	# North: staff offices 122A to C, the group study center RT 100A to 100E (L8: glass fronts with a frosted band,
	# yellow-green walls, colourful carpet squares in front), the Connection Lounge, the Textbook Center.
	for i in 3:
		var x0 := -37.6 + i * 2.8
		_room(Parts.rect(x0, N, x0 + 2.8, N + 6.5), y, "s", 1.4, "RT 122%s" % "ABC"[i], "staff", 0, "solid", "office",
			"Staff office RT 122%s (floor 1 plan, L3: verified that 122A to C are here); size approximate. Staff only." % "ABC"[i])
	for i in 5:
		var x0 := -29.0 + i * 3.6
		var big: bool = i in [1, 2, 4]
		_room(Parts.rect(x0, N, x0 + 3.6, N + 6.0), y, "s", 1.8, "RT 100%s" % "ABCDE"[i], "study", 8 if big else 6, "full", "group",
			"Group study room RT 100%s, the library's group study center: the rooms 100A to 100E verified (floor 1 plan, L3; the center's page, L10: 3 to %d people, a white board, work tables and task chairs); the glass front with a frosted band, the yellow-green walls and the carpet squares in front from its photo (L8); sizes and the straight front (the photo shows it curved) approximate. Library homework counts here." % ["ABCDE"[i], 8 if big else 6])
	_carpet_squares(-29.0, N + 6.0, -11.0, N + 9.0, y)
	_keep.append(Rect2(-29.0, N + 6.0, 18.0, 3.0))
	var gs := Transform3D(Basis(), Vector3(-20.0, y, N + 7.6))
	P.K.wall_sign(gs, ["Group Study Center · RT 100A-E"], {"y": 2.75, "hang": true, "w": 2.4, "to": _to_ceil(y)})
	var lz := Parts.rect(-10.6, N, -3.2, N + 8.8)
	_carpet_squares(-10.6, N, -3.2, N + 8.8, y)
	_cafe_tables(-10.6, N + 0.8, -3.2, N + 8.8, y)
	_keep.append(Rect2(-10.6, N, 7.4, 8.8))
	P.zone(lz, y - 0.5, y + 4.0, "Library Connection Lounge, north (floor 1 plan, L3: verified that it is here, with colourful carpet squares); round tables, wood chairs with maroon and olive seats from the library's photos (c. 2013, L6); the layout placed by rule.", OPEN_FLOORS)
	_room(Parts.rect(-2.6, N, 5.0, N + 5.6), y, "s", 3.8, "Textbook Center", "office", 4, "band", "shelves",
		"Textbook Center (floor 1 plan, L3: verified that it is here, north middle); size, shelving and look approximate.")
	# The Library Help Desk (north middle), course reserves shelving behind it, print stations.
	_counter(Vector2(1.2, -13.2), 8.0, 0.8, y, "Library Help Desk")
	for x in [-1.0, 3.4]:
		_multi("computer", Vector3(x, y + 0.36, -13.2), PI)
	_ranges(-2.6, -16.2, 5.0, -15.6, y, 7, "x", [], 1.0, ["Course Reserves"])
	_keep.append(Rect2(-3.4, -17.2, 9.2, 4.9))
	P.zone(Parts.rect(-3.4, -17.2, 6.0, -11.5), y - 0.5, y + 4.0, "Library Help Desk, the library's primary service point (floor 1 plan and page, L3: verified that it is here); course reserves behind it (L3 lists Course Reserves); the counter's form and look placed by rule.", OPEN_FLOORS)
	for i in 3:
		_print_station(Vector2(-8.0 + i * 1.3, -12.4), y)
	var ps := Kit.on_wall(Vector2(-9, -12.4), Vector2(-3, -12.4), 3.0, y, Vector2(-5, 0))
	P.K.wall_sign(ps * Transform3D(Basis(), Vector3(0, 0, -0.04)), ["Print stations"], {"y": 2.3, "hang": true, "w": 1.3, "to": _to_ceil(y)})
	_keep.append(Rect2(-9.0, -13.2, 5.6, 1.6))
	# RT 102 (staff office) and RT 103 Assistive Technology Learning Center.
	_room(Parts.rect(6.0, N, 10.0, N + 5.6), y, "s", 2.0, "RT 102", "staff", 0, "solid", "office",
		"RT 102, staff office (floor 1 plan, L3: verified); size approximate.")
	_room(Parts.rect(10.0, N, 20.4, N + 5.6), y, "s", 5.2, "RT 103", "computers", 8, "band", "computers",
		"RT 103 Assistive Technology Learning Center (floor 1 plan and page, L3: verified); size and desks approximate.")
	# North-east: Tech-Enhanced Group Project Rooms RT 105A to 105E (L11: five rooms on the first floor's east end, a
	# 42 inch screen each, 2 to 4 people; L9 photo: a cherry oval table, black task chairs, a wall screen).
	for i in 5:
		var x0 := 21.0 + i * 4.14
		_room(Parts.rect(x0, N, x0 + 4.14, N + 5.4), y, "s", 2.07, "RT 105%s" % "ABCDE"[i], "study", 4, "full", "project",
			"Tech-Enhanced Group Project Room RT 105%s: five rooms at the first floor's east end with a 42 inch screen each, for 2 to 4 (the library's page, L11, and the plan's 'group project rooms', L3: verified); the cherry oval table, task chairs and wall screen from the room's photo (L9); size and glass front approximate. Library homework counts here." % "ABCDE"[i])
	# Group study cubicles (east wall) and the group study zone (open tables).
	for j in 4:
		for i in 2:
			_cubicle(Vector2(34.9 + i * 4.4, -14.8 + j * 4.2), y)
	_keep.append(Rect2(32.6, -17.0, 9.1, 17.6))
	P.zone(Parts.rect(32.6, -17.0, 41.7, 0.6), y - 0.5, y + 4.0, "Study cubicles for group study (floor 1 plan, L3: verified that they are here, eight on the plan); their low partitions, tables and chairs placed by rule. Library homework counts here.", OPEN_FLOORS)
	P.room("MSL cubicles", "RT", Parts.rect(32.6, -17.0, 41.7, 0.6), y - 0.3, y + 3.4, 32, "study")
	homework += 32
	_homework(Parts.rect(19.5, -16.5, 31.5, 1.5), y, "floor 1 group study zone (plan, L3)")
	# Quick look-up terminals (standing).
	for i in 3:
		var p := Vector3(6.5 + i * 1.6, y, -5.0)
		P.box(p + Vector3(-0.3, 0, -0.25), p + Vector3(0.3, 1.0, 0.25), 0x4a4c4e, true)
		_multi("computer", p + Vector3(0, 0.26, 0.05), 0.0)       # on the 1.0 m stand (the prop's top is at 0.74)
	_keep.append(Rect2(5.6, -5.6, 5.0, 1.2))
	P.zone(Parts.rect(5.0, -6.0, 11.5, -4.0), y - 0.5, y + 4.0, "Quick look-up terminals (floor 1 plan, L3: verified that they are here); the stands placed by rule.", OPEN_FLOORS)
	# South-east: the second Library Connection Lounge (carpet squares) with lounge seating, staff offices 110A to G.
	_carpet_squares(21.0, 4.0, 41.7, 14.4, y)
	_cafe_tables(21.0, 4.8, 31.0, 14.0, y)
	for i in 3:
		var p := Vector3(33.5 + i * 2.6, y, 6.5)
		P.K.place("sofa", Transform3D(Basis(), p))
		P.K.place("chair_lounge", Transform3D(Basis(Vector3.UP, PI), p + Vector3(0, 0, 3.2)))
		P.box(p + Vector3(-0.45, 0, 1.15), p + Vector3(0.45, 0.42, 1.95), WOOD, true)
	_keep.append(Rect2(21.0, 4.0, 20.7, 10.4))
	P.zone(Parts.rect(21.0, 4.0, 41.7, 14.4), y - 0.5, y + 4.0, "Library Connection Lounge, south-east (floor 1 plan, L3: verified, colourful carpet squares, also in the photo L8); cafe tables from the photos c. 2013 (L6); sofas and lounge chairs placed by rule (house style).", OPEN_FLOORS)
	for i in 7:
		var x0 := 19.5 + i * 3.17
		_room(Parts.rect(x0, 16.4, x0 + 3.17, S), y, "n", 1.58, "RT 110%s" % "ABCDEFG"[i], "staff", 0, "solid", "office",
			"Staff office RT 110%s (floor 1 plan, L3: verified that 110A to G are here, south-east); size approximate. Staff only." % "ABCDEFG"[i])
	# The entrance hall: white book displays (L6) and a study table area west of it (placed by rule: the plan shows the
	# Rhodes Tower lobby south of the elevators; the library's own seating here is not on the plan).
	for i in 4:
		_multi("display_white", Vector3(-1.0 + i * 1.6, y, 13.0), 0.0)
	_keep.append(Rect2(-2.0, 12.4, 7.2, 1.2))
	for i in 5:
		_multi("display_white", Vector3(9.0 + i * 1.6, y, -9.5), PI)
	_keep.append(Rect2(8.0, -10.1, 8.4, 1.2))
	P.zone(Parts.rect(-2.0, 12.0, 17.0, 14.0), y - 0.5, y + 4.0, "White book display shelves by the entrance and the help desk (the library's photos c. 2013, L6); where they stand: placed by rule.", OPEN_FLOORS)
	_homework(Parts.rect(-36.5, 9.0, -13.0, 23.0), y, "floor 1 south study tables, placed by rule")


# --- floor 2 ("Concentrate on 2", L4 plan) ----------------------------------------------------------------------------

func _f2(y: float) -> void:
	var r := _plate(1)
	var N: float = r[1]
	var S: float = r[3]
	var W: float = r[0]
	# The individual quiet study zone along the north windows: a long row of carrels (the plan's carrel icons).
	_carrel_row(Vector2(-49.0, N + 0.4), 74, Vector2(1.05, 0), 0.0, y)
	P.zone(Parts.rect(-50.0, N, 31.0, N + 2.2), y - 0.5, y + 3.8, "Individual quiet study zone with carrels along the north side (floor 2 plan, L4: verified); the carrels' number and spacing placed by rule.", OPEN_FLOORS)
	# The west quiet study zone: locked individual carrels (L5c: 'locked individual carrels for silent study' on 2)
	# along the west wall, large tables in front of them.
	for i in 10:
		var z0 := -21.0 + i * 2.1
		_room(Parts.rect(W, z0, W + 2.5, z0 + 2.1), y, "e", 1.05, "Carrel 2%02d" % (i + 1), "carrel", 1, "solid", "carrel",
			"Locked individual study carrel (the library's spaces page, L5c: locked individual carrels for silent study on floor 2; keycards at the floor 1 Help Desk): verified that they exist; that they stand here, how many and the numbers on the doors: placed by rule.", {"open": false})
	_homework(Parts.rect(W + 3.2, -21.0, -49.5, 7.5), y, "floor 2 west quiet study zone (plan, L4)")
	# Books A to F (north middle): ranges running north-south in two banks, the plan's grey bars.
	var n := _ranges(-48.0, -22.1, 10.5, -17.6, y, 5, "z", [], 1.0, [], "bank")
	n += _ranges(-48.0, -14.0, 10.5, -9.5, y, 5, "z", [], 1.0, [])
	_label_bank(LC_A_F)
	_bank_sign(Vector3(-19.0, y, -16.0), ["Books A - F", "General works · Philosophy · Psychology · Religion · History"], PI / 2.0)
	P.zone(Parts.rect(-49.0, -22.6, 12.0, -9.0), y - 0.5, y + 3.8, "Books A to F, general works, philosophy, psychology, religion and history (floor 2 plan and page, L4: verified that they are here, north middle). %d ranges; which call numbers each range end shows: approximate (the LC classes in order, spread evenly: the real breaks are not published)." % n, OPEN_FLOORS)
	# Books G to HD (east): ranges running east-west, stacked north to south.
	_ranges(21.5, -21.6, 28.7, 9.2, y, 8, "x", LC_G_HD, 1.0)
	_bank_sign(Vector3(25.1, y, -23.0), ["Books G - HD", "Geography · Anthropology · Recreation · Business-Economics"], 0.0)
	P.zone(Parts.rect(20.5, -22.6, 30.0, 10.0), y - 0.5, y + 3.8, "Books G to HD, geography, anthropology, recreation, business and economics (floor 2 plan and page, L4: verified, east side); which call numbers each range end shows: approximate.", OPEN_FLOORS)
	# Center for eLearning RT 203 (north-east) and RT 201 (south-east).
	_room(Parts.rect(32.4, N, r[2], N + 7.0), y, "w", 3.5, "RT 203", "office", 6, "band", "tables",
		"RT 203, Center for eLearning (floor 2 plan, L4: verified, north-east corner); size approximate.")
	_room(Parts.rect(32.4, 12.0, r[2], 20.6), y, "w", 4.3, "RT 201", "office", 6, "band", "tables",
		"RT 201, Center for eLearning (floor 2 plan, L4: verified, south-east corner); size approximate.")
	_homework(Parts.rect(30.5, -16.5, 41.0, 10.5), y, "floor 2 east quiet tables")
	# Math Emporium RT 230 (south-west): the plan's computer lab, glass-fronted here.
	_room(Parts.rect(W, 9.0, -35.0, S), y, "n", 20.0, "RT 230", "computers", 64, "full", "computers",
		"RT 230 Math Emporium (floor 2 plan and spaces page, L4/L5c: verified that this computer lab is here, south-west). Size, the glass front and the rows of computers: approximate.")
	# The Math Emporium lounge (quiet study zone) and large tables between it and the elevators.
	_lounge(Parts.rect(-33.0, 12.5, -16.5, 24.0), y, "Math Emporium lounge, a quiet study zone (floor 2 plan, L4: verified that it is here); lounge chairs and low tables placed by rule (house style).")
	_homework(Parts.rect(-33.5, -7.0, -13.0, 11.0), y, "floor 2 quiet study tables (L5c: large tables for quiet study)")
	_homework(Parts.rect(-49.0, -7.5, -34.5, 7.5), y, "floor 2 quiet study tables, west")
	# Two carrel islands south of the stacks, east of the elevators (the plan's 'study carrels, individual quiet study').
	_carrel_island(Vector2(6.5, 15.5), 12, "z", y)
	_carrel_island(Vector2(16.3, 15.5), 12, "z", y)
	P.zone(Parts.rect(4.5, 8.5, 18.5, 22.5), y - 0.5, y + 3.8, "Study carrels, individual quiet study: two islands (floor 2 plan, L4: verified that they are here); 24 carrels each placed by rule.", OPEN_FLOORS)
	_innerlink(y)


## Floor 2's Innerlink doorway (a library-hours door) and the passage east through the staff wing to Berkman Hall.
func _innerlink(y: float) -> void:
	var r := _plate(1)
	var pa := Vector2(r[2], r[1])
	var pb := Vector2(r[2], r[3])
	var t: float = IL_Z - r[1]
	var x0: float = r[2]
	var poly := Parts.rect(x0, IL_Z - IL_HALF, IL_END, IL_Z + IL_HALF)
	P.K.flooring(poly, y + 0.002, "terrazzo", Kit.TERRAZZO)
	P.K.ceiling(poly, y + 3.0, "lay_in_led")
	for s: float in [-1.0, 1.0]:
		var a := Vector2(x0, IL_Z + s * IL_HALF)
		var b := Vector2(IL_END + 0.2, IL_Z + s * IL_HALF)
		P.K.wall(a, b, y, y + 3.0, Kit.WALL_PAINT)
		P.K.wall_finish(a, b, y, Vector2(50.0, IL_Z), {"rail": 0.9, "wainscot": 0xcfc5ae})
	# The partition above the passage ceiling is the plate's wall; close the gap between 3.0 m and the library ceiling.
	P.K.notice_board(Kit.on_wall(Vector2(x0, IL_Z - IL_HALF), Vector2(IL_END, IL_Z - IL_HALF), 8.0, y, Vector2(50.0, IL_Z)), {"seed": 41})
	var at := Kit.on_wall(pa, pb, t, y, Vector2(50.0, IL_Z))       # +z faces out (east, into the passage)
	P.timed_door("MSL_IL2", at, 1.8, 2.3, "library", "Michael Schwartz Library, floor 2 (from the Innerlink)")
	P.K.wall_sign(at, ["Michael Schwartz Library · Floor 2"], {"y": 2.45, "w": 2.4})
	var back := Kit.on_wall(pa, pb, t, y, Vector2(0.0, IL_Z))
	P.K.wall_sign(back, ["Innerlink · Berkman Hall · Student Center"], {"y": 2.45, "w": 2.8, "arrow": "up"})
	P.K.exit_sign(back, {"y": 3.15})
	P.zone(poly, y - 0.5, y + 3.5, "Michael Schwartz Library floor 2: the passage east to Berkman Hall's floor 2 Innerlink corridor, through a door locked from the corridor side when the library is closed (its hours, L1). That Rhodes Tower and Berkman Hall are joined: verified (their OSM outlines share the wall). That the library opens onto the Innerlink here and where: approximate (the old game's route ran Student Center – library – Berkman; none of the library's plans viewed, L3 to L5, draws it). Finishes: CSU house style (approximate).", false, {"shell": true, "floor": 2})


# --- floor 3 ("Create & Collaborate on 3", L5 plan) -------------------------------------------------------------------

func _f3(y: float) -> void:
	var r := _plate(2)
	var N: float = r[1]
	var S: float = r[3]
	var W: float = r[0]
	# North-west: Archives RT 310; microforms cabinets and readers.
	_room(Parts.rect(W, N, -47.5, -6.0), y, "e", 15.0, "RT 310", "archive", 0, "solid", "shelves",
		"RT 310 University Archives (floor 3 plan and page, L5: verified, north-west); size and shelving approximate. Its door is shown shut (access rules not checked).", {"open": false})
	for i in 4:
		var p := Vector3(-45.6 + i * 1.0, y, N + 0.5)
		P.box(p + Vector3(-0.45, 0, -0.3), p + Vector3(0.45, 1.35, 0.3), 0x8e9294, true)
		for d in 4:
			P.box(p + Vector3(-0.4, 0.12 + d * 0.31, 0.3), p + Vector3(0.4, 0.38 + d * 0.31, 0.31), 0xa8acae)
	for i in 3:
		var p := Vector3(-44.0 + i * 2.0, y, -4.0)
		_multi("lib_table", p, 0.0)
		_multi("computer", p + Vector3(0, 0, -0.1), 0.0)
		_multi("chair_b", p + Vector3(0, 0, 0.6), PI)
	_keep.append(Rect2(-46.2, N, 4.4, 1.2))
	_keep.append(Rect2(-45.2, -4.6, 6.4, 1.6))
	P.zone(Parts.rect(-47.0, N, -38.0, -2.5), y - 0.5, y + 3.8, "Microforms and microform readers (floor 3 plan and page, L5: verified that they are here); cabinets and reader desks placed by rule.", OPEN_FLOORS)
	# Quiet study zone (tables) and books M to N, XX: north-south ranges in two banks.
	_homework(Parts.rect(-46.5, -19.0, -35.0, -7.0), y, "floor 3 quiet study zone (plan, L5)")
	var n := _ranges(-33.0, -22.1, -5.5, -17.6, y, 5, "z", [], 1.0, [], "bank")
	n += _ranges(-33.0, -14.0, -5.5, -9.5, y, 5, "z", [], 1.0, [])
	_label_bank(LC_M_N)
	_bank_sign(Vector3(-19.0, y, -16.0), ["Books M - N, XX", "Music scores and books · Fine arts · Oversize"], PI / 2.0)
	P.zone(Parts.rect(-34.0, -22.6, -4.5, -9.0), y - 0.5, y + 3.8, "Books M to N and XX: music scores and books, fine arts, oversize (floor 3 plan and page, L5: verified, north middle). %d ranges; the call numbers on each range end: approximate." % n, OPEN_FLOORS)
	# Video conference rooms RT 305 I, F, E, B along the north (glass-fronted group rooms) and Presentation Practice
	# RT 304 in the north-east corner.
	var vc := ["I", "F", "E", "B"]
	for i in 4:
		var x0 := -2.0 + i * 4.2
		_room(Parts.rect(x0, N, x0 + 4.2, N + 5.2), y, "s", 2.1, "RT 305%s" % vc[i], "study", 6, "full", "project",
			"Video conference room RT 305 %s (floor 3 plan, L5: verified, the row along the north side; the page lists 305 B, E and F, the plan also 305 I); size, glass front, table and screen approximate. Library homework counts here." % vc[i])
	_room(Parts.rect(32.4, N, r[2], N + 7.0), y, "w", 3.5, "RT 304", "presentation", 12, "full", "present",
		"RT 304 Presentation Practice Room (floor 3 plan and page, L5: verified, north-east); size and furniture approximate.")
	# Quiet study carrels (two islands, east), the quiet study zone with large tables and whiteboards.
	_carrel_island(Vector2(26.0, -15.6), 9, "x", y)
	_carrel_island(Vector2(26.0, -10.8), 9, "x", y)
	P.zone(Parts.rect(20.5, -17.0, 31.5, -9.5), y - 0.5, y + 3.8, "Quiet study carrels, two islands (floor 3 plan, L5: verified that they are here); carrels placed by rule.", OPEN_FLOORS)
	_homework(Parts.rect(18.5, -7.5, 41.0, 4.5), y, "floor 3 quiet study zone (plan, L5) / 'Create & Collaborate on 3'")
	for x in [23.5, 34.0]:
		_whiteboard(Vector3(x, y, -8.25), 0.0)
	# Curriculum materials and juvenile books (four ranges), CDs, DVDs and videos.
	_ranges(21.0, 6.0, 28.5, 13.4, y, 8, "z", [], 1.0, ["Juv A - Z", "CurrMats A - Z", "Curriculum Materials", "CurrMedia"])
	_ranges(31.0, 7.0, 39.4, 9.6, y, 3, "x", [], 0.6, ["CDs", "DVDs", "CDs", "DVDs"])
	_ranges(31.0, 11.5, 39.4, 12.1, y, 3, "x", [], 0.6, ["Videos", "Videos"])
	P.zone(Parts.rect(20.0, 5.5, 41.0, 14.0), y - 0.5, y + 3.8, "Curriculum materials and juvenile literature, CDs, DVDs and videos (floor 3 plan and page, L5: verified that they are here, south-east); the shelving placed by rule.", OPEN_FLOORS)
	# South-east: a quiet study zone with carrels and the Writers' Lab RT 302 (a computer lab, L5c).
	_carrel_island(Vector2(25.5, 20.5), 9, "x", y)
	_room(Parts.rect(32.4, 15.0, r[2], S), y, "w", 5.55, "RT 302", "computers", 16, "full", "computers",
		"RT 302 Writers' Lab, a computer lab (floor 3 plan and page, L5, and the spaces page, L5c: verified, south-east corner); size and desks approximate.")
	# South middle: Collections and Resource Management RT 324 (staff), Viewing Room RT 325 between the elevators and
	# the stair, Quiet Reflection RT 331 west of the restrooms, Special Collections RT 321 south-west.
	_room(Parts.rect(2.0, 9.6, 18.0, S), y, "n", 3.0, "RT 324", "staff", 0, "solid", "office",
		"RT 324 Collections and Resource Management, staff only (floor 3 plan, L5: verified); size approximate.", {"open": false})
	_room(Parts.rect(4.6, -1.4, 10.4, 4.2), y, "s", 2.9, "RT 325", "reading", 8, "solid", "lounge",
		"RT 325 Podcast Studio and Film Viewing Room (floor 3 plan and page, L5: verified, between the elevators and the stair); size approximate.")
	_room(Parts.rect(-19.6, -1.4, -12.6, 6.4), y, "s", 3.5, "RT 331", "reflection", 2, "solid", "lounge",
		"RT 331 Quiet Reflection Room (floor 3 plan and page, L5: verified, beside the restrooms); size approximate.")
	_room(Parts.rect(W, 15.0, -30.0, S), y, "n", 15.0, "RT 321", "archive", 0, "band", "shelves",
		"RT 321 Special Collections, with the Cleveland Press Collection (floor 3 plan and page, L5: verified, south-west); size, the reading room windows and the shelving approximate. Its door is shown shut (access rules not checked).", {"open": false})
	_homework(Parts.rect(-47.0, 0.5, -21.0, 14.0), y, "floor 3 study tables (L5c: large study tables and whiteboards)")
	_homework(Parts.rect(-29.0, 14.5, 1.5, 24.8), y, "floor 3 south study tables (L5c), placed by rule")
	_homework(Parts.rect(-20.0, -8.0, -5.0, -2.0), y, "floor 3 tables by the stacks, placed by rule")
	for i in 2:
		_whiteboard(Vector3(-40.0 + i * 12.0, y, 14.4), 0.0)


# --- floor 4: closed for construction -------------------------------------------------------------------------------

func _floor4() -> void:
	var y: float = LV[3]
	# Only the stair landing outside the floor 4 door is walkable: a plywood hoarding closes the floor (L2).
	var a := Rect2(9.2, 2.6, STAIR[0] - 9.2, 7.6 - 2.6)
	var poly := Parts.rect(a.position.x, a.position.y, a.end.x, a.end.y)
	P.K.flooring(poly, y, "plain", 0x9a958a)
	P.K.ceiling(poly, y + 3.4, "plain", 0x8a8a88)
	var ply := 0xc8a874
	P.K.wall(Vector2(a.position.x, a.position.y), Vector2(a.position.x, a.end.y), y, y + 3.4, ply)
	P.K.wall(Vector2(a.position.x, a.position.y), Vector2(a.end.x, a.position.y), y, y + 3.4, ply)
	P.K.wall(Vector2(a.position.x, a.end.y), Vector2(a.end.x, a.end.y), y, y + 3.4, ply)
	# Hoarding battens, a hazard stripe and the notice.
	for z in [3.4, 4.9, 6.4]:
		P.box(Vector3(a.position.x + 0.004, y, z - 0.04), Vector3(a.position.x + 0.05, y + 3.2, z + 0.04), 0xa88a5a)
	for i in 8:
		var z0 := a.position.y + i * 0.625
		P.box(Vector3(a.position.x + 0.006, y + 0.05, z0), Vector3(a.position.x + 0.03, y + 0.3, z0 + 0.31), 0xe8c020)
	var at := Kit.on_wall(Vector2(a.position.x, a.position.y), Vector2(a.position.x, a.end.y), 2.5, y, Vector2(a.end.x, 5.0))
	P.K.box(at, Vector3(-0.6, 1.05, 0), Vector3(0.6, 1.85, 0.015), 0xf4f2ea)
	P.K.box(at, Vector3(-0.6, 1.73, 0.015), Vector3(0.6, 1.85, 0.02), 0xc02020)
	P.K.text(at, Vector3(0, 1.79, 0.021), "CONSTRUCTION NOTICE", 0.055)
	P.K.text(at, Vector3(0, 1.58, 0.017), "Library floor 4 is closed", 0.05, Color(0.1, 0.1, 0.1))
	P.K.text(at, Vector3(0, 1.48, 0.017), "for construction", 0.05, Color(0.1, 0.1, 0.1))
	P.K.text(at, Vector3(0, 1.36, 0.017), "July to December 2026", 0.05, Color(0.1, 0.1, 0.1))
	P.K.text(at, Vector3(0, 1.2, 0.017), "Periodicals, books HE-Z and lockers: ask at the", 0.03, Color(0.2, 0.2, 0.2))
	P.K.text(at, Vector3(0, 1.14, 0.017), "Library Help Desk, floor 1", 0.03, Color(0.2, 0.2, 0.2))
	var at2 := Kit.on_wall(Vector2(a.position.x, a.position.y), Vector2(a.end.x, a.position.y), 1.9, y, Vector2(11.0, 5.0))
	P.K.box(at2, Vector3(-0.5, 1.2, 0), Vector3(0.5, 1.6, 0.015), 0xe8c020)
	P.K.text(at2, Vector3(0, 1.4, 0.017), "AREA CLOSED · NO ENTRY", 0.05, Color(0.05, 0.05, 0.05))
	P.box(Vector3(10.5, y + 3.36, 4.7), Vector3(11.1, y + 3.38, 5.3), 0xffffff, false, 1.6)
	P.zone(poly, y - 0.5, y + 3.5, "Michael Schwartz Library floor 4: closed for construction from July through December 2026 (verified: the library's floor 4 page, L2, and spaces page, L5c, viewed 3 Dec 2026). Floor 4 holds periodicals, books HE to Z, the Poetry Center RT 415 and lockers (L2); none of it is built while it is closed. The hoarding and notice: placed by rule (no photo).", OPEN_FLOORS, {"shell": true, "floor": 4})


# --- the core: stair and elevators -------------------------------------------------------------------------------

func _core() -> void:
	var s: Array = STAIR
	P.stair(s[0], s[1], s[2], s[3], LV.slice(0, 4), "Michael Schwartz Library stair, floors 1 to 4 (east of the elevators on the floor plans, L3 to L5: verified that it is there). Its form: no reference (a plain switchback). The floor 4 door opens onto the construction hoarding (L2).",
		{"names": ["Floor 1", "Floor 2", "Floor 3", "Floor 4 (closed)"], "wall": 0xd8d2c4})
	P.lift("MSL", LIFT[0], LIFT[1], LIFT[2], LIFT[3], LV.slice(0, 3), ["1", "2", "3"],
		"Rhodes Tower elevators (the plan's elevators to floors 1 to 8, L3: verified; floors 2 and 3 plans draw them facing west). Modelled for the library floors 1 to 3 only: floor 4 is closed (L2) and the tower floors are not built.")
	# The tower core: block walls round it; the second car drawn shut. On floor 1 the walls leave the doorways into
	# Rhodes Tower's own stair and elevators (tools/interiors/class_buildings.gd builds them; their spans come from
	# data/classbuildings_joins.json "other".RT, so scripts/features/classbuildings.gd finds nothing left to cut).
	var c: Array = CORE
	var rt := _rt_core_doors()
	for f in 4:
		var y: float = LV[f]
		var top: float = LV[f + 1]
		P.K.wall(Vector2(c[0], c[1]), Vector2(c[2], c[1]), y, top, Kit.WALL_BLOCK, [], true, Kit.FINISH.block)
		# The east and south faces change storeys at 4.8, not 4.6: the floor 1 piece over each doorway then reaches above
		# the run-time cut's top (the joins' "ytop", 4.7), so that cut matches no triangle here.
		var ys := [y, top + RT_LIFT_TOP] if f == 0 else ([y + RT_LIFT_TOP, top] if f == 1 else [y, top])
		P.K.wall(Vector2(c[2], c[1]), Vector2(c[2], c[3]), ys[0], ys[1], Kit.WALL_BLOCK, rt.e if f == 0 else [], true, Kit.FINISH.block)
		P.K.wall(Vector2(c[0], c[3]), Vector2(c[2], c[3]), ys[0], ys[1], Kit.WALL_BLOCK, rt.s if f == 0 else [], true, Kit.FINISH.block)
		P.K.wall(Vector2(c[0], LIFT_B[3]), Vector2(c[0], c[3]), y, top, Kit.WALL_BLOCK, [], true, Kit.FINISH.block)
		P.K.wall(Vector2(c[0], LIFT[3]), Vector2(c[0], LIFT_B[1]), y, top, Kit.WALL_BLOCK, [], true, Kit.FINISH.block)
		P.K.wall(Vector2(c[0], c[1]), Vector2(c[0], LIFT[1]), y, top, Kit.WALL_BLOCK, [], true, Kit.FINISH.block)
		if f == 3:
			continue
		# Car B: steel doors shut, flush in the core wall.
		var bz := (LIFT_B[1] + LIFT_B[3]) / 2.0
		P.K.wall(Vector2(c[0], LIFT_B[1]), Vector2(c[0], LIFT_B[3]), y, top, Kit.WALL_BLOCK, [[bz - LIFT_B[1] - 0.55, bz - LIFT_B[1] + 0.55, y, y + 2.2]])
		P.box(Vector3(c[0] - 0.03, y, bz - 0.55), Vector3(c[0] + 0.03, y + 2.2, bz + 0.55), 0x9ea3a6, true)
		P.box(Vector3(c[0] - 0.035, y, bz - 0.005), Vector3(c[0] + 0.035, y + 2.2, bz + 0.005), 0x6e7376)
		var at := Kit.on_wall(Vector2(c[0], c[1]), Vector2(c[0], c[3]), 4.0, y, Vector2(c[0] - 5.0, 2.5))
		P.K.wall_sign(at, ["Elevators · Floors 1-3", "Floor 4 closed (construction)"], {"y": 2.45, "w": 1.6})


## The floor 1 doorways into Rhodes Tower's core (data/classbuildings_joins.json "other".RT.spans, world [ax, az, bx,
## bz, height] from y 0) as Kit.wall openings on the core's east ("e") and south ("s") walls; a span on neither is
## reported and skipped. Every floor 1 piece of these two walls reaches 4.8 m, above the run-time cut's top, so
## that cut matches none of them.
func _rt_core_doors() -> Dictionary:
	var out := {"e": [], "s": [], "spans": []}
	var path := "res://data/classbuildings_joins.json"
	if not FileAccess.file_exists(path):
		return out
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (d is Dictionary) or not d.get("other", {}).has("RT"):
		return out
	var j: Dictionary = d.other.RT
	if j.get("chunk", "") != "in_LB_MSL":
		return out
	var c: Array = CORE
	for sp: Array in j.spans:
		var a: Vector2 = P.l2(Vector2(sp[0], sp[1]))
		var b: Vector2 = P.l2(Vector2(sp[2], sp[3]))
		var h: float = float(j.get("y", 0.0)) + float(sp[4])
		if absf(a.x - c[2]) < 0.15 and absf(b.x - c[2]) < 0.15:
			out.e.append([minf(a.y, b.y) - c[1], maxf(a.y, b.y) - c[1], 0.0, h])
		elif absf(a.y - c[3]) < 0.15 and absf(b.y - c[3]) < 0.15:
			out.s.append([minf(a.x, b.x) - c[0], maxf(a.x, b.x) - c[0], 0.0, h])
		else:
			push_warning("library: RT core doorway %s is on no core wall" % [sp])
			continue
		out.spans.append([a, b])
		_rt_baked.append(sp)
	print("  RT core doorways on floor 1: %d (east %d, south %d)" % [out.spans.size(), out.e.size(), out.s.size()])
	return out


func _entrance() -> void:
	# The shell (podium outline) face is 1.6 m out from the floor 1 glass line: the walked-in band starts there.
	P.entrance("Michael Schwartz Library", Vector2(DOOR.x, MAIN[3]), Vector2(0, 1), 1.1, 2.6, "library", 0.0)
	P.K.flooring(Parts.rect(DOOR.x - 2.2, DOOR.y, DOOR.x + 2.2, MAIN[3] + 0.3), 0.003, "terrazzo", Kit.TERRAZZO)
	P.timed_door("MSL_main", Transform3D(Basis(), Vector3(DOOR.x, 0.0, DOOR.y)), 2.0, 2.45, "library", "Michael Schwartz Library entrance")
	var at := Kit.on_wall(Vector2(DOOR.x - 3.0, DOOR.y), Vector2(DOOR.x + 3.0, DOOR.y), 3.0, 0.0, Vector2(DOOR.x, 0.0))
	P.K.wall_sign(at, ["Michael Schwartz Library · Floors 1-3"], {"y": 2.55, "w": 2.6})
	# The entry mat and a security gate pair.
	P.K.flooring(Parts.rect(DOOR.x - 1.6, DOOR.y - 3.0, DOOR.x + 1.6, DOOR.y - 0.02), 0.004, "rubber", 0x2e3136, false)
	for x in [DOOR.x - 1.0, DOOR.x + 1.0]:
		P.box(Vector3(x - 0.04, 0, DOOR.y - 4.2), Vector3(x + 0.04, 1.5, DOOR.y - 3.6), 0xc8cacc, true)
	P.zone(Parts.rect(DOOR.x - 3.0, DOOR.y - 5.0, DOOR.x + 3.0, DOOR.y + 0.2), -0.5, 4.0,
		"Michael Schwartz Library entrance from the south plaza (floor 1 plan, L3: verified that the entrance faces south; its place along the face approximate). Open on the library's posted hours, Fall 2026: Mon-Thu 8 am-8 pm, Fri 8 am-5 pm, Sat closed, Sun 1-8 pm (L1, verified). The doors and gates: house style.", true)


# --- pieces ---------------------------------------------------------------------------------------------------------

## Labels drawn only up close (each Label3D is a draw call).
func _vis(l) -> void:
	if l is Label3D:
		l.visibility_range_end = LBL_RANGE


## A room rect on floor y: walls, a door on side ("n", "s", "e", "w": the wall it is in) at t along that wall, a front
## ("solid"; "band": a row of windows beside the door; "full": floor-to-ceiling glass with a frosted band, L8),
## furniture, a zone and a rooms entry. Walls on the plate's edge are skipped. opts: open (door open), wall colour.
func _room(rc: PackedVector2Array, y: float, side: String, t: float, num: String, kind: String, seats: int, front: String, furnish: String, label: String, opts := {}) -> void:
	var x0 := rc[0].x
	var z0 := rc[0].y
	var x1 := rc[2].x
	var z1 := rc[2].y
	var f := LV.find(y)
	var pl := _plate(f)
	var ctr := Vector2((x0 + x1) / 2.0, (z0 + z1) / 2.0)
	var walls := {"n": [Vector2(x0, z0), Vector2(x1, z0)], "s": [Vector2(x0, z1), Vector2(x1, z1)],
		"w": [Vector2(x0, z0), Vector2(x0, z1)], "e": [Vector2(x1, z0), Vector2(x1, z1)]}
	var edge := {"n": absf(z0 - pl[1]) < 0.05, "s": absf(z1 - pl[3]) < 0.05, "w": absf(x0 - pl[0]) < 0.05, "e": absf(x1 - pl[2]) < 0.05}
	var top: float = LV[f + 1] - 0.6
	var open: bool = opts.get("open", not kind in ["staff", "carrel", "archive"])
	var wallc = opts.get("wall", WALL_YG if kind in ["study", "conference"] else Kit.WALL_PAINT)
	for k in walls:
		if edge[k]:
			continue
		var a: Vector2 = walls[k][0]
		var b: Vector2 = walls[k][1]
		var L := a.distance_to(b)
		var out: Vector2 = (a + b) / 2.0 + ((a + b) / 2.0 - ctr).normalized() * 2.0
		if k == side and front == "full":
			_storefront(a, b, y, top, t, ctr, out, num, open)
			continue
		var ops := []
		if k == side:
			ops.append(Kit.opening(t, 0.95, y, 2.13))
			if front == "band":
				var gx := 0.4
				while gx + 1.4 < L - 0.3:
					if absf(gx + 0.7 - t) > 1.3:
						ops.append(Kit.opening(gx + 0.7, 1.3, y + 0.9, 1.3))
					gx += 1.6
		P.K.wall(a, b, y, top, wallc if k != side else Kit.WALL_PAINT, ops)
		P.K.wall_finish(a, b, y, ctr, {"skip": [[t - 0.6, t + 0.6]] if k == side else []})
		P.K.wall_finish(a, b, y, out, {"skip": [[t - 0.6, t + 0.6]] if k == side else []})
		if k == side:
			for o in ops.slice(1):
				P.K.window(Kit.on_wall(a, b, (o[0] + o[1]) / 2.0, y, ctr), o[1] - o[0], {"sill": 0.9, "h": 1.3, "mullions": 0, "frame": Kit.DOOR_FRAME, "depth": 0.1, "ledge": false})
			_vis(P.K.door(Kit.on_wall(a, b, t, y, out), {"number": num, "open": 80 if open else 0, "hinge": "right"}))
	P.K.ceiling(rc, top - 0.001, "lay_in_led")
	# The wall a board or screen goes on: the one facing the door, else a side wall that is not an outer wall.
	var far: String = {"n": "s", "s": "n", "e": "w", "w": "e"}[side]
	var bw := ""
	for k in [far, "w", "e", "n", "s"]:
		if k != side and (not edge[k] or k == "e"):
			bw = k
			break
	var board := Kit.on_wall(walls[bw][0], walls[bw][1], walls[bw][0].distance_to(walls[bw][1]) / 2.0, y, ctr) if bw != "" else Transform3D()
	match furnish:
		"group":
			_multi("lib_table", Vector3(ctr.x, y, ctr.y), PI / 2.0 if (x1 - x0) < (z1 - z0) else 0.0)
			var along_z := (x1 - x0) < (z1 - z0)
			for i in 3:
				for s in [-1.0, 1.0]:
					var o := Vector3(s * 0.75, 0, -0.6 + i * 0.6) if along_z else Vector3(-0.6 + i * 0.6, 0, s * 0.75)
					var yaw := (-PI / 2.0 if s < 0 else PI / 2.0) if along_z else (0.0 if s < 0 else PI)
					_multi("chair_task", Vector3(ctr.x, y, ctr.y) + o, yaw)
			homework += 6
			if bw != "":
				P.K.box(board, Vector3(-0.9, 0.9, 0), Vector3(0.9, 2.0, 0.02), 0xf6f6f4)        # white board (L10)
				P.K.box(board, Vector3(-0.9, 0.86, 0), Vector3(0.9, 0.9, 0.06), Kit.METAL)
		"project":
			var along_z := (x1 - x0) < (z1 - z0)
			_multi("oval_table", Vector3(ctr.x, y, ctr.y), PI / 2.0 if along_z else 0.0)
			for i in 2:
				for s in [-1.0, 1.0]:
					var o := Vector3(s * 0.65, 0, -0.45 + i * 0.9) if along_z else Vector3(-0.45 + i * 0.9, 0, s * 0.65)
					var yaw := (-PI / 2.0 if s < 0 else PI / 2.0) if along_z else (0.0 if s < 0 else PI)
					_multi("chair_task", Vector3(ctr.x, y, ctr.y) + o, yaw)
			homework += 4
			if bw != "":
				P.K.box(board, Vector3(-0.5, 1.0, 0), Vector3(0.5, 1.6, 0.06), 0x1a1c1e)          # 42 inch screen (L9, L11)
				P.K.box(board, Vector3(-0.47, 1.03, 0.06), Vector3(0.47, 1.57, 0.062), 0x2a4a6a, 1.0, 0.5)
		"tables":
			var n := int(clampf((x1 - x0) / 2.4, 1.0, 3.0))
			for i in n:
				var p := Vector3(x0 + (x1 - x0) * (i + 0.5) / n, y, ctr.y)
				_multi("lib_table", p, 0.0)
				_multi("chair_o", p + Vector3(0.4, 0, 0.75), PI)
				_multi("chair_m", p + Vector3(-0.4, 0, -0.75), 0.0)
		"computers":
			var nx := int((x1 - x0 - 2.0) / 2.2)
			var nz := int((z1 - z0 - 2.0) / 2.6)
			var off := 1.4 if side != "n" else 2.0
			_computer_rows(Vector2(x0 + 1.0, z0 + off), maxi(1, nz), maxi(1, nx), y, 2.2)
		"shelves":
			var units := int((x1 - x0 - 1.6) / 0.9)
			if units >= 2:
				_ranges(x0 + 0.8, z0 + 0.8, x0 + 0.8 + units * 0.9, z1 - 1.8, y, units, "x", [], 1.0, [num])
		"present":
			P.K.place("desk_instructor", Transform3D(Basis(), Vector3(ctr.x, y, ctr.y)))
			if bw != "":
				P.K.box(board, Vector3(-1.2, 0.9, 0), Vector3(1.2, 2.3, 0.03), 0x1a1c1e)
			# Rows of chairs, only those inside the room (two stood outside it in a small room: furniture check).
			for i in 4:
				for j in 2:
					var cp := Vector3(x0 + 2.0 + j * 1.4, y, ctr.y - 1.6 - i * 0.8)
					if cp.x > x0 + 0.4 and cp.x < x1 - 0.4 and cp.z > z0 + 0.4 and cp.z < z1 - 0.4:
						P.K.place("chair_class", Transform3D(Basis(Vector3.UP, PI / 2.0), cp))
		"lounge":
			for i in 2:
				P.K.place("chair_lounge", Transform3D(Basis(Vector3.UP, PI * i), Vector3(ctr.x, y, ctr.y + (1.0 if i == 0 else -1.0) * -1.0)))
		"office":
			P.K.place("desk_instructor", Transform3D(Basis(), Vector3(ctr.x, y, ctr.y)))
			_multi("chair_b", Vector3(ctr.x, y, ctr.y - 0.7), 0.0)
		"carrel":
			# a single carrel against the wall opposite the door
			var dir: Vector2 = {"n": Vector2(0, 1), "s": Vector2(0, -1), "e": Vector2(-1, 0), "w": Vector2(1, 0)}[side]
			var p: Vector2 = ctr + dir * ((x1 - x0 if side in ["e", "w"] else z1 - z0) / 2.0 - 0.4)
			var yaw := atan2(-dir.x, -dir.y)    # the carrel's back (-z) towards dir
			_carrel_at(Vector3(p.x, y, p.y), yaw)
	if furnish != "carrel":
		var bin := Vector3(x1 - 0.5, y, z1 - 0.5) if side != "s" else Vector3(x1 - 0.5, y, z0 + 0.5)
		P.K.place("bin", Transform3D(Basis(), bin))
	P.zone(rc, y - 0.5, top, label, OPEN_FLOORS)
	P.room(num, "RT", rc, y - 0.3, top, seats, kind)
	_keep.append(Rect2(x0, z0, x1 - x0, z1 - z0))


## A glass front a->b from floor to 2.5 m (aluminium frames, a frosted band at 1.0 to 1.45 m: L8), a glass door at t.
func _storefront(a: Vector2, b: Vector2, y: float, top: float, t: float, ctr: Vector2, out: Vector2, num: String, open: bool) -> void:
	var L := a.distance_to(b)
	var ops := [Kit.opening(t, 0.95, y, 2.13)]
	var panes := []
	var n := maxi(1, int(round(L / 1.25)))
	var pw := L / n
	for i in n:
		var c := (i + 0.5) * pw
		var lo := c - pw / 2.0 + 0.04
		var hi := c + pw / 2.0 - 0.04
		if hi > t - 0.62 and lo < t + 0.62:          # clear of the door: shrink the pane to the side that is left
			if c < t:
				hi = t - 0.62
			else:
				lo = t + 0.62
		if hi - lo < 0.25:
			continue
		panes.append([(lo + hi) / 2.0, hi - lo])
		ops.append([lo, hi, y + 0.06, y + 2.5])
	P.K.wall(a, b, y, top, Kit.WALL_WHITE, ops)
	for pn in panes:
		var at := Kit.on_wall(a, b, pn[0], y, ctr)
		P.K.window(at, pn[1], {"sill": 0.06, "h": 2.44, "mullions": 0, "frame": 0xb8bcc0, "reveal": 0xb8bcc0, "depth": 0.08, "ledge": false})
		for zz in [-0.012, 0.012]:
			P.K.box(at, Vector3(-pn[1] / 2.0 + 0.04, 1.0, zz - 0.002), Vector3(pn[1] / 2.0 - 0.04, 1.45, zz + 0.002), 0xdfe5e6)
		P.K._box_faces(at, Vector3(-pn[1] / 2.0, 0.0, -0.03), Vector3(pn[1] / 2.0, 2.5, 0.03))
	_vis(P.K.door(Kit.on_wall(a, b, t, y, out), {"number": num, "open": 75 if open else 0, "hinge": "right", "glass_door": true, "leaf": 0xb8bcc0}))


## A wood-fronted service counter centred at c, w long (along x) and d deep, facing +z (south).
func _counter(c: Vector2, w: float, d: float, y: float, name: String) -> void:
	P.box(Vector3(c.x - w / 2, y, c.y - d / 2), Vector3(c.x + w / 2, y + 1.05, c.y + d / 2), 0x7a4a2c, true)
	P.box(Vector3(c.x - w / 2 - 0.05, y + 1.05, c.y - d / 2 - 0.05), Vector3(c.x + w / 2 + 0.05, y + 1.1, c.y + d / 2 + 0.1), 0xe0dcd2)
	P.box(Vector3(c.x - w / 2, y + 0.1, c.y + d / 2), Vector3(c.x + w / 2, y + 0.9, c.y + d / 2 + 0.01), 0x8a5a38)
	var at := Transform3D(Basis(), Vector3(c.x, y, c.y + d / 2 + 0.5))
	P.K.wall_sign(at, [name], {"y": 2.5, "hang": true, "w": maxf(1.4, name.length() * 0.065 + 0.3), "to": _to_ceil(y)})
	for x in [c.x - w / 4, c.x + w / 4]:
		_multi("chair_b", Vector3(x, y, c.y - d / 2 - 0.6), 0.0)


func _print_station(c: Vector2, y: float) -> void:
	P.box(Vector3(c.x - 0.4, y, c.y - 0.3), Vector3(c.x + 0.4, y + 1.05, c.y + 0.3), 0x3a3c3e, true)
	P.box(Vector3(c.x - 0.4, y + 1.05, c.y - 0.3), Vector3(c.x + 0.4, y + 1.12, c.y + 0.3), 0x6a6c6e)


## Rows of computer tables from corner c (local), rows along x, n_z rows of n_x tables, two screens each.
func _computer_rows(c: Vector2, nz: int, nx: int, y: float, step := 3.0) -> void:
	for j in nz:
		for i in nx:
			var p := Vector3(c.x + 0.75 + i * step, y, c.y + j * 2.6)
			P.K.place("table", Transform3D(Basis(), p))
			for s in [-0.38, 0.38]:
				_multi("computer", p + Vector3(s, 0.0, -0.15), 0.0)
				_multi("chair_b", p + Vector3(s, 0, 0.65), PI)


## One study carrel at p, its back (local -z) turned by yaw, its chair in front; collides.
func _carrel_at(p: Vector3, yaw: float, seat := "b") -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), p)
	_multi("carrel", p, yaw)
	_multi("chair_" + seat, xf * Vector3(0, 0, 0.55), yaw + PI)
	P.K._box_faces(xf, Vector3(-0.52, 0, -0.35), Vector3(0.52, 1.2, 0.3))
	homework += 1


## A row of n carrels from start (local), step apart, backs turned by yaw; a carrel on a column is left out.
func _carrel_row(start: Vector2, n: int, step: Vector2, yaw: float, y: float) -> void:
	for i in n:
		var p := start + step * i
		if _rect_hit(Rect2(p - Vector2(0.6, 0.6), Vector2(1.2, 1.2))):
			continue
		_carrel_at(Vector3(p.x, y, p.y), yaw, ["m", "o", "b"][i % 3])


## A carrel island: two rows of n back to back along `along` ("x" or "z") centred on c (the plans' carrel islands).
func _carrel_island(c: Vector2, n: int, along: String, y: float) -> void:
	var u := Vector2(1, 0) if along == "x" else Vector2(0, 1)
	var v := Vector2(-u.y, u.x)
	var s0 := c - u * ((n - 1) * 1.05 / 2.0)
	_carrel_row(s0 - v * 0.36, n, u * 1.05, PI if along == "x" else PI / 2.0, y)
	_carrel_row(s0 + v * 0.36, n, u * 1.05, 0.0 if along == "x" else -PI / 2.0, y)


## A group study cubicle (floor 1 plan): low fabric partitions on three sides, a table and four chairs.
func _cubicle(c: Vector2, y: float) -> void:
	var h := 1.4
	var hw := 1.9
	var col := 0x8a8478
	P.box(Vector3(c.x - hw, y, c.y - hw), Vector3(c.x + hw, y + h, c.y - hw + 0.06), col, true)
	P.box(Vector3(c.x - hw, y, c.y - hw), Vector3(c.x - hw + 0.06, y + h, c.y + hw - 1.2), col, true)
	P.box(Vector3(c.x + hw - 0.06, y, c.y - hw), Vector3(c.x + hw, y + h, c.y + hw - 1.2), col, true)
	_multi("lib_table", Vector3(c.x, y, c.y - 0.3), 0.0)
	for i in 2:
		for s in [-1.0, 1.0]:
			_multi("chair_y", Vector3(c.x - 0.45 + i * 0.9, y, c.y - 0.3 + s * 0.75), 0.0 if s < 0 else PI)


## A mobile whiteboard on feet (L5c: whiteboards on floor 3), facing +z turned by yaw.
func _whiteboard(p: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), p)
	P.K.box(xf, Vector3(-0.9, 0.8, -0.02), Vector3(0.9, 1.95, 0.02), 0xf6f6f4)
	for x in [-0.92, 0.92]:                  # the uprights hold the board's edges (they stood 3 cm off them)
		P.K.box(xf, Vector3(x - 0.02, 0, -0.02), Vector3(x + 0.02, 2.0, 0.02), Kit.METAL)
		P.K.box(xf, Vector3(x - 0.03, 0, -0.3), Vector3(x + 0.03, 0.04, 0.3), Kit.METAL)
	P.K._box_faces(xf, Vector3(-1.0, 0, -0.3), Vector3(1.0, 2.0, 0.3))


## Open homework tables in rect rc (local) with a "library homework" zone and a rooms entry of kind "study".
func _homework(rc: PackedVector2Array, y: float, what: String) -> void:
	var x0 := rc[0].x
	var z0 := rc[0].y
	var x1 := rc[2].x
	var z1 := rc[2].y
	var n := 0
	var z := z0 + 1.3
	while z < z1 - 1.0:
		var x := x0 + 1.4
		while x < x1 - 1.2:
			var p := Vector3(x, y, z)
			if not _blocked(Vector2(x, z), 1.0):
				_multi("lib_table", p, 0.0)
				for s in [-1.0, 1.0]:
					for q in [-0.45, 0.45]:
						_multi("chair_" + ("m" if s < 0 else "o"), p + Vector3(q, 0, s * 0.75), PI if s > 0 else 0.0)
						n += 1
			x += 3.0
		z += 3.0
	homework += n
	P.K.place("bin_recycle", Transform3D(Basis(), Vector3(x0 + 0.4, y, z0 + 0.4)))
	P.zone(rc, y - 0.5, LV[LV.find(y) + 1] - 0.6, "Michael Schwartz Library homework desks (%s): library homework counts here. That the floor has study tables: verified (plans and spaces page, L3 to L5c); the tables: approximate (light wood tables and wood chairs as in the library's photos, L7), placed by rule." % what, OPEN_FLOORS)
	P.room("MSL study %s" % what.substr(0, 7), "RT", rc, y - 0.3, LV[LV.find(y) + 1] - 0.6, n, "study")


## A table at p (radius r) would hit the core, the stair, a column or a room / desk / lounge.
func _blocked(p: Vector2, r: float) -> bool:
	if _in_core(p, r + 0.3) or _in_keep(p, r):
		return true
	return _rect_hit(Rect2(p - Vector2(r, r * 0.8), Vector2(r * 2.0, r * 1.6)))


## Stack ranges (double-faced shelving, 0.6 m deep, `units` 0.9 m units long) in rect x0..x1, z0..z1, running along
## `along` ("x" or "z"), 1.75 m apart, rows of ranges split by 1.6 m cross aisles; a range that would stand on a column,
## the core or the stair is left out. Each range end carries a plate with its call numbers: labels[i] if given, else
## the slice of `calls` (LC classes in order) it gets ("B - BF"). bank: remember the ranges for _label_bank (two banks
## labelled as one run). Returns the number of ranges.
var _bank: Array = []
func _ranges(x0: float, z0: float, x1: float, z1: float, y: float, units: int, along: String, calls: Array, hs := 1.0, labels := [], bank := "") -> int:
	var L := units * 0.9
	var spots := []
	if along == "x":
		var z := z0 + 0.3
		while z <= z1 - 0.3 + 0.001:
			var x := x0
			while x + L <= x1 + 0.01:
				spots.append(Vector2(x + L / 2.0, z))
				x += L + 1.6
			z += 1.75
	else:
		var x := x0 + 0.3
		while x <= x1 - 0.3 + 0.001:
			var z := z0
			while z + L <= z1 + 0.01:
				spots.append(Vector2(x, z + L / 2.0))
				z += L + 1.6
			x += 1.75
	var hx := L / 2.0 if along == "x" else 0.3
	var hz := 0.3 if along == "x" else L / 2.0
	var ok := []
	for s: Vector2 in spots:
		if not _rect_hit(Rect2(s.x - hx, s.y - hz, 2.0 * hx, 2.0 * hz).grow(0.25)):
			ok.append(s)
	var yaw := 0.0 if along == "x" else PI / 2.0
	var mesh := "range_%d_%d" % [units, int(hs * 10.0)]
	if bank == "bank":
		_bank = []
	for i in ok.size():
		var s: Vector2 = ok[i]
		_multi(mesh, Vector3(s.x, y, s.y), yaw)
		shelves += units * 2
		var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(s.x, y, s.y))
		P.K._box_faces(xf, Vector3(-L / 2.0, 0, -0.31), Vector3(L / 2.0, 2.1 * hs, 0.31))
		var ends := []
		for e: float in [-1.0, 1.0]:
			var ex := e * (L / 2.0 + 0.02)
			P.K.box(xf, Vector3(ex - 0.02, 0, -0.31), Vector3(ex + 0.02, 2.15 * hs, 0.31), 0x5a5048)
			var pt: Transform3D = xf * Transform3D(Basis(Vector3.UP, e * PI / 2.0), Vector3(ex + e * 0.021, 0, 0))
			var yp := 1.45 if hs > 0.8 else 0.85
			P.K.box(pt, Vector3(-0.24, yp, 0), Vector3(0.24, yp + 0.3, 0.012), 0xe8e4d8)
			var l: Label3D = P.K.text(pt, Vector3(0, yp + 0.15, 0.013), "", 0.06, Color(0.08, 0.08, 0.08))
			_vis(l)
			ends.append(l)
		var lab := ""
		if i < labels.size():
			lab = labels[i]
		elif not calls.is_empty():
			lab = _slice(calls, i, ok.size())
		for l: Label3D in ends:
			l.text = lab
		_bank.append(ends)
	return ok.size()


## Label the ranges remembered since the last bank start with the LC classes, spread evenly in order.
func _label_bank(calls: Array) -> void:
	for i in _bank.size():
		for l: Label3D in _bank[i]:
			l.text = _slice(calls, i, _bank.size())


## The slice of classes range i of n gets: "B - BF" (or one class).
func _slice(calls: Array, i: int, n: int) -> String:
	var m := calls.size()
	var a := int(floor(float(i) * m / n))
	var b := maxi(a, int(floor(float(i + 1) * m / n)) - 1)
	return calls[a] if a == b else "%s - %s" % [calls[a], calls[b]]


## The floor (index into LV) at height y, and the hung signs' top there: the ceiling grid (LV[f + 1] - 0.6), local to y.
func _level_of(y: float) -> int:
	for k in LV.size():
		if absf(float(LV[k]) - y) < 0.05:
			return k
	return 0


func _to_ceil(y: float) -> float:
	return float(LV[_level_of(y) + 1]) - 0.6 - y


## A hanging green sign over a stack aisle, readable both ways.
func _bank_sign(p: Vector3, lines: Array, yaw: float) -> void:
	var f := _level_of(p.y)        # (not LV.find: p.y is a 32-bit float, 8.6 is not found and it hung under floor 1)
	var at := Transform3D(Basis(Vector3.UP, yaw), p)
	P.K.wall_sign(at, lines, {"y": LV[f + 1] - 0.6 - 0.42 - 0.62 - p.y, "hang": true, "w": 3.6, "to": LV[f + 1] - 0.6 - p.y})


## A lounge corner: lounge chairs round low tables, in rows.
func _lounge(rc: PackedVector2Array, y: float, label: String) -> void:
	var z := rc[0].y + 2.0
	while z < rc[2].y - 1.6:
		var x := rc[0].x + 2.0
		while x < rc[2].x - 1.2:
			var p := Vector3(x, y, z)
			P.box(p + Vector3(-0.45, 0, -0.45), p + Vector3(0.45, 0.42, 0.45), WOOD, true)
			P.K.place("chair_lounge", Transform3D(Basis(), p + Vector3(0, 0, -1.1)))
			P.K.place("chair_lounge", Transform3D(Basis(Vector3.UP, PI), p + Vector3(0, 0, 1.1)))
			x += 3.6
		z += 4.4
	_keep.append(Rect2(rc[0], rc[2] - rc[0]))
	P.zone(rc, y - 0.5, y + 3.8, label, OPEN_FLOORS)


## Round cafe tables with three wood chairs each (L6), in a grid in the rect.
func _cafe_tables(x0: float, z0: float, x1: float, z1: float, y: float) -> void:
	var k := 0
	var zz := z0 + 1.4
	while zz < z1 - 1.2:
		var xx := x0 + 1.4
		while xx < x1 - 1.2:
			P.K.place("table_round", Transform3D(Basis(), Vector3(xx, y, zz)))
			for j in 3:
				var a := TAU * j / 3.0 + 0.4 * k
				var cp := Vector3(xx + sin(a) * 0.75, y, zz + cos(a) * 0.75)
				_multi("chair_" + ("m" if (j + k) % 2 == 0 else "o"), cp, a + PI)
			xx += 3.2
			k += 1
		zz += 3.0


## Restrooms west of the elevators: a block with two doors facing east onto the lift lobby.
func _restrooms(y: float, what: String) -> void:
	var x0 := -12.5
	var x1 := -8.0
	var z0: float = CORE[1]
	var z1: float = CORE[3]
	var top: float = LV[LV.find(y) + 1] - 0.6
	var ops := [Kit.opening(1.8, 0.91, y, 2.13), Kit.opening(6.0, 0.91, y, 2.13)]
	P.K.wall(Vector2(x1, z0), Vector2(x1, z1), y, top, Kit.WALL_PAINT, ops)
	P.K.wall(Vector2(x0, z0), Vector2(x1, z0), y, top, Kit.WALL_PAINT)
	P.K.wall(Vector2(x0, z1), Vector2(x1, z1), y, top, Kit.WALL_PAINT)
	P.K.wall(Vector2(x0, z0), Vector2(x0, z1), y, top, Kit.WALL_PAINT)
	for o in [[1.8, "Women"], [6.0, "Men"]]:
		var at := Kit.on_wall(Vector2(x1, z0), Vector2(x1, z1), o[0], y, Vector2(0, 2.5))
		P.K.door(at, {"number": o[1], "open": 0, "vision": false})
	P.K.water_fountain(Kit.on_wall(Vector2(x1, z0), Vector2(x1, z1), 3.9, y, Vector2(0, 2.5)))
	P.K.ceiling(Parts.rect(x0, z0, x1, z1), top, "plain")
	P.zone(Parts.rect(x0, z0, x1, z1), y - 0.5, top, "Restrooms, %s. Inside: not built (doors shut)." % what, false)


## Colourful carpet squares (L3: the Connection Lounge; L8 shows them in pink, yellow, teal and green), 1 m.
func _carpet_squares(x0: float, z0: float, x1: float, z1: float, y: float) -> void:
	var cols := [0xc86a8a, 0x2a7a8a, 0xd0c050, 0x6a9a4a, 0x8a8478, 0x8a8478, 0x8a8478]
	var r := PropKit.Rng.new(int(x0 * 7.0 + z0))
	var z := z0
	while z < z1 - 0.01:
		var x := x0
		while x < x1 - 0.01:
			var c: int = cols[int(r.next() * cols.size())]
			P.K.k.add_quad(Vector3(x, y + 0.004, z), Vector3(minf(x + 1.0, x1), y + 0.004, z), Vector3(minf(x + 1.0, x1), y + 0.004, minf(z + 1.0, z1)), Vector3(x, y + 0.004, minf(z + 1.0, z1)),
				c, 0.0, Kit.FINISH.carpet, Vector3.UP)
			x += 1.0
		z += 1.0


## Per-floor things on walls and the lift lobby: clock, notice boards, directory, bins, a fountain, exit signs.
func _fixtures(f: int) -> void:
	var y: float = LV[f]
	var c: Array = CORE
	# The lift lobby faces west: directory and clock on the core's north face, notice board on its south face.
	var an := Vector2(c[0], c[1])
	var bn := Vector2(c[2], c[1])
	var dir := ["Floor 1: Help Desk · Learning Commons · Group study 100A-E · Project rooms 105A-E · Writing Center",
		"Floor 2: Books A-HD · Quiet study · Math Emporium RT 230 · eLearning RT 201/203 · Innerlink",
		"Floor 3: Books M-N, XX · Archives RT 310 · Special Collections RT 321 · Writers' Lab RT 302",
		"Floor 4: closed for construction (July-December 2026)"]
	var at := Kit.on_wall(an, bn, 4.1, y, Vector2(0, -10))
	P.K.wall_sign(at, ["Michael Schwartz Library · Floor %d" % (f + 1)] + dir, {"y": 1.35, "w": 3.8})
	P.K.clock(Kit.on_wall(an, bn, 1.4, y, Vector2(0, -10)), {"y": 2.6, "live": true})
	# (floor 1: clear of the Rhodes Tower doorway in this wall, _rt_core_doors)
	var ats := Kit.on_wall(Vector2(c[0], c[3]), Vector2(c[2], c[3]), 1.4 if f == 0 else 4.0, y, Vector2(0, 10))
	P.K.notice_board(ats, {"seed": 11 + f, "w": 1.6})
	P.K.water_fountain(Kit.on_wall(Vector2(c[2], c[1]), Vector2(c[2], c[3]), 2.0, y, Vector2(10, 2.5)))
	P.K.place("bin", Transform3D(Basis(), Vector3(c[2] + 0.35, y, c[1] + 0.4)))
	P.K.place("bin_recycle", Transform3D(Basis(), Vector3(c[2] + 0.35, y, c[1] + 1.0)))
	# A notice board on the stair's west wall, a clock on its south wall.
	P.K.notice_board(Kit.on_wall(Vector2(STAIR[0], STAIR[1]), Vector2(STAIR[0], STAIR[3]), 2.5, y, Vector2(0, 2.5)), {"seed": 21 + f})
	P.K.clock(Kit.on_wall(Vector2(STAIR[0], STAIR[3]), Vector2(STAIR[2], STAIR[3]), 2.3, y, Vector2(15, 20)), {"y": 2.5, "live": true})
	# Exit signs hung over the main aisles towards the stair.
	for x in [-30.0, 0.0, 25.0]:
		P.K.exit_sign(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(x, y, 8.0)), {"y": LV[f + 1] - LV[f] - 0.6 - 0.25 - 0.42, "hang": true, "to": LV[f + 1] - LV[f] - 0.6})


# --- multimesh props of this chunk -----------------------------------------------------------------------------------

func _multi(name: String, p: Vector3, yaw: float) -> void:
	if not P.K.multi.has(name):
		P.K.multi[name] = [_mesh(name), []]
	P.K.multi[name][1].append(Transform3D(Basis(Vector3.UP, yaw), p))
	if name in ["lib_table", "display_white", "oval_table"]:
		var bb: AABB = P.K.multi[name][0].get_aabb()
		P.K._box_faces(Transform3D(Basis(Vector3.UP, yaw), p), bb.position, bb.end)


static var _cache := {}


func _mesh(name: String) -> ArrayMesh:
	if _cache.has(name):
		return _cache[name]
	var p := PropKit.new()
	if name.begins_with("range_"):
		# A double-faced stack range of n units (n x 0.9 m by 0.6 m): steel uprights and shelves, books as coloured
		# spines (one flat block a unit and shelf; low poly: the whole range is one MultiMesh copy). House style.
		var bits := name.split("_")
		var units := int(bits[1])
		var hs := float(bits[2]) / 10.0
		var H := 2.1 * hs
		var L := units * 0.9
		var steel := 0xb8b4aa
		var levels := 6 if hs > 0.8 else 3
		p.add_aabb(Vector3(-L / 2, 0, -0.012), Vector3(L / 2, H, 0.012), steel)
		p.add_aabb(Vector3(-L / 2, H - 0.03, -0.3), Vector3(L / 2, H, 0.3), steel)
		for lv in levels:
			var yb := 0.08 + lv * (H - 0.1) / levels
			p.add_aabb(Vector3(-L / 2, yb - 0.022, -0.3), Vector3(L / 2, yb, 0.3), steel)
		var cols := [0x7a2a2a, 0x2a4a7a, 0x3a5a3a, 0x8a6a3a, 0x5a3a5a, 0x2a2a2a, 0xb8a888, 0x6a7a8a, 0x9a3a2a, 0x3a3a4a]
		var r := PropKit.Rng.new(int(hs * 100.0) + units)
		for sd: float in [-1.0, 1.0]:
			for u in units + 1:
				var ux := -L / 2 + u * 0.9
				p.add_quad(Vector3(ux - 0.015, 0, sd * 0.3), Vector3(ux + 0.015, 0, sd * 0.3), Vector3(ux + 0.015, H, sd * 0.3), Vector3(ux - 0.015, H, sd * 0.3), steel, 0.0, 0.0, Vector3(0, 0, sd))
			for lv in levels:
				var yb := 0.08 + lv * (H - 0.1) / levels
				for u in units:
					var x0 := -L / 2 + u * 0.9 + 0.02
					var x1 := x0 + 0.86
					var bh := (H - 0.1) / levels - 0.06 - r.next() * 0.08
					if r.next() < 0.08:
						continue
					var zf := sd * (0.27 - r.next() * 0.03)
					var c: int = cols[int(r.next() * cols.size())]
					p.add_quad(Vector3(x0, yb, zf), Vector3(x1, yb, zf), Vector3(x1, yb + bh, zf), Vector3(x0, yb + bh, zf), c, 0.0, 0.0, Vector3(0, 0, sd))
					p.add_quad(Vector3(x0, yb + bh, zf), Vector3(x1, yb + bh, zf), Vector3(x1, yb + bh, 0.0), Vector3(x0, yb + bh, 0.0), c, 0.0, 0.0, Vector3.UP)
	elif name == "chair_task":
		# L9: a black task chair on a five-star base with a yellow-check seat (one colour here).
		p.add_aabb(Vector3(-0.025, 0.06, -0.025), Vector3(0.025, 0.44, 0.025), 0x1e1e20)
		p.add_aabb(Vector3(-0.28, 0.02, -0.03), Vector3(0.28, 0.06, 0.03), 0x1e1e20)
		p.add_aabb(Vector3(-0.03, 0.02, -0.28), Vector3(0.03, 0.06, 0.28), 0x1e1e20)
		p.add_aabb(Vector3(-0.24, 0.44, -0.22), Vector3(0.24, 0.5, 0.22), SEATS["y"])
		p.add_aabb(Vector3(-0.22, 0.55, -0.26), Vector3(0.22, 0.95, -0.21), 0x1e1e20)
	elif name.begins_with("chair_"):
		# L6/L7 wood chair: wood legs and back frame, an upholstered seat (maroon, olive, dark blue or yellow).
		# Low poly (4 boxes): each side's legs and rail as one thin frame, the seat, the back.
		var seat: int = SEATS[name.substr(6)]
		for x in [-0.2, 0.2]:
			p.add_aabb(Vector3(x - 0.016, 0, -0.2), Vector3(x + 0.016, 0.44, 0.2), CHAIR_WOOD)
		p.add_aabb(Vector3(-0.23, 0.42, -0.22), Vector3(0.23, 0.48, 0.22), seat)
		p.add_aabb(Vector3(-0.21, 0.48, -0.225), Vector3(0.21, 0.86, -0.195), seat)
	else:
		match name:
			"lib_table":       # L7 light wood table 1.8 x 0.9
				p.add_aabb(Vector3(-0.9, 0.71, -0.45), Vector3(0.9, 0.75, 0.45), WOOD)
				for x in [-0.84, 0.84]:
					p.add_aabb(Vector3(x - 0.035, 0, -0.4), Vector3(x + 0.035, 0.71, 0.4), 0xa88a5a)
			"oval_table":      # L9 cherry oval table 1.6 x 0.9 on a pedestal (an octagon-ish top of three boxes)
				p.add_aabb(Vector3(-0.8, 0.71, -0.3), Vector3(0.8, 0.75, 0.3), CHERRY)
				p.add_aabb(Vector3(-0.62, 0.71, -0.45), Vector3(0.62, 0.75, 0.45), CHERRY)
				p.add_aabb(Vector3(-0.04, 0, -0.04), Vector3(0.04, 0.71, 0.04), Kit.METAL)
				p.add_aabb(Vector3(-0.3, 0, -0.2), Vector3(0.3, 0.03, 0.2), Kit.METAL)
			"computer":        # monitor and keyboard, sitting on a 0.74 m table top (origin on the floor)
				p.add_aabb(Vector3(-0.08, 0.74, -0.08), Vector3(0.08, 0.75, 0.04), 0x2a2a2c)
				p.add_aabb(Vector3(-0.02, 0.75, -0.04), Vector3(0.02, 0.95, -0.01), 0x2a2a2c)
				p.add_aabb(Vector3(-0.28, 0.88, -0.06), Vector3(0.28, 1.21, -0.03), 0x1e1e20)
				p.add_aabb(Vector3(-0.265, 0.895, -0.0299), Vector3(0.265, 1.195, -0.029), 0x3a5a7a, 0.6)
				p.add_aabb(Vector3(-0.22, 0.74, 0.08), Vector3(0.22, 0.755, 0.22), 0x2a2a2c)
			"carrel":          # study carrel: wood desk, fabric side and back panels to 1.2 m, open to +z
				p.add_aabb(Vector3(-0.5, 0.71, -0.33), Vector3(0.5, 0.75, 0.28), WOOD)
				p.add_aabb(Vector3(-0.52, 0, -0.35), Vector3(-0.48, 1.2, 0.28), 0x8a8478)
				p.add_aabb(Vector3(0.48, 0, -0.35), Vector3(0.52, 1.2, 0.28), 0x8a8478)
				p.add_aabb(Vector3(-0.48, 0.2, -0.35), Vector3(0.48, 1.2, -0.31), 0x8a8478)
				p.add_aabb(Vector3(-0.3, 1.02, -0.31), Vector3(0.3, 1.04, -0.2), 0xfff4dc, 1.2)   # task light
			"display_white":   # L6 white book display shelf, 1.2 wide, books face out
				p.add_aabb(Vector3(-0.6, 0, -0.2), Vector3(0.6, 1.3, 0.2), 0xf0efea)
				var cols := [0x8a2a3a, 0x2a5a8a, 0xc8a030, 0x3a6a4a, 0xe0d8c8]
				for row in 3:
					for i in 4:
						p.add_aabb(Vector3(-0.55 + i * 0.28, 0.15 + row * 0.4, 0.2), Vector3(-0.33 + i * 0.28, 0.45 + row * 0.4, 0.23), cols[(i + row) % cols.size()])
	var m := p.mesh(Kit.material())
	_cache[name] = m
	return m
