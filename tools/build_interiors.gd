extends SceneTree
## Step 3: bake the Innerlink's walk and Berkman Hall's rooms into streamed interior chunks.
##     python3 tools/innerlink_route.py                                   # data/innerlink_route.json
##     godot --headless --path . --script res://tools/build_world.gd      # the city (writes world/manifest.json)
##     godot --headless --path . --script res://tools/build_interiors.gd  # this: world/chunks/in_<key>.scn
## One chunk per Innerlink building (kind "interior" in world/manifest.json; scripts/world/streamer.gd loads it when
## the player is near, scripts/world/interiors.gd shows it while the player is inside). Each chunk root carries:
##   meta "doors": [{name, out, in, out_yaw, in_yaw, hours}]  where you go in from the street and come out again
##   meta "zones": [{poly (2D), y0, y1, text}]               what each space is built from, shown on the HUD inside
## Collision is on layer 3 (value 4): scripts/world/interiors.gd switches the player to it inside.
##
## Sources and labels (research/step3-innerlink-berkman-2026-12-03.md):
##   Innerlink corridors: the route and the buildings it passes through are verified (R1); the path inside each
##   building is approximate (R5, 2014 master plan, no scale); widths, heights and finishes have no reference and are
##   built plain. The links between buildings are tools/outdoor/skybridges.gd (look) plus collision here.
##   Berkman Hall: the auditorium from CSU's seating chart (B1, c. 2014: 503 seats, rows A-M lower and N-V upper,
##   blocks of 5 + 11..15 + 5, exits on floors 1, 2 and 3, stage 34 ft deep, stairs at both ends) and its five
##   photos (P3: folded cherry wood wall panels, maple stage with a curved apron, dark front seats, brown/mauve rear
##   seats, wood-capped cross-aisle walls); the lobby from its one photo (P2); BH 201/202 from the room list (228
##   seats each) and pre-renovation photos (P4). Room sizes, rake, seat pitch, stage width (35 or 85 ft: unread,
##   35 ft used) are approximate; where the auditorium, lobby and halls sit in the footprint has no reference
##   (201/202: approximate, the unlabelled blocks either side of the route on the 2014 plan).
##
## Step 3c (realism, research/step3c-berkman-realism-2026-12-03.md): Berkman and the Innerlink corridors are dressed
## with the shared furnishing kit (tools/interiors/kit.gd): room doors, windows on outside walls, wall finishes, carpet
## and terrazzo, lay-in ceilings, notice boards, clocks, bins, fountains, signs, lounges. Each chunk is split into
## parts (Node3D children with meta "y_range": the floors of Berkman, its Innerlink corridor, the auditorium, the
## cores) so scripts/world/interiors.gd draws only the floors the player can see. Chunk meta also carries "rooms"
## (every classroom, for the school and crowds) and "hours_key".
const PropKit := preload("res://tools/outdoor/prop_kit.gd")
const INSTANCES := preload("res://scripts/world/instances.gd")
const Kit := preload("res://tools/interiors/kit.gd")
const OUT := "res://world"
const CEIL := 3.0
const LAYER := 4

# Plain corridor finishes: no photo of any corridor was found (no reference).
const C_FLOOR := 0xa8a39a
const C_WALL := 0xe6e2d8
const C_CEIL := 0xefede6
const C_BASE := 0x6e6a62
const SIGN_GREEN := 0x00674b     # R9 sign manual: University Green PMS 342 (hex is a conversion, approximate)

const CODES := {"UR": "UR", "BU": "BU", "LAW": "LB", "MU": "MU", "SC": "SC", "BH": "BH", "SR": "SR", "FH": "FH", "RC": "RC"}

var route: Dictionary
var polys := {}            # key -> PackedVector2Array (OSM footprint)
var Y := 4.6
var W := 3.6
var mat: ShaderMaterial

# Per chunk being built.
var kit: PropKit
var faces: PackedVector3Array
var ramp_faces: PackedVector3Array   # stair ramps (Kit.RAMP_LAYER): what the player walks on over drawn steps
var tread_faces: PackedVector3Array  # the drawn treads' collision (Kit.TREAD_LAYER): the feet's rays land on them
var tread := false                   # set while drawing steps: _box() adds them to tread_faces
var zones: Array
var doors: Array
var labels: Array          # [Node3D]
var seats: Dictionary      # colour key -> [mesh, [Transform3D]]
var entrances: Array       # street doors walked through: [{name, near, far, hours, at, portal, portal_y}]
var lifts: Array           # [Node3D] elevators (scripts/world/elevator.gd), baked with their cars and landing doors
var K                      # the furnishing kit (tools/interiors/kit.gd), drawing into the current part
var parts: Dictionary      # name -> {kit, glass, seats, labels, nodes, multi, range, meta}: one Node3D each
var rooms_meta: Array      # meta "rooms": [{num, building, poly, y0, y1, seats, kind, floor}]
var chunk_meta: Dictionary # extra root meta (hours_key)
var _prop_mat := {}        # kit prop meshes re-materialled with this tool's material (hours light hook)


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	route = JSON.parse_string(FileAccess.get_file_as_string("res://data/innerlink_route.json"))
	Y = route.y
	W = route.width
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	for k in route.buildings:
		for b in world.buildings:
			if int(b.id) == int(route.buildings[k].id):
				polys[k] = Geo.ring2d(b.r)
				break
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/interior.gdshader")   # the kit's finishes plus the hours light hook (step 3c)
	ResourceSaver.save(mat, OUT + "/materials/interior.tres")
	mat.take_over_path(OUT + "/materials/interior.tres")
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OUT + "/manifest.json"))
	manifest.chunks = manifest.chunks.filter(func(c): return c.kind != "interior")
	for k in route.buildings:
		_begin()
		if k == "BH":
			_berkman()             # floors 1-4, the Innerlink corridor on floor 2 among them (step 3b)
		else:
			_corridors(k)
		for l in route.links:
			if l.a == k:
				_link(l)
		# No doors that move the player (owner, 3 Dec 2026): the Innerlink is reached on foot through Berkman's
		# street door and stairs or elevators. The three real access points (route.access) come back as walk-in
		# entrances with the Student Center (step 4) and the garages (step 6).
		manifest.chunks.append(_save(k))
	# Where each link meets a building's shell (scripts/world/interiors.gd opens a doorway there while inside).
	var portals := []                    # (centre x, z, axis x, z): the axis is the link direction times half its length
	for l in route.links:
		var a := Vector2(l.p[0], l.p[1])
		var b := Vector2(l.q[0], l.q[1])
		if l.kind == "direct":           # joined buildings: the door in the shared wall, along the corridor
			var pa: Array = route.corridors[l.a][route.corridors[l.a].size() - 1]
			var prev := Vector2(pa[1][0], pa[1][1]) if pa.size() > 1 else a
			var ud := (a - prev).normalized() * 1.2
			portals.append([a.x, a.y, ud.x, ud.y])
		else:                            # the whole bridge and 1.2 m into each building: a modelled shell (Blender)
			var m := (a + b) / 2.0       # need not stand where the OSM outline does (Berkman's is 3 m further west)
			var u := (b - a).normalized() * (a.distance_to(b) / 2.0 + 1.2)
			portals.append([m.x, m.y, u.x, u.y])
	manifest["innerlink"] = {"y": Y, "ceil": Y + CEIL, "half": W / 2.0 - 0.05, "portals": portals}
	var f := FileAccess.open(OUT + "/manifest.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(manifest, "\t"))
	f.close()
	print("interiors: %d chunks in %d ms" % [route.buildings.size(), Time.get_ticks_msec() - t0])
	quit()


func _begin() -> void:
	kit = PropKit.new()
	faces = PackedVector3Array()
	ramp_faces = PackedVector3Array()
	tread_faces = PackedVector3Array()
	tread = false
	zones = []
	doors = []
	labels = []
	seats = {}
	entrances = []
	lifts = []
	parts = {}
	rooms_meta = []
	chunk_meta = {}
	K = Kit.new(kit)
	_part("Main")


## Draw into part `name` from now on (created on first use). y_range: the player heights (feet) at which the part is
## drawn (scripts/world/interiors.gd), or Vector2.ZERO for always. meta: set on the part's node and its meshes.
func _part(name: String, y_range := Vector2.ZERO, meta := {}) -> void:
	if not parts.has(name):
		parts[name] = {"kit": PropKit.new(), "glass": PropKit.new(), "seats": {}, "labels": [], "nodes": [], "multi": {},
			"range": y_range, "meta": meta}
	var p: Dictionary = parts[name]
	kit = p.kit
	seats = p.seats
	labels = p.labels
	K.k = p.kit
	K.g = p.glass
	K.labels = p.labels
	K.nodes = p.nodes
	K.multi = p.multi


# --- geometry helpers ---------------------------------------------------------------------------------------------

## A wall from a to b (2D), y0..y1, seen from both sides, with openings [[t0, t1, ya, yb], ...] (t in metres along).
func _wall(a: Vector2, b: Vector2, y0: float, y1: float, colour, openings := [], collide := true, finish := 1.0) -> void:
	var L := a.distance_to(b)
	if L < 0.01:
		return
	var u := (b - a) / L
	var n := Vector3(-u.y, 0, u.x)
	var P := func(t: float, y: float) -> Vector3:
		return Vector3(a.x + u.x * t, y, a.y + u.y * t)
	var cuts := [0.0]
	for o in openings:
		cuts.append(o[0]); cuts.append(o[1])
	cuts.append(L)
	cuts.sort()
	var rects := []
	for i in cuts.size() - 1:
		var t0: float = cuts[i]
		var t1: float = cuts[i + 1]
		if t1 - t0 < 0.005:
			continue
		var mid := (t0 + t1) / 2.0
		var holes := []                  # openings over this span, bottom up (stacked doors: one a floor)
		for o in openings:
			if mid > o[0] and mid < o[1]:
				holes.append(o)
		holes.sort_custom(func(p, q): return p[2] < q[2])
		var y := y0
		for h in holes:
			if h[2] > y:
				rects.append([t0, t1, y, minf(h[2], y1)])
			y = maxf(y, h[3])
		if y < y1:
			rects.append([t0, t1, y, y1])
	for r in rects:
		var q := [P.call(r[0], r[2]), P.call(r[1], r[2]), P.call(r[1], r[3]), P.call(r[0], r[3])]
		kit.add_quad(q[0], q[1], q[2], q[3], colour, 0.0, finish, n)
		kit.add_quad(q[0], q[1], q[2], q[3], colour, 0.0, finish, -n)
		if collide:
			faces.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])


## A flat polygon at height y (floor facing up, or ceiling facing down), optionally with collision.
func _flat(poly: PackedVector2Array, y: float, colour, up := true, collide := false, glow := 0.0, finish := 1.0) -> void:
	var idx := Geometry2D.triangulate_polygon(poly)
	for i in range(0, idx.size(), 3):
		var a := Vector3(poly[idx[i]].x, y, poly[idx[i]].y)
		var b := Vector3(poly[idx[i + 1]].x, y, poly[idx[i + 1]].y)
		var c := Vector3(poly[idx[i + 2]].x, y, poly[idx[i + 2]].y)
		kit.add_tri(a, b, c, colour, glow, finish, Vector3.UP if up else Vector3.DOWN)
		if collide:
			faces.append_array([a, b, c])


static func rect(x0: float, z0: float, x1: float, z1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)])


## An axis-aligned box (visual), optional collision.
func _box(p0: Vector3, p1: Vector3, colour, collide := false, glow := 0.0) -> void:
	# A drawn step is never solid to the player (the kit's own "solid" list would bake it in): its collision is
	# the tread box (Kit.TREAD_LAYER), for the feet.
	var kc: bool = kit.collide
	if tread:
		kit.collide = false
	kit.add_aabb(p0, p1, colour, glow, 1.0)
	kit.collide = kc
	if tread:
		_tread_box(p0, p1)
	if collide:
		var c := (p0 + p1) / 2.0
		var h := (p1 - p0).abs() / 2.0
		for s in [-1.0, 1.0]:
			for ax in 3:
				var n := Vector3.ZERO
				n[ax] = s
				var u := Vector3.ZERO
				u[(ax + 1) % 3] = h[(ax + 1) % 3]
				var w := Vector3.ZERO
				w[(ax + 2) % 3] = h[(ax + 2) % 3]
				var f := c + n * h[ax]
				faces.append_array([f - u - w, f + u - w, f + u + w, f - u - w, f + u + w, f - u + w])


## A slope for walking over drawn steps (collision only, Kit.RAMP_LAYER): from z0 at height y0 to z1 at y1.
func _ramp(x0: float, x1: float, z0: float, y0: float, z1: float, y1: float) -> void:
	ramp_faces.append_array(_ramp_faces(x0, x1, z0, y0, z1, y1))


## A drawn tread's collision box (Kit.TREAD_LAYER only: the player does not collide with it).
func _tread_box(p0: Vector3, p1: Vector3) -> void:
	var c := (p0 + p1) / 2.0
	var h := (p1 - p0).abs() / 2.0
	for s in [-1.0, 1.0]:
		for ax in 3:
			var n := Vector3.ZERO
			n[ax] = s
			var u := Vector3.ZERO
			u[(ax + 1) % 3] = h[(ax + 1) % 3]
			var w := Vector3.ZERO
			w[(ax + 2) % 3] = h[(ax + 2) % 3]
			var f := c + n * h[ax]
			tread_faces.append_array([f - u - w, f + u - w, f + u + w, f - u - w, f + u + w, f - u + w])


func _zone(poly: PackedVector2Array, y0: float, y1: float, text: String, open := false, hours := "") -> void:
	var z := {"poly": poly, "y0": y0, "y1": y1, "text": text, "open": open}
	if hours != "":
		z["hours"] = hours
	zones.append(z)


func _text(pos: Vector3, yaw: float, s: String, size := 48, colour := Color.WHITE) -> void:
	var l := Label3D.new()
	l.text = s
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = colour
	l.outline_size = 0
	l.double_sided = false
	l.position = pos
	l.rotation.y = yaw
	l.shaded = false
	labels.append(l)


