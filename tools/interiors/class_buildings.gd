extends SceneTree
## Class buildings: every real classroom outside Berkman Hall, with corridors, stairs, an elevator and a street door
## per building, baked into streamed interior chunks in_CB_<KEY> (parity rows "Five class buildings off the
## Innerlink", "228 real rooms", "Elevators"). Pattern: tools/berkman_layout.py + _bh_floors in
## tools/build_interiors.gd (copied and generalised here, neither file is edited). Furnished with the shared kit
## (tools/interiors/kit.gd).
##
##   godot --headless --path . --script res://tools/interiors/class_buildings.gd
##       -> world/chunks/in_CB_<KEY>.scn, world/manifest_parts/classbuildings.json,
##          data/classbuildings_joins.json (where the Innerlink corridor walls need doorways, integration request),
##          data/classbuildings_layout.json (what was placed where, for checking)
##   ... -- --only=UR,BU     bake some buildings only (the manifest part keeps the others' entries)
##
## Sources and labels: research/class-buildings-2026-12-03.md. In short:
##   * Rooms: every room the Fall 2026 timetable (data/courses.json, CampusNet, collected 2 Dec 2026) puts in these
##     buildings, plus the two rooms the old game's data/innerlink.json and CSU's 2020 room table list without a
##     Fall 2026 section (UR 254 Bonda Room, LB 202 Moot Court). Number and floor (the hundreds digit; under 100 is
##     the lower level): verified. Seats: CSU's 2020 room table where it lists the room (verified), else the
##     largest section cap the timetable puts in it (approximate: a cap, not a chair count).
##   * Positions of rooms, corridors, stairs, elevators and street doors: no reference (no floor plan of these
##     floors was found), placed by the rule below. Floor heights: approximate.
##   * Look: the kit's house style; Center for Innovation in Medical Professions and Washkewicz Hall from their
##     photos (research note, C1-C3, W1-W2).
##
## The rule, per building: a main corridor down the footprint's long axis (Innerlink buildings: on the line of the
## Innerlink corridor's longest leg, so floor 2 is the Innerlink floor and the corridors stack), rooms off both sides
## in number order, sized from their seats; one core (a switchback stair and an elevator) beside the main corridor
## near the street door; the street door at the main corridor's end nearest a street. On the Innerlink floor the
## Innerlink corridor (in_<KEY>, tools/build_interiors.gd) is joined, not rebuilt: rooms may open off it, and my
## corridors stop at its walls; data/classbuildings_joins.json lists where its walls need doorways.

const Kit := preload("res://tools/interiors/kit.gd")
const PropKit := preload("res://tools/outdoor/prop_kit.gd")
const CB_LIFT := preload("res://scripts/world/cb_elevator.gd")
const OUT := "res://world"
const CEIL := 3.0
const GAP := 0.2              # wall thickness between a room and the corridor / its neighbours
const IL_W := 3.6             # Innerlink corridor width (data/innerlink_route.json)
const STAIR_W := 2.8
const STAIR_LAND := 1.5
const STAIR_MID := 1.3
const TREAD := 0.28
const LIFT := 2.4
const MARGIN := 0.5           # rooms keep this far inside the footprint

# The buildings. il: the Innerlink route key (data/innerlink_route.json) for buildings on the Innerlink; hours: the
# data/hours.json key; new: furnished in the newer style (tables and chairs, from photos of buildings since 2010).
const BUILDINGS := [
	{"key": "UR", "codes": ["UR"], "name": "Glickman-Miller Hall (Urban)", "id": 353118744, "il": "UR", "hours": "urban", "new": false},
	{"key": "BU", "codes": ["BU"], "name": "Monte Ahuja Hall (Business)", "id": 353118869, "il": "BU", "hours": "business", "new": false},
	{"key": "LAW", "codes": ["LB"], "name": "Law Building", "id": 353119328, "il": "LAW", "hours": "law_building", "new": false},
	{"key": "MU", "codes": ["MU"], "name": "Music and Communication", "id": 353119166, "il": "MU", "hours": "music_communication", "new": false},
	{"key": "SR", "codes": ["SR", "SI"], "name": "Science and Research Center / Science Building", "id": 353119810, "il": "SR", "hours": "science_research", "new": false},
	{"key": "FH", "codes": ["FH"], "name": "Fenn Hall", "id": 353119811, "il": "FH", "hours": "fenn_hall", "new": false},
	{"key": "WH", "codes": ["WH"], "name": "Washkewicz Hall", "id": 353119884, "il": "", "hours": "washkewicz", "new": true, "look": "wh"},
	{"key": "CH", "codes": ["CH"], "name": "Center for Innovation in Medical Professions (College of Health)", "id": 363490995, "il": "", "hours": "college_of_health", "new": true, "look": "ch"},
	{"key": "TA", "codes": ["TA"], "name": "Middough Building (Theater Arts)", "id": 133048099, "il": "", "hours": "theater_arts", "new": true},
	{"key": "FM", "codes": ["FM"], "name": "Idea Center (Film & Media Arts)", "id": 367473901, "il": "", "hours": "film_media_arts", "new": true},
	{"key": "CM", "codes": ["CM"], "name": "Magnet Building (Ceramics and Manufacturing)", "id": 104247593, "il": "", "hours": "magnet_building", "new": false},
	{"key": "JH", "codes": ["JH"], "name": "Julka Hall", "id": 353119791, "il": "", "hours": "julka", "new": true},
	# The last three (research/class-buildings-rt-pe-hs-2026-12-03.md). split: OSM has one outline (353120090,
	# "Recreation Center") for the Recreation Center and the Physical Education building; CSU's campus map (M1) draws
	# PE as its southern half, so the outline is cut on that line [x, z, dx, dz] (approximate) and the south part kept.
	# rect: Health Sciences has no OSM outline; [cx, cz, length, depth] on the campus grid, read off M1 (approximate).
	# tower: Rhodes Tower's floors above the library (RT_*, below); its ground floor is the library's (in_LB_MSL).
	# max_main: the main corridor stops this far from the street door (a long building with few rooms).
	{"key": "PE", "codes": ["PE"], "name": "Physical Education Building", "id": 353120090, "split": [352.5, -113.75, 1.0, -0.122], "il": "", "hours": "physical_education", "new": false, "look": "pe", "max_main": 60.0},
	{"key": "HS", "codes": ["HS"], "name": "Health Sciences Building", "id": 0, "rect": [328.5, -49.0, 46.0, 17.0], "door_end": "east", "replaces": [353120089], "il": "", "hours": "health_sciences", "new": false},
	{"key": "RT", "codes": ["RT"], "name": "Rhodes Tower", "id": 0, "tower": true, "il": "", "hours": "rhodes_tower", "new": false, "skip": ["RT 230"]},
]

# Rhodes Tower (tower: true). The library bake (tools/interiors/library.gd, not mine) builds the podium floors 1 to 4
# in its local frame (origin, turn) with the tower core hollow at x -1.6..4.0, z -1.4..6.4 and RT 230 (Math Emporium,
# 25 seats) on floor 2, so RT 230 is counted there and not built again. The tower's stair and elevator stand in that
# hollow: the stair door on the core's east face, the elevator door on its south face; on floor 1 they open onto the
# library's lift lobby through doorways cut in the library's core walls (meta "il_joins", chunk in_LB_MSL).
const RT_ORIGIN := Vector2(-27.0, -76.45)
const RT_ANGLE := 0.14395
const RT_PLATE := [-17.9, -18.15, 17.9, 18.15]        # inside the tower model's walls (models/rhodes-tower.glb, 36.6 x 37.1 m)
const RT_CORE := [-4.2, -1.4, 4.0, 6.4]                 # the library's tower core (library.gd CORE)
# Floor heights: 1 to 4 the library's (podium model storeys); 9 and up on the tower model's window bands (3.55 m apart,
# the floor 0.8 m under each sill: approximate); 5 to 8 evenly between.
const RT_FY := {1: 0.0, 2: 4.6, 3: 8.6, 4: 12.6, 5: 17.68, 6: 22.76, 7: 27.84, 8: 32.92, 9: 38.0, 10: 41.55, 11: 45.1,
	12: 48.65, 13: 52.2, 14: 55.75, 15: 59.3}

# Room-level look and kind, from CSU's Physical Therapy facilities page and its photo of PE 211 (research note PE1, PE2).
const ROOM_EXTRA := {
	"PE 211": {"kind": "lab", "plinth": true, "tvs": true, "floor": 0x8e8e8a,
		"look": "Look from CSU's photo of this room (PE1): white walls, a lay-in ceiling with long light panels, a grey speckled vinyl floor, black padded treatment tables (one per pair of students, PE2) and wall TVs; their places: no reference."},
	"PE 201": {"tvs": true, "look": "Flat-screen TVs: CSU's facilities page says this room has them (PE2); where they hang: no reference."},
	"HS 11": {"kind": "lab", "look": "CSU's facilities page calls HS 011 a classroom/lab (PE2); no photo was found, so its look is house style."},
}

# CSU "Room Dimensions and Capacities" (2020-02-25), viewed 3 Dec 2026 (research note, T3).
const CSU_TABLE := {
	"LB 202": [94, "CSU room table (2020): Moot Court, 94 fixed seats"],
	"UR 241": [40, "CSU room table (2020): Sweet Room, 40 in classroom layout (50 as a lecture)"],
	"UR 254": [80, "CSU room table (2020): Bonda Room, 80 at round tables"],
}
const NAMES := {"LB 202": "Moot Court", "UR 241": "Sweet Room", "UR 254": "Bonda Room"}

var route: Dictionary
var world: Dictionary
var roads: Array = []          # [[a, b]] named street centrelines (for which end gets the street door)
var joins := {}                # key -> [[ax, az, bx, bz, h]] doorways the Innerlink corridor walls need (floor 2)
var ext_joins := {}            # key -> {chunk, y, ytop, spans}: doorways another chunk's walls need (RT: the library)
var layout := {}               # key -> what was placed (data/classbuildings_layout.json)