# --- the Innerlink corridors ------------------------------------------------------------------------------------

func _paths(k: String) -> Array:
	if k == "BH":     # axis-aligned through Berkman so its rooms can sit square to it (R5: across the south part)
		var a: Array = route.corridors["BH"][0][0]
		var e := Vector2.ZERO
		for l in route.links:
			if l.a == "BH":
				e = Vector2(l.p[0], l.p[1])
		return [[Vector2(a[0], a[1]), Vector2(70.2, a[1]), Vector2(70.2, e.y), e]]
	var out := []
	for path in route.corridors[k]:
		var pts := []
		for p in path:
			pts.append(Vector2(p[0], p[1]))
		out.append(pts)
	return out


func _corridors(k: String) -> void:
	var info: Dictionary = route.buildings[k]
	var cb_joins := _cb_joins(k)         # doorways other bakes open onto this corridor (class buildings, Student Center)
	var paths := _paths(k)
	var opens := []                      # open ends (into a link or a room door): [point, direction out]
	var union := []
	for pts in paths:
		var first: Vector2 = pts[0]
		var dir: Vector2 = (first - pts[1]).normalized()
		pts[0] = first + dir * 0.6       # overlap the link's floor
		opens.append([pts[0], dir])
		if pts.size() == 2 and route.corridors[k].size() == 1 and _link_count(k) == 1:
			# a stub (the garages): its inner end opens onto the Innerlink access door in in_G_WG / in_G_EG
			var last: Vector2 = pts[pts.size() - 1]
			var ld: Vector2 = (last - pts[pts.size() - 2]).normalized()
			pts[pts.size() - 1] = last + ld * 0.6
			opens.append([pts[pts.size() - 1], ld])
		union.append(PackedVector2Array(pts))
	if k == "BH":
		var last: Vector2 = union[0][union[0].size() - 1]
		var prev: Vector2 = union[0][union[0].size() - 2]
		var d := (last - prev).normalized()
		union[0][union[0].size() - 1] = last + d * 0.6
		opens.append([union[0][union[0].size() - 1], d])
		for spur in _berkman_spurs():
			union.append(PackedVector2Array(spur))
			opens.append([spur[spur.size() - 1], (spur[spur.size() - 1] - spur[spur.size() - 2]).normalized()])
	var polys2 := []
	for pl in union:
		for p in Geometry2D.offset_polyline(pl, W / 2.0, Geometry2D.JOIN_MITER, Geometry2D.END_BUTT):
			polys2 = _merge(polys2, p)
	for poly in polys2:
		if Geometry2D.is_polygon_clockwise(poly):
			continue                     # a hole
		# Step 3c: CSU house style (terrazzo, cream walls with a rubber base, chair rail and wainscot, a 2x2 lay-in
		# ceiling with LED panels; notice boards and bins on the longer walls). No photo of these corridors exists.
		K.flooring(poly, Y + 0.005, "terrazzo", Kit.TERRAZZO)
		K.ceiling(poly, Y + CEIL, "lay_in_led")
		var nb := 0
		for i in poly.size():
			var a: Vector2 = poly[i]
			var b: Vector2 = poly[(i + 1) % poly.size()]
			var m := (a + b) / 2.0
			var cap := false
			for o in opens:
				if m.distance_to(o[0]) < 0.3 and absf((b - a).normalized().dot(o[1])) < 0.2:
					cap = true
			if cap:
				continue
			var cut := _cb_cuts(cb_joins, a, b)
			_wall(a, b, Y, Y + CEIL, Kit.WALL_PAINT, cut)
			var u := (b - a).normalized()
			var inner := m + Vector2(-u.y, u.x) * 0.2
			if not Geometry2D.is_point_in_polygon(inner, poly):
				inner = m - Vector2(-u.y, u.x) * 0.2
			K.wall_finish(a, b, Y, inner, {"rail": 0.9, "wainscot": WAINSCOT, "skip": cut.map(func(o): return [o[0], o[1]])})
			var L := a.distance_to(b)
			if L > 7.0 and cut.is_empty():         # no notice board or bin in a doorway
				var at := Kit.on_wall(a, b, L / 2.0, Y, inner)
				K.notice_board(at, {"y": 1.0, "papers": 5, "seed": nb + int(absf(a.x))})
				if nb % 2 == 0:
					var bp := inner + (inner - m).normalized() * 0.25 + u * 1.1
					K.place("bin", Transform3D(Basis(), Vector3(bp.x, Y, bp.y)))
				nb += 1
		_zone(poly, Y - 0.5, Y + CEIL + 0.5, "%s: Innerlink corridor. On the route: verified (CSU, 2022). Path through the building: approximate (2014 master plan, no scale). Finishes, notice boards, bins and signs: CSU house style, approximate (no photo of this corridor was found)." % info.name)
	# A green sign with the building's two-letter code where the route enters (R9: "Signage along the Innerlink should
	# include 2-letter building code"; where each sign hangs: no reference).
	for o in opens.slice(0, paths.size()):
		var p: Vector2 = o[0] - o[1] * 2.0
		var yaw := atan2(o[1].x, o[1].y)
		var code: String = CODES.get(k, "")
		var txt := (code + "  " if code != "" else "") + String(info.name).get_slice(" (", 0)
		var d3 := Vector3(o[1].x, 0, o[1].y)
		var bas := Basis(d3.cross(Vector3.UP).normalized(), Vector3.UP, d3)
		var c3 := Vector3(p.x, Y + 2.35, p.y)
		kit.add_box(c3, Vector3(0.9, 0.17, 0.025), SIGN_GREEN, bas)
		kit.add_cyl(c3 + Vector3.UP * 0.17, c3 + Vector3.UP * (CEIL - 2.35), 0.01, 0.01, 0x9a9a98, 3)
		_text(c3 + d3 * 0.03, yaw, txt, 26)
		_text(c3 - d3 * 0.03, yaw + PI, txt, 26)


## Doorways other bakes open onto building k's Innerlink corridor (on floor 2), as [ax, az, bx, bz, height]:
## the class buildings' (data/classbuildings_joins.json "joins"[k], written by tools/interiors/class_buildings.gd) and
## the Student Center's open south side (tools/interiors/student_center.gd, meta "join" of in_SC_hall).
func _cb_joins(k: String) -> Array:
	var out := []
	if FileAccess.file_exists("res://data/classbuildings_joins.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/classbuildings_joins.json"))
		if d is Dictionary:
			out.append_array(d.get("joins", {}).get(k, []))
	if k == "SC":
		out.append([-23.03492, 9.255884, 16.64286, 9.759271, CEIL + 0.2])
	return out


## The joins on wall a->b as _wall() openings [t0, t1, y0, y1]. A wall that runs past a join is cut only there.
func _cb_cuts(joins: Array, a: Vector2, b: Vector2) -> Array:
	var L := a.distance_to(b)
	if L < 0.05:
		return []
	var u := (b - a) / L
	var n := Vector2(-u.y, u.x)
	var out := []
	for j in joins:
		var p := Vector2(j[0], j[1])
		var q := Vector2(j[2], j[3])
		if absf((p - a).dot(n)) > 0.15 or absf((q - a).dot(n)) > 0.15:
			continue
		var t0 := clampf(minf((p - a).dot(u), (q - a).dot(u)), 0.0, L)
		var t1 := clampf(maxf((p - a).dot(u), (q - a).dot(u)), 0.0, L)
		if t1 - t0 > 0.3:
			out.append([t0, t1, Y - 0.1, Y + float(j[4])])
	return out


func _wall_base(a: Vector2, b: Vector2) -> void:
	var L := a.distance_to(b)
	if L < 0.05:
		return
	var u := (b - a) / L
	var n := Vector2(-u.y, u.x) * 0.012
	for s: float in [1.0, -1.0]:
		var aa := a + n * s
		var bb := b + n * s
		var nn := Vector3(n.x * s, 0, n.y * s).normalized()
		kit.add_quad(Vector3(aa.x, Y, aa.y), Vector3(bb.x, Y, bb.y), Vector3(bb.x, Y + 0.1, bb.y), Vector3(aa.x, Y + 0.1, aa.y), C_BASE, 0.0, 1.0, nn)


func _merge(list: Array, p: PackedVector2Array) -> Array:
	var cur := p
	var rest := []
	for q in list:
		var m := Geometry2D.merge_polygons(cur, q)
		var outer := m.filter(func(x): return not Geometry2D.is_polygon_clockwise(x))
		if outer.size() == 1:
			cur = outer[0]
			for h in m:
				if Geometry2D.is_polygon_clockwise(h):
					rest.append(h)
		else:
			rest.append(q)
	rest.append(cur)
	return rest


func _link_count(k: String) -> int:
	var n := 0
	for l in route.links:
		if l.a == k or l.b == k:
			n += 1
	return n


## The walk through a link (collision only; its look is tools/outdoor/skybridges.gd), and its HUD zone.
func _link(l: Dictionary) -> void:
	var a := Vector2(l.p[0], l.p[1])
	var b := Vector2(l.q[0], l.q[1])
	if a.distance_to(b) < 0.05:
		return
	var u := (b - a).normalized()
	a -= u * 0.6
	b += u * 0.6
	var n := Vector2(-u.y, u.x) * (W / 2.0)
	var q := PackedVector2Array([a - n, b - n, b + n, a + n])
	var f := [Vector3(q[0].x, Y, q[0].y), Vector3(q[1].x, Y, q[1].y), Vector3(q[2].x, Y, q[2].y), Vector3(q[3].x, Y, q[3].y)]
	faces.append_array([f[0], f[1], f[2], f[0], f[2], f[3]])
	for side in [[q[0], q[1]], [q[3], q[2]]]:
		var s0 := Vector3(side[0].x, Y, side[0].y)
		var s1 := Vector3(side[1].x, Y, side[1].y)
		faces.append_array([s0, s1, s1 + Vector3.UP * CEIL, s0, s1 + Vector3.UP * CEIL, s0 + Vector3.UP * CEIL])
	var na: String = route.buildings[l.a].name
	var nb: String = route.buildings[l.b].name
	# Small green signs hung mid-bridge, each way, with the building ahead (P1 shows them; R9 the codes and green).
	if l.kind != "link" and a.distance_to(b) > 6.0:
		var sa: String = (CODES.get(l.a, "") + "  " if CODES.has(l.a) else "") + na.get_slice(" (", 0)
		var sb: String = (CODES.get(l.b, "") + "  " if CODES.has(l.b) else "") + nb.get_slice(" (", 0)
		_il_sign(a.lerp(b, 0.35), u, [sb], [sa])
	var look: String = {"glass": "Look: from the one Innerlink bridge photo found (which bridge it shows is not stated): approximate here.",
		"concrete": "Look: structural concrete (a contractor's text, no photo); the window band is a guess.",
		"link": "Form: unknown (the campus map draws the buildings touching), built plain."}[l.kind]
	_zone(q, Y - 0.5, Y + CEIL + 0.5, "%s to %s. The link: verified (2026 campus map). Position, width and height: approximate. %s" % [na, nb, look], l.kind != "link")


# --- doors --------------------------------------------------------------------------------------------------------

func _doors_for(k: String) -> void:
	var P: PackedVector2Array = polys[k]
	for acc in route.access:
		if acc.at != k:
			continue
		var inside: Vector2
		var outside: Vector2
		if k == "SC":           # Euclid entrance: the Student Center's south (Euclid) side
			outside = _nearest_on(P, Vector2(-15.0, 90.0))
			inside = _corridor_point(k, outside)
		else:                   # the garages: their wall facing the building the Innerlink enters
			var into: Vector2 = _centroid(polys[acc.into])
			outside = _nearest_on(P, into)
			inside = _corridor_point(k, outside)
		var out_dir := (outside - _centroid(P)).normalized()
		var op := _out_point(k, outside, out_dir, 1.0)
		var o3 := Vector3(op.x, 0.05, op.y)
		doors.append({"name": acc.text, "out": o3, "in": Vector3(inside.x, Y + 0.05, inside.y),
			"out_yaw": atan2(-out_dir.x, -out_dir.y), "in_yaw": 0.0, "hours": "innerlink",
			"note": "Access point: verified (CSU). The stairs or garage ramp between the street and the Innerlink are built in a later step; for now the door takes you up."})


## The modelled shell of OSM building `id` (models/*.glb, as tools/build_world.gd places them), world triangles.
## A model built from photos need not stand on the OSM outline (Berkman's west wall is 3 m further out).
var _shells := {}
func _shell(id: int) -> PackedVector3Array:
	if _shells.has(id):
		return _shells[id]
	var tris := PackedVector3Array()
	for lm in preload("res://tools/build_world.gd").LANDMARKS:
		if not id in lm.ids:
			continue
		var top: Node = load("res://models/%s.glb" % lm.file).instantiate()
		var root: Node = top
		if lm.ids.size() > 1:            # several buildings in one file: the subtree named by the OSM id
			root = top.find_child(str(id), true, false)
		if root:
			var place := Transform3D(Basis(Vector3.UP, lm.rot), Geo.to_world(lm.x, lm.z, Geo.Unit.M))
			_collect(root, place * _xf_to(root, top), tris)
		top.free()
	_shells[id] = tris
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


## Where a street door's outside point goes: 1.2 m out from the outermost wall (model or OSM) along `dir`.
func _out_point(k: String, wall: Vector2, dir: Vector2, y: float) -> Vector2:
	var far := wall + dir * 25.0
	var best := wall
	var tris := _shell(int(route.buildings[k].id)) if route.buildings.has(k) else PackedVector3Array()
	var bd := far.distance_to(wall)
	for i in range(0, tris.size(), 3):
		var h = Geometry3D.ray_intersects_triangle(Vector3(far.x, y, far.y), Vector3(-dir.x, 0, -dir.y), tris[i], tris[i + 1], tris[i + 2])
		if h != null:
			var d := Vector2(h.x, h.z).distance_to(far)
			if d < bd:
				bd = d
				best = Vector2(h.x, h.z)
	return best + dir * 1.2