# Per building being built.
var B: Dictionary
var P: PackedVector2Array      # footprint (world x/z)
var fy := {}                   # floor -> y
var floors: Array = []         # every floor from the lowest to the highest (stairs stop at all of them)
var built: Array = []          # floors with corridors (and rooms)
var kits := {}                 # floor -> Kit (its node "F<floor>"); "core" -> Kit for the stair and shafts
var zones: Array
var rooms_meta: Array
var entrances: Array
var lifts: Array
var openings := {}             # floor -> [{p, w, h}] doorways in my corridor walls
var corr := {}                 # floor -> [PackedVector2Array] my corridor floor polygons
var segs := {}                 # floor -> [{a, b, w, kind}] corridor centrelines rooms can open off
var reserved := {}             # floor -> [PackedVector2Array]
var buffer: Array = []         # the Innerlink corridor polygons in this building (floor 2)
var main_a: Vector2
var main_b: Vector2
var main_w := 2.6
var door_end := 0              # 0: the street door at main_a, 1: at main_b
var placed_n := 0
var missing: Array = []
var cb_extra := {}             # more for meta "cb" (Rhodes Tower: its spur corridor)


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	var only: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7).split(",")
	route = JSON.parse_string(FileAccess.get_file_as_string("res://data/innerlink_route.json"))
	world = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	for r in world.roads:
		if r.get("k", "") == "road" and String(r.get("n", "")) != "" and r.get("c", "") in ["primary", "secondary", "tertiary", "residential", "unclassified"]:
			var p: Array = r.p
			for i in range(0, p.size() - 2, 2):
				var a := Geo.to_world(p[i], p[i + 1])
				var b := Geo.to_world(p[i + 2], p[i + 3])
				roads.append([Vector2(a.x, a.z), Vector2(b.x, b.z)])
	var all_rooms := _rooms()
	var part_path := OUT + "/manifest_parts/classbuildings.json"
	var part := {"chunks": []}
	if FileAccess.file_exists(part_path):
		part = JSON.parse_string(FileAccess.get_file_as_string(part_path))
	var jpath := "res://data/classbuildings_joins.json"
	if FileAccess.file_exists(jpath):
		var jd: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(jpath))
		joins = jd.get("joins", {})
		ext_joins = jd.get("other", {})
	var lpath := "res://data/classbuildings_layout.json"
	if FileAccess.file_exists(lpath):
		layout = JSON.parse_string(FileAccess.get_file_as_string(lpath)).get("buildings", {})
	var total := 0
	var total_missing := []
	for b in BUILDINGS:
		if not only.is_empty() and not b.key in only:
			continue
		var skip: Array = b.get("skip", [])
		var list: Array = all_rooms.filter(func(r): return r.building in b.codes and not r.num in skip)
		var entry := _building(b, list)
		part.chunks = part.chunks.filter(func(c): return c.id != entry.id)
		part.chunks.append(entry)
		total += placed_n
		total_missing.append_array(missing)
	part["note"] = "Class buildings (tools/interiors/class_buildings.gd). Interior chunks in_CB_<KEY>, kind interior."
	_write(part_path, part)
	_write(jpath, {"note": "Doorways the Innerlink corridor walls (tools/build_interiors.gd _corridors) need where the class buildings' floor 2 (tools/interiors/class_buildings.gd) meets them: [ax, az, bx, bz, height] world metres along the wall, from y 4.6. See docs/parts/classbuildings.md, integration request 1. 'other': doorways other chunks' walls need (RT: the library's tower core walls on floor 1, chunk in_LB_MSL, from y 0; integration request 8).", "y": route.y, "joins": joins, "other": ext_joins})
	_write(lpath, {"note": "What tools/interiors/class_buildings.gd placed: every position here is no reference (a rule).", "buildings": layout})
	print("CLASSBUILDINGS %d rooms placed, %d missing %s, in %d ms" % [total, total_missing.size(), total_missing, Time.get_ticks_msec() - t0])
	quit()


static func _write(path: String, d: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d, "\t"))
	f.close()


# --- the rooms: timetable, old room list, CSU's table ------------------------------------------------------------

func _rooms() -> Array:
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/courses.json"))
	var cap := {}
	var n := {}
	for row in c.rows:
		var room := String(row[8])
		cap[room] = maxi(int(cap.get(room, 0)), int(row[5]))
		n[room] = int(n.get(room, 0)) + 1
	var kinds := {}
	var il: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/innerlink.json"))
	for r in il.rooms:
		var num := String(r.n).get_slice(" ", 0) + " " + String(r.n).get_slice(" ", 1)
		kinds[num] = String(r.k)
		if r.get("real", false) and CSU_TABLE.has(num) and not cap.has(num):
			cap[num] = 0
	var out := []
	for room in cap:
		var parts := String(room).split(" ")
		if parts.size() != 2:
			continue
		var digits := ""
		for ch in parts[1]:
			if ch >= "0" and ch <= "9":
				digits += ch
			else:
				break
		if digits == "":
			continue
		var num := int(digits)
		var fl := 0 if num < 100 else num / 100
		var seats: int = cap[room]
		var src := "the largest section cap CSU's Fall 2026 timetable puts in it (a cap, not a chair count): approximate"
		var note := ""
		if CSU_TABLE.has(room):
			seats = CSU_TABLE[room][0]
			src = CSU_TABLE[room][1] + ": verified"
			if int(cap[room]) > 0 and int(cap[room]) != seats:
				note = "The Fall 2026 timetable caps its largest section at %d." % cap[room]
			elif int(cap[room]) == 0:
				note = "No Fall 2026 section meets here; the room is in CSU's 2020 table and the old game's room list."
		var kind: String = kinds.get(room, "class")
		if kind not in ["class", "lecture", "lab"]:
			kind = "class"
		if seats >= 90:
			kind = "lecture"
		var ex: Dictionary = ROOM_EXTRA.get(room, {})
		kind = ex.get("kind", kind)
		out.append({"num": room, "building": parts[0], "floor": fl, "seats": maxi(seats, 1), "src": src, "note": note,
			"kind": kind, "sections": n.get(room, 0), "sort": num * 10 + (parts[1].length() - digits.length()), "extra": ex})
	out.sort_custom(func(a, b): return a.sort < b.sort if a.sort != b.sort else a.num < b.num)
	return out


# --- one building --------------------------------------------------------------------------------------------------

func _building(b: Dictionary, list: Array) -> Dictionary:
	B = b
	var tower: bool = b.get("tower", false)
	P = PackedVector2Array()
	if b.has("rect"):
		var rc: Array = b.rect
		P = _grid_rect(Vector2(rc[0], rc[1]), rc[2] / 2.0, rc[3] / 2.0)
	elif tower:
		P = PackedVector2Array([_rt(Vector2(RT_PLATE[0], RT_PLATE[1])), _rt(Vector2(RT_PLATE[2], RT_PLATE[1])),
			_rt(Vector2(RT_PLATE[2], RT_PLATE[3])), _rt(Vector2(RT_PLATE[0], RT_PLATE[3]))])
	else:
		for w in world.buildings:
			if int(w.id) == int(b.id):
				P = Geo.ring2d(w.r)
				break
	if Geometry2D.is_polygon_clockwise(P):
		P.reverse()
	if b.has("split"):
		P = _split(P, b.split)
	var il: bool = b.il != ""
	# Floors: 1 always; 2 (the Innerlink floor) on the route; every floor a room is on; all between for the stair.
	var want := {1: true}
	if il:
		want[2] = true
	for r in list:
		want[int(r.floor)] = true
	built = want.keys()
	built.sort()
	floors = range(built[0], built[-1] + 1)
	fy = {}
	for f in floors:
		if tower:
			fy[f] = RT_FY[f]
		elif il:
			fy[f] = -4.2 if f == 0 else (0.0 if f == 1 else route.y + 4.2 * (f - 2))
		else:
			fy[f] = -4.0 if f == 0 else 4.0 * (f - 1)
	kits = {"core": Kit.new()}
	for f in built:
		kits[f] = Kit.new()
	zones = []
	rooms_meta = []
	entrances = []
	lifts = []
	openings = {}
	corr = {}
	segs = {}
	reserved = {}
	for f in floors:
		openings[f] = []
		corr[f] = []
		segs[f] = []
		reserved[f] = []
	buffer = []
	joins.erase(b.key)
	ext_joins.erase(b.key)
	placed_n = 0
	missing = []
	if il:
		_innerlink_buffer()
	main_w = IL_W if il else 2.6
	var spur := {}
	if tower:
		# On the tower floors: the main corridor along the core's east face (the stair doors), a spur along its south
		# face (the elevator doors) to the west side. No reference: a rule round the library plan's core.
		main_a = _rt(Vector2(RT_CORE[2] + main_w / 2.0, RT_PLATE[1] + 1.0))
		main_b = _rt(Vector2(RT_CORE[2] + main_w / 2.0, RT_PLATE[3] - 1.0))
		spur = {"a": _rt(Vector2(RT_PLATE[0] + 1.0, RT_CORE[3] + main_w / 2.0)), "b": _rt(Vector2(RT_CORE[2] + main_w / 2.0, RT_CORE[3] + main_w / 2.0)), "w": main_w, "kind": "main"}
		door_end = 1
		cb_extra = {"spur": [spur.a, spur.b]}
	else:
		cb_extra = {}
		_main_line()
		_pick_door_end()
		if b.has("max_main") and main_a.distance_to(main_b) > float(b.max_main):
			var u := (main_b - main_a).normalized()
			if door_end == 0:
				main_b = main_a + u * float(b.max_main)
			else:
				main_a = main_b - u * float(b.max_main)
	if OS.get_cmdline_user_args().has("--debug"):
		print("  %s main %s -> %s  buffer %s" % [b.key, main_a, main_b, buffer])
	# Corridors (centrelines and floor polygons) per built floor.
	var main_poly := _seg_poly(main_a, main_b, main_w)
	if tower:
		main_poly = _merge([_seg_poly(spur.a, spur.b, main_w)], main_poly)[-1]
	if tower:
		var core_poly := PackedVector2Array([_rt(Vector2(RT_CORE[0], RT_CORE[1])), _rt(Vector2(RT_CORE[2], RT_CORE[1])),
			_rt(Vector2(RT_CORE[2], RT_CORE[3])), _rt(Vector2(RT_CORE[0], RT_CORE[3]))])
		for g in floors:
			reserved[g].append(_grow(core_poly, GAP - 0.02))
	for f in built:
		if tower and f == 1:
			continue                         # floor 1 is the library's (in_LB_MSL)
		segs[f].append({"a": main_a, "b": main_b, "w": main_w, "kind": "main"})
		if tower:
			segs[f].append(spur)
		var polys := [main_poly]
		if il and f == 2:
			polys = _minus(polys, buffer)
			for path in _il_paths():
				for i in path.size() - 1:
					segs[f].append({"a": path[i], "b": path[i + 1], "w": IL_W, "kind": "il"})
			for bp in buffer:
				reserved[f].append(_grow(bp, GAP - 0.02))
		corr[f] = polys
		for cp in polys:
			reserved[f].append(_grow(cp, GAP - 0.02))
	# The street door end (picked above), the core beside the main corridor near it (Rhodes Tower: in the library's
	# core hollow), the vestibule.
	var core := _rt_core() if tower else _place_core()
	# Rooms, floor by floor, in number order.
	var placed := []
	for f in built:
		# First with a back aisle by each door; if a room does not fit, the whole floor again without (as tight as
		# the seats allow; the door then goes in the back corner).
		var keep: Array = reserved[f].duplicate()
		for tight in [false, true]:
			reserved[f] = keep.duplicate()
			var got_f := []
			var miss_f := []
			for r in list:
				if int(r.floor) != f:
					continue
				var got := _place_room(f, r, tight)
				if got.is_empty():
					miss_f.append(r.num)
				else:
					got_f.append(got)
			if miss_f.is_empty() or tight:
				placed.append_array(got_f)
				missing.append_array(miss_f)
				break
	placed_n = placed.size()
	# Build.
	for r in placed:
		_room(r)
	if floors.size() > 1:
		_stair(core.stair)
		_lift(core.lift)
	if not tower:
		_entrance()                    # Rhodes Tower: in through the library's street door (its floor 1)
	for f in built:                    # last: the doorways above are cut into the corridor walls
		_corridor(f)
	_dress(core)
	if tower:
		_rt_ground()
	return _save(placed, core)


# --- Rhodes Tower, Health Sciences, Physical Education: footprints and the tower core ----------------------------------

## A point in the library's local frame (tools/interiors/library.gd ORIGIN, ANGLE) on the map.
static func _rt(p: Vector2) -> Vector2:
	return RT_ORIGIN + p.rotated(-RT_ANGLE)


## A rectangle on the campus grid (turned as the library, Euclid Avenue and the class buildings are), centre c.
static func _grid_rect(c: Vector2, hu: float, hv: float) -> PackedVector2Array:
	var u := Vector2(1, 0).rotated(-RT_ANGLE)
	var v := Vector2(-u.y, u.x)
	return PackedVector2Array([c - u * hu - v * hv, c + u * hu - v * hv, c + u * hu + v * hv, c - u * hu + v * hv])


## The part of footprint p on the right of line s = [x, z, dx, dz] (south of it for an eastward line), the largest piece.
static func _split(p: PackedVector2Array, s: Array) -> PackedVector2Array:
	var o := Vector2(s[0], s[1])
	var u := Vector2(s[2], s[3]).normalized()
	var n := Vector2(-u.y, u.x)
	var half := PackedVector2Array([o - u * 500.0, o + u * 500.0, o + u * 500.0 + n * 500.0, o - u * 500.0 + n * 500.0])
	if Geometry2D.is_polygon_clockwise(half):
		half.reverse()
	var best := PackedVector2Array()
	for q in Geometry2D.intersect_polygons(p, half):
		if Geometry2D.is_polygon_clockwise(q):
			continue
		if best.size() < 3 or absf(_area(q)) > absf(_area(best)):
			best = q
	return best


## The tower's stair and elevator in the library's core hollow (local x -1.6..4.0, z -1.4..6.4). The stair: its door
## wall on the core's east face (doorways at x 4.0), running south along it. The elevator: its doors on the south face
## (z 6.4), west of the stair. Same {stair, lift, poly} as _place_core().
func _rt_core() -> Dictionary:
	var L := _stair_len()
	var sf := frame(_rt(Vector2(RT_CORE[2] - GAP, RT_CORE[1] + 0.1)), Vector2.ZERO, _rt(Vector2(-1, 0)) - _rt(Vector2.ZERO), 0.0)
	var lf := frame(_rt(Vector2(0.95, RT_CORE[3] - GAP)), Vector2.ZERO, _rt(Vector2(0, -1)) - _rt(Vector2.ZERO), 0.0)
	var poly := PackedVector2Array([_rt(Vector2(RT_CORE[0], RT_CORE[1])), _rt(Vector2(RT_CORE[2], RT_CORE[1])),
		_rt(Vector2(RT_CORE[2], RT_CORE[3])), _rt(Vector2(RT_CORE[0], RT_CORE[3]))])
	if L > RT_CORE[3] - RT_CORE[1] - 0.2:
		push_error("RT: the stair (%.2f m) does not fit the core" % L)
	return {"stair": {"frame": sf, "len": L}, "lift": {"frame": lf}, "poly": poly}


## Floor 1 of Rhodes Tower is the library's: only the doorways into the core (cut into the library's walls through
## il_joins) and a sign beside them are mine.
func _rt_ground() -> void:
	var K: Kit = kits[1]
	var a := _rt(Vector2(RT_CORE[2], RT_CORE[1]))
	var b := _rt(Vector2(RT_CORE[2], RT_CORE[3]))
	var at := Kit.on_wall(a, b, 4.0, 0.0, _rt(Vector2(RT_CORE[2] + 5.0, 2.5)))
	at.origin += at.basis.z * 0.012                      # clear of the library's own wall
	var nums := rooms_meta.map(func(r): return String(r.num))
	var lines := ["Rhodes Tower", "Floors %s" % ", ".join(built.filter(func(f): return f != 1).map(func(f): return str(f))), " · ".join(nums), "Stairs · Elevator"]
	K.wall_sign(at, lines, {"y": 1.45, "w": _sign_w(lines)})
	_zone(PackedVector2Array([_rt(Vector2(RT_CORE[2], 3.6)), _rt(Vector2(RT_CORE[2] + 1.0, 3.6)), _rt(Vector2(RT_CORE[2] + 1.0, 5.8)), _rt(Vector2(RT_CORE[2], 5.8))]),
		-0.5, CEIL + 0.5, "Rhodes Tower, floor 1: the tower stair door, off the library's lift lobby. That the library holds the tower's lower floors: CSU (RT2). Where the tower's stair and elevator doors are: no reference (placed in the library plan's tower core).")


# --- frames and polygons -------------------------------------------------------------------------------------------

## A right-handed frame on the floor: origin o (2D) at height y, local +x along u, +z the other way along n.
static func frame(o: Vector2, u: Vector2, into: Vector2, y: float) -> Transform3D:
	var z := Vector3(into.x, 0, into.y).normalized()
	var x := Vector3.UP.cross(z)                 # x = y × z keeps the frame right-handed
	if x.dot(Vector3(u.x, 0, u.y)) < 0.0:
		pass                                      # x runs the other way along the corridor: fine, callers use x as given
	return Transform3D(Basis(x, Vector3.UP, z), Vector3(o.x, y, o.y))


static func p2(t: Transform3D, x: float, z: float) -> Vector2:
	var p := t * Vector3(x, 0, z)
	return Vector2(p.x, p.z)


static func rect_poly(t: Transform3D, x0: float, z0: float, x1: float, z1: float) -> PackedVector2Array:
	var poly := PackedVector2Array([p2(t, x0, z0), p2(t, x1, z0), p2(t, x1, z1), p2(t, x0, z1)])
	if Geometry2D.is_polygon_clockwise(poly):
		poly.reverse()
	return poly


func _seg_poly(a: Vector2, b: Vector2, w: float) -> PackedVector2Array:
	var u := (b - a).normalized()
	var n := Vector2(-u.y, u.x) * (w / 2.0)
	var poly := PackedVector2Array([a - n, b - n, b + n, a + n])
	if Geometry2D.is_polygon_clockwise(poly):
		poly.reverse()
	return poly


static func _grow(p: PackedVector2Array, d: float) -> PackedVector2Array:
	var g := Geometry2D.offset_polygon(p, d, Geometry2D.JOIN_MITER)
	for q in g:
		if not Geometry2D.is_polygon_clockwise(q):
			return q
	return p


static func _minus(polys: Array, cut: Array) -> Array:
	var out := polys
	for c in cut:
		var nxt := []
		for p in out:
			for q in Geometry2D.clip_polygons(p, c):
				if Geometry2D.is_polygon_clockwise(q):
					continue
				# Open the shape (shrink, grow back, keep inside q): slivers along the Innerlink's edge go.
				for e in Geometry2D.offset_polygon(q, -0.4, Geometry2D.JOIN_MITER):
					if Geometry2D.is_polygon_clockwise(e):
						continue
					for g in Geometry2D.offset_polygon(e, 0.4, Geometry2D.JOIN_MITER):
						if Geometry2D.is_polygon_clockwise(g):
							continue
						for k in Geometry2D.intersect_polygons(g, q):
							if not Geometry2D.is_polygon_clockwise(k) and absf(_area(k)) > 0.5:
								nxt.append(k)
		out = nxt
	return out


static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size():
		a += p[i].cross(p[(i + 1) % p.size()])
	return a / 2.0


static func _perimeter(p: PackedVector2Array) -> float:
	var l := 0.0
	for i in p.size():
		l += p[i].distance_to(p[(i + 1) % p.size()])
	return l


static func _merge(list: Array, p: PackedVector2Array) -> Array:
	var cur := p
	var rest := []
	for q in list:
		var m := Geometry2D.merge_polygons(cur, q)
		var outer := m.filter(func(x): return not Geometry2D.is_polygon_clockwise(x))
		if outer.size() == 1:
			cur = outer[0]
		else:
			rest.append(q)
	rest.append(cur)
	return rest


func _edge_dist(q: Vector2, poly: PackedVector2Array) -> float:
	var d := INF
	for i in poly.size():
		d = minf(d, q.distance_to(Geometry2D.get_closest_point_to_segment(q, poly[i], poly[(i + 1) % poly.size()])))
	return d


## Rect (as a polygon) inside the footprint with MARGIN to spare: corners and edge midpoints tested.
func _fits(poly: PackedVector2Array) -> bool:
	for i in poly.size():
		for q in [poly[i], (poly[i] + poly[(i + 1) % poly.size()]) / 2.0]:
			if not Geometry2D.is_point_in_polygon(q, P) or _edge_dist(q, P) < MARGIN:
				return false
	return true


func _clear(f: int, poly: PackedVector2Array) -> bool:
	var shrunk := _grow(poly, -0.02)
	var bb := _bbox(shrunk)
	for r in reserved[f]:
		if not bb.intersects(_bbox(r)):
			continue
		if not Geometry2D.intersect_polygons(shrunk, r).is_empty():
			return false
	return true


static func _bbox(p: PackedVector2Array) -> Rect2:
	var r := Rect2(p[0], Vector2.ZERO)
	for q in p:
		r = r.expand(q)
	return r


# --- the Innerlink in this building ----------------------------------------------------------------------------------

func _il_paths() -> Array:
	var out := []
	for path in route.corridors[B.il]:
		var pts := []
		for p in path:
			pts.append(Vector2(p[0], p[1]))
		var dedup := [pts[0]]
		for p in pts.slice(1):
			if p.distance_to(dedup[-1]) > 0.05:
				dedup.append(p)
		if dedup.size() >= 2:
			out.append(dedup)
	return out


## The Innerlink corridor's floor polygons here, as tools/build_interiors.gd _corridors() builds them.
func _innerlink_buffer() -> void:
	var union := []
	for pts in _il_paths():
		var q: Array = pts.duplicate()
		q[0] = q[0] + (q[0] - q[1]).normalized() * 0.6
		for p in Geometry2D.offset_polyline(PackedVector2Array(q), IL_W / 2.0, Geometry2D.JOIN_MITER, Geometry2D.END_BUTT):
			union = _merge(union, p)
	for p in union:
		if not Geometry2D.is_polygon_clockwise(p):
			buffer.append(p)


# --- the main corridor -----------------------------------------------------------------------------------------------

## Inside intervals of the line o + t u (t along u) through the footprint, as [[t0, t1]].
func _intervals(o: Vector2, u: Vector2) -> Array:
	var ts := []
	for i in P.size():
		var a: Vector2 = P[i]
		var b: Vector2 = P[(i + 1) % P.size()]
		var d := b - a
		var den := u.cross(d)
		if absf(den) < 1e-9:
			continue
		var t := (a - o).cross(d) / den
		var s := (a - o).cross(u) / den
		if s >= 0.0 and s < 1.0:
			ts.append(t)
	ts.sort()
	var out := []
	for i in range(0, ts.size() - 1, 2):
		out.append([ts[i], ts[i + 1]])
	return out