func _corridor_point(k: String, near: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var bd := INF
	for pl in _paths(k):
		for i in pl.size() - 1:
			var c := Geometry2D.get_closest_point_to_segment(near, pl[i], pl[i + 1])
			if c.distance_to(near) < bd:
				bd = c.distance_to(near)
				best = c
	return best


static func _nearest_on(P: PackedVector2Array, q: Vector2) -> Vector2:
	var best := P[0]
	for i in P.size():
		var c := Geometry2D.get_closest_point_to_segment(q, P[i], P[(i + 1) % P.size()])
		if c.distance_to(q) < best.distance_to(q):
			best = c
	return best


static func _centroid(P: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for p in P:
		c += p
	return c / P.size()


# --- Berkman Hall -------------------------------------------------------------------------------------------------
# Layout (all positions in the footprint: no reference, except the corridor's approximate path). World metres.
const AUD_X0 := 45.0
const AUD_X1 := 63.0
const STAGE_BACK := -95.4
const PROSC := -88.0
const STAGE_FRONT := -85.0
const ROW_A := -83.0
const PITCH := 0.95
const LOWER_RISE := 0.36
const UPPER_RISE := 0.4667     # row V lands on floor 3 (8.8 m): its exits open onto the floor 3 corridor
const SEAT_W := 0.55
const LOWER_ROWS := ["A", "B", "C", "D", "E", "F", "G", "H", "J", "K", "L", "M"]     # no I (B1)
const UPPER_ROWS := ["N", "O", "P", "Q", "R", "S", "T", "U", "V"]
const HALL_201 := [55.0, 5.5, 68.0, 20.5]        # x0, z0, x1, z1 (moved 1 m west, clear of the main corridor: step 3b)
const HALL_202 := [72.4, -49.5, 84.9, -34.5]


func _cross_z0() -> float:
	return ROW_A + LOWER_ROWS.size() * PITCH


func _cross_z1() -> float:
	return _cross_z0() + 1.8


func _rear_z() -> float:
	return _cross_z1() + UPPER_ROWS.size() * PITCH + 1.2


func _berkman_spurs() -> Array:
	var cz := (_cross_z0() + _cross_z1()) / 2.0
	return [
		[Vector2(70.2, -32.0), Vector2(70.2, cz), Vector2(AUD_X1 + 0.05, cz)],          # to the 2nd floor exit
		[Vector2(62.5, 3.34), Vector2(62.5, HALL_201[1] + 0.05)],                       # BH 201's back doors
		[Vector2(78.0, -32.0), Vector2(78.0, HALL_202[3] - 0.05)],                      # BH 202's back doors
	]


func _berkman() -> void:
	chunk_meta["hours_key"] = "berkman"       # data/hours.json (scripts/features/hours.gd)
	_part("Aud", Vector2(-3.0, 12.0))
	_auditorium()
	_part("F1", RANGE[1])
	_lobby()
	_part("Halls", Vector2(-3.0, 7.6))
	_hall("201", HALL_201, 1.0)
	_hall("202", HALL_202, -1.0)
	_bh_floors()


func _auditorium() -> void:
	var WOOD_A := 0xa0582a
	var WOOD_B := 0xb8703a
	var CARPET := 0xc8bba0
	var top := 12.5
	var cz0 := _cross_z0()
	var cz1 := _cross_z1()
	var rear := _rear_z()
	var vy := Y + UPPER_RISE * UPPER_ROWS.size()      # row V, the 3rd floor exits
	# Floor in front of the stage and the stage (maple, curved apron).
	_flat(rect(AUD_X0, STAGE_FRONT, AUD_X1, ROW_A), 0.0, CARPET, true, true)
	var sx0 := 54.0 - 5.35
	var sx1 := 54.0 + 5.35
	var apron := PackedVector2Array()
	for i in 13:
		var t := float(i) / 12.0
		apron.append(Vector2(lerpf(sx1, sx0, t), STAGE_FRONT + 0.8 * sin(PI * t)))
	apron.append(Vector2(AUD_X0, STAGE_FRONT))
	apron.append(Vector2(AUD_X0, STAGE_BACK))
	apron.append(Vector2(AUD_X1, STAGE_BACK))
	apron.append(Vector2(AUD_X1, STAGE_FRONT))
	var stage := PackedVector2Array([Vector2(sx1, STAGE_FRONT)]) + apron
	_flat(stage, 0.9, 0xd8b77e, true, true)
	_flat(rect(AUD_X0, STAGE_BACK, AUD_X1, STAGE_FRONT), 0.0, 0x3a3532, true, false)
	for i in 12:                                        # the curved apron front, wood, with small inset lights
		var a: Vector2 = apron[i]
		var b: Vector2 = apron[i + 1]
		_wall(a, b, 0.0, 0.9, 0x9a6a3a)
		var m := (a + b) / 2.0
		_box(Vector3(m.x - 0.05, 0.4, m.y - 0.02), Vector3(m.x + 0.05, 0.48, m.y + 0.06), 0xfff0d0, false, 1.6)
	for s: float in [-1.0, 1.0]:                        # stairs to the stage at both ends (B1)
		var x := 54.0 + s * 6.6
		tread = true
		for st in 4:                                    # step st: top 0.225 (st + 1), reaching 0.3 (4 - st) out
			_box(Vector3(x - 0.8, 0.0, STAGE_FRONT - 0.1), Vector3(x + 0.8, 0.225 * (st + 1), STAGE_FRONT + 0.3 * (4 - st)), 0xd8b77e)
		tread = false
		# the ramp through the steps' noses (0.225 up each 0.3 m), then level over the top step to the stage
		_ramp(x - 0.8, x + 0.8, STAGE_FRONT + 1.5, 0.0, STAGE_FRONT + 0.3, 0.9)
		_ramp(x - 0.8, x + 0.8, STAGE_FRONT + 0.3, 0.9, STAGE_FRONT - 0.1, 0.9)
	# Proscenium (black), the screen and the rear curtain (its colour is uncertain under stage light: #4a1418 as seen).
	_wall(Vector2(AUD_X0, PROSC), Vector2(AUD_X1, PROSC), 0.0, top, 0x151515, [[sx0 - AUD_X0, sx1 - AUD_X0, 0.9, 7.5]])
	_wall(Vector2(sx0 + 0.6, STAGE_BACK + 1.0), Vector2(sx1 - 0.6, STAGE_BACK + 1.0), 2.0, 7.0, 0xf2f2ee, [], false)
	_wall(Vector2(AUD_X0, STAGE_BACK + 0.2), Vector2(AUD_X1, STAGE_BACK + 0.2), 0.9, 9.0, 0x4a1418, [], false)
	for xb in [sx0 + 1.0, 54.0, sx1 - 1.0]:              # lighting battens over the stage
		_box(Vector3(xb - 0.05, 8.5, STAGE_BACK + 0.5), Vector3(xb + 0.05, 8.6, PROSC - 0.3), 0x202020)
	# Seating: lower rows rise to the cross-aisle at the Innerlink floor (B1 "2nd Floor EXIT"), upper rows to row V
	# and the 3rd floor exits. Rise per row and pitch are approximate.
	var blocks := func(row: String, upper: bool) -> Array:
		var centre := 15
		if not upper:
			centre = {"A": 11, "B": 12, "C": 13, "D": 14}.get(row, 15)
		if row == "V":
			return [[0, 0], [13, 0], [0, 0]]
		var left := 4 if row == "M" else 5
		return [[left, 0], [centre, 0], [5, 0]]
	var cw := 15 * SEAT_W
	var xs := [54.0 - cw / 2.0 - 1.1 - 5 * SEAT_W, 54.0 - cw / 2.0, 54.0 + cw / 2.0 + 1.1]     # block left edges
	var aisles := [[xs[0] + 5 * SEAT_W, xs[1]], [xs[1] + cw, xs[2]]]
	var seat_front := _seat_mesh(0x1c2230, 0xc89a5a)
	var seat_rear := _seat_mesh(0x6a4a40, 0xc89a5a)
	var count := 0
	var rows := []
	for i in LOWER_ROWS.size():
		rows.append([LOWER_ROWS[i], ROW_A + i * PITCH, LOWER_RISE * (i + 1), false])
	for j in UPPER_ROWS.size():
		rows.append([UPPER_ROWS[j], cz1 + j * PITCH, Y + UPPER_RISE * (j + 1), true])
	for r in rows:
		var z0: float = r[1]
		var y: float = r[2]
		var bl: Array = blocks.call(r[0], r[3])
		# Platform tops and risers, across the seat blocks (collision) and the aisles (look only: the aisles are ramps).
		_flat(rect(AUD_X0, z0, AUD_X1, z0 + PITCH), y, CARPET, true, false)
		_wall(Vector2(AUD_X0, z0), Vector2(AUD_X1, z0), y - (UPPER_RISE if r[3] else LOWER_RISE), y, 0xb5a88e, [], false)
		for bi in 3:
			var x0: float = xs[bi]
			var w: float = (5 * SEAT_W) if bi != 1 else cw
			_box(Vector3(x0, 0.0 if not r[3] else Y, z0), Vector3(x0 + w, y, z0 + PITCH), CARPET, true)
			var n: int = bl[bi][0]
			var start: float = x0 + (w - n * SEAT_W) / 2.0
			if bi == 0:
				start = x0 + w - n * SEAT_W
			elif bi == 2:
				start = x0
			for s in n:
				var xf := Transform3D(Basis(), Vector3(start + (s + 0.5) * SEAT_W, y, z0 + 0.45))
				_seat(seat_rear if r[3] else seat_front, xf)
				count += 1
		for ax in aisles + [[AUD_X0, xs[0]], [xs[2] + 5 * SEAT_W, AUD_X1]]:     # the aisles' drawn steps: treads
			_tread_box(Vector3(ax[0], y - 0.1, z0), Vector3(ax[1], y, z0 + PITCH))
		var tag_x: float = aisles[0][0] + 0.15
		_text(Vector3(tag_x, y + 0.35, z0 + 0.02), PI, r[0], 22, Color(0.9, 0.85, 0.7))
	# Aisle and side-walkway ramps (collision) up to the cross-aisle and on to row V.
	for ax in aisles + [[AUD_X0, xs[0]], [xs[2] + 5 * SEAT_W, AUD_X1]]:
		# through the rows' front edges (the aisle steps' noses), from a row's depth out, then level over the last row
		_ramp(ax[0], ax[1], ROW_A - PITCH, 0.0, cz0 - PITCH, Y)
		_ramp(ax[0], ax[1], cz0 - PITCH, Y, cz0, Y)
		_ramp(ax[0], ax[1], cz1 - PITCH, Y, cz1 + (UPPER_ROWS.size() - 1) * PITCH, vy)
		_ramp(ax[0], ax[1], cz1 + (UPPER_ROWS.size() - 1) * PITCH, vy, cz1 + UPPER_ROWS.size() * PITCH, vy)
	# Cross-aisle at the Innerlink floor, wood-capped partition along its front edge, gaps at the aisles (P3, B1).
	_flat(rect(AUD_X0, cz0, AUD_X1, cz1), Y, CARPET, true, true)
	var gaps := []
	for ax in aisles:
		gaps.append([ax[0] - AUD_X0, ax[1] - AUD_X0, Y - 1.0, Y + 1.1])
	_wall(Vector2(AUD_X0, cz0), Vector2(AUD_X1, cz0), Y, Y + 1.0, 0xa0582a, gaps)
	for seg in [[AUD_X0, aisles[0][0]], [aisles[0][1], aisles[1][0]], [aisles[1][1], AUD_X1]]:
		_box(Vector3(seg[0], Y + 1.0, cz0 - 0.08), Vector3(seg[1], Y + 1.06, cz0 + 0.08), 0xc89a5a)
	# Rear walkway behind row V.
	_flat(rect(AUD_X0, cz1 + UPPER_ROWS.size() * PITCH, AUD_X1, rear), vy, CARPET, true, true)
	# Walls: folded cherry wood panels on the sides (P3), plain wood at the rear; exits on floors 1, 2 and 3 (B1).
	for side in [[AUD_X0, 1.0], [AUD_X1, -1.0]]:
		var x: float = side[0]
		var z := PROSC
		var k := 0
		while z < rear - 0.01:
			var z2 := minf(z + 0.6, rear)
			var out := 0.0 if k % 2 == 0 else 0.15
			var out2 := 0.15 if k % 2 == 0 else 0.0
			kit.add_quad(Vector3(x + side[1] * out, 0, z), Vector3(x + side[1] * out2, 0, z2), Vector3(x + side[1] * out2, top, z2),
				Vector3(x + side[1] * out, top, z), WOOD_A if k % 2 == 0 else WOOD_B, 0.0, 1.0, Vector3(side[1], 0, 0))
			z = z2
			k += 1
		var zv0 := cz1 + (UPPER_ROWS.size() - 0.5) * PITCH
		var opens := [[ROW_A - 1.6 - PROSC, ROW_A - PROSC, 0.0, 2.2],
			[cz0 + 0.1 - PROSC, cz1 - 0.1 - PROSC, Y, Y + 2.2], [zv0 - 0.6 - PROSC, zv0 + 0.6 - PROSC, vy, vy + 2.2]]
		_wall(Vector2(x - side[1] * 0.02, PROSC), Vector2(x - side[1] * 0.02, rear), 0.0, top, 0x8a4a24, opens)
		for o in opens:
			var zc: float = PROSC + (o[0] + o[1]) / 2.0
			_box(Vector3(x + side[1] * 0.05 - 0.04, o[3] + 0.15, zc - 0.3), Vector3(x + side[1] * 0.05 + 0.04, o[3] + 0.35, zc + 0.3), 0xffffff, false, 1.5)
		# 3rd floor exits at the ends of row V: the east one opens onto the floor 3 corridor; the west exits on floors
		# 2 and 3 lead to parts of the floor with no reference, so they are closed doors.
		var zv := cz1 + (UPPER_ROWS.size() - 0.5) * PITCH
		if side[1] > 0.0:
			_box(Vector3(x + side[1] * 0.04 - 0.03, vy, zv - 0.6), Vector3(x + side[1] * 0.04 + 0.03, vy + 2.1, zv + 0.6), 0x2a2522, true)
			_box(Vector3(x + side[1] * 0.04 - 0.03, Y, cz0 + 0.1), Vector3(x + side[1] * 0.04 + 0.03, Y + 2.1, cz1 - 0.1), 0x2a2522, true)
		_box(Vector3(x + side[1] * 0.05 - 0.04, vy + 2.25, zv - 0.3), Vector3(x + side[1] * 0.05 + 0.04, vy + 2.45, zv + 0.3), 0xffffff, false, 1.5)
	_wall(Vector2(AUD_X0, rear), Vector2(AUD_X1, rear), 0.0, top, 0x8a4a24)
	_wall(Vector2(AUD_X0, STAGE_BACK), Vector2(AUD_X1, STAGE_BACK), 0.0, top, 0x202020)
	_wall(Vector2(AUD_X0, STAGE_BACK), Vector2(AUD_X0, PROSC), 0.0, top, 0x202020)
	_wall(Vector2(AUD_X1, STAGE_BACK), Vector2(AUD_X1, PROSC), 0.0, top, 0x202020)
	# Ceiling: light acoustic panels, downlights in a grid over the seats (P3: coffered with downlights at the rear).
	_flat(rect(AUD_X0, STAGE_BACK, AUD_X1, rear), top, 0xd9d4c8, false)
	var zz := PROSC + 1.5
	while zz < rear:
		for xx in [47.0, 50.5, 54.0, 57.5, 61.0]:
			_box(Vector3(xx - 0.15, top - 0.03, zz - 0.15), Vector3(xx + 0.15, top - 0.01, zz + 0.15), 0xfff4e0, false, 1.7)
		zz += 3.0
	print("  Berkman auditorium: %d seats (B1 draws 289 + 213 = 502; its title says 503)" % count)
	rooms_meta.append({"num": "BH Auditorium", "building": "BH", "poly": rect(AUD_X0, STAGE_BACK, AUD_X1, rear), "y0": 0.0,
		"y1": top, "seats": count, "kind": "auditorium", "floor": 1})
	var zt := "Berkman Hall auditorium. From CSU's seating chart (c. 2014) and its photos: 503 seats in rows A to V, the aisles, exits on floors 1, 2 and 3, the folded cherry wood walls, the maple stage with its curved apron, the seat colours: verified. Room size, rake, seat pitch and stage width: approximate. Where it sits in the building: no reference."
	_zone(rect(AUD_X0, STAGE_BACK, AUD_X1, rear), -0.5, top, zt + " Its exits open onto the floor 1, 2 and 3 corridors (step 3b); the west exits on floors 2 and 3 are closed (nothing built beyond).")


func _seat_mesh(cushion: int, arm: int) -> ArrayMesh:
	var k := PropKit.new()
	k.add_aabb(Vector3(-0.24, 0.40, -0.22), Vector3(0.24, 0.48, 0.18), cushion)       # seat
	k.add_aabb(Vector3(-0.24, 0.45, 0.16), Vector3(0.24, 1.0, 0.24), cushion)         # back (towards the rear)
	k.add_aabb(Vector3(0.24, 0.0, -0.18), Vector3(0.275, 0.68, 0.22), 0x2a2a2a)       # standard
	k.add_aabb(Vector3(0.23, 0.66, -0.25), Vector3(0.285, 0.70, 0.22), arm)           # wood arm cap
	return k.mesh(mat)


func _seat(m: ArrayMesh, xf: Transform3D) -> void:
	var key := "%d_%d" % [m.get_instance_id(), int(floor(xf.origin.y / 4.0))]
	if not seats.has(key):
		seats[key] = [m, []]
	seats[key][1].append(xf)


func _lobby() -> void:
	# P2 (one photo, c. 2014): beige walls, wood double doors to the auditorium, a 2x2 lay-in ceiling, a curving
	# soffit and carpet band, a round banded column, patterned carpet, a hanging "AUDITORIUM" sign.
	var x0 := 33.2
	var x1 := AUD_X0
	var z0 := -92.0
	var z1 := -79.0
	var h := 3.0
	var poly := rect(x0, z0, x1, z1)
	_flat(poly, 0.005, Kit.CARPET_LOBBY, true, true, 0.0, Kit.FINISH.carpet)     # P2 grey-beige patterned carpet
	var band := PackedVector2Array()
	for i in 17:
		var t := float(i) / 16.0
		band.append(Vector2(lerpf(x0 + 1.5, x1 - 1.0, t), -85.5 + 2.5 * sin(PI * t)))
	for i in band.size() - 1:
		var a: Vector2 = band[i]
		var b: Vector2 = band[i + 1]
		var n := (b - a).normalized().orthogonal() * 0.35
		kit.add_quad(Vector3(a.x - n.x, 0.012, a.y - n.y), Vector3(b.x - n.x, 0.012, b.y - n.y), Vector3(b.x + n.x, 0.012, b.y + n.y),
			Vector3(a.x + n.x, 0.012, a.y + n.y), 0x5a5048, 0.0, 1.0, Vector3.UP)
		kit.add_quad(Vector3(a.x - n.x, h - 0.45, a.y - n.y), Vector3(b.x - n.x, h - 0.45, b.y - n.y), Vector3(b.x + n.x, h - 0.45, b.y + n.y),
			Vector3(a.x + n.x, h - 0.45, a.y + n.y), 0xe8e4da, 0.0, 1.0, Vector3.DOWN)
	_flat(poly, h, 0xe8e4da, false, false, 0.0, Kit.FINISH.lay_in_led)          # P2 2x2 lay-in with square lights
	# Step 3c: a rubber base round the walls and the cork boards P2 shows (where on the walls: approximate).
	var lc := Vector2((x0 + x1) / 2.0, (z0 + z1) / 2.0)
	K.wall_finish(Vector2(x0, z1), Vector2(x1, z1), 0.0, lc)
	K.wall_finish(Vector2(x1 - 0.03, z0), Vector2(x1 - 0.03, z1), 0.0, lc, {"skip": [[ROW_A - 1.7 - z0, ROW_A + 0.1 - z0]]})
	K.notice_board(Kit.on_wall(Vector2(x0, z1), Vector2(x1, z1), 3.5, 0.0, lc), {"w": 1.2, "y": 1.0, "seed": 3})
	K.notice_board(Kit.on_wall(Vector2(x0, z1), Vector2(x1, z1), 6.0, 0.0, lc), {"w": 1.2, "y": 1.0, "seed": 4})
	K.place("bin", Transform3D(Basis(), Vector3(x0 + 0.5, 0.0, z1 - 0.5)))
	var door_z0 := ROW_A - 1.6 + 0.0
	var door_z1 := ROW_A
	_wall(Vector2(x1 - 0.03, z0), Vector2(x1 - 0.03, z1), 0.0, h, 0xcfc6a6, [[door_z0 - z0, door_z1 - z0, 0.0, 2.2]])
	_wall(Vector2(x0, z0), Vector2(x0, z1), 0.0, h, 0xcfc6a6, [[5.0, 7.0, 0.0, 2.3]])
	_wall(Vector2(x0, z0), Vector2(x1, z0), 0.0, h, 0xcfc6a6, [[37.0 - x0, 40.0 - x0, 0.0, 2.6]])   # to the floor 1 corridor
	_wall(Vector2(x0, z1), Vector2(x1, z1), 0.0, h, 0xcfc6a6)
	for s in [0.0, 1.0]:                                # the wood double doors, standing open against the wall
		var zz: float = door_z0 if s == 0.0 else door_z1
		_box(Vector3(x1 - 0.85, 0.0, zz - 0.02 + (0.0 if s == 0.0 else -0.04)), Vector3(x1 - 0.05, 2.2, zz + 0.02 + (0.04 if s == 0.0 else 0.0)), 0x7a4a2c)
	var col := Vector2(39.5, -86.0)                    # the round column with metal bands
	kit.add_cyl(Vector3(col.x, 0, col.y), Vector3(col.x, h, col.y), 0.3, 0.3, 0xd8d0b8, 12)
	for by in [0.9, 1.0, 2.1]:
		kit.add_cyl(Vector3(col.x, by, col.y), Vector3(col.x, by + 0.04, col.y), 0.31, 0.31, 0x9a9a98, 12)
	_box(Vector3(col.x - 0.3, 0, col.y - 0.3), Vector3(col.x + 0.3, h, col.y + 0.3), 0xd8d0b8, true)
	_box(Vector3(x1 - 3.0, 2.35, door_z0 - 0.02), Vector3(x1 - 1.0, 2.65, door_z0 + 0.02), 0x111111)        # sign
	_text(Vector3(x1 - 2.0, 2.5, door_z0 + 0.03), 0.0, "←  AUDITORIUM", 40)
	_zone(poly, -0.5, h + 0.5, "Berkman Hall lobby by the auditorium. Its look, from one CSU photo (c. 2014): verified. Where it is in the building and the street door: no reference.", true)
	_entrance(Vector2(x0, z0 + 6.0))


## Berkman's street door, walked through (no teleport): a short vestibule from the lobby's west door out through the
## modelled wall to an apron outside. scripts/world/interiors.gd switches the player to the interior's collision on
## the inner half of the apron and back on the outer half, and cuts a doorway in the model's wall (look_portal_c).
## Where the door is: no reference. Hours: Berkman's posted building hours (CSU access page).
func _entrance(door: Vector2) -> void:
	var op := _out_point("BH", door, Vector2(-1, 0), 1.0)
	var wall_x := op.x + 1.2                       # the outermost modelled wall along the way out
	var z0 := door.y - 1.0
	var z1 := door.y + 1.0
	var h := 2.6
	_flat(rect(wall_x - 0.4, z0, door.x, z1), 0.006, 0x8a8270, true, true)
	_flat(rect(wall_x - 0.4, z0, door.x, z1), h, 0xe8e4da, false)
	_wall(Vector2(wall_x - 0.4, z0), Vector2(door.x, z0), 0.0, h, 0xcfc6a6)
	_wall(Vector2(wall_x - 0.4, z1), Vector2(door.x, z1), 0.0, h, 0xcfc6a6)
	_box(Vector3((wall_x + door.x) / 2.0 - 0.3, h - 0.03, door.y - 0.3), Vector3((wall_x + door.x) / 2.0 + 0.3, h - 0.01, door.y + 0.3), 0xfff6e8, false, 1.6)
	for s: float in [-1.0, 1.0]:                   # glass door leaves, standing open against the vestibule walls
		var zz := door.y + s * 0.95
		_box(Vector3(door.x - 0.95, 0.0, zz - 0.02), Vector3(door.x - 0.05, 2.3, zz + 0.02), 0x88a0aa)
	# The apron outside (interior collision; the outdoor ground is at the same height).
	var apron := rect(wall_x - 2.8, z0 - 1.0, wall_x - 0.4, z1 + 1.0)
	faces.append_array(PackedVector3Array([Vector3(apron[0].x, 0.0, apron[0].y), Vector3(apron[1].x, 0.0, apron[1].y), Vector3(apron[2].x, 0.0, apron[2].y),
		Vector3(apron[0].x, 0.0, apron[0].y), Vector3(apron[2].x, 0.0, apron[2].y), Vector3(apron[3].x, 0.0, apron[3].y)]))
	var near := rect(wall_x - 0.9, z0, door.x, z1)
	var far := rect(wall_x - 2.8, z0 - 1.0, wall_x - 1.3, z1 + 1.0)
	_zone(near, -0.5, h + 0.5, "Berkman Hall street door. Where it is: no reference. Open on Berkman's posted hours (CSU access page).", true)
	entrances.append({"name": "Berkman Hall", "near": near, "far": far, "hours": "berkman",
		"at": Vector3(wall_x - 1.6, 0.05, door.y),
		"portal": Vector4(wall_x, door.y, 1.6, 0.0), "portal_y": Vector3(0.0, 2.45, 1.0)})


## BH 201 / 202: 228 fixed seats each (CSU room list); tiered, entered at the top/back from the corridor (P4). The
## look is the pre-renovation photo; the rooms today (after the 2015-21 renovations) are unknown.
func _hall(num: String, r: Array, back_dir: float) -> void:
	var x0: float = r[0]
	var z0: float = r[1]
	var x1: float = r[2]
	var z1: float = r[3]
	var back_z := z0 if back_dir > 0.0 else z1          # the corridor side
	var front_z := z1 if back_dir > 0.0 else z0
	var depth := absf(front_z - back_z)
	var rows := 12
	var rise := 0.18
	var front_y := Y - rows * rise
	var h := Y + CEIL
	var dir := 1.0 if front_z > back_z else -1.0
	var desk := _desk_mesh()
	var chair := _chair_mesh()
	var n := 0
	for i in rows:                                       # row 0 at the back (corridor level)
		var y := Y - i * rise
		var za := back_z + dir * (1.2 + i * PITCH)
		var zb := za + dir * PITCH
		_box(Vector3(x0, front_y, minf(za, zb)), Vector3(x1, y, maxf(za, zb)), 0x7f7a70, false)
		_box(Vector3(x0 + 1.0, front_y, minf(za, zb)), Vector3(x1 - 1.0, y, maxf(za, zb)), 0x7f7a70, true)
		for sx in [[x0, x0 + 1.0], [x1 - 1.0, x1]]:      # the side aisles' drawn steps: treads
			_tread_box(Vector3(sx[0], y - 0.1, minf(za, zb)), Vector3(sx[1], y, maxf(za, zb)))
		for s in 19:
			var x := x0 + 1.0 + (s + 0.5) * (x1 - x0 - 2.0) / 19.0
			var yaw := 0.0 if dir > 0 else PI
			_seat(chair, Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, za + dir * 0.55)))
			n += 1
		_seat(desk, Transform3D(Basis(Vector3.UP, 0.0 if dir > 0 else PI), Vector3((x0 + x1) / 2.0, y, za + dir * 0.85)))
	_flat(rect(x0, minf(back_z, back_z + dir * 1.2), x1, maxf(back_z, back_z + dir * 1.2)), Y, 0x6d6a62, true, true)
	var fz := back_z + dir * (1.2 + rows * PITCH)
	_flat(rect(x0, minf(fz, front_z), x1, maxf(fz, front_z)), front_y, 0x6d6a62, true, true)
	for sx in [[x0, x0 + 1.0], [x1 - 1.0, x1]]:          # side aisles: stepped look, ramps to walk
		# level over row 0 (at the corridor's height), then down through the rows' front edges (the steps' noses) to
		# a row's depth out on the front floor
		ramp_faces.append_array(_ramp_faces(sx[0], sx[1], back_z + dir * 1.2, Y, back_z + dir * (1.2 + PITCH), Y))
		ramp_faces.append_array(_ramp_faces(sx[0], sx[1], back_z + dir * (1.2 + PITCH), Y, fz + dir * PITCH, front_y))
	# Walls: checker acoustic block at the back and upper sides, white glazed block at the front, black boards (P4).
	var door_x := (62.5 if num == "201" else 78.0) - x0
	_wall(Vector2(x0, back_z), Vector2(x1, back_z), front_y, h, 0xd6cdb8, [[door_x - 0.9, door_x + 0.9, Y, Y + 2.2]])
	for i in int((x1 - x0) / 0.8):
		for j in int((h - Y) / 0.8):
			if (i + j) % 2 == 0:
				var bx := x0 + i * 0.8
				var bz := back_z + dir * 0.03
				kit.add_quad(Vector3(bx, Y + j * 0.8, bz), Vector3(bx + 0.8, Y + j * 0.8, bz), Vector3(bx + 0.8, Y + (j + 1) * 0.8, bz),
					Vector3(bx, Y + (j + 1) * 0.8, bz), 0x8c8170, 0.0, 1.0, Vector3(0, 0, dir))
	_wall(Vector2(x0, front_z), Vector2(x1, front_z), front_y, h, 0xeeece6)
	_box(Vector3(x0 + 2.0, front_y + 1.0, front_z - dir * 0.05 - 0.02), Vector3(x1 - 2.0, front_y + 2.4, front_z - dir * 0.05 + 0.02), 0x1e2422)
	_wall(Vector2(x0, z0), Vector2(x0, z1), front_y, h, 0xd6cdb8)
	_wall(Vector2(x1, z0), Vector2(x1, z1), front_y, h, 0xd6cdb8)
	_flat(rect(x0, z0, x1, z1), h, 0xe6e4de, false)
	for gx in range(int(x0) + 2, int(x1), 3):
		for gz in range(int(minf(z0, z1)) + 2, int(maxf(z0, z1)), 3):
			_box(Vector3(gx - 0.6, h - 0.03, gz - 0.3), Vector3(gx + 0.6, h - 0.01, gz + 0.3), 0xffffff, false, 2.0)
	_text(Vector3(x0 + door_x + 1.3, Y + 2.0, back_z - dir * 0.05), 0.0 if dir < 0 else PI, "BH " + num, 26, Color(0.15, 0.15, 0.15))
	# The wood double doors at the back, standing open (P4: two pairs of wood double doors at the top/back).
	var dat := Kit.on_wall(Vector2(x0, back_z), Vector2(x1, back_z), door_x, Y, Vector2(x0 + door_x, back_z - dir))
	K.door(dat, {"w": 1.8, "h": 2.2, "double": true, "open": 80.0, "swing_in": true})
	rooms_meta.append({"num": "BH " + num, "building": "BH", "poly": rect(x0, minf(z0, z1), x1, maxf(z0, z1)), "y0": front_y,
		"y1": h, "seats": n, "kind": "lecture hall", "floor": 2})
	_zone(rect(x0, z0, x1, z1), front_y - 0.5, h + 0.5, "Berkman Hall %s: 228 seats (CSU room list): verified. Where it is: approximate (an unlabelled block beside the Innerlink on the 2014 plan). Its look is from a photo taken before the 2015-21 renovations; the room today: unknown." % num)
	print("  BH %s: %d seats (CSU: 228)" % [num, n])