## The usable stretch of a corridor of width w on line (o, u): where both its edges are inside, 0.8 m from the
## ends. The longest one, or the one containing near_t if given.
func _stretch(o: Vector2, u: Vector2, w: float, near_t := NAN) -> Array:
	var n := Vector2(-u.y, u.x)
	var best := []
	var best_len := 0.0
	for iv in _intervals(o, u):
		var t0: float = iv[0]
		var t1: float = iv[1]
		for s in [-1.0, 1.0]:
			var lo := t0
			var hi := t0
			for jv in _intervals(o + n * s * w / 2.0, u):
				var a := maxf(t0, jv[0])
				var b := minf(t1, jv[1])
				if b - a > hi - lo:
					lo = a
					hi = b
			t0 = lo
			t1 = hi
		t0 += 0.8
		t1 -= 0.8
		if t1 - t0 < 4.0:
			continue
		if not is_nan(near_t) and near_t >= t0 - 1.0 and near_t <= t1 + 1.0:
			return [t0, t1]
		if t1 - t0 > best_len:
			best_len = t1 - t0
			best = [t0, t1]
	return best


func _main_line() -> void:
	# The long axis of the smallest rectangle round the footprint.
	var best := INF
	var axis := Vector2.RIGHT
	for i in P.size():
		var d: Vector2 = (P[(i + 1) % P.size()] - P[i]).normalized()
		if d == Vector2.ZERO:
			continue
		var n := Vector2(-d.y, d.x)
		var u0 := INF; var u1 := -INF; var v0 := INF; var v1 := -INF
		for p in P:
			u0 = minf(u0, p.dot(d)); u1 = maxf(u1, p.dot(d)); v0 = minf(v0, p.dot(n)); v1 = maxf(v1, p.dot(n))
		if (u1 - u0) * (v1 - v0) < best:
			best = (u1 - u0) * (v1 - v0)
			axis = d if (u1 - u0) >= (v1 - v0) else n
	var c := Vector2.ZERO
	for p in P:
		c += p
	c /= P.size()
	var w := IL_W if B.il != "" else 2.6
	if B.il != "":
		# On the line of the Innerlink corridor's longest leg, when that gives a corridor 20 m or more.
		var leg := []
		var leg_len := 0.0
		for path in _il_paths():
			for i in path.size() - 1:
				if path[i].distance_to(path[i + 1]) > leg_len:
					leg_len = path[i].distance_to(path[i + 1])
					leg = [path[i], path[i + 1]]
		var u: Vector2 = (leg[1] - leg[0]).normalized()
		var st := _stretch(leg[0], u, w, leg_len / 2.0)
		if not st.is_empty() and st[1] - st[0] >= 20.0:
			main_a = leg[0] + u * st[0]
			main_b = leg[0] + u * st[1]
			return
		c = leg[1]                           # else: along the long axis, through the leg's inner end
	# The long axis, shifted across to the line with the longest corridor (nearest the centre on a tie).
	var n := Vector2(-axis.y, axis.x)
	var got := []
	var got_score := -INF
	for k in range(-40, 41):
		var o := c + n * (k * 0.5)
		var st := _stretch(o, axis, w)
		if st.is_empty():
			continue
		var score: float = st[1] - st[0] - absf(k) * 0.05
		if B.il != "" and absf(k * 0.5) > 2.0:
			score -= 30.0                    # Innerlink buildings: keep crossing the Innerlink leg
		if score > got_score:
			got_score = score
			got = [o + axis * st[0], o + axis * st[1]]
	main_a = got[0]
	main_b = got[1]


func _pick_door_end() -> void:
	if B.get("door_end", "") == "east":              # the side the campus map shows (HS: its east end, on the drive)
		door_end = 0 if main_a.x >= main_b.x else 1
		return
	var d := [INF, INF]
	for e in 2:
		var p := main_a if e == 0 else main_b
		for r in roads:
			d[e] = minf(d[e], p.distance_to(Geometry2D.get_closest_point_to_segment(p, r[0], r[1])))
	door_end = 0 if d[0] <= d[1] else 1


# --- placing rooms and the core --------------------------------------------------------------------------------------

## Slots along segment s on side sd (+1 / -1 across it): the frame of a room `len` long, `depth` deep whose
## corridor-side corner is t metres along. Returns the frame, or an empty Transform3D... via [ok, frame, poly].
func _slot(f: int, s: Dictionary, sd: float, t: float, length: float, depth: float) -> Array:
	var u: Vector2 = (s.b - s.a).normalized()
	var n := Vector2(-u.y, u.x) * sd
	var o: Vector2 = s.a + u * t + n * (s.w / 2.0 + GAP)
	var fr := frame(o, u, n, fy[f])
	# frame() makes x = up × into; if that runs against u, start the room from the other end.
	if Vector2(fr.basis.x.x, fr.basis.x.z).dot(u) < 0.0:
		fr = frame(o + u * length, u, n, fy[f])
	var poly := rect_poly(fr, 0.0, 0.0, length, depth)
	return [fr, poly]


func _place_room(f: int, r: Dictionary, tight := false) -> Dictionary:
	var lab: bool = r.kind == "lab"
	var tables: bool = (B.new or lab) and r.kind != "lecture"
	var depths := [12.0, 10.0, 9.0, 8.0, 14.0] if r.seats >= 90 else [8.0, 7.0, 6.0, 5.0, 9.0, 10.0]
	for depth in depths:
		var sz := _size(r.seats, depth, tables, lab, tight)
		if sz.is_empty():
			continue
		for s in segs[f]:
			var L: float = s.a.distance_to(s.b)
			for sd in [1.0, -1.0]:
				var t := 0.3
				while t + sz.len <= L - 0.3:
					var got := _slot(f, s, sd, t, sz.len, depth)
					if _fits(got[1]) and _clear(f, got[1]):
						reserved[f].append(_grow(got[1], GAP - 0.02))
						var out := r.duplicate()
						out.merge({"f": f, "frame": got[0], "poly": got[1], "len": sz.len, "depth": depth, "rows": sz.rows,
							"per_row": sz.per_row, "tables": tables, "lab": lab, "on": s.kind, "seg": s, "tight": tight})
						return out
					t += 0.5
	return {}


## Room length for `seats` in a room `depth` deep: tablet-arm chairs 0.65 m apart in rows 0.95 m apart, or tables
## of two (1.5 m) in rows 1.5 m apart (1.8 m in labs); 2.4 m in front for the board and the teacher.
func _size(seats: int, depth: float, tables: bool, lab: bool, tight := false) -> Dictionary:
	if tables:
		var nt := int((depth - 1.2) / 1.6)
		if nt < 1:
			return {}
		var per := nt * 2
		var rows := ceili(float(seats) / per)
		var pitch := 1.8 if lab else 1.5
		return {"len": maxf(6.0, 2.6 + rows * pitch + (0.6 if tight else 1.6)), "rows": rows, "per_row": per}      # a 1.6 m back aisle by the door
	var per_row := int((depth - 1.6) / 0.65)
	if per_row < 1:
		return {}
	var rows := ceili(float(seats) / per_row)
	return {"len": maxf(6.0, 2.4 + rows * 0.95 + (0.9 if tight else 1.8)), "rows": rows, "per_row": per_row}     # a back aisle by the door


func _stair_len() -> float:
	var nmax := 0
	for i in floors.size() - 1:
		nmax = maxi(nmax, ceili((fy[floors[i + 1]] - fy[floors[i]]) / 2.0 / 0.18))
	if floors.size() < 2:
		nmax = 2
	return STAIR_LAND + (nmax - 1) * TREAD + STAIR_MID


## The core: a stair (its long side on the corridor) and an elevator beside it, off the main corridor near the
## street door, at the first place that is clear on every floor.
func _place_core() -> Dictionary:
	if floors.size() < 2:                         # one storey: no stair or elevator
		return {"poly": PackedVector2Array([main_a, main_a, main_a, main_a])}
	var L := _stair_len()
	var need := L + GAP + LIFT
	var s := {"a": main_a, "b": main_b, "w": main_w, "kind": "main"}
	if door_end == 1:
		s = {"a": main_b, "b": main_a, "w": main_w, "kind": "main"}
	var length: float = main_a.distance_to(main_b)
	# Innerlink buildings: first look for a place where the floor 2 landings open onto this building's own corridor
	# (not the Innerlink, whose wall is another chunk's and has no doorway until the joins patch is in).
	for strict in ([true, false] if B.il != "" and corr.has(2) else [false]):
		for start in [4.0, 2.0, 7.0, 10.0, 14.0, 18.0, 24.0, 30.0, 0.5]:
			for sd in [1.0, -1.0]:
				if start + need > length:
					continue
				if strict and not _own_landing(s, sd, start, need):
					continue
				var got := _try_core(s, sd, start, need, L)
				if not got.is_empty():
					return got
	push_error("%s: no room for the core" % B.key)
	return {}


func _own_landing(s: Dictionary, sd: float, start: float, need: float) -> bool:
	var u: Vector2 = (s.b - s.a).normalized()
	var n := Vector2(-u.y, u.x) * sd
	for x: float in [0.5, need / 2.0, need - 0.5]:
		var q: Vector2 = s.a + u * (start + x) + n * (float(s.w) / 2.0 - 0.6)
		var mine := false
		for cp in corr[2]:
			if Geometry2D.is_point_in_polygon(q, cp):
				mine = true
		for bp in buffer:
			if Geometry2D.is_point_in_polygon(q, bp):
				mine = false
		if not mine:
			return false
	return true


func _try_core(s: Dictionary, sd: float, start: float, need: float, L: float) -> Dictionary:
	var res := []
	for f in floors:
		var got := _slot(f, s, sd, start, need, STAIR_W)
		if not _fits(got[1]) or (f in built and not _clear(f, got[1])):
			return {}
		res = got
	var fr0: Transform3D = res[0]
	var u: Vector2 = (s.b - s.a).normalized()
	var ux := Vector2(fr0.basis.x.x, fr0.basis.x.z)
	# Stair first from the door end, then the elevator.
	var stair_x := 0.0 if ux.dot(u) > 0.0 else LIFT + GAP
	var lift_x := L + GAP if ux.dot(u) > 0.0 else 0.0
	for f in floors:
		reserved[f].append(_grow(res[1], GAP - 0.02))
	var fr := Transform3D(fr0.basis, Vector3(fr0.origin.x, 0.0, fr0.origin.z))
	return {"stair": {"frame": fr * Transform3D(Basis(), Vector3(stair_x, 0, 0)), "len": L},
		"lift": {"frame": fr * Transform3D(Basis(), Vector3(lift_x, 0, 0))}, "poly": res[1]}


# --- corridors ------------------------------------------------------------------------------------------------------