static func _own(n: Node, root: Node) -> void:
	for c in n.get_children():
		c.owner = root
		_own(c, root)


func _ramp_faces(x0: float, x1: float, z0: float, y0: float, z1: float, y1: float) -> PackedVector3Array:
	var p := [Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1)]
	return PackedVector3Array([p[0], p[1], p[2], p[0], p[2], p[3]])


func _desk_mesh() -> ArrayMesh:
	var k := PropKit.new()
	k.add_aabb(Vector3(-5.5, 0.72, -0.25), Vector3(5.5, 0.76, 0.2), 0xcfc5b2)         # continuous desk top
	k.add_aabb(Vector3(-5.5, 0.0, 0.17), Vector3(5.5, 0.72, 0.2), 0x1c1c1c)           # black modesty panel
	return k.mesh(mat)


func _chair_mesh() -> ArrayMesh:
	var k := PropKit.new()
	k.add_aabb(Vector3(-0.22, 0.42, -0.2), Vector3(0.22, 0.5, 0.2), 0x6f7a6a)
	k.add_aabb(Vector3(-0.22, 0.5, -0.24), Vector3(0.22, 0.95, -0.18), 0x6f7a6a)
	k.add_aabb(Vector3(-0.03, 0.0, -0.03), Vector3(0.03, 0.42, 0.03), 0x2a2a2a)
	return k.mesh(mat)