func _corridor(f: int) -> void:
	var K: Kit = kits[f]
	var y: float = fy[f]
	var look: String = B.get("look", "")
	var floor_finish := "terrazzo"
	var floor_col = Kit.TERRAZZO
	if look == "ch":
		floor_col = 0x6e6c68                      # C3: dark speckled terrazzo (eyeballed)
	elif look == "wh":
		floor_finish = "plain"
		floor_col = Kit.CONCRETE                  # W1/E1: polished concrete
	for poly in corr[f]:
		K.flooring(poly, y + 0.005, floor_finish, floor_col)
		K.ceiling(poly, y + CEIL, "lay_in")
		for i in poly.size():
			var a: Vector2 = poly[i]
			var b: Vector2 = poly[(i + 1) % poly.size()]
			var L := a.distance_to(b)
			if L < 0.02:
				continue
			var m := (a + b) / 2.0
			var u := (b - a) / L
			var inn := Vector2(-u.y, u.x)
			if not Geometry2D.is_point_in_polygon(m + inn * 0.05, poly):
				inn = -inn
			# On the Innerlink's edge: no wall here; the Innerlink wall needs a doorway (data/classbuildings_joins.json).
			var on_il := false
			for bp in buffer:
				if _edge_dist(m, bp) < 0.05 and _edge_dist(a, bp) < 0.05 and _edge_dist(b, bp) < 0.05:
					on_il = true
			if on_il and f == 2:
				_join(a, b, CEIL)
				continue
			var opens := []
			var skip := []
			for o in openings[f]:
				var t: float = (o.p - a).dot(u)
				var off: float = absf((o.p - a).dot(inn))
				if off < 0.12 and t > -0.3 and t < L + 0.3:
					opens.append([maxf(t - o.w / 2.0, 0.0), minf(t + o.w / 2.0, L), y - 0.1, y + o.h])
					skip.append([t - o.w / 2.0 - 0.05, t + o.w / 2.0 + 0.05])
			# A window in a corridor end that meets an outside wall (not below ground).
			if L < main_w + 0.5 and _edge_dist(m, P) < 2.2 and y > -1.0 and opens.is_empty():
				opens.append(Kit.opening(L / 2.0, 1.4, y + 0.9, 1.5))
				K.window(Kit.on_wall(a, b, L / 2.0, y, m + inn), 1.4, {"blinds": 0.3})
			K.wall(a, b, y, y + CEIL, Kit.WALL_PAINT, opens)
			if L >= 0.6:        # (not on the short stubs where corridor pieces meet at an angle: they cross there)
				K.wall_finish(a, b, y, m + inn, {"base": 0.1, "rail": 0.9, "wainscot": 0xcfc8b6, "skip": skip})
		var on2: bool = f == 2 and B.il != ""
		var txt := "%s, floor %s: corridor. Where it runs: no reference (no plan of this floor was found; a rule placed it on the building's long axis%s). Walls, floor and finishes: CSU house style (no photo of this corridor)." % [B.name, _fname(f), ", on the Innerlink corridor's line" if B.il != "" else ""]
		if look == "ch":
			txt = "%s, floor %s: corridor. Where it runs: no reference (a rule). Finishes: dark terrazzo floor and pale walls as in the architect's photos of this building (approximate here)." % [B.name, _fname(f)]
		elif look == "wh":
			txt = "%s, floor %s: corridor. Where it runs: no reference (a rule). Finishes: polished concrete as in the architect's photos of this building (approximate here)." % [B.name, _fname(f)]
		if on2:
			txt += " It joins the Innerlink corridor (verified on the route, CSU 2022)."
		_zone(poly, y - 0.5, y + CEIL + 0.5, txt)


func _join(a: Vector2, b: Vector2, h: float) -> void:
	if not joins.has(B.key):
		joins[B.key] = []
	joins[B.key].append([snappedf(a.x, 0.01), snappedf(a.y, 0.01), snappedf(b.x, 0.01), snappedf(b.y, 0.01), h])


## A sign's width for its longest line (kit.gd wall_sign text: 0.05 m capitals, about 0.036 m a character).
static func _sign_w(lines: Array) -> float:
	var n := 0
	for l in lines:
		n = maxi(n, String(l).length())
	return clampf(n * 0.036 + 0.3, 1.0, 2.4)


## A long title on two lines, broken at the space nearest the middle.
static func _wrap(t: String, most: int) -> Array:
	if t.length() <= most:
		return [t]
	var best := -1
	for i in t.length():
		if t[i] == " " and (best < 0 or absi(i - t.length() / 2) < absi(best - t.length() / 2)):
			best = i
	return [t] if best < 0 else [t.substr(0, best), t.substr(best + 1)]


func _fname(f: int) -> String:
	return "lower level" if f == 0 else str(f)


func _zone(poly: PackedVector2Array, y0: float, y1: float, text: String, open := false) -> void:
	zones.append({"poly": poly, "y0": y0, "y1": y1, "text": text, "open": open})


## A doorway from a room/core whose corridor-side wall is frame z = 0 at local x: the corridor wall's opening
## (GAP out), the threshold, the jambs and head across the gap, and the door (frame on the corridor side).
func _doorway(K: Kit, fr: Transform3D, x: float, w: float, s: Dictionary, number: String, shut := false, leaf = null) -> void:
	var y := fr.origin.y
	var outer := p2(fr, x, -GAP)
	_open_at(_floor_of(y), outer, (p2(fr, x + 1.0, -GAP) - outer).normalized(), w + 0.1, 2.25)
	K.flooring(rect_poly(fr, x - w / 2.0, -GAP - 0.02, x + w / 2.0, 0.02), y + 0.004, "plain", 0x8a8680)
	for sx in [-1.0, 1.0]:
		K.wall(p2(fr, x + sx * (w / 2.0 + 0.05), -GAP), p2(fr, x + sx * (w / 2.0 + 0.05), 0.0), y, y + 2.25, Kit.WALL_PAINT)
	K.box(fr, Vector3(x - w / 2.0 - 0.05, 2.25, -GAP), Vector3(x + w / 2.0 + 0.05, 2.27, 0.0), Kit.WALL_PAINT)
	var at := Kit.on_wall(p2(fr, x - 1.0, -GAP), p2(fr, x + 1.0, -GAP), 1.0, y, p2(fr, x, -GAP - 1.0))
	var opts := {"w": w - 0.06, "number": number, "open": 0.0 if shut else 80.0, "swing_in": true, "hinge": "left"}
	if leaf != null:
		opts["leaf"] = leaf
	K.door(at, opts)


## A doorway at p (on a corridor's edge, u along it): on the Innerlink floor, where p is on the Innerlink corridor's
## wall, that wall (another chunk) needs the doorway: listed as a join. Else my corridor wall gets an opening.
func _open_at(f: int, p: Vector2, u: Vector2, w: float, h: float) -> void:
	if f == 1 and B.get("tower", false):
		# Rhodes Tower floor 1: the library's core wall (chunk in_LB_MSL) needs the doorway.
		if not ext_joins.has(B.key):
			ext_joins[B.key] = {"chunk": "in_LB_MSL", "y": 0.0, "ytop": RT_FY[2] + 0.1, "spans": []}
		var a := p - u * w / 2.0
		var b := p + u * w / 2.0
		ext_joins[B.key].spans.append([snappedf(a.x, 0.01), snappedf(a.y, 0.01), snappedf(b.x, 0.01), snappedf(b.y, 0.01), h])
		return
	if f == 2 and B.il != "":
		for bp in buffer:
			if _edge_dist(p, bp) < 0.12:
				_join(p - u * w / 2.0, p + u * w / 2.0, h)
				return
	openings[f].append({"p": p, "w": w, "h": h})


func _floor_of(y: float) -> int:
	for f in floors:
		if absf(fy[f] - y) < 0.05:
			return f
	return 1


# --- rooms ------------------------------------------------------------------------------------------------------------

func _room(r: Dictionary) -> void:
	var f: int = r.f
	var K: Kit = kits[f]
	var fr: Transform3D = r.frame
	var y := fr.origin.y
	var L: float = r.len
	var D: float = r.depth
	var look: String = B.get("look", "")
	var poly: PackedVector2Array = r.poly
	var centre := p2(fr, L / 2.0, D / 2.0)
	var door_x := L - (0.62 if r.get("tight", false) else 1.2)
	# Walls: corridor side (z = 0) with the door, far side (z = D) with windows if it is an outside wall.
	var far_a := p2(fr, L, D)
	var far_b := p2(fr, 0.0, D)
	var outside := _edge_dist((far_a + far_b) / 2.0, P) < 2.6 and f > 0
	var win := []
	if outside:
		var n := int((L - 1.0) / 2.4)
		for i in n:
			var t := (L - n * 2.4) / 2.0 + 1.2 + i * 2.4
			win.append(t)
	var wall_col = Kit.WALL_WHITE
	_wall_room(K, p2(fr, 0, 0), p2(fr, L, 0), y, wall_col, [[door_x - 0.5, door_x + 0.5, y - 0.1, y + 2.25]], centre)
	var wo := []
	for t in win:
		wo.append(Kit.opening(t, 1.5, y + 0.9, 1.5))
	_wall_room(K, far_a, far_b, y, Kit.WALL_BLOCK if outside and not B.new else wall_col, wo, centre)
	var accent = Kit.ACCENT_OLIVE if B.new else wall_col
	if look == "ch":
		accent = 0x2f7fc0                          # C2: the bright blue wall (eyeballed)
	elif look == "wh":
		accent = 0x3a8a9a                          # W2: teal accent wall (eyeballed)
	_wall_room(K, p2(fr, 0, D), p2(fr, 0, 0), y, accent, [], centre)        # front (board) wall
	_wall_room(K, p2(fr, L, 0), p2(fr, L, D), y, wall_col, [], centre)       # back wall
	for t in win:
		K.window(Kit.on_wall(far_a, far_b, t, y, centre), 1.5, {"blinds": 0.45})
	var carpet: bool = not r.lab
	var ex: Dictionary = r.get("extra", {})
	K.flooring(poly, y + 0.004, "carpet" if carpet else "vct", ex.get("floor", Kit.CARPET_CHARCOAL if (B.new or look != "") else Kit.CARPET_BROWN if r.kind == "lecture" else Kit.CARPET_CHARCOAL))
	K.ceiling(poly, y + CEIL, "lay_in_led" if B.new else "troffer")
	_doorway(K, fr, door_x, 0.95, r.seg, String(r.num))
	# Board, teacher's desk, clock, bin.
	var bw := minf(4.8, D - 1.6)
	K.box(fr, Vector3(0.0, 0.85, D / 2.0 - bw / 2.0 - 0.04), Vector3(0.05, 2.15, D / 2.0 + bw / 2.0 + 0.04), 0x9a9c9e)
	K.box(fr, Vector3(0.0, 0.88, D / 2.0 - bw / 2.0), Vector3(0.06, 2.12, D / 2.0 + bw / 2.0), 0xf6f6f2)
	K.box(fr, Vector3(0.0, 0.82, D / 2.0 - bw / 2.0), Vector3(0.12, 0.85, D / 2.0 + bw / 2.0), 0x9a9c9e)      # marker tray
	K.place("desk_instructor", fr * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(1.3, 0, D * 0.25)))
	K.clock(Kit.on_wall(p2(fr, L, D), p2(fr, L, 0), D / 2.0, y, centre), {"y": 2.35})
	K.place("bin", fr * Transform3D(Basis(), Vector3(L - 0.45, 0, D - 0.45)))
	if ex.get("tvs", false):
		# Flat-screen TVs high on the corridor-side wall (PE1 shows them round the room's walls), clear of the door.
		var at_x := [1.9]
		if minf(L * 0.55, door_x - 1.4) > 3.3:
			at_x.append(minf(L * 0.55, door_x - 1.4))
		for xc: float in at_x:
			K.box(fr, Vector3(xc - 0.55, 1.6, 0.0), Vector3(xc + 0.55, 2.24, 0.06), 0x141518)
			K.box(fr, Vector3(xc - 0.5, 1.64, 0.06), Vector3(xc + 0.5, 2.2, 0.065), 0x3a5a78, 1.0, 0.5)
	# Seats: exactly the room's count, facing the board (-x).
	var face := Basis(Vector3.UP, -PI / 2.0)
	var placed := 0
	var row := 0
	while placed < int(r.seats):
		if r.tables:
			var pitch := 1.8 if r.lab else 1.5
			var x := 2.6 + row * pitch
			var nt := int(r.per_row) / 2
			for k in nt:
				if placed >= int(r.seats):
					break
				var zc := D / 2.0 + (k - (nt - 1) / 2.0) * 1.6
				if ex.get("plinth", false):
					# A black padded treatment table for the pair (PE1, PE2), across the row like the table it replaces.
					K.box(fr, Vector3(x + 0.06, 0.0, zc - 0.7), Vector3(x + 0.7, 0.62, zc + 0.7), 0x9a9c9e, 1.0, 0.0, true)
					K.box(fr, Vector3(x + 0.04, 0.62, zc - 0.72), Vector3(x + 0.72, 0.74, zc + 0.72), 0x202124)
				else:
					K.place("table", fr * Transform3D(face, Vector3(x + 0.38, 0, zc)))
				for c in [-0.375, 0.375]:
					if placed < int(r.seats):
						K.place("chair_class", fr * Transform3D(face, Vector3(x + 0.95, 0, zc + c)))
						placed += 1
		else:
			var x := 2.4 + row * 0.95 + 0.45
			for k in int(r.per_row):
				if placed >= int(r.seats):
					break
				var z := D / 2.0 + (k - (int(r.per_row) - 1) / 2.0) * 0.65
				K.place("chair_tablet", fr * Transform3D(face, Vector3(x, 0, z)))
				placed += 1
		row += 1
	var name: String = String(r.num) + ((" " + NAMES[r.num]) if NAMES.has(r.num) else "")
	var note := (" " + String(r.note)) if String(r.note) != "" else ""
	var on := " It opens off the Innerlink corridor." if r.on == "il" else ""
	if ex.has("look"):
		on += " " + String(ex.look)
	_zone(poly, y - 0.5, y + CEIL + 0.5, "%s, floor %s: %d seats, from %s.%s Its number and floor: verified (CSU Fall 2026 timetable%s). Size: from its seats by a rule. Where it is on the floor and its furniture: no reference (house style).%s" % [name, _fname(f), placed, r.src, note, "" if r.sections > 0 else "; CSU room table 2020", on])
	rooms_meta.append({"num": String(r.num), "building": String(r.building), "floor": f, "poly": poly, "y0": y - 0.5, "y1": y + CEIL + 0.5,
		"seats": placed, "kind": String(r.kind), "door_out": p2(fr, door_x, -GAP - 0.8), "door_in": p2(fr, door_x, 1.0)})


func _wall_room(K: Kit, a: Vector2, b: Vector2, y: float, colour, opens: Array, centre: Vector2) -> void:
	K.wall(a, b, y, y + CEIL, colour, opens)
	var skip := []
	for o in opens:
		if o[2] < y + 0.5:
			skip.append([o[0], o[1]])
	K.wall_finish(a, b, y, centre, {"base": 0.1, "skip": skip})


# --- the stair (copied from build_interiors.gd _bh_stair and generalised) ----------------------------------------------
# In its frame: x along the corridor (0..L), z away from it (0..STAIR_W). Each floor's landing at x in [L - LAND, L],
# full width, its door on z = 0; flight 1 on the far half (z > W/2) from the landing towards x = MID, the mid
# landing at x in [0, MID], flight 2 on the near half back up to the next floor's landing. Walked on ramps under
# drawn steps.

func _stair(st: Dictionary) -> void:
	var K: Kit = kits.core
	var fr0: Transform3D = st.frame
	var L: float = st.len
	var W := STAIR_W
	var zm := W / 2.0
	var xs := L - STAIR_LAND
	var xe := STAIR_MID
	var top: float = fy[floors[-1]] + CEIL
	var bottom: float = fy[floors[0]]
	var col := 0xbdb8ae
	var B3 := fr0.basis
	var at := func(x: float, y: float, z: float) -> Vector3:
		return fr0 * Vector3(x, y, z)
	for i in floors.size():
		var f: int = floors[i]
		var y: float = fy[f]
		var fr := Transform3D(B3, fr0.origin + Vector3(0, y, 0))
		K.flooring(rect_poly(fr0, xs, 0.0, L, W), y + 0.004, "plain", 0x9a958c)
		K.box(fr, Vector3(xs, -0.25, 0.0), Vector3(L, 0.0, W), col)
		if f in built:
			_doorway(kits[f], fr, L - STAIR_LAND / 2.0, 1.0, {"kind": "main"}, "Stair")
		else:
			_doorway(K, fr, L - STAIR_LAND / 2.0, 1.0, {"kind": "main"}, "", true)
			openings[f].clear()                   # no corridor on this floor
			# The corridor wall the shut door and its exit sign sit in (with no corridor they hung in the air:
			# furniture check, 4 Dec 2026).
			var dxm: float = L - STAIR_LAND / 2.0
			K.wall(p2(fr0, 0.0, -GAP), p2(fr0, L, -GAP), y, y + CEIL, Kit.WALL_PAINT, [[dxm - 0.55, dxm + 0.55, y, y + 2.25]])
		K.text(Transform3D(Basis(B3.x * -1.0, Vector3.UP, B3.z * -1.0), at.call(L - STAIR_LAND / 2.0, y, W - 0.01)), Vector3(0, 1.8, 0), "Floor %s" % ("LL" if f == 0 else str(f)), 0.12, Color(0.2, 0.2, 0.2))
		if i == floors.size() - 1:
			break
		var h: float = fy[floors[i + 1]] - y
		var nr := ceili(h / 2.0 / 0.18)
		var rise := h / 2.0 / nr
		var tread := (xs - xe) / (nr - 1)
		K.tread = true
		for k in nr - 1:
			var ty := y + (k + 1) * rise
			K.box(fr, Vector3(xs - (k + 1) * tread, ty - y - rise - 0.12, zm + 0.02), Vector3(xs - k * tread, ty - y, W), col)
		K.tread = false
		_ramp(K, at.call(xs + tread, y, zm), at.call(xs + tread, y, W), at.call(xe, y + h / 2.0, W), at.call(xe, y + h / 2.0, zm))     # through the noses
		var my := y + h / 2.0
		K.flooring(rect_poly(fr0, 0.0, 0.0, xe, W), my + 0.004, "plain", 0x9a958c)
		K.box(fr, Vector3(0.0, h / 2.0 - 0.25, 0.0), Vector3(xe, h / 2.0, W), col)
		K.tread = true
		for k in nr - 1:
			var ty := my + (k + 1) * rise
			K.box(fr, Vector3(xe + k * tread, ty - y - rise - 0.12, 0.0), Vector3(xe + (k + 1) * tread, ty - y, zm - 0.02), col)
		K.tread = false
		_ramp(K, at.call(xe - tread, my, 0.0), at.call(xe - tread, my, zm), at.call(xs, y + h, zm), at.call(xs, y + h, 0.0))
		for s in [1.0, -1.0]:                        # handrails on the divider
			var zr: float = zm + s * 0.07
			if s > 0:
				K.k.add_cyl(at.call(xs, y + 0.9, zr), at.call(xe, my + 0.9, zr), 0.025, 0.025, 0x6a6a66, 6)
			else:
				K.k.add_cyl(at.call(xe, my + 0.9, zr), at.call(xs, y + h + 0.9, zr), 0.025, 0.025, 0x6a6a66, 6)
		var ly := my + CEIL - 0.6
		K.box(fr, Vector3(0.0, ly - y, zm - 0.3), Vector3(0.6, ly - y + 0.02, zm + 0.3), 0xffffff, 1.0, 2.0)   # on the end wall
	# Divider, stairwell walls (doors on z = 0, one a floor), ceiling, a light over each landing.
	K.wall(p2(fr0, xe, zm), p2(fr0, xs, zm), bottom, top, 0xd8d4cc)
	var opens := []
	for f in floors:
		opens.append([L - STAIR_LAND / 2.0 - 0.55, L - STAIR_LAND / 2.0 + 0.55, fy[f], fy[f] + 2.25])
	K.wall(p2(fr0, 0, 0), p2(fr0, L, 0), bottom, top, Kit.WALL_PAINT, opens)
	K.wall(p2(fr0, 0, W), p2(fr0, L, W), bottom, top, Kit.WALL_PAINT)
	K.wall(p2(fr0, 0, 0), p2(fr0, 0, W), bottom, top, Kit.WALL_PAINT)
	K.wall(p2(fr0, L, 0), p2(fr0, L, W), bottom, top, Kit.WALL_PAINT)
	K.ceiling(rect_poly(fr0, 0, 0, L, W), top, "plain")
	for f in floors:
		var fr := Transform3D(B3, fr0.origin + Vector3(0, fy[f], 0))
		K.box(fr, Vector3(L - STAIR_LAND / 2.0 - 0.3, CEIL - 0.03, 0.0), Vector3(L - STAIR_LAND / 2.0 + 0.3, CEIL - 0.01, 0.6), 0xffffff, 1.0, 2.0)   # on the door wall
		K.exit_sign(Kit.on_wall(p2(fr0, 0, -GAP), p2(fr0, L, -GAP), L - STAIR_LAND / 2.0, fy[f], p2(fr0, L, -GAP - 1.0)), {"y": 2.32})
	var unbuilt := floors.filter(func(f): return not f in built)
	var note := "" if unbuilt.is_empty() else " Floors %s: only the landing is built (no class meets there); their doors stay shut." % ", ".join(unbuilt.map(func(f): return str(f)))
	_zone(rect_poly(fr0, 0, 0, L, W), bottom - 0.5, top, "%s: stairs, floors %s to %s. Where they are and their form: no reference (a plain switchback stair; no plan or photo of this building's stairs was found).%s" % [B.name, _fname(floors[0]), _fname(floors[-1]), note])