# --- save ---------------------------------------------------------------------------------------------------------

func _save(k: String) -> Dictionary:
	var root := Node3D.new()
	root.name = "in_" + k
	root.visible = false
	var aabb := AABB()
	var tris := 0
	var first := true
	for pname in parts:
		var p: Dictionary = parts[pname]
		var node := Node3D.new()
		node.name = pname
		if p.range != Vector2.ZERO:
			node.set_meta("y_range", p.range)
		for mk in p.meta:
			node.set_meta(mk, p.meta[mk])
		root.add_child(node)
		if not p.kit.is_empty():
			var mi := MeshInstance3D.new()
			mi.name = "Mesh"
			mi.mesh = p.kit.mesh(mat)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for mk in p.meta:
				mi.set_meta(mk, p.meta[mk])
			node.add_child(mi)
			aabb = mi.mesh.get_aabb() if first else aabb.merge(mi.mesh.get_aabb())
			first = false
			tris += p.kit.v.size() / 3
		if not p.glass.is_empty():
			var gi := MeshInstance3D.new()
			gi.name = "Glass"
			gi.mesh = p.glass.mesh(Kit.glass_material())
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(gi)
		# Kit props join the seat MultiMeshes, on this tool's material (it carries the hours light hook).
		for name in p.multi:
			if not _prop_mat.has(name):
				var m: ArrayMesh = Kit.prop_mesh(name).duplicate()
				for si in m.get_surface_count():
					m.surface_set_material(si, mat)
				_prop_mat[name] = m
			p.seats["kit_" + name] = [_prop_mat[name], p.multi[name][1]]
		var ni := 0
		for key in p.seats:
			var m: ArrayMesh = p.seats[key][0]
			var xfs: Array = p.seats[key][1]
			var buf := PackedFloat32Array()        # scripts/world/instances.gd: a headless build keeps no MultiMesh data
			var box := AABB()
			for i in xfs.size():
				var x: Transform3D = xfs[i]
				buf.append_array([x.basis.x.x, x.basis.y.x, x.basis.z.x, x.origin.x, x.basis.x.y, x.basis.y.y, x.basis.z.y, x.origin.y,
					x.basis.x.z, x.basis.y.z, x.basis.z.z, x.origin.z])
				box = x * m.get_aabb() if i == 0 else box.merge(x * m.get_aabb())
			var mmi := MultiMeshInstance3D.new()
			mmi.set_script(INSTANCES)
			mmi.name = "Seats%d" % ni
			ni += 1
			mmi.mesh = m
			mmi.buffer = buf
			mmi.custom_aabb = box.grow(0.5)
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(mmi)
			for s in m.get_surface_count():
				tris += m.surface_get_array_len(s) / 3 * xfs.size()
		for l in p.labels:
			node.add_child(l)
		for n in p.nodes:
			node.add_child(n)
	faces.append_array(K.faces)
	ramp_faces.append_array(K.ramp_faces)
	tread_faces.append_array(K.tread_faces)
	if not ramp_faces.is_empty():
		root.add_child(Kit.stair_body("StairRamps", Kit.RAMP_LAYER, ramp_faces))
	if not tread_faces.is_empty():
		root.add_child(Kit.stair_body("StairTreads", Kit.TREAD_LAYER, tread_faces))
	if not faces.is_empty():
		var body := StaticBody3D.new()
		body.name = "Collision"
		body.collision_layer = LAYER
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(faces)
		cs.shape = shape
		body.add_child(cs)
		root.add_child(body)
	for lf in lifts:
		root.add_child(lf)
	root.set_meta("entrances", entrances)
	root.set_meta("doors", doors)
	root.set_meta("zones", zones)
	root.set_meta("rooms", rooms_meta)
	for mk in chunk_meta:
		root.set_meta(mk, chunk_meta[mk])
	_own(root, root)
	var ps := PackedScene.new()
	ps.pack(root)
	var path := "%s/chunks/%s.scn" % [OUT, root.name]
	ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
	var c := _centroid(polys[k])
	var r := 0.0
	for p in polys[k]:
		r = maxf(r, p.distance_to(c))
	var nl := 0
	for pname in parts:
		nl += parts[pname].labels.size()
	print("  %s: %d tris (props included), %d collision faces, %d zones, %d rooms, %d parts, %d labels" % [root.name, tris, faces.size() / 3, zones.size(), rooms_meta.size(), parts.size(), nl])
	root.free()
	return {"id": "in_" + k, "path": path, "kind": "interior", "cx": c.x, "cz": c.y, "r": r + 40.0, "top": aabb.end.y}


# --- Berkman Hall floors 1 to 4 (step 3b) ---------------------------------------------------------------------------
# From data/berkman_layout.json (tools/berkman_layout.py): every room in CSU's Fall 2026 timetable with its number,
# floor and seats; corridors, two stair-and-elevator cores. Positions: no reference (no plan of these floors exists
# that I could find); the rule that placed them is in tools/berkman_layout.py. Built plain.
const ELEVATOR := preload("res://scripts/world/elevator.gd")
const C_ROOM_FLOOR := 0x8e9094
const C_ROOM_WALL := 0xe9e6de
const C_BOARD := 0xf4f4f0
const STAIR_FLOOR := 0x55575a        # house style: grey rubber tile landings
const NOSING := 0x2a2b2d             # house style: dark stair nosings
var bh: Dictionary
var bh_doors: Dictionary   # floor -> [[Vector2 point on a corridor edge, width, height]]
var bh_items: Dictionary   # (unused per floor: BH_ITEMS holds the core items for every floor)
var foot: PackedVector2Array          # Berkman's OSM footprint (data/berkman_layout.json)
const WAINSCOT := 0xcfc5ae            # house style: a shade darker than the cream wall, below the chair rail
const RANGE := {1: Vector2(-3.0, 3.0), 2: Vector2(1.6, 7.6), 3: Vector2(5.8, 11.8), 4: Vector2(10.0, 16.0)}   # player heights each floor is drawn at
# Floor 2: the passage west to the Michael Schwartz Library's floor 2 Innerlink doorway (x0, z0, x1, z1, label). Its
# west end overlaps the library's passage (tools/interiors/library.gd IL_END); it bends round the auditorium's rear
# wall (z -60.05) and room 224 to meet the main corridor. Where it runs: approximate.
const LIB_LINK := [[35.4, -64.1, 44.6, -60.5, "Innerlink to the library"], [41.0, -60.5, 44.6, -49.6, "Innerlink to the library, bend"],
	[44.6, -53.2, 68.4, -49.6, "Innerlink to the library, east"]]
const RESTROOM_Z := [-107.3, -105.5, 34.75, 36.75]     # restroom doors on the main corridor's east wall, by the cores
# Items on the main corridor walls by the two cores, every floor: [kind, point on the wall line, text, arrow].
const BH_ITEMS := [
	["restroom", Vector2(72.0, -107.3), "Restroom"], ["restroom", Vector2(72.0, -105.5), "Restroom"],
	["restroom", Vector2(72.0, 34.75), "Restroom"], ["restroom", Vector2(72.0, 36.75), "Restroom"],
	["fountain", Vector2(72.0, -102.8)], ["fountain", Vector2(72.0, 23.3)],
	["exit", Vector2(72.0, -99.19)], ["exit", Vector2(72.0, 33.01)],
	["way", Vector2(68.4, -92.5), ["Stairs  Elevator", "Restrooms"], "right"],
	["way", Vector2(68.4, 21.0), ["Stairs  Elevator", "Restrooms"], "left"],
]


func _fy(f) -> float:
	return float(bh.floors[str(f)].y)


func _bh_floors() -> void:
	bh = JSON.parse_string(FileAccess.get_file_as_string("res://data/berkman_layout.json"))
	bh_doors = {1: [], 2: [], 3: [], 4: []}
	bh_items = {1: [], 2: [], 3: [], 4: []}
	foot = PackedVector2Array()
	for p in bh.footprint:
		foot.append(Vector2(p[0], p[1]))
	var chair_old := _tablet_chair_mesh(Kit.TABLET_BEIGE, Kit.TABLET_BEIGE)       # P8, pre-renovation rooms
	var chair_new := _tablet_chair_mesh(Kit.CHAIR_GREY, Kit.SEAT_MAROON)          # P7 colours, renovated floors 3-4
	# Openings into the corridors (collected first, then the corridor walls are built round them).
	bh_doors[1].append([Vector2(38.5, -92.0), 3.0, 2.6])                    # the lobby
	bh_doors[1].append([Vector2(AUD_X1, -83.6), 2.4, 3.1])                  # auditorium exits: floor 1 front east,
	bh_doors[2].append([Vector2(AUD_X1, -70.7), 2.4, 3.1])                  #   floor 2 cross-aisle,
	bh_doors[3].append([Vector2(AUD_X1, -61.7), 2.4, 3.1])                  #   floor 3 row V
	bh_doors[2].append([Vector2(62.5, 5.14), 1.8, 2.2])                     # BH 201 and 202, from the Innerlink
	bh_doors[2].append([Vector2(78.0, -33.8), 1.8, 2.2])
	bh_doors[2].append([Vector2(51.99, 3.34), 3.7, 3.1])                    # the Innerlink's two ends
	bh_doors[2].append([Vector2(88.36, -32.0), 3.7, 3.1])
	bh_doors[2].append([Vector2(LIB_LINK[0][0], (LIB_LINK[0][1] + LIB_LINK[0][3]) / 2.0), 3.7, 3.1])   # west end: the library passage
	# Restrooms by each core, every floor: shut doors (what is behind them is not built). No reference.
	for f in [1, 2, 3, 4]:
		for zc in RESTROOM_Z:
			bh_doors[f].append([Vector2(72.0, zc), 0.91, 2.13])
	_part("IL2", RANGE[2], {"hours_key": "innerlink"})
	_flat(rect(61.6, 5.14, 63.4, 5.5), Y + 0.004, Kit.TERRAZZO, true, true, 0.0, Kit.FINISH.terrazzo)      # thresholds
	_flat(rect(77.1, -34.5, 78.9, -33.8), Y + 0.004, Kit.TERRAZZO, true, true, 0.0, Kit.FINISH.terrazzo)
	for r in bh.rooms:
		if r.kind == "room":
			_part("F%d" % int(r.floor), RANGE[int(r.floor)])
			_bh_room(r, chair_new if int(r.floor) >= 3 else chair_old)
	_part("Core")
	for st in bh.stairs:
		_bh_stair(st)
	for lf in bh.lifts:
		_bh_lift(lf)
	for f in [1, 2, 3, 4]:
		if f == 2:
			_part("IL2", RANGE[2], {"hours_key": "innerlink"})
		else:
			_part("F%d" % f, RANGE[f])
		_bh_corridors(f)
	# Innerlink signs where the route enters and leaves Berkman on floor 2 (R9: the two-letter building code; P1:
	# small green hanging signs with a white arrow). Where they hang: no reference.
	_part("IL2", RANGE[2], {"hours_key": "innerlink"})
	_il_sign(Vector2(57.0, 3.34), Vector2(-1, 0), ["SC  Student Center", "Innerlink"], ["BH  Berkman Hall", "Elevators  Stairs"])
	_il_sign(Vector2(83.0, -32.0), Vector2(1, 0), ["SR  Science and Research", "Innerlink"], ["BH  Berkman Hall", "Elevators  Stairs"])
	_il_sign(Vector2(64.0, -51.4), Vector2(-1, 0), ["Michael Schwartz Library", "Floor 2"], ["BH  Berkman Hall", "Innerlink"])
	var n := 0
	for r in bh.rooms:
		n += 1
	print("  Berkman floors: %d rooms (%s), %d stairs, %d elevators, %d with windows" % [n, "none missing" if bh.missing.is_empty() else "MISSING %s" % bh.missing, bh.stairs.size(), bh.lifts.size(), bh.rooms.filter(func(r): return r.has("outer")).size()])


## A pair of green signs hung back to back from the ceiling at p: `ahead` read by someone walking along `dir`, `back`
## by someone walking the other way; each with an "ahead" arrow. P1 (form), R9 (green, building codes).
func _il_sign(p: Vector2, dir: Vector2, ahead: Array, back: Array) -> void:
	var y := Y + 2.25
	for s: float in [1.0, -1.0]:
		var d := dir * s
		var z := Vector3(-d.x, 0, -d.y)                 # the face looks back at the walker coming along d
		var at := Transform3D(Basis(Vector3.UP.cross(z).normalized(), Vector3.UP, z), Vector3(p.x, 0.0, p.y) + z * 0.016)
		K.wall_sign(at, ahead if s > 0 else back, {"y": y, "w": 1.25, "arrow": "up"})
	kit.add_cyl(Vector3(p.x, y + 0.25, p.y), Vector3(p.x, Y + CEIL, p.y), 0.008, 0.008, Kit.METAL, 4)


## A wall a->b counts as an outside wall (windows) if both its ends are within reach of the OSM footprint and the
## space beyond it is outside.
func _is_outer(a: Vector2, b: Vector2, out: Vector2) -> bool:
	if foot.is_empty():
		return false
	var m := (a + b) / 2.0
	if Geometry2D.is_point_in_polygon(m + out * 2.6, foot):
		return false
	return _foot_dist(a) <= 2.6 and _foot_dist(b) <= 2.6


func _foot_dist(p: Vector2) -> float:
	var d := INF
	for i in foot.size():
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, foot[i], foot[(i + 1) % foot.size()])))
	return d


## Punched windows along wall a->b (P8: dark frames, a centre mullion, mini-blinds, a laminate sill), clear of the
## given openings. Draws them; returns the openings to cut.
func _windows(a: Vector2, b: Vector2, y: float, face: Vector2, opens: Array, w := 1.5, step := 2.1) -> Array:
	var L := a.distance_to(b)
	var n := int((L - 0.8) / step)
	if n < 1:
		return []
	var t0 := (L - (n - 1) * step) / 2.0
	var out := []
	for i in n:
		var t := t0 + i * step
		var clear := true
		for o in opens:
			if t + w / 2.0 + 0.25 > o[0] and t - w / 2.0 - 0.25 < o[1]:
				clear = false
		if not clear:
			continue
		out.append(Kit.opening(t, w, y + 0.9, 1.5))
		K.window(Kit.on_wall(a, b, t, y, face), w, {"sill": 0.9, "h": 1.5, "mullions": 1, "blinds": 0.3})
	return out


## One floor's corridors: terrazzo floor, 2x2 lay-in ceiling with LED panels, cream walls with a rubber base, chair
## rail and darker wainscot (house style), and along them notice boards, clocks, bins, a water fountain, restroom
## doors, exit signs and wayfinding signs; a lounge with windows at the south end. Walls run along every edge except
## where another corridor carries on or a door opens.
func _bh_corridors(f: int) -> void:
	var y := _fy(f)
	var cs: Array = bh.corridors[str(f)]
	if f == 2:
		cs = cs + LIB_LINK
	var rects := []
	for c in cs:
		var g := 0.0 if c[4] == "main" else 0.03
		rects.append([float(c[0]) - g, float(c[1]) - g, float(c[2]) + g, float(c[3]) + g, String(c[4])])
	for i in rects.size():
		var r: Array = rects[i]
		var poly := rect(r[0], r[1], r[2], r[3])
		var lounge: bool = r[4] == "south lounge"
		var centre := Vector2((r[0] + r[2]) / 2.0, (r[1] + r[3]) / 2.0)
		if lounge:
			K.flooring(poly, y + 0.005, "carpet", Kit.CARPET_SC, true, 0.25)
		else:
			K.flooring(poly, y + 0.005, "terrazzo", Kit.TERRAZZO)
		K.ceiling(poly, y + CEIL, "lay_in_led")
		# The four edges: [a, b, outward normal].
		var edges := [[Vector2(r[0], r[1]), Vector2(r[2], r[1]), Vector2(0, -1)], [Vector2(r[2], r[1]), Vector2(r[2], r[3]), Vector2(1, 0)],
			[Vector2(r[2], r[3]), Vector2(r[0], r[3]), Vector2(0, 1)], [Vector2(r[0], r[3]), Vector2(r[0], r[1]), Vector2(-1, 0)]]
		for e in edges:
			var a: Vector2 = e[0]
			var b: Vector2 = e[1]
			var nrm: Vector2 = e[2]
			var u := (b - a).normalized()
			var len := a.distance_to(b)
			var opens := []
			for k in rects.size():                    # another corridor just outside this edge: open there
				if k == i:
					continue
				var q: Array = rects[k]
				var probe_lo := a + nrm * 0.05
				var perp := probe_lo.x if absf(nrm.x) > 0.5 else probe_lo.y
				var qlo: float = q[0] if absf(nrm.x) > 0.5 else q[1]
				var qhi: float = q[2] if absf(nrm.x) > 0.5 else q[3]
				if perp <= qlo or perp >= qhi:
					continue
				var s0: float = q[1] if absf(nrm.x) > 0.5 else q[0]
				var s1: float = q[3] if absf(nrm.x) > 0.5 else q[2]
				var ua := a.y if absf(nrm.x) > 0.5 else a.x
				var sgn: float = u.y if absf(nrm.x) > 0.5 else u.x
				var t0 := (s0 - ua) * sgn
				var t1 := (s1 - ua) * sgn
				var o0 := maxf(minf(t0, t1), 0.0)
				var o1 := minf(maxf(t0, t1), len)
				if o1 > o0:
					opens.append([o0, o1, y - 0.1, y + CEIL + 0.1])
			for d in bh_doors[f]:
				var p: Vector2 = d[0]
				var t := (p - a).dot(u)
				var off := absf((p - a).dot(nrm))
				if off < 0.08 and t > -0.5 and t < len + 0.5:
					opens.append([maxf(t - d[1] / 2.0, 0.0), minf(t + d[1] / 2.0, len), y - 0.1, y + d[2]])
			opens = _merge_openings(opens)
			var outer := _is_outer(a, b, nrm)
			var wins := _windows(a, b, y, centre, opens) if outer else []
			_wall(a, b, y, y + CEIL, Kit.WALL_BLOCK if outer else Kit.WALL_PAINT, opens + wins, true, Kit.FINISH.block if outer else 1.0)
			var skip := []
			for o in opens:
				if o[2] < y + 1.0:
					skip.append([o[0] - 0.06, o[1] + 0.06])
			if outer:
				K.wall_finish(a, b, y, centre, {"skip": skip})
			else:
				K.wall_finish(a, b, y, centre, {"rail": 0.9, "wainscot": WAINSCOT, "skip": skip})
			if not lounge and not outer:
				_dress_wall(f, a, b, y, centre, opens, len)
		if lounge:
			_lounge(f, r, y)
		var label: String = r[4]
		var txt := "Berkman Hall, floor %d: corridor. Where it runs: no reference (no plan of this floor was found; a rule placed it). Finishes (terrazzo floor, cream walls with a chair rail, lay-in ceiling with LED panels), notice boards, clocks, bins, fountains and signs: CSU house style, approximate (no photo of a Berkman corridor was found)." % f
		var hk := ""
		if f == 2 and (label == "main" or label.begins_with("Innerlink")):
			txt = "Berkman Hall, floor 2: corridor, the Innerlink floor. Berkman on the route: verified (CSU, 2022). Its path across the building: approximate (2014 master plan, unscaled). Finishes, notice boards, clocks and signs: CSU house style, approximate (no photo of this corridor). Green Innerlink signs: colour and building codes from CSU's sign manual, form from the one bridge photo; where they hang: no reference."
			hk = "innerlink"
		if label.begins_with("Innerlink to the library"):
			txt = "Berkman Hall, floor 2: passage from the Innerlink corridor west to the Michael Schwartz Library's floor 2 doorway (tools/interiors/library.gd builds the library side). That Berkman and Rhodes Tower are joined: verified (their OSM outlines share a wall). That the passage exists and where it runs: approximate (the old game's Innerlink ran Student Center - library - Berkman; no CSU plan viewed draws it; it bends round the auditorium's rear wall). Finishes: CSU house style, approximate."
		if lounge:
			txt = "Berkman Hall, floor %d: lounge at the south end of the corridor, windows in the south wall. Where it is: no reference (a rule placed it). Windows: the south wall is Berkman's outside wall (OSM outline); their size and spacing follow the one pre-renovation classroom photo (approximate). Furniture: Student Center style (approximate). The view out is not drawn: the city is hidden indoors to keep frame time." % f
		_zone(poly, y - 0.5, y + CEIL + 0.5, txt, false, hk)


## Wall openings that overlap merged into one (a door inside a corridor join, two joins side by side).
static func _merge_openings(o: Array) -> Array:
	o.sort_custom(func(p, q): return p[0] < q[0])
	var out := []
	for x in o:
		if not out.is_empty() and x[0] <= out[-1][1] + 0.01 and absf(x[2] - out[-1][2]) < 0.2:
			out[-1][1] = maxf(out[-1][1], x[1])
			out[-1][3] = maxf(out[-1][3], x[3])
		else:
			out.append(x.duplicate())
	return out