func _ramp(K: Kit, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	K.ramp(a, b, c, d)          # the invisible stair ramp (Kit.RAMP_LAYER)


# --- the elevator (as build_interiors.gd _bh_lift; scripts/world/cb_elevator.gd runs it) -------------------------------

func _lift(lf: Dictionary) -> void:
	var K: Kit = kits.core
	var fr0: Transform3D = lf.frame
	var stops: Array = built
	var top: float = fy[floors[-1]] + CEIL + 0.4
	var bottom: float = fy[floors[0]] - 0.05
	var cx := LIFT / 2.0
	var opens := []
	for f in stops:
		opens.append([cx - 0.55, cx + 0.55, fy[f], fy[f] + 2.2])
		var fr := Transform3D(fr0.basis, fr0.origin + Vector3(0, fy[f], 0))
		var Kf: Kit = kits[f]
		if f == 1 and B.get("tower", false):
			# Rhodes Tower floor 1: the library hangs a notice board on this face of its core (library.gd _fixtures);
			# the cut is made wide enough to take it whole, and block wall made good either side of the doors.
			_open_at(f, p2(fr0, cx, -GAP), (p2(fr0, cx + 1.0, -GAP) - p2(fr0, cx, -GAP)).normalized(), 1.9, 2.25)
			for e: Array in [[cx - 0.95, cx - 0.6], [cx + 0.6, cx + 0.95]]:
				Kf.wall(p2(fr0, e[0], -GAP), p2(fr0, e[1], -GAP), fy[f], fy[f] + 2.25, Kit.WALL_BLOCK, [], true, Kit.FINISH.block)
		else:
			_open_at(f, p2(fr0, cx, -GAP), (p2(fr0, cx + 1.0, -GAP) - p2(fr0, cx, -GAP)).normalized(), 1.2, 2.25)
		Kf.flooring(rect_poly(fr0, cx - 0.6, -GAP - 0.02, cx + 0.6, 0.1), fy[f] + 0.004, "plain", 0x9a9a98)
		for sx in [-1.0, 1.0]:
			Kf.wall(p2(fr0, cx + sx * 0.6, -GAP), p2(fr0, cx + sx * 0.6, 0.0), fy[f], fy[f] + 2.25, 0xb8b6b0)
		Kf.box(fr, Vector3(cx - 0.6, 2.25, -GAP), Vector3(cx + 0.6, 2.27, 0.0), 0xb8b6b0)
		Kf.box(fr, Vector3(cx - 0.4, 2.3, -GAP - 0.02), Vector3(cx + 0.4, 2.5, -GAP), 0x2a2d30)          # floor display
		var lab := Kit.on_wall(p2(fr0, 0, -GAP), p2(fr0, LIFT, -GAP), cx, fy[f], p2(fr0, cx, -GAP - 1.0))
		Kf.text(lab, Vector3(0, 2.4, 0.025), "LL" if f == 0 else str(f), 0.11)
		Kf.box(fr, Vector3(cx + 0.75, 1.0, -GAP - 0.03), Vector3(cx + 0.85, 1.2, -GAP), 0x9ea3a6)      # call button
	K.wall(p2(fr0, 0, 0), p2(fr0, LIFT, 0), bottom, top, 0xb8b6b0, opens)
	K.wall(p2(fr0, 0, LIFT), p2(fr0, LIFT, LIFT), bottom, top, 0xb8b6b0)
	K.wall(p2(fr0, 0, 0), p2(fr0, 0, LIFT), bottom, top, 0xb8b6b0)
	K.wall(p2(fr0, LIFT, 0), p2(fr0, LIFT, LIFT), bottom, top, 0xb8b6b0)
	K.flooring(rect_poly(fr0, 0, 0, LIFT, LIFT), bottom, "plain", 0x3a3a3a)
	# The node: local -x faces the corridor (frame -z), as cb_elevator.gd expects.
	var cpos := fr0 * Vector3(cx, 0, LIFT / 2.0)
	var xn := -fr0.basis.z.normalized()
	xn = -xn                                     # local +x points away from the corridor, so the doors (at -x) face it
	var node := Node3D.new()
	node.name = "Lift"
	node.set_script(CB_LIFT)
	node.transform = Transform3D(Basis(xn, Vector3.UP, xn.cross(Vector3.UP)), Vector3(cpos.x, 0.0, cpos.z))
	var ys := PackedFloat32Array()
	var names := PackedStringArray()
	for f in stops:
		ys.append(fy[f])
		names.append("LL" if f == 0 else str(f))
	node.set("stops", ys)
	node.set("names", names)
	node.set("door_x", -LIFT / 2.0)
	node.add_to_group("lift", true)
	var car := AnimatableBody3D.new()
	car.name = "Car"
	car.collision_layer = Kit.LAYER
	car.collision_mask = 0
	node.add_child(car)
	var ck := PropKit.new()
	var hw := LIFT / 2.0 - 0.1
	var hd := LIFT / 2.0 - 0.1
	ck.add_aabb(Vector3(-hw, -0.12, -hd), Vector3(hw, 0.0, hd), 0x6a6660)
	ck.add_aabb(Vector3(hw - 0.05, 0.0, -hd), Vector3(hw, 2.5, hd), 0xc8c4bc)
	ck.add_aabb(Vector3(-hw, 0.0, -hd), Vector3(hw, 2.5, -hd + 0.05), 0xc8c4bc)
	ck.add_aabb(Vector3(-hw, 0.0, hd - 0.05), Vector3(hw, 2.5, hd), 0xc8c4bc)
	ck.add_aabb(Vector3(-hw, 2.5, -hd), Vector3(hw, 2.56, hd), 0xd8d4cc)
	ck.add_aabb(Vector3(-0.35, 2.47, -0.35), Vector3(0.35, 2.5, 0.35), 0xffffff, 1.9)
	ck.add_aabb(Vector3(-hw + 0.1, 1.0, hd - 0.07), Vector3(-hw + 0.4, 1.5, hd - 0.05), 0x2a2d30)
	ck.add_aabb(Vector3(hw - 0.08, 0.9, -hd + 0.2), Vector3(hw - 0.05, 0.94, hd - 0.2), Kit.METAL)       # handrail
	var cm := MeshInstance3D.new()
	cm.name = "Mesh"
	cm.mesh = ck.mesh(Kit.material())
	cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	car.add_child(cm)
	for bx in [[Vector3(0, -0.06, 0), Vector3(hw, 0.06, hd)], [Vector3(hw - 0.025, 1.25, 0), Vector3(0.025, 1.25, hd)],
			[Vector3(0, 1.25, -hd + 0.025), Vector3(hw, 1.25, 0.025)], [Vector3(0, 1.25, hd - 0.025), Vector3(hw, 1.25, 0.025)],
			[Vector3(0, 2.53, 0), Vector3(hw, 0.03, hd)]]:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = bx[1] * 2.0
		cs.shape = sh
		cs.position = bx[0]
		car.add_child(cs)
	for i in stops.size():
		var d := StaticBody3D.new()
		d.name = "Door%d" % i
		d.collision_layer = Kit.LAYER
		d.collision_mask = 0
		d.position = Vector3(-LIFT / 2.0 + 0.04, ys[i], 0.0)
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
	lifts.append(node)
	_zone(rect_poly(fr0, 0, -GAP, LIFT, LIFT), bottom - 0.5, top, "%s: elevator, stops %s. Where it is and the car: no reference, built plain (CSU house style)." % [B.name, ", ".join(names)])


# --- the street door ----------------------------------------------------------------------------------------------------

func _entrance() -> void:
	var K: Kit = kits[1]
	var end := main_a if door_end == 0 else main_b
	var other := main_b if door_end == 0 else main_a
	var dir := (end - other).normalized()
	var n := Vector2(-dir.y, dir.x)
	var wall := _out_wall(end, dir)
	var h := 2.6
	var hw := 1.0
	# Vestibule from the corridor's end out through the wall.
	var a := end - dir * 0.05
	var b := wall + dir * 0.4
	var vest := PackedVector2Array([a - n * hw, b - n * hw, b + n * hw, a + n * hw])
	if Geometry2D.is_polygon_clockwise(vest):
		vest.reverse()
	openings[1].append({"p": end, "w": hw * 2.0, "h": h})
	K.flooring(vest, 0.006, "rubber", Kit.RUBBER_FLOOR)
	K.ceiling(vest, h, "plain")
	K.wall(a - n * hw, b - n * hw, 0.0, h, Kit.WALL_PAINT)
	K.wall(a + n * hw, b + n * hw, 0.0, h, Kit.WALL_PAINT)
	var mid := (a + b) / 2.0
	K.box(Transform3D(Basis(), Vector3(mid.x, h - 0.02, mid.y)), Vector3(-0.3, 0, -0.3), Vector3(0.3, 0.015, 0.3), 0xfff6e8, 1.0, 1.6)
	# Glass double doors at the wall, standing open; an exit sign over them inside.
	var dat := Kit.on_wall(wall + n * hw, wall - n * hw, hw, 0.0, wall - dir)
	K.door(dat, {"w": 1.8, "double": true, "glass_door": true, "open": 85.0, "leaf": Kit.METAL, "h": 2.3})
	K.exit_sign(Kit.on_wall(end + n * hw, end - n * hw, hw, 0.0, end - dir), {"y": 2.35})
	# The apron outside (interior collision; the outdoor ground is at the same height), the near and far bands.
	var ap := PackedVector2Array([wall + dir * 0.4 - n * 2.0, wall + dir * 2.8 - n * 2.0, wall + dir * 2.8 + n * 2.0, wall + dir * 0.4 + n * 2.0])
	K.faces.append_array(PackedVector3Array([Vector3(ap[0].x, 0, ap[0].y), Vector3(ap[1].x, 0, ap[1].y), Vector3(ap[2].x, 0, ap[2].y),
		Vector3(ap[0].x, 0, ap[0].y), Vector3(ap[2].x, 0, ap[2].y), Vector3(ap[3].x, 0, ap[3].y)]))
	var near := PackedVector2Array([end - n * hw, wall + dir * 0.9 - n * hw, wall + dir * 0.9 + n * hw, end + n * hw])
	var far := PackedVector2Array([wall + dir * 1.3 - n * 2.0, wall + dir * 2.8 - n * 2.0, wall + dir * 2.8 + n * 2.0, wall + dir * 1.3 + n * 2.0])
	var hk: String = B.hours
	var where := "approximate: the east end, on the drive, where the CSU campus map (Aug 2026) draws the building's east side" if B.get("door_end", "") == "east" \
		else "no reference (placed by rule at the corridor end nearest a street)"
	_zone(near, -0.5, h + 0.5, "%s: street door. Where it is: %s. Hours: CSU's access page (data/hours.json \"%s\")." % [B.name, where, hk], true)
	var ax := dir * 1.6
	entrances.append({"name": B.name, "near": near, "far": far, "hours": hk, "card": true,
		"at": Vector3(wall.x + dir.x * 1.6, 0.05, wall.y + dir.y * 1.6),
		"portal": Vector4(wall.x, wall.y, ax.x, ax.y), "portal_y": Vector3(0.0, 2.45, hw)})


## The outermost wall along `dir` from p: the OSM outline or the building's model (models/*.glb), whichever is
## further out (as build_interiors.gd _out_point, without its 1.2 m step).
func _out_wall(p: Vector2, dir: Vector2) -> Vector2:
	var best := p
	var far := p + dir * 30.0
	var bd := INF
	for i in P.size():
		var h = Geometry2D.segment_intersects_segment(far, p, P[i], P[(i + 1) % P.size()])
		if h != null and h.distance_to(far) < bd:
			bd = h.distance_to(far)
			best = h
	var tris := _shell(int(B.id))
	for i in range(0, tris.size(), 3):
		var h = Geometry3D.ray_intersects_triangle(Vector3(far.x, 1.0, far.y), Vector3(-dir.x, 0, -dir.y), tris[i], tris[i + 1], tris[i + 2])
		if h != null:
			var d := Vector2(h.x, h.z).distance_to(far)
			if d < bd:
				bd = d
				best = Vector2(h.x, h.z)
	return best


func _shell(id: int) -> PackedVector3Array:
	var tris := PackedVector3Array()
	for lm in preload("res://tools/build_world.gd").LANDMARKS:
		if not id in lm.ids:
			continue
		var top: Node = load("res://models/%s.glb" % lm.file).instantiate()
		var root: Node = top
		if lm.ids.size() > 1:
			root = top.find_child(str(id), true, false)
		if root:
			var place := Transform3D(Basis(Vector3.UP, lm.rot), Geo.to_world(lm.x, lm.z, Geo.Unit.M))
			_collect(root, place * _xf_to(root, top), tris)
		top.free()
	return tris


static func _xf_to(n: Node, top: Node) -> Transform3D:
	var xf := Transform3D()
	while n and n != top:
		if n is Node3D:
			xf = n.transform * xf
		n = n.get_parent()
	return (top.transform if top is Node3D else Transform3D()) * xf


static func _collect(n: Node, xf: Transform3D, out: PackedVector3Array) -> void:
	if n is MeshInstance3D and n.mesh:
		for si in n.mesh.get_surface_count():
			var a: Array = n.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var idx = a[Mesh.ARRAY_INDEX]
			if idx != null and idx.size() > 0:
				for i in idx:
					out.append(xf * v[i])
			else:
				for p in v:
					out.append(xf * p)
	for c in n.get_children():
		var cx := xf
		if c is Node3D:
			cx = xf * c.transform
		_collect(c, cx, out)


# --- corridor dressing: notice boards, fountain, bins, bench, signs, clock --------------------------------------------

func _dress(core: Dictionary) -> void:
	var end := main_a if door_end == 0 else main_b
	var other := main_b if door_end == 0 else main_a
	var u := (other - end).normalized()
	var n := Vector2(-u.y, u.x)
	var L := end.distance_to(other)
	var tower: bool = B.get("tower", false)
	for f in built:
		if tower and f == 1:
			continue                          # the library's floor
		var K: Kit = kits[f]
		var y: float = fy[f]
		# Free stretches of the main corridor's two long walls (no doorway within 0.9 m).
		for sd: float in [1.0, -1.0]:
			var wa := end + n * sd * main_w / 2.0
			var wb := other + n * sd * main_w / 2.0
			var inside := end + u * 1.0
			var t := 5.1                          # clear of the directory sign by the door (up to t 4.2)
			var k := 0
			while t < L - 2.0:
				var p := wa + u * t
				if _free(f, p, 1.0) and _in_corridor(f, p - n * sd * 0.3):
					var at := Kit.on_wall(wa, wb, t, y, p - n * sd)
					match k % 4:
						0: K.notice_board(at, {"seed": int(t * 7) + f * 13})
						1: K.place("bench", Transform3D(at.basis, at.origin + at.basis.z * 0.3))
						2: K.notice_board(at, {"seed": int(t * 5) + f, "w": 1.6})
						3: K.place("bin_recycle", Transform3D(at.basis, at.origin + at.basis.z * 0.25))
					k += 1
					t += 9.0
				else:
					t += 0.5
		# By the core: a water fountain and a bin on the opposite wall, a hanging sign, a clock.
		var cp: PackedVector2Array = core.poly
		var cc := (cp[0] + cp[1] + cp[2] + cp[3]) / 4.0
		var tc := (cc - end).dot(u)
		var cside := 1.0 if (cc - end).dot(n) > 0.0 else -1.0
		var wa2 := end - n * cside * main_w / 2.0
		var wb2 := other - n * cside * main_w / 2.0
		for dt: float in [0.0, 2.0, -2.0, 4.0, -4.0]:
			var p := wa2 + u * (tc + dt)
			if _free(f, p, 0.8) and _in_corridor(f, p + n * cside * 0.3):
				var at := Kit.on_wall(wa2, wb2, tc + dt, y, p + n * cside)
				K.water_fountain(at)
				K.clock(at, {"y": 2.45, "live": f == 1})
				break
		var hp := end + u * clampf(tc - 4.0, 1.5, L - 1.0)
		if _in_corridor(f, hp):
			var hat := Transform3D(Basis(Vector3.UP, atan2(u.x, u.y)), Vector3(hp.x, y, hp.y))
			var hl := [B.codes[0] + "  " + String(B.name).get_slice(" (", 0), "Stairs · Elevator"]
			K.wall_sign(hat, hl, {"hang": true, "y": 2.35, "w": minf(_sign_w(hl) + 0.15, main_w - 0.2), "arrow": "up"})
	# Floor 1 lobby by the street door: a directory sign.
	if tower:
		return
	var K1: Kit = kits[1]
	var lines := _wrap(String(B.name).get_slice(" (", 0), 30)
	for f in built:
		var nums := rooms_meta.filter(func(r): return r.floor == f).map(func(r): return String(r.num))
		var t := "Floor %s" % _fname(f) if f != 0 else "Lower level"
		var bits := []
		if f == 2 and B.il != "":
			bits.append("Innerlink")
		if nums.size() > 1:
			bits.append("%s–%s" % [nums[0], String(nums[-1]).get_slice(" ", 1)])
		elif nums.size() == 1:
			bits.append(nums[0])
		if not bits.is_empty():
			t += "  " + " · ".join(bits)
		lines.append(t)
	for sd: float in [1.0, -1.0]:
		var wa := end + n * sd * main_w / 2.0
		var wb := other + n * sd * main_w / 2.0
		var placed := false
		for t: float in [2.0, 2.5, 3.0, 1.6]:
			var p := wa + u * t
			if _free(1, p, 0.9):
				K1.wall_sign(Kit.on_wall(wa, wb, t, 0.0, p - n * sd), lines, {"y": 1.3, "w": maxf(1.5, _sign_w(lines))})
				placed = true
				break
		if placed:
			break


func _free(f: int, p: Vector2, r: float) -> bool:
	for o in openings[f]:
		if o.p.distance_to(p) < o.w / 2.0 + r:
			return false
	for j in joins.get(B.key, []):
		pass
	return true


func _in_corridor(f: int, p: Vector2) -> bool:
	for poly in corr[f]:
		if Geometry2D.is_point_in_polygon(p, poly):
			return true
	return false


# --- save ---------------------------------------------------------------------------------------------------------------

func _save(placed: Array, core: Dictionary) -> Dictionary:
	var root := Node3D.new()
	root.name = "in_CB_" + B.key
	root.visible = false
	var fys := {}
	for f in built:
		var fn := Node3D.new()
		fn.name = "F%s" % ("LL" if f == 0 else str(f))
		root.add_child(fn)
		kits[f].attach(fn)
		fys[fn.name] = fy[f]
	var cn := Node3D.new()
	cn.name = "Core"
	root.add_child(cn)
	kits.core.attach(cn)
	for lf in lifts:
		cn.add_child(lf)
	# scripts/crowds/indoor.gd finds seats by the copies' node name and skips names with "table" in them, so
	# "Kit_chair_tablet" (tablet-arm chairs) got no students. Same chairs, the other name for them: writing-arm.
	for mm in root.find_children("Kit_chair_tablet", "MultiMeshInstance3D", true, false):
		mm.name = "Kit_chair_writing_arm"
	Kit._own(root, root)
	root.set_meta("entrances", entrances)
	root.set_meta("doors", [])
	root.set_meta("zones", zones)
	root.set_meta("rooms", rooms_meta)
	root.set_meta("hours_key", B.hours)
	root.set_meta("floor_y", fys)
	root.set_meta("building", B.name)
	var cb := {"main": [main_a, main_b], "door_end": door_end, "width": main_w, "floors": built, "y": fy}
	if core.has("stair"):
		cb["stair"] = {"frame": core.stair.frame, "len": core.stair.len, "w": STAIR_W, "land": STAIR_LAND, "mid": STAIR_MID, "gap": GAP}
		cb["lift"] = {"frame": core.lift.frame, "size": LIFT}
	cb.merge(cb_extra)
	root.set_meta("cb", cb)          # for tests and tours (tools/test/classbuildings_tour.gd)
	if B.il != "":
		# Doorways this building needs in the Innerlink corridor's walls (chunk in_<il>, another bake): cut at runtime
		# by scripts/features/classbuildings.gd until tools/build_interiors.gd leaves them (integration request 1).
		root.set_meta("il_joins", {"chunk": "in_" + String(B.il), "y": float(route.y), "spans": joins.get(B.key, []).duplicate(true)})
	elif ext_joins.has(B.key):
		# Rhodes Tower: the doorways from the library's lift lobby into the tower core (chunk in_LB_MSL, library.gd's
		# core walls on floor 1), cut the same way at runtime until library.gd leaves them (integration request 8).
		root.set_meta("il_joins", ext_joins[B.key].duplicate(true))
	var ps := PackedScene.new()
	ps.pack(root)
	var path := "%s/chunks/%s.scn" % [OUT, root.name]
	ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
	var c := Vector2.ZERO
	for p in P:
		c += p
	c /= P.size()
	var r := 0.0
	for p in P:
		r = maxf(r, p.distance_to(c))
	var tris := 0
	for k in kits:
		tris += kits[k].tris()
	var seats := 0
	for m in rooms_meta:
		seats += int(m.seats)
	print("  %s: %d rooms (%d seats), floors %s (stairs %s..%s), %d tris, %d zones, missing %s, door at %s, %.0f KB" % [root.name, placed.size(), seats,
		built, floors[0], floors[-1], tris, zones.size(), missing, entrances[0].at if not entrances.is_empty() else "-", FileAccess.get_file_as_bytes(path).size() / 1024.0])
	layout[B.key] = {"name": B.name, "floors": built, "stairs": [floors[0], floors[-1]], "y": fy.values(),
		"main": [[snappedf(main_a.x, 0.01), snappedf(main_a.y, 0.01)], [snappedf(main_b.x, 0.01), snappedf(main_b.y, 0.01)]],
		"door": [entrances[0].at.x, entrances[0].at.z] if not entrances.is_empty() else "the library's street door (floor 1 is the library's)",
		"hours": B.hours, "missing": missing,
		"rooms": rooms_meta.map(func(m): return {"num": m.num, "floor": m.floor, "seats": m.seats, "kind": m.kind,
			"centre": _centre_of(m.poly)})}
	if B.has("rect") or B.has("split"):
		# The footprint used (no OSM outline of its own): for an outdoor massing (integration request 9).
		layout[B.key]["outline"] = Array(P).map(func(q): return [snappedf(q.x, 0.01), snappedf(q.y, 0.01)])
		if B.has("rect"):
			# Above-ground height for that block (approximate): the top floor's ceiling plus a 1.5 m plenum and roof.
			layout[B.key]["shell"] = {"h": fy[floors[-1]] + CEIL + 1.5, "replaces": B.get("replaces", [])}
			layout[B.key]["outline_note"] = "approximate: position and size read off the CSU campus map (Aug 2026); no OSM outline; replaces unnamed OSM way 353120089 (8.5 x 7.6 m), which lies inside it"
	root.free()
	return {"id": "in_CB_" + B.key, "path": path, "kind": "interior", "cx": c.x, "cz": c.y, "r": r + 40.0, "top": fy[floors[-1]] + CEIL}


static func _centre_of(p: PackedVector2Array) -> Array:
	var c := Vector2.ZERO
	for q in p:
		c += q
	c /= p.size()
	return [snappedf(c.x, 0.1), snappedf(c.y, 0.1)]