## Things on a corridor wall a->b (the side facing `centre`): items placed by the cores (fountain, restroom doors,
## exit signs, wayfinding), then notice boards and a clock in the clear stretches. House style, no reference.
func _dress_wall(f: int, a: Vector2, b: Vector2, y: float, centre: Vector2, opens: Array, len: float) -> void:
	var u := (b - a).normalized()
	var busy := []
	for o in opens:
		busy.append([o[0] - 0.3, o[1] + 0.3])
	var on_line := func(p: Vector2) -> float:          # t along this wall if p lies on it, else -1
		var t := (p - a).dot(u)
		if absf((p - a).dot(Vector2(-u.y, u.x))) < 0.08 and t > 0.0 and t < len:
			return t
		return -1.0
	for it in BH_ITEMS:
		var t: float = on_line.call(it[1])
		if t < 0.0:
			continue
		var at := Kit.on_wall(a, b, t, y, centre)
		match it[0]:
			"fountain":
				K.water_fountain(at)
				busy.append([t - 0.6, t + 0.6])
			"restroom":
				K.door(at, {"w": 0.91, "h": 2.13, "vision": false, "leaf": Kit.DOOR_WOOD})
				var pl := Vector3(0.8, 1.42, 0.0)
				K.box(at, pl - Vector3(0.16, 0.0, 0.0), pl + Vector3(0.16, 0.2, 0.012), 0x3c3f42)
				K.text(at, pl + Vector3(0, 0.1, 0.0135), it[2], 0.05)
				busy.append([t - 1.1, t + 1.1])
			"exit":
				K.exit_sign(at, {"y": 2.3})
			"way":
				K.wall_sign(at, it[2], {"y": 1.75, "w": 1.1, "arrow": it[3]})
				busy.append([t - 0.7, t + 0.7])
	# Notice boards every ~12 m where the wall is clear, a live clock on the longest walls (the main corridor).
	var last := -INF
	var t := 2.0
	var clocks := 0
	while t < len - 2.0:
		var free := true
		for bz in busy:
			if t + 0.8 > bz[0] and t - 0.8 < bz[1]:
				free = false
		if free and t - last >= 12.0:
			var at := Kit.on_wall(a, b, t, y, centre)
			K.notice_board(at, {"w": 1.2, "h": 0.9, "y": 1.0, "papers": 5, "seed": int(absf(a.x * 7.0 + a.y * 3.0 + t * 11.0)) % 97 + f})
			if len > 60.0 and clocks < 2 and fmod(t, 48.0) < 12.0:
				K.clock(at, {"y": 2.55, "r": 0.15, "live": true})
				clocks += 1
			busy.append([t - 0.8, t + 0.8])
			last = t
		t += 0.5


## The south-end lounge: lime lounge chairs and a sofa round a low table, benches, bins (Student Center look, S1/S3:
## approximate here), a live clock.
func _lounge(f: int, r: Array, y: float) -> void:
	var cx: float = (r[0] + r[2]) / 2.0
	var zb: float = r[3] - 1.6
	K.place("sofa", Transform3D(Basis(Vector3.UP, PI), Vector3(cx, y, zb)))
	K.place("chair_lounge", Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(cx - 2.0, y, zb - 1.2)))
	K.place("chair_lounge", Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(cx + 2.0, y, zb - 1.2)))
	K.place("table_round", Transform3D(Basis(), Vector3(cx, y, zb - 1.3)))
	K.place("bench", Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(r[0] + 0.45, y, r[1] + 1.6)))
	K.place("bin", Transform3D(Basis(), Vector3(r[2] - 0.4, y, r[1] + 0.6)))
	K.place("bin_recycle", Transform3D(Basis(), Vector3(r[2] - 0.85, y, r[1] + 0.6)))
	var a := Vector2(r[2], r[1])
	var b := Vector2(r[2], r[3])
	var at := Kit.on_wall(a, b, 1.2 + (r[3] - r[1] - 2.4) / 2.0, y, Vector2(cx, (r[1] + r[3]) / 2.0))
	K.clock(at, {"y": 2.5, "r": 0.15, "live": true})


## A classroom: its seats in rows facing a whiteboard on the end wall nearest the start of its slot, the door at the
## other end on the corridor side. Seats: exactly the number the room carries (see its seat source).
## Step 3c finishes: floors 3 and 4 were renovated in 2019-21 (Regency's listing, step 3 research), so their rooms
## take the renovated classroom photo's look (P7: white walls, an olive accent wall, charcoal carpet tile, a 2x2
## ceiling with LED panels, maroon seats); floors 1 and 2 the pre-renovation photo's (P8: cream walls, dark brown
## carpet, 2x4 troffers, beige tablet-arm chairs). The outside wall, where a room has one, is painted block with
## punched windows and mini-blinds (P8). Which room looks like which today: approximate.
func _bh_room(r: Dictionary, chair: ArrayMesh) -> void:
	var f := int(r.floor)
	var y := _fy(f)
	var x0: float = r.rect[0]
	var z0: float = r.rect[1]
	var x1: float = r.rect[2]
	var z1: float = r.rect[3]
	var side: String = r.side
	var reno := f >= 3
	var along_z := side == "w" or side == "e"
	var poly := rect(x0, z0, x1, z1)
	var centre := Vector2((x0 + x1) / 2.0, (z0 + z1) / 2.0)
	K.flooring(poly, y + 0.004, "carpet", Kit.CARPET_CHARCOAL if reno else Kit.CARPET_BROWN, true, -1.0 if reno else 0.2)
	K.ceiling(poly, y + CEIL, "lay_in_led" if reno else "troffer")
	# The door: on the corridor side, 1.2 m from the far end.
	var door: Vector2
	var corr_pt: Vector2
	var gap := 0.25
	match side:
		"w":
			door = Vector2(x1, z1 - 1.2); corr_pt = Vector2(x1 + gap, door.y)
		"e":
			door = Vector2(x0, z1 - 1.2); corr_pt = Vector2(x0 - gap, door.y)
		"n":
			door = Vector2(x1 - 1.2, z1); corr_pt = Vector2(door.x, z1 + gap)
		_:
			door = Vector2(x1 - 1.2, z0); corr_pt = Vector2(door.x, z0 - gap)
	bh_doors[f].append([corr_pt, 1.0, 2.2])
	var tw := rect(minf(door.x, corr_pt.x) - (0.5 if not along_z else 0.0), minf(door.y, corr_pt.y) - (0.5 if along_z else 0.0),
		maxf(door.x, corr_pt.x) + (0.5 if not along_z else 0.0), maxf(door.y, corr_pt.y) + (0.5 if along_z else 0.0))
	K.flooring(tw, y + 0.004, "terrazzo", Kit.TERRAZZO)
	# Walls: [a, b, role]. The board wall is the slot's start end; the back wall faces it.
	var walls := [[Vector2(x0, z0), Vector2(x1, z0)], [Vector2(x1, z0), Vector2(x1, z1)], [Vector2(x1, z1), Vector2(x0, z1)], [Vector2(x0, z1), Vector2(x0, z0)]]
	var board_wall := 0 if along_z else 3
	var back_wall := 2 if along_z else 1
	var outer_wall: int = {"w": 3, "e": 1, "n": 0, "s": 2}[side] if r.has("outer") else -1
	var windows := 0
	for wi in 4:
		var a: Vector2 = walls[wi][0]
		var b: Vector2 = walls[wi][1]
		var u := (b - a).normalized()
		var t := (door - a).dot(u)
		var off := absf((door - a).dot(Vector2(-u.y, u.x)))
		var opens := [[t - 0.5, t + 0.5, y - 0.1, y + 2.2]] if off < 0.05 and t > 0.0 and t < a.distance_to(b) else []
		var colour = Kit.WALL_WHITE if reno else Kit.WALL_PAINT
		var finish := 1.0
		var wins := []
		if wi == outer_wall:
			colour = Kit.WALL_BLOCK
			finish = Kit.FINISH.block
			wins = _windows(a, b, y, centre, opens)
			windows += wins.size()
		elif wi == back_wall and reno:
			colour = Kit.ACCENT_OLIVE
		_wall(a, b, y, y + CEIL, colour, opens + wins, true, finish)
		var skip := []
		for o in opens:
			skip.append([o[0] - 0.06, o[1] + 0.06])
		K.wall_finish(a, b, y, centre, {"skip": skip})
		if not opens.is_empty():
			# The door: wood leaf with a vision panel (P2), standing open into the room; a hollow-metal frame; the
			# reveal through the 25 cm between the room wall and the corridor wall; the number plate on the corridor
			# wall at the latch side (house style plate, the number verified).
			var at := Kit.on_wall(a, b, t, y, corr_pt)
			K.door(at, {"w": 0.9, "h": 2.13, "open": 78.0, "swing_in": true, "hinge": "left"})
			K.box(at, Vector3(-0.55, 0.0, 0.0), Vector3(-0.5, 2.2, gap), Kit.DOOR_FRAME)
			K.box(at, Vector3(0.5, 0.0, 0.0), Vector3(0.55, 2.2, gap), Kit.DOOR_FRAME)
			K.box(at, Vector3(-0.55, 2.18, 0.0), Vector3(0.55, 2.2, gap), Kit.DOOR_FRAME)
			var px := 0.82
			K.box(at, Vector3(px - 0.2, 1.38, gap), Vector3(px + 0.2, 1.64, gap + 0.012), 0x3c3f42)
			K.box(at, Vector3(px - 0.2, 1.38, gap + 0.012), Vector3(px + 0.2, 1.4, gap + 0.016), Kit.SIGN_GREEN)
			K.text(at, Vector3(px, 1.52, gap + 0.0135), "BH " + String(r.num), 0.075)
			# A bin just inside the door.
			var inward := -Vector2(at.basis.z.x, at.basis.z.z)
			var bp := door + inward * 0.6 - u * 0.9 * (1.0 if (door - a).dot(u) > 0.9 else -1.0)
			K.place("bin", Transform3D(Basis(), Vector3(bp.x, y, bp.y)))
	# Whiteboard on the board wall (aluminium frame, marker tray), the instructor's desk in front of it, a live clock
	# on the back wall (P7 has a round clock on its back wall).
	var bw: Array = walls[board_wall]
	var blen: float = bw[0].distance_to(bw[1])
	var bat := Kit.on_wall(bw[0], bw[1], blen / 2.0, y, centre)
	var hw := minf(2.4, blen / 2.0 - 0.8)
	K.box(bat, Vector3(-hw - 0.03, 0.87, 0.0), Vector3(hw + 0.03, 2.13, 0.02), Kit.METAL)
	K.box(bat, Vector3(-hw, 0.9, 0.02), Vector3(hw, 2.1, 0.025), C_BOARD)
	K.box(bat, Vector3(-hw, 0.86, 0.0), Vector3(hw, 0.89, 0.07), Kit.METAL)
	K.place("desk_instructor", bat * Transform3D(Basis(), Vector3(0, 0, 1.35)))
	var kw: Array = walls[back_wall]
	K.clock(Kit.on_wall(kw[0], kw[1], kw[0].distance_to(kw[1]) / 2.0, y, centre), {"y": 2.45, "r": 0.15, "live": true})
	# Seats: rows parallel to the board, facing it.
	var depth := (x1 - x0) if along_z else (z1 - z0)
	var mid := (x0 + x1) / 2.0 if along_z else (z0 + z1) / 2.0
	var seats_n := int(r.seats)
	var per_row := int(r.per_row)
	var placed := 0
	var row := 0
	while placed < seats_n:
		var in_row := mini(per_row, seats_n - placed)
		var along := 2.4 + row * 0.95 + 0.45
		for k in in_row:
			var across := mid + (k - (per_row - 1) / 2.0) * 0.65
			var pos := Vector3(across, y, z0 + along) if along_z else Vector3(x0 + along, y, across)
			var yaw := 0.0 if along_z else PI / 2.0         # the chair faces -z; turned to face the board
			_seat(chair, Transform3D(Basis(Vector3.UP, yaw), pos))
			placed += 1
		row += 1
	rooms_meta.append({"num": "BH " + String(r.num), "building": "BH", "poly": poly, "y0": y, "y1": y + CEIL,
		"seats": seats_n, "kind": "classroom", "floor": f, "door": Vector3(corr_pt.x, y, corr_pt.y)})
	var note: String = (" " + String(r.note)) if String(r.note) != "" else ""
	var look := "Its look follows the renovated Berkman classroom photo (P7, floors 3 and 4 renovated 2019-21): approximate for this room." if reno else "Its look follows the pre-renovation Berkman classroom photo (P8): approximate for this room."
	var win := (" Outside wall with %d windows: the wall faces out (OSM outline); window size and spacing from P8; the room was deepened by a rule to reach it. The view out is not drawn." % windows) if windows > 0 else ""
	_zone(poly, y - 0.5, y + CEIL + 0.5, "BH %s, floor %d: %d seats, from %s.%s Its number and floor: verified (CSU Fall 2026 timetable). Size: from its seats by a rule. Where it is on the floor: no reference. %s Door, plate, bin, clock: CSU house style.%s" % [r.num, f, seats_n, r.seats_src, note, look, win])


## A switchback stair from floor 1 to floor 4: per storey, a flight up the east half to a mid landing, a flight back
## up the west half to the next floor's landing. 13 risers a flight (16 to 18 cm), 28 cm treads. Walked on ramps
## (collision) under drawn steps. Where it is and its form: no reference.
func _bh_stair(st: Dictionary) -> void:
	var x0: float = st.rect[0]
	var z0: float = st.rect[1]
	var x1: float = st.rect[2]
	var z1: float = st.rect[3]
	var land: float = st.land
	var midl: float = st.mid
	var xm := (x0 + x1) / 2.0
	var zs := z1 - land
	var ze := z0 + midl
	var nr := 13
	var top := _fy(4) + CEIL
	var col := 0xbdb8ae
	for f in [1, 2, 3, 4]:
		var fy := _fy(f)
		_flat(rect(x0, zs, x1, z1), fy + 0.004, STAIR_FLOOR, true, true, 0.0, Kit.FINISH.rubber)   # the floor's landing (rubber tile)
		_box(Vector3(x0, fy - 0.25, zs), Vector3(x1, fy, z1), col)
		bh_doors[f].append([Vector2(x0 - 0.2, z1 - land / 2.0), 1.2, 2.2])
		_flat(rect(x0 - 0.2, z1 - land / 2.0 - 0.6, x0, z1 - land / 2.0 + 0.6), fy + 0.004, C_FLOOR, true, true)
		_text(Vector3(x1 - 0.02, fy + 1.8, z1 - land / 2.0), -PI / 2.0, "Floor %d" % f, 34, Color(0.2, 0.2, 0.2))
		if f == 4:
			break
		var h := _fy(f + 1) - fy
		var rise := h / 2.0 / nr
		var td := (zs - ze) / (nr - 1)          # one tread's depth (not `tread`: that is the member flag)
		# Flight 1: east half, north (towards -z), up to the mid landing.
		tread = true
		for i in nr - 1:
			var ty := fy + (i + 1) * rise
			_box(Vector3(xm + 0.02, ty - rise - 0.12, zs - (i + 1) * td), Vector3(x1, ty, zs - i * td), col)
			_box(Vector3(xm + 0.02, ty - 0.004, zs - i * td - 0.05), Vector3(x1, ty + 0.006, zs - i * td + 0.005), NOSING)
		tread = false
		_ramp(xm, x1, zs + td, fy, ze, fy + h / 2.0)       # through the noses: from a tread out on the landing
		var my := fy + h / 2.0
		_flat(rect(x0, z0, x1, ze), my + 0.004, STAIR_FLOOR, true, true, 0.0, Kit.FINISH.rubber)   # mid landing
		_box(Vector3(x0, my - 0.25, z0), Vector3(x1, my, ze), col)
		# Flight 2: west half, back south, up to the next floor's landing.
		tread = true
		for i in nr - 1:
			var ty := my + (i + 1) * rise
			_box(Vector3(x0, ty - rise - 0.12, ze + i * td), Vector3(xm - 0.02, ty, ze + (i + 1) * td), col)
			_box(Vector3(x0, ty - 0.004, ze + i * td - 0.005), Vector3(xm - 0.02, ty + 0.006, ze + i * td + 0.05), NOSING)
		tread = false
		_ramp(x0, xm, ze - td, my, zs, my + h / 2.0)
		# Handrails on the divider.
		for s: float in [-1.0, 1.0]:
			var xr := xm + s * 0.07
			var ya := fy + 0.9 if s > 0 else my + 0.9
			var yb := my + 0.9 if s > 0 else _fy(f + 1) + 0.9
			var za := zs if s > 0 else ze
			var zb := ze if s > 0 else zs
			kit.add_cyl(Vector3(xr, ya, za), Vector3(xr, yb, zb), 0.025, 0.025, 0x6a6a66, 6)
	# Walls: the divider between the flights, the stairwell (doors on its west side, one a floor), a ceiling.
	_wall(Vector2(xm, ze), Vector2(xm, zs), 0.0, top, 0xd8d4cc)
	var opens := []
	for f in [1, 2, 3, 4]:
		var c := z1 - land / 2.0 - z0
		opens.append([c - 0.6, c + 0.6, _fy(f), _fy(f) + 2.2])
	var B := Kit.FINISH.block                         # painted block stairwell walls (house style; P8 shows Berkman's block)
	_wall(Vector2(x0, z0), Vector2(x0, z1), 0.0, top, Kit.WALL_BLOCK, opens, true, B)
	_wall(Vector2(x1, z0), Vector2(x1, z1), 0.0, top, Kit.WALL_BLOCK, [], true, B)
	_wall(Vector2(x0, z0), Vector2(x1, z0), 0.0, top, Kit.WALL_BLOCK, [], true, B)
	_wall(Vector2(x0, z1), Vector2(x1, z1), 0.0, top, Kit.WALL_BLOCK, [], true, B)
	for f in [1, 2, 3, 4]:
		# The stair door on each floor: a hollow-metal fire door held open flat against the corridor wall, a wall
		# handrail on the outer wall of each flight, and the floor number on the landing wall (house style).
		var c := z1 - land / 2.0
		var dat := Kit.on_wall(Vector2(x0 - 0.2, z0), Vector2(x0 - 0.2, z1), c - z0, _fy(f), Vector2(x0 - 2.0, c))
		K.door(dat, {"w": 1.1, "h": 2.15, "open": 172.0, "leaf": 0x8a8f94, "vision": true})
		K.box(dat, Vector3(-0.6, 0.0, -0.2), Vector3(-0.55, 2.2, 0.0), Kit.DOOR_FRAME)
		K.box(dat, Vector3(0.55, 0.0, -0.2), Vector3(0.6, 2.2, 0.0), Kit.DOOR_FRAME)
		K.box(dat, Vector3(-0.6, 2.15, -0.2), Vector3(0.6, 2.2, 0.0), Kit.DOOR_FRAME)
		if f < 4:
			var fy := _fy(f)
			var my3 := (fy + _fy(f + 1)) / 2.0
			kit.add_cyl(Vector3(x1 - 0.06, fy + 0.9, zs), Vector3(x1 - 0.06, my3 + 0.9, ze), 0.02, 0.02, Kit.METAL, 6)
			kit.add_cyl(Vector3(x0 + 0.06, my3 + 0.9, ze), Vector3(x0 + 0.06, _fy(f + 1) + 0.9, zs), 0.02, 0.02, Kit.METAL, 6)
	_flat(rect(x0, z0, x1, z1), top, C_CEIL, false)
	for f in [1, 2, 3, 4]:
		var ly := _fy(f) + CEIL - 0.03
		_box(Vector3(xm - 0.3, ly, z1 - land / 2.0 - 0.3), Vector3(xm + 0.3, ly + 0.02, z1 - land / 2.0 + 0.3), 0xffffff, false, 2.0)
		if f < 4:
			var my2 := (_fy(f) + _fy(f + 1)) / 2.0 + CEIL - 0.6
			_box(Vector3(xm - 0.3, my2, z0 + 0.4), Vector3(xm + 0.3, my2 + 0.02, z0 + 1.0), 0xffffff, false, 2.0)
	_zone(rect(x0, z0, x1, z1), -0.5, top, "Berkman Hall: stairs, floors 1 to 4. Where they are and their form: no reference (a plain switchback stair; no plan or photo of Berkman's stairs was found).")


## An elevator: shaft, landing doors and a car you ride (scripts/world/elevator.gd moves it and opens the doors).
func _bh_lift(lf: Dictionary) -> void:
	var x0: float = lf.rect[0]
	var z0: float = lf.rect[1]
	var x1: float = lf.rect[2]
	var z1: float = lf.rect[3]
	var cx := (x0 + x1) / 2.0
	var cz := (z0 + z1) / 2.0
	var top := _fy(4) + CEIL + 0.4
	var opens := []
	for f in [1, 2, 3, 4]:
		var fy := _fy(f)
		opens.append([cz - z0 - 0.55, cz - z0 + 0.55, fy, fy + 2.2])
		bh_doors[f].append([Vector2(x0 - 0.2, cz), 1.1, 2.2])
		_flat(rect(x0 - 0.2, cz - 0.6, x0 + 0.1, cz + 0.6), fy + 0.004, 0x9a9a98, true, true)     # sill
		_box(Vector3(x0 - 0.22, fy + 2.3, cz - 0.4), Vector3(x0 - 0.2, fy + 2.5, cz + 0.4), 0x2a2d30)
		_text(Vector3(x0 - 0.225, fy + 2.4, cz), -PI / 2.0, "%d" % f, 30)
		# Brushed steel frame round the landing door, the reveal to the shaft, a call button plate (house style).
		var lat := Kit.on_wall(Vector2(x0 - 0.2, z0), Vector2(x0 - 0.2, z1), cz - z0, fy, Vector2(x0 - 2.0, cz))
		K.box(lat, Vector3(-0.62, 0.0, 0.0), Vector3(-0.55, 2.27, 0.02), Kit.METAL)
		K.box(lat, Vector3(0.55, 0.0, 0.0), Vector3(0.62, 2.27, 0.02), Kit.METAL)
		K.box(lat, Vector3(-0.62, 2.2, 0.0), Vector3(0.62, 2.27, 0.02), Kit.METAL)
		K.box(lat, Vector3(-0.55, 0.0, -0.2), Vector3(-0.54, 2.2, 0.0), Kit.METAL)
		K.box(lat, Vector3(0.54, 0.0, -0.2), Vector3(0.55, 2.2, 0.0), Kit.METAL)
		K.box(lat, Vector3(-0.55, 2.19, -0.2), Vector3(0.55, 2.2, 0.0), Kit.METAL)
		K.box(lat, Vector3(0.8, 0.95, 0.0), Vector3(0.9, 1.2, 0.015), Kit.METAL)
		K.box(lat, Vector3(0.83, 1.11, 0.015), Vector3(0.87, 1.15, 0.02), 0xffffff, 1.0, 1.6)
		K.box(lat, Vector3(0.83, 1.0, 0.015), Vector3(0.87, 1.04, 0.02), 0xffffff, 1.0, 1.6)
	_wall(Vector2(x0, z0), Vector2(x0, z1), 0.0, top, 0xb8b6b0, opens)
	_wall(Vector2(x1, z0), Vector2(x1, z1), 0.0, top, 0xb8b6b0)
	_wall(Vector2(x0, z0), Vector2(x1, z0), 0.0, top, 0xb8b6b0)
	_wall(Vector2(x0, z1), Vector2(x1, z1), 0.0, top, 0xb8b6b0)
	_flat(rect(x0, z0, x1, z1), -0.05, 0x3a3a3a, true, true)
	# The node: car (a moving body you stand in) and one landing door a floor.
	var node := Node3D.new()
	node.name = "Lift_" + String(lf.id)
	node.set_script(ELEVATOR)
	node.position = Vector3(cx, 0.0, cz)
	node.set("stops", PackedFloat32Array([_fy(1), _fy(2), _fy(3), _fy(4)]))
	node.set("names", PackedStringArray(["1", "2", "3", "4"]))
	node.set("door_x", x0 - cx)
	node.add_to_group("lift", true)
	var car := AnimatableBody3D.new()
	car.name = "Car"
	car.collision_layer = LAYER
	car.collision_mask = 0
	node.add_child(car)
	var ck := PropKit.new()
	var hw := (x1 - x0) / 2.0 - 0.1
	var hd := (z1 - z0) / 2.0 - 0.1
	ck.add_aabb(Vector3(-hw, -0.12, -hd), Vector3(hw, 0.0, hd), 0x3a3c3e, 0.0, Kit.FINISH.rubber)    # rubber floor
	ck.add_aabb(Vector3(hw - 0.05, 0.0, -hd), Vector3(hw, 2.5, hd), 0xb4b8ba)                        # brushed steel walls
	ck.add_aabb(Vector3(-hw, 0.0, -hd), Vector3(hw, 2.5, -hd + 0.05), 0xb4b8ba)
	ck.add_aabb(Vector3(-hw, 0.0, hd - 0.05), Vector3(hw, 2.5, hd), 0xb4b8ba)
	for zz in [-hd + 0.09, hd - 0.09]:                                                               # handrails
		ck.add_aabb(Vector3(-hw + 0.1, 0.88, zz - 0.02), Vector3(hw - 0.1, 0.92, zz + 0.02), Kit.METAL)
	ck.add_aabb(Vector3(hw - 0.09, 0.88, -hd + 0.1), Vector3(hw - 0.05, 0.92, hd - 0.1), Kit.METAL)
	ck.add_aabb(Vector3(-hw, 2.5, -hd), Vector3(hw, 2.56, hd), 0xd8d4cc)
	ck.add_aabb(Vector3(-0.35, 2.47, -0.35), Vector3(0.35, 2.5, 0.35), 0xffffff, 1.9)
	ck.add_aabb(Vector3(-hw + 0.1, 1.0, hd - 0.07), Vector3(-hw + 0.4, 1.5, hd - 0.05), 0x2a2d30)        # button panel
	var cm := MeshInstance3D.new()
	cm.name = "Mesh"
	cm.mesh = ck.mesh(mat)
	cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	car.add_child(cm)
	for b in [[Vector3(0, -0.06, 0), Vector3(hw, 0.06, hd)], [Vector3(hw - 0.025, 1.25, 0), Vector3(0.025, 1.25, hd)],
			[Vector3(0, 1.25, -hd + 0.025), Vector3(hw, 1.25, 0.025)], [Vector3(0, 1.25, hd - 0.025), Vector3(hw, 1.25, 0.025)],
			[Vector3(0, 2.53, 0), Vector3(hw, 0.03, hd)]]:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = b[1] * 2.0
		cs.shape = sh
		cs.position = b[0]
		car.add_child(cs)
	for i in 4:
		var fy := _fy(i + 1)
		var d := StaticBody3D.new()
		d.name = "Door%d" % i
		d.collision_layer = LAYER
		d.collision_mask = 0
		d.position = Vector3(x0 - cx + 0.04, fy, 0.0)
		var dk := PropKit.new()
		dk.add_aabb(Vector3(-0.03, 0.0, -0.55), Vector3(0.03, 2.2, 0.55), 0x9ea3a6)
		dk.add_aabb(Vector3(-0.035, 0.0, -0.005), Vector3(0.035, 2.2, 0.005), 0x6e7376)
		var dm := MeshInstance3D.new()
		dm.name = "Mesh"
		dm.mesh = dk.mesh(mat)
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
	_zone(rect(x0 - 0.2, z0, x1, z1), -0.5, top, "Berkman Hall: elevator, floors 1 to 4. Where it is and the car: no reference, built plain.")


## A tablet-arm chair (P8 shape: a shell on a chrome sled, the writing tablet on the right), the sitter facing -z.
## shell, seat: colours (P8 beige; P7 grey with a maroon seat). 72 triangles.
func _tablet_chair_mesh(shell: int, seat: int) -> ArrayMesh:
	var k := PropKit.new()
	k.add_aabb(Vector3(-0.21, 0.0, -0.2), Vector3(-0.19, 0.43, 0.2), Kit.METAL)        # sled sides
	k.add_aabb(Vector3(0.19, 0.0, -0.2), Vector3(0.21, 0.43, 0.2), Kit.METAL)
	k.add_aabb(Vector3(-0.22, 0.43, -0.2), Vector3(0.22, 0.48, 0.2), seat)              # seat
	k.add_aabb(Vector3(-0.21, 0.55, 0.19), Vector3(0.21, 0.86, 0.23), shell)            # back
	k.add_aabb(Vector3(0.21, 0.46, 0.0), Vector3(0.24, 0.7, 0.03), Kit.METAL)           # tablet arm
	k.add_aabb(Vector3(0.02, 0.7, -0.33), Vector3(0.34, 0.72, 0.05), Kit.TABLET_BEIGE if shell == Kit.TABLET_BEIGE else 0xd8d6d0)
	return k.mesh(mat)
