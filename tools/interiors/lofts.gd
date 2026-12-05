extends SceneTree
## 1900 Euclid Lofts, inside: the lobby, the stair and the elevator to all 8 floors, a hall and corridor on every
## floor, and apartment 301 in full. A port of the three.js game's src/lofts.js (same plan, same numbers), rebuilt
## with the shared furnishing kit (tools/interiors/kit.gd).
##   godot --headless --path . --script res://tools/interiors/lofts.gd
## Writes res://world/chunks/in_LOFTS_1900.scn and res://world/manifest_parts/lofts.json.
##
## Sources: research/lofts-2026-12-03.md (ForRent listing photos and the Apartments.com listing text, viewed
## 3 Dec 2026; the old game's research/1900-lofts.md for 301's layout as the person who lived there described it).
## Every space says in its zone text what is approximate and what has no reference.
##
## Frame: everything is laid out in the building's own frame, as lofts.js did: u runs east along the Euclid front
## (0 at the street door), v runs inward (south) from the front wall line, y up; one storey is H = 30.3 m / 8.
## The street door is where tools/outdoor/places.gd puts the "1900 Euclid Lofts" door (the OSM wall facing Euclid,
## at the place's pin), so the outdoor sign, the door and the lobby line up.

const Kit := preload("res://tools/interiors/kit.gd")
const PropKit := preload("res://tools/outdoor/prop_kit.gd")
const LIFT := preload("res://scripts/home/lofts_lift.gd")

const ID := "in_LOFTS_1900"
const OSM_ID := 386224962
const PIN := Vector2(-186.5, 145.3)        # data/places.json "1900 Euclid Lofts" at
const FLOORS := 8

# Colours: from the photos where they show the thing (P1-P4 in the research note), else the old game's choices.
const PEACH := 0xdcae92        # P1 lobby plaster
const GRANITE := 0x2c2b30      # P1 dark speckled stone round the elevator
const CREAM := 0xe9e2d2
const GOLD := 0x8a6a3a         # P1 cornice
const GOLD_DARK := 0x5d4526
const BEIGE := 0xd9cdb8        # P2 apartment walls (beige)
const GREY_WALL := 0xbdb6ac    # P3 fireplace wall (warm grey)
const TRIM := 0xf2efe8         # P3 white skirting
const WOODF := 0x8f8a84        # P3 grey wood-look floor
const CARPET := 0x4a4f58       # corridor carpet: no reference (house style)
const DARKW := 0x4a3526        # P1 dark wood desk; doors (no reference)
const BRASS := 0xa98d55
const BRONZE := 0x3b2f24
const MAPLE := 0xb7926a        # listing: maple cabinetry
const COUNTER := 0x3b3d40      # listing: granite countertops
const STEEL := 0xd9dadb        # listing: stainless appliances
const TILE := 0xd6d0c4         # listing: ceramic tile in kitchens and bathrooms (colour: no reference)
const MARBLE_W := 0xe9e5db     # P1 white stair

var F: Transform3D             # building frame -> world
var H: float
var K                          # the kit for the current part
var parts := {}                # name -> {kit, range}
var order: Array = []
var zones: Array = []
var entrances: Array = []
var nodes: Array = []          # nodes parented to the chunk root (lift, door 301, TV screen)
var Y3: float


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	_frame()
	_part("Core", Vector2.ZERO)
	_stair()
	_lift()
	for k in FLOORS:
		_part("F%d" % (k + 1), Vector2(k * H - 2.2, k * H + H - 0.4) if k > 0 else Vector2(-3.0, H - 0.4))
		if k == 0:
			_lobby()
		else:
			_hall(k)
			_corridor(k)
	_part("F3", Vector2(2 * H - 2.2, 3 * H - 0.4))
	_apartment()
	var info := _save()
	var part := {"about": "1900 Euclid Lofts interior (tools/interiors/lofts.gd, docs/parts/home.md)", "chunks": [info]}
	var f := FileAccess.open("res://world/manifest_parts/lofts.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(part, "\t", true))
	f.close()
	print("LOFTS baked in %d ms: %s" % [Time.get_ticks_msec() - t0, JSON.stringify(info)])
	quit()


# --- frame -------------------------------------------------------------------------------------------------------

func _frame() -> void:
	var w: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var ring := PackedVector2Array()
	var h := 0.0
	for b in w.buildings:
		if int(b.id) == OSM_ID:
			for i in range(0, b.r.size() - 1, 2):
				ring.append(Vector2(b.r[i] / 10.0, b.r[i + 1] / 10.0))
			h = float(b.h)
	assert(ring.size() >= 4, "1900 Euclid Lofts footprint not found")
	H = h / FLOORS
	Y3 = 2.0 * H
	# The wall facing Euclid: the outline edge nearest the place's pin (places.gd picks the same one).
	var best := INF
	var a := Vector2.ZERO
	var b2 := Vector2.ZERO
	for i in ring.size():
		var p := ring[i]
		var q := ring[(i + 1) % ring.size()]
		var c := Geometry2D.get_closest_point_to_segment(PIN, p, q)
		if c.distance_to(PIN) < best:
			best = c.distance_to(PIN)
			a = p
			b2 = q
	if b2.x < a.x:                       # u runs east
		var t := a
		a = b2
		b2 = t
	var u := (b2 - a).normalized()
	var door := a + u * (PIN - a).dot(u)  # places.gd: the pin projected on the wall
	var inward := Vector2(-u.y, u.x)
	var mid := (a + b2) / 2.0
	if not Geometry2D.is_point_in_polygon(mid + inward * 0.5, ring):
		inward = -inward
	var X := Vector3(u.x, 0, u.y)
	var Z := Vector3(inward.x, 0, inward.y)
	F = Transform3D(Basis(X, Vector3.UP, Z), Vector3(door.x, 0, door.y))
	print("LOFTS frame: door (%.2f, %.2f), u (%.4f, %.4f), H %.4f; west corner u %.2f, east corner u %.2f" % [door.x, door.y, u.x, u.y, H, (a - door).dot(u), (b2 - door).dot(u)])


## World 2D point of building (u, v).
func P(u: float, v: float) -> Vector2:
	var p := F * Vector3(u, 0, v)
	return Vector2(p.x, p.z)


func W3(u: float, y: float, v: float) -> Vector3:
	return F * Vector3(u, y, v)


## A frame at (u, y, v) whose +z faces building direction (du, dv): for kit wall items (x = the viewer's right).
func at(u: float, y: float, v: float, du: float, dv: float) -> Transform3D:
	var z := (F.basis * Vector3(du, 0, dv)).normalized()
	var x := Vector3(z.z, 0, -z.x)
	return Transform3D(Basis(x, Vector3.UP, z), W3(u, y, v) + z * 0.004)


## A box in the building frame (old lofts.js box(u0, u1, y0, y1, v0, v1, hex, solid)).
func B(u0: float, u1: float, y0: float, y1: float, v0: float, v1: float, col, collide := false, finish := 1.0, glow := 0.0) -> void:
	K.box(F, Vector3(minf(u0, u1), y0, minf(v0, v1)), Vector3(maxf(u0, u1), y1, maxf(v0, v1)), col, finish, glow, collide)


## A wall on the centre line `c` running along "u" or "v" from a to b, with openings [{a, b, lo, hi}] in metres
## along it (building frame) and above y0 (old lofts.js wall()).
func WL(along: String, c: float, a: float, b: float, y0: float, y1: float, col, openings := [], finish := 1.0) -> void:
	var pa := P(a, c) if along == "u" else P(c, a)
	var pb := P(b, c) if along == "u" else P(c, b)
	var ops := []
	for o in openings:
		ops.append([o.a - a, o.b - a, y0 + o.get("lo", 0.0), y0 + o.hi])
	K.wall(pa, pb, y0, y1, col, ops, true, finish)


func rect(u0: float, u1: float, v0: float, v1: float) -> PackedVector2Array:
	return PackedVector2Array([P(u0, v0), P(u1, v0), P(u1, v1), P(u0, v1)])


func floor_(u0: float, u1: float, v0: float, v1: float, y: float, finish: String, col, collide := true, contrast := -1.0) -> void:
	K.flooring(rect(u0, u1, v0, v1), y, finish, col, collide, contrast)


func ceil_(u0: float, u1: float, v0: float, v1: float, y: float, col := 0xf1efe8) -> void:
	K.ceiling(rect(u0, u1, v0, v1), y, "plain", col)


## Skirting along one face of a wall: from building (u0, v0) to (u1, v1), facing the point (fu, fv).
func skirt(u0: float, v0: float, u1: float, v1: float, y: float, fu: float, fv: float, skip := [], col := TRIM) -> void:
	K.wall_finish(P(u0, v0), P(u1, v1), y, P(fu, fv), {"base": 0.12, "base_colour": col, "skip": skip})


func zone(u0: float, u1: float, v0: float, v1: float, y0: float, y1: float, text: String, open := false) -> void:
	zones.append({"poly": rect(u0, u1, v0, v1), "y0": y0, "y1": y1, "text": text, "open": open})


func label(t: Transform3D, p: Vector3, s: String, height: float, col := Color(0.95, 0.92, 0.85)) -> Label3D:
	return K.text(t, p, s, height, col)


func _part(name: String, r: Vector2) -> void:
	if not parts.has(name):
		parts[name] = {"kit": Kit.new(), "range": r}
		order.append(name)
	K = parts[name].kit


# --- the lobby (floor 1) -----------------------------------------------------------------------------------------

func _lobby() -> void:
	var yc := H - 0.3
	# Floor: patterned tile (P1 shows a patterned floor; the pattern is approximate: a checker, as in the old game).
	floor_(-4.0, 4.0, 0.25, 14.0, 0.02, "vct", 0xe6dfd0, true, 0.55)
	# The door reveal and the pavement apron outside: collision only (the street is drawn outdoors).
	var ap := rect(-2.2, 2.2, -3.2, 0.25)
	K.faces.append_array(PackedVector3Array([_v3(ap[0], 0.02), _v3(ap[1], 0.02), _v3(ap[2], 0.02), _v3(ap[0], 0.02), _v3(ap[2], 0.02), _v3(ap[3], 0.02)]))
	ceil_(-4.0, 4.0, 0.25, 14.0, yc)
	# Street wall with the door: bronze-framed glass double doors standing open (style: no reference; the old game's).
	WL("u", 0.35, -4.2, 4.2, 0.0, yc, PEACH, [{"a": -1.0, "b": 1.0, "hi": 2.5}])
	K.door(at(0.0, 0.0, 0.35, 0, 1), {"w": 2.0, "h": 2.5, "double": true, "glass_door": true, "open": 70.0, "leaf": BRONZE, "frame": BRONZE})
	K.exit_sign(at(0.0, 0.0, 0.36, 0, 1), {"y": 2.65})
	# East wall: dark granite round the elevator (P1), the shaft's landing door in it.
	WL("v", 4.2, 0.25, 6.2, 0.0, yc, GRANITE, [], Kit.FINISH.terrazzo)
	WL("v", 4.2, 8.4, 14.2, 0.0, yc, GRANITE, [], Kit.FINISH.terrazzo)
	# West wall: peach plaster, the door to the stair.
	WL("v", -4.1, 0.25, 14.2, 0.0, yc, PEACH, [{"a": 5.15, "b": 6.45, "hi": 2.25}])
	K.door(at(-4.1, 0.0, 5.8, 1, 0), {"w": 1.3, "h": 2.25, "open": 100.0, "swing_in": true, "leaf": DARKW, "vision": false})
	_text_plate(at(-4.1, 0.0, 5.8, 1, 0), 2.42, "STAIRS", 0.7)
	# Back wall: a staff door (locked).
	WL("u", 14.1, -4.2, 4.2, 0.0, yc, PEACH, [{"a": -0.5, "b": 0.5, "hi": 2.2}])
	K.door(at(0.0, 0.0, 14.1, 0, -1), {"w": 1.0, "h": 2.2, "leaf": DARKW, "vision": false})
	_text_plate(at(0.0, 0.0, 14.1, 0, -1), 2.32, "STAFF ONLY", 0.6)
	skirt(-4.0, 13.98, 4.0, 13.98, 0.02, 0.0, 7.0, [[3.5, 4.5]], 0x5d4526)
	skirt(-4.0, 0.4, -4.0, 14.0, 0.02, 0.0, 7.0, [[4.85, 6.25]], 0x5d4526)
	# Ornate cornice (P1): a gold band with a dark lower moulding round the room.
	for r in [[-4.0, 4.0, 0.4, 0.55], [-4.0, 4.0, 13.9, 14.05], [-4.05, -3.9, 0.4, 14.05], [3.95, 4.05, 0.4, 14.05]]:
		B(r[0], r[1], yc - 0.32, yc, r[2], r[3], GOLD, false, Kit.FINISH.wood_panel)
		B(r[0], r[1], yc - 0.4, yc - 0.32, r[2], r[3], GOLD_DARK)
	# Hanging bowl lights on chains (P1).
	for v in [3.0, 7.2, 11.4]:
		B(-0.012, 0.012, yc - 0.95, yc, v - 0.012, v + 0.012, 0x3a3226)
		K.k.add_sphere(W3(0.0, yc - 1.05, v), 0.36, 0xfff3d6, 1.5, 1.0, 10, 4, Vector3(1.0, 0.35, 1.0))
		B(-0.06, 0.06, yc - 0.98, yc - 0.93, v - 0.06, v + 0.06, BRASS)
	# The desk with a stone top (P1), a bench by the granite, a bin.
	B(-3.7, -1.7, 0.0, 1.02, 2.3, 3.1, DARKW, true)
	B(-3.78, -1.62, 1.02, 1.08, 2.22, 3.18, 0x6f6a66)
	B(3.6, 3.99, 0.0, 0.5, 10.0, 12.4, DARKW, true)
	B(3.55, 3.99, 0.5, 0.56, 9.95, 12.45, 0x6f6a66)
	K.place("bin", Transform3D(F.basis, W3(-1.3, 0.0, 2.7)))
	# The directory board (P1: a framed board on the stone; text here is plain).
	var dt := at(-4.1, 0.0, 8.15, 1, 0)
	K.box(dt, Vector3(-0.75, 1.25, 0.0), Vector3(0.75, 2.25, 0.04), 0x161514)
	K.box(dt, Vector3(-0.68, 1.32, 0.04), Vector3(0.68, 1.95, 0.045), 0x24221f)
	label(dt, Vector3(0, 2.07, 0.046), "1900 EUCLID", 0.09, Color(0.91, 0.86, 0.75))
	label(dt, Vector3(0, 1.82, 0.046), "DIRECTORY", 0.05, Color(0.73, 0.68, 0.58))
	label(dt, Vector3(0, 1.62, 0.046), "Leasing office  ·  Fitness  ·  Laundry", 0.035, Color(0.73, 0.68, 0.58))
	# Mailboxes: four rows of brass doors (not in the photo: no reference, the old game's).
	var mt := at(-4.1, 0.0, 10.6, 1, 0)
	K.box(mt, Vector3(-1.3, 0.82, 0.0), Vector3(1.3, 1.78, 0.03), 0x6f5a34)
	for i in 40:
		var x := -1.25 + (i % 10) * 0.25
		var y := 0.86 + int(i / 10) * 0.23
		K.box(mt, Vector3(x, y, 0.03), Vector3(x + 0.23, y + 0.21, 0.04), 0xb79a5e)
		K.box(mt, Vector3(x + 0.17, y + 0.08, 0.04), Vector3(x + 0.2, y + 0.11, 0.05), 0x4a3c1e)
	label(mt, Vector3(0, 1.88, 0.01), "MAIL", 0.06, Color(0.85, 0.75, 0.5))
	# Notice board and a clock on the back wall (an apartment lobby: placed by rule, no reference).
	K.notice_board(at(2.4, 0.0, 14.1, 0, -1), {"w": 1.1, "h": 0.8, "y": 1.1, "papers": 5, "seed": 19})
	K.clock(at(-2.4, 0.0, 14.1, 0, -1), {"y": 2.35, "live": true})
	# The elevator landing (floor 1).
	_landing(0)
	zone(-4.0, 4.0, 0.25, 4.0, -0.5, yc, "1900 Euclid Lofts lobby, by the street door. Look from the listing photo (ForRent, viewed 3 Dec 2026): peach plaster, dark granite at the elevator, ornate cornice, bowl lights on chains, a desk with a stone top, a directory board: approximate. Size, floor pattern and the door's style: no reference.", true)
	zone(-4.0, 4.0, 4.0, 14.0, -0.5, yc, "1900 Euclid Lofts lobby. Look from the listing photo (ForRent, viewed 3 Dec 2026): approximate. In the photo the white marble stair rises inside the lobby; here it is behind the west door (old game's plan): differs. Mailboxes, notice board, clock, bin: placed by rule, no reference.")
	# The street door: walked through (interiors.gd switches collision in the near band, back in the far band).
	var near := rect(-0.9, 0.9, -0.4, 1.6)
	var far := rect(-2.0, 2.0, -2.9, -1.3)
	zone(-1.0, 1.0, -3.2, 0.25, -0.5, 3.0, "1900 Euclid Lofts street door: where the outdoor place sign's door is (tools/outdoor/places.gd). Pass-card entry (listing); you live here, so it opens for you.", true)
	var out := (F.basis * Vector3(0, 0, -1)).normalized() * 1.6
	entrances.append({"name": "1900 Euclid Lofts", "near": near, "far": far, "hours": "",
		"at": W3(0.0, 0.05, -1.6), "portal": Vector4(F.origin.x, F.origin.z, out.x, out.z), "portal_y": Vector3(0.0, 2.55, 1.05)})


func _v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## A small dark plate with light text over a door (STAIRS, STAFF ONLY): old game's plates.
func _text_plate(t: Transform3D, y: float, s: String, w: float) -> void:
	K.box(t, Vector3(-w / 2, y - 0.1, 0.0), Vector3(w / 2, y + 0.1, 0.012), 0x2b2622)
	label(t, Vector3(0, y, 0.013), s, 0.07)


# --- halls on floors 2 to 8 ----------------------------------------------------------------------------------------

func _hall(k: int) -> void:
	var y0 := k * H
	var yc := y0 + H - 0.3
	floor_(-4.0, 4.0, 4.2, 14.0, y0, "wood", WOODF)
	ceil_(-4.0, 4.0, 4.2, 14.0, yc)
	WL("u", 4.1, -4.2, 4.2, y0, yc, BEIGE)
	WL("v", 4.2, 4.0, 6.2, y0, yc, BEIGE)
	WL("v", 4.2, 8.4, 14.2, y0, yc, BEIGE)
	WL("v", -4.1, 4.0, 14.2, y0, yc, BEIGE, [{"a": 5.15, "b": 6.45, "hi": 2.25}, {"a": 12.0, "b": 14.0, "hi": H - 0.3}])
	K.door(at(-4.1, y0, 5.8, 1, 0), {"w": 1.3, "h": 2.25, "open": 100.0, "swing_in": true, "leaf": DARKW, "vision": false})
	_text_plate(at(-4.1, y0, 5.8, 1, 0), y0 + 2.42 - y0, "STAIRS", 0.7)
	K.exit_sign(at(-4.1, y0, 5.8, 1, 0), {"y": 2.62})
	WL("u", 14.1, -4.2, 4.2, y0, yc, BEIGE)
	skirt(-4.0, 4.25, 4.0, 4.25, y0, 0.0, 9.0)
	skirt(-4.0, 13.95, 4.0, 13.95, y0, 0.0, 9.0)
	skirt(4.05, 4.2, 4.05, 14.0, y0, 0.0, 9.0, [[2.4, 4.3]])
	B(-0.2, 0.2, yc - 0.03, yc, 8.8, 9.2, 0xfff0cf, false, 1.0, 1.6)
	K.notice_board(at(0.0, y0, 14.1, 0, -1), {"w": 1.0, "h": 0.7, "y": 1.15, "papers": 4, "seed": 30 + k})
	_landing(k)
	zone(-4.0, 4.0, 4.2, 14.0, y0 - 0.5, yc, "1900 Euclid Lofts, floor %d: the hall by the elevator and stair. No reference (no photo of the upper halls was found): built plain in the apartments' beige, a notice board placed by rule." % (k + 1))


## The elevator landing on floor k: a brass frame (P1 shows brass trim round the lobby elevator), a call button and
## the floor number above (old game's plate).
func _landing(k: int) -> void:
	var y0 := k * H
	var t := at(4.2, y0, 7.3, -1, 0)
	K.box(t, Vector3(-0.68, 0.0, 0.0), Vector3(-0.6, 2.33, 0.03), BRASS)
	K.box(t, Vector3(0.6, 0.0, 0.0), Vector3(0.68, 2.33, 0.03), BRASS)
	K.box(t, Vector3(-0.68, 2.25, 0.0), Vector3(0.68, 2.33, 0.03), BRASS)
	K.box(t, Vector3(-0.98, 1.05, 0.0), Vector3(-0.86, 1.25, 0.02), 0x1c1c1e)
	K.box(t, Vector3(-0.94, 1.12, 0.02), Vector3(-0.9, 1.18, 0.03), 0xffd27a, 1.0, 1.6)
	K.box(t, Vector3(-0.2, 2.4, 0.0), Vector3(0.2, 2.7, 0.012), 0x1c1a18)
	label(t, Vector3(0, 2.55, 0.013), str(k + 1), 0.16, Color(0.95, 0.85, 0.63))


# --- corridors ----------------------------------------------------------------------------------------------------

func _corridor(k: int) -> void:
	var y0 := k * H
	var yc := y0 + H - 0.3
	var full := k == 2
	var west := -31.0 if full else -10.0
	floor_(west, -4.2, 12.0, 14.0, y0, "carpet", CARPET)
	ceil_(west, -4.2, 12.0, 14.0, yc)
	WL("u", 14.1, west - 0.2, -4.2, y0, yc, BEIGE, _doors_south(k, full))
	var n := (k + 1) * 100
	if full:
		WL("u", 11.9, -31.2, -7.2, y0, yc, BEIGE, [{"a": -22.0, "b": -21.0, "hi": 2.15}, {"a": -12.5, "b": -11.5, "hi": 2.15}])
		_apt_door(-12.0, 11.9, k, -1, "302", true)
		for e in [[-26.5, "303"], [-19.5, "304"], [-12.5, "305"], [-6.5, "306"]]:
			_apt_door(e[0], 14.1, k, 1, e[1], true)
		_apt_door(-21.5, 11.9, k, -1, "301", false)       # its leaf is the swinging node below
		# End window onto East 19th Street (old game; the building's west wall).
		WL("v", -31.1, 11.8, 14.2, y0, yc, BEIGE, [{"a": 12.5, "b": 13.5, "lo": 0.8, "hi": 2.95}])
		K.window(at(-31.1, y0, 13.0, 1, 0), 1.0, {"sill": 0.8, "h": 2.15, "mullions": 0, "transom": 1.05, "blinds": 0.2, "frame": 0x2b2b2b, "reveal": BEIGE})
		skirt(-31.0, 12.05, -7.2, 12.05, y0, -20.0, 13.0, [[8.5, 9.5], [18.0, 19.0]])
	else:
		WL("u", 11.9, -10.2, -7.2, y0, yc, BEIGE, [{"a": -9.1, "b": -8.1, "hi": 2.15}])
		WL("v", -10.1, 11.8, 14.2, y0, yc, BEIGE)
		_apt_door(-8.6, 11.9, k, -1, str(n + 2), true)
		# The north wall's opening at u -7 needs its door too: without it the corridor opened into the unbuilt
		# apartment and out of the building (physics fuzz, 3 Dec 2026).
		_apt_door(-7.0, 14.1, k, 1, str(n + 1), true)
		skirt(-10.0, 12.05, -7.2, 12.05, y0, -8.0, 13.0, [[0.9, 1.9]])
	skirt(west, 13.95, -4.2, 13.95, y0, -8.0, 13.0)
	# Ceiling lights every 6 m, an exit sign by the stair, a fire extinguisher cabinet and the trash chute door
	# (the listing names "disposal chutes"; where they are: no reference).
	var u := -6.0
	while u > west:
		B(u - 0.15, u + 0.15, yc - 0.03, yc, 12.85, 13.15, 0xfff0cf, false, 1.0, 1.6)
		u -= 6.0
	K.exit_sign(at(-4.6, y0, 11.8, 0, 1), {"y": 2.35})          # on the stair's wall (v 11.8)
	var ex := at(-5.2, y0, 14.1, 0, -1)
	K.box(ex, Vector3(-0.22, 1.0, 0.0), Vector3(0.22, 1.7, 0.12), 0xb02a24)
	K.box(ex, Vector3(-0.17, 1.06, 0.12), Vector3(0.17, 1.62, 0.125), 0x9fb4c0)
	var ch := at(-6.0, y0, 11.8, 0, 1)
	K.box(ch, Vector3(-0.3, 0.9, 0.0), Vector3(0.3, 1.35, 0.03), 0x9ea3a6)
	K.box(ch, Vector3(-0.22, 1.25, 0.03), Vector3(0.22, 1.28, 0.06), 0x6e7376)
	label(ch, Vector3(0, 1.48, 0.005), "TRASH CHUTE", 0.045, Color(0.25, 0.25, 0.25))
	zone(west, -4.2, 12.0, 14.0, y0 - 0.5, yc, ("1900 Euclid Lofts, floor %d corridor" % (k + 1)) + (" to apartments 301 to 306" if full else " (only its first two doors are built)") + ". No reference: no photo of the corridors was found (ForRent, Apartments.com; HotPads and LoopNet refused the browser), so it is built plain in a house style: beige walls, dark carpet, dark doors with number plates. Trash chute: the listing names disposal chutes; where: no reference.")


func _doors_south(k: int, full: bool) -> Array:
	if full:
		return [{"a": -27.0, "b": -26.0, "hi": 2.15}, {"a": -20.0, "b": -19.0, "hi": 2.15}, {"a": -13.0, "b": -12.0, "hi": 2.15}, {"a": -7.0, "b": -6.0, "hi": 2.15}]
	return [{"a": -7.5, "b": -6.5, "hi": 2.15}]


## An apartment door on the corridor wall at v, facing the corridor (face: +1 faces +v, -1 faces -v... the corridor
## is between 12 and 14, so the north wall's doors face +v and the south wall's face -v).
func _apt_door(u: float, v: float, k: int, side: int, num: String, shut: bool) -> void:
	var y0 := k * H
	var dv := 1.0 if v < 13.0 else -1.0
	var t := at(u, y0, v, 0, dv)
	if shut:
		K.door(t, {"w": 1.0, "h": 2.15, "leaf": DARKW, "vision": false, "frame": 0x3a2a1e})
	else:
		# 301: frame only; the leaf is a node that swings (scripts/features/home.gd). It wraps the opening.
		K.note = " [door frame]"
		K.box(t, Vector3(-0.55, 0.0, -0.075), Vector3(-0.5, 2.15, 0.075), 0x3a2a1e)
		K.box(t, Vector3(0.5, 0.0, -0.075), Vector3(0.55, 2.2, 0.075), 0x3a2a1e)
		K.box(t, Vector3(-0.55, 2.15, -0.075), Vector3(0.55, 2.2, 0.075), 0x3a2a1e)
		K.note = ""
	# Number plate (old game: a dark plate with cream numbers at 1.72 m), on the latch side.
	K.box(t, Vector3(-0.17, 1.64, 0.0), Vector3(0.17, 1.8, 0.012), 0x3a2a1e)
	label(t, Vector3(0, 1.72, 0.013), num, 0.08, Color(0.95, 0.91, 0.81))
	K.box(t, Vector3(0.32, 0.98, 0.0), Vector3(0.4, 1.06, 0.06), BRASS)
	if num != "301" or shut:
		_locked.append({"p": W3(u, y0, v + dv * 0.6), "k": k})


var _locked: Array = []


# --- the stair -----------------------------------------------------------------------------------------------------
# A switchback in u -7..-4.2, v 5..11.6 (old lofts.js): a landing by the door on every floor, a flight up the east
# lane to a half landing at the back, a flight back up the west lane to the next floor. White marble treads, dark
# rail (P1 shows the lobby stair so; its shape above the lobby is the old game's guess). Walked on a ramp under the
# drawn steps.

const ST := {"u0": -7.0, "u1": -4.2, "mid": -5.6, "v0": 5.0, "door": 6.6, "far": 10.2, "v1": 11.6}


func _stair() -> void:
	var top := FLOORS * H
	WL("v", -7.1, 4.8, 12.0, 0.0, top, CREAM)
	WL("u", 4.9, -7.2, -4.2, 0.0, top, CREAM)
	WL("u", 11.8, -7.2, -4.2, 0.0, top, CREAM)
	var run: float = ST.far - ST.door
	for k in FLOORS:
		var y0 := k * H
		floor_(ST.u0, ST.u1, ST.v0, ST.door, y0 + 0.01, "plain", 0xe4e0d6)
		B(ST.u0, ST.u1, y0 - 0.25, y0, ST.v0, ST.door, 0xf1efe8)
		var ly := minf(y0 + H - 0.25, top - 0.3)        # under the landing above (the top: its ceiling)
		B(ST.u0, ST.u1, ly - 0.03, ly, 5.5, 6.1, 0xfff0cf, false, 1.0, 1.6)
		if k == 0:      # no way down from the ground floor: a rail across the west lane
			B(ST.u0, ST.mid, 0.0, 1.0, ST.door - 0.04, ST.door + 0.04, DARKW, true)
		if k == FLOORS - 1:
			B(ST.mid, ST.u1, y0, y0 + 1.0, ST.door - 0.04, ST.door + 0.04, DARKW, true)
			break
		var yh := y0 + H / 2.0
		floor_(ST.u0, ST.u1, ST.far, ST.v1, yh, "plain", 0xe4e0d6)
		B(ST.u0, ST.u1, yh - 0.25, yh, ST.far, ST.v1, 0xf1efe8)
		var rise := H / 24.0
		K.tread = true
		for i in 12:
			var a: float = ST.door + i * run / 12.0
			var col := MARBLE_W if i % 2 else 0xdedad0
			B(ST.mid + 0.05, ST.u1, y0 + i * rise - 0.15, y0 + (i + 1) * rise, a, a + run / 12.0, col)
			B(ST.mid + 0.05, ST.u1, y0 + (i + 1) * rise - 0.012, y0 + (i + 1) * rise + 0.002, a, a + 0.03, 0x55524c)
			var b: float = ST.far - (i + 1) * run / 12.0
			B(ST.u0, ST.mid - 0.05, yh + i * rise - 0.15, yh + (i + 1) * rise, b, b + run / 12.0, col)
			B(ST.u0, ST.mid - 0.05, yh + (i + 1) * rise - 0.012, yh + (i + 1) * rise + 0.002, b + run / 12.0 - 0.03, b + run / 12.0, 0x55524c)
		K.tread = false
		# Ramps you walk on (collision only), through the steps' noses (a tread before the first nose at the floor, the
		# last nose at the landing's height), then level over the top tread to the landing.
		var t1 := run / 12.0
		_ramp(ST.mid + 0.05, ST.u1, ST.door - t1, y0, ST.far - t1, yh)
		_ramp(ST.mid + 0.05, ST.u1, ST.far - t1, yh, ST.far, yh)
		_ramp(ST.u0, ST.mid - 0.05, ST.far + t1, yh, ST.door + t1, y0 + H)
		_ramp(ST.u0, ST.mid - 0.05, ST.door + t1, y0 + H, ST.door, y0 + H)
		# The wall between the flights, topped as a dark rail (old game).
		WL("v", ST.mid, ST.door + 0.3, ST.far, y0, y0 + H, CREAM)
	ceil_(ST.u0, ST.u1, ST.v0, ST.v1, top - 0.3)
	zone(ST.u0, ST.u1, ST.v0, ST.v1, -0.5, top, "1900 Euclid Lofts stair, floors 1 to 8. White treads and a dark rail as the lobby photo shows its stair (ForRent, viewed 3 Dec 2026): approximate; the switchback stairwell, its place and size: no reference (the old game's plan).")


func _ramp(u0: float, u1: float, va: float, ya: float, vb: float, yb: float) -> void:
	var a := W3(u0, ya, va)
	var b := W3(u1, ya, va)
	var c := W3(u1, yb, vb)
	var d := W3(u0, yb, vb)
	K.ramp(a, b, c, d)          # the invisible stair ramp (Kit.RAMP_LAYER)


# --- the elevator --------------------------------------------------------------------------------------------------

func _lift() -> void:
	var top := FLOORS * H
	var u0 := 4.2
	var u1 := 6.4
	var v0 := 6.2
	var v1 := 8.4
	var cu := (u0 + u1) / 2.0
	var cv := (v0 + v1) / 2.0
	var opens := []
	for k in FLOORS:
		opens.append({"a": cv - 0.55, "b": cv + 0.55, "lo": k * H, "hi": k * H + 2.2})
	# The shaft: its landing-door wall with one opening a floor (y measured from 0), three plain sides.
	var pa := P(u0, v0)
	var pb := P(u0, v1)
	var ops := []
	for o in opens:
		ops.append([o.a - v0, o.b - v0, o.lo, o.hi])
	K.wall(pa, pb, -0.05, top, 0x55514c, ops)
	WL("v", u1, v0, v1, -0.05, top, 0x55514c)
	WL("u", v0, u0, u1, -0.05, top, 0x55514c)
	WL("u", v1, u0, u1, -0.05, top, 0x55514c)
	floor_(u0, u1, v0, v1, -0.05, "plain", 0x3a3a3a)
	for k in FLOORS:
		floor_(u0 - 0.15, u0 + 0.02, cv - 0.6, cv + 0.6, k * H + 0.012, "plain", 0x9a9a98)
	var node := Node3D.new()
	node.name = "LoftsLift"
	node.set_script(LIFT)
	node.transform = Transform3D(F.basis, W3(cu, 0.0, cv))
	var ys := PackedFloat32Array()
	var names := PackedStringArray()
	for k in FLOORS:
		ys.append(k * H)
		names.append(str(k + 1))
	node.set("stops", ys)
	node.set("names", names)
	node.set("door_x", u0 - cu)
	node.add_to_group("lofts_lift", true)
	var car := AnimatableBody3D.new()
	car.name = "Car"
	car.collision_layer = Kit.LAYER
	car.collision_mask = 0
	node.add_child(car)
	var ck := PropKit.new()
	var hw := (u1 - u0) / 2.0 - 0.1
	var hd := (v1 - v0) / 2.0 - 0.1
	ck.add_aabb(Vector3(-hw, -0.12, -hd), Vector3(hw, 0.0, hd), 0x3a3835)                 # old game: dark floor
	ck.add_aabb(Vector3(hw - 0.05, 0.0, -hd), Vector3(hw, 2.4, hd), 0x8a6f52)            # wood-panelled car (old)
	ck.add_aabb(Vector3(-hw, 0.0, -hd), Vector3(hw, 2.4, -hd + 0.05), 0x8a6f52)
	ck.add_aabb(Vector3(-hw, 0.0, hd - 0.05), Vector3(hw, 2.4, hd), 0x8a6f52)
	ck.add_aabb(Vector3(hw - 0.09, 0.88, -hd + 0.1), Vector3(hw - 0.05, 0.92, hd - 0.1), BRASS)
	ck.add_aabb(Vector3(-hw, 2.4, -hd), Vector3(hw, 2.46, hd), 0xf4f1e6)
	ck.add_aabb(Vector3(-0.4, 2.37, -0.4), Vector3(0.4, 2.4, 0.4), 0xfff3d6, 1.9)
	ck.add_aabb(Vector3(-hw + 0.05, 1.0, hd - 0.07), Vector3(-hw + 0.3, 1.5, hd - 0.05), 0x1c1c1e)   # button panel
	var cm := MeshInstance3D.new()
	cm.name = "Mesh"
	cm.mesh = ck.mesh(Kit.material())
	cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	car.add_child(cm)
	for b in [[Vector3(0, -0.06, 0), Vector3(hw, 0.06, hd)], [Vector3(hw - 0.025, 1.25, 0), Vector3(0.025, 1.25, hd)],
			[Vector3(0, 1.25, -hd + 0.025), Vector3(hw, 1.25, 0.025)], [Vector3(0, 1.25, hd - 0.025), Vector3(hw, 1.25, 0.025)],
			[Vector3(0, 2.43, 0), Vector3(hw, 0.03, hd)]]:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = b[1] * 2.0
		cs.shape = sh
		cs.position = b[0]
		car.add_child(cs)
	for k in FLOORS:
		var d := StaticBody3D.new()
		d.name = "Door%d" % k
		d.collision_layer = Kit.LAYER
		d.collision_mask = 0
		d.position = Vector3(u0 - cu + 0.04, k * H, 0.0)
		var dk := PropKit.new()
		dk.add_aabb(Vector3(-0.03, 0.0, -0.55), Vector3(0.03, 2.2, 0.55), 0x9a9c9f)
		dk.add_aabb(Vector3(-0.035, 0.0, -0.005), Vector3(0.035, 2.2, 0.005), 0x7c7e82)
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
	zone(u0 - 0.2, u1, v0, v1, -0.5, top, "1900 Euclid Lofts elevator, floors 1 to 8 (the listing names an elevator and 8 storeys; P1 shows its door in the granite wall). The car and shaft: no reference (the old game's wood-panelled car).")


# --- apartment 301 -------------------------------------------------------------------------------------------------
# The Euclid-front corner at the East 19th end. Layout as the person who lived there described it (old research
# note, 2 Dec 2026): the door opens into the big hall with the windows on the far wall; both bedrooms and both
# bathrooms on the left (west); the corner bed in the hall's left window corner; the TV on the right wall with the
# sofa facing it; the kitchen open to the hall; sleeps eight. Every dimension: the old game's guesses.

const A := {"u0": -31.0, "u1": -17.5, "part": -25.15, "v0": 0.45, "v1": 11.8}
const BLANKETS := [0x9c4a3a, 0x3d6a8a, 0x70785a, 0x8a6aa0, 0xb8894a, 0x4f7f78, 0x6b6f8a, 0x0f6b4c]
var _bed_no := 0
var _lie: Array = []            # [{u, v, du, dv, y}] where a sleeper lies: feet, direction faced (toward the feet), top


func _apartment() -> void:
	var y0 := Y3
	var yc := y0 + H - 0.3
	var hall := "Apartment 301, the hall. Layout (door into the hall, windows on the far wall, rooms on the left, corner bed in the left window corner, TV on the right wall, sofa facing it, kitchen open to the hall): as the person who lived there described it (old game's note, 2 Dec 2026): approximate. Beige walls, tall paired windows with blinds and curtains, grey wood-look floor and the corner gas fireplace: from the listing photos (ForRent, viewed 3 Dec 2026), approximate. Sizes and furniture: no reference. The windows look out at the real streamed city."
	# Floors: grey wood-look (P3) in the hall and bedrooms, ceramic tile in the kitchen and bathrooms (listing text).
	floor_(A.part, A.u1, A.v0 - 0.2, 11.8, y0, "wood", WOODF)
	floor_(A.u0, A.part, A.v0 - 0.2, 8.4, y0, "wood", WOODF)
	floor_(A.u0, A.part, 8.4, 11.8, y0, "vct", TILE, true, 0.25)
	K.flooring(rect(-21.0, A.u1, 7.4, 11.8), y0 + 0.004, "vct", TILE, false, 0.25)
	ceil_(A.u0, A.u1, A.v0 - 0.2, 11.8, yc)
	# Outside walls with the tall paired windows (P2), sills, blinds, curtains on a dark rod.
	var winN := [[-29.7, -28.6], [-28.4, -27.3], [-24.5, -23.4], [-23.2, -22.1], [-20.9, -19.8], [-19.6, -18.5]]
	var winW := [[1.5, 2.6], [5.5, 6.6]]
	var ops := []
	for w in winN:
		ops.append({"a": w[0], "b": w[1], "lo": 0.8, "hi": 2.95})
	WL("u", 0.35, -31.2, -17.3, y0, yc, BEIGE, ops)
	var opw := []
	for w in winW:
		opw.append({"a": w[0], "b": w[1], "lo": 0.8, "hi": 2.95})
	WL("v", -31.1, 0.25, 11.8, y0, yc, BEIGE, opw)
	WL("v", -17.4, 0.25, 11.8, y0, yc, BEIGE)
	for w in winN:
		K.window(at((w[0] + w[1]) / 2.0, y0, 0.35, 0, 1), w[1] - w[0], {"sill": 0.8, "h": 2.15, "mullions": 0, "transom": 1.05, "blinds": 0.18, "frame": 0x2b2b2b, "reveal": BEIGE})
	for w in winW:
		K.window(at(-31.1, y0, (w[0] + w[1]) / 2.0, 1, 0), w[1] - w[0], {"sill": 0.8, "h": 2.15, "mullions": 0, "transom": 1.05, "blinds": 0.18, "frame": 0x2b2b2b, "reveal": BEIGE})
	for p in [[-29.7, -27.3], [-24.5, -22.1], [-20.9, -18.5]]:
		var a: float = p[0]
		var b: float = p[1]
		B(a - 0.3, b + 0.3, y0 + 3.06, y0 + 3.09, 0.5, 0.53, 0x2b2622)
		for c in [[a - 0.3, a + 0.08], [b - 0.08, b + 0.3], [(a + b) / 2.0 - 0.2, (a + b) / 2.0 + 0.2]]:
			B(c[0], c[1], y0 + 0.25, y0 + 3.06, 0.5, 0.56, 0xc9b79c)
	for w in winW:
		B(-30.98, -30.95, y0 + 3.06, y0 + 3.09, w[0] - 0.25, w[1] + 0.25, 0x2b2622)
		for c in [[w[0] - 0.25, w[0] + 0.05], [w[1] - 0.05, w[1] + 0.25]]:
			B(-30.97, -30.92, y0 + 0.25, y0 + 3.06, c[0], c[1], 0xc9b79c)
	# Partitions: the bedroom and bathroom strip on the west side, each room with its own door, standing open.
	var dws := [[2.8, 3.85], [6.8, 7.85], [8.65, 9.65], [10.5, 11.5]]
	var pops := []
	for d in dws:
		pops.append({"a": d[0], "b": d[1], "hi": 2.1})
	WL("v", A.part, A.v0, A.v1, y0, yc, BEIGE, pops)
	for d in dws:
		K.door(at(A.part, y0, (d[0] + d[1]) / 2.0, 1, 0), {"w": d[1] - d[0], "h": 2.1, "open": 95.0, "swing_in": true, "leaf": 0xe9e4d8, "frame": TRIM, "vision": false})
	for v in [4.4, 8.4, 10.2]:
		WL("u", v, A.u0, A.part, y0, yc, BEIGE)
	# Skirting (P3: white) round the hall.
	skirt(A.part + 0.05, 0.5, -17.45, 0.5, y0, -21.0, 6.0)
	skirt(-17.45, 0.45, -17.45, 11.8, y0, -21.0, 6.0)
	skirt(A.part + 0.05, 0.45, A.part + 0.05, 11.8, y0, -21.0, 6.0, [[2.25, 3.5], [6.25, 7.5], [8.1, 9.3], [9.95, 11.1]])
	skirt(A.part, 11.85, A.u1, 11.85, y0, -21.0, 6.0, [[3.1, 4.2]])
	# Furniture, as lofts.js placed it.
	var corner := _bed(-25.0, 0.6, false, true, 0.22)                     # the player's own bed
	var a2 := _bunk(-30.85, 3.32, true)
	var b2 := _bunk(-27.35, 0.6, false)
	var c2 := _bunk(-30.85, 4.55, true)
	var single := _bed(-30.85, 7.32, true, true, 0.22)
	var beds := [a2[0], a2[1], b2[0], b2[1], c2[0], c2[1], single]
	B(-26.1, -25.35, y0, y0 + 0.95, 4.6, 5.9, DARKW, true)                 # dresser, a speaker on it
	B(-25.9, -25.5, y0 + 0.95, y0 + 1.2, 4.9, 5.2, 0x2a2c30)
	B(-27.0, -25.4, y0, y0 + 0.75, 3.92, 4.3, 0xb89a6c, true)              # desk with a laptop
	B(-26.6, -26.1, y0 + 0.75, y0 + 1.05, 4.2, 4.24, 0x1a1b1e)
	B(-26.55, -26.15, y0 + 0.75, y0 + 0.77, 3.98, 4.2, 0x2a2c30)
	# Bathrooms: tub at the far end, toilet, vanity with a mirror by the door; ceramic tile (listing).
	for vv in [[8.45, 10.15], [10.25, 11.78]]:
		var v0: float = vv[0]
		var v1: float = vv[1]
		B(-30.95, -29.4, y0, y0 + 0.55, v0 + 0.05, v1 - 0.05, 0xf7f7f4, true)
		B(-30.9, -29.45, y0 + 0.45, y0 + 0.56, v0 + 0.12, v1 - 0.12, 0xbfd6dc)
		B(-31.0, -29.4, y0 + 0.55, y0 + 1.9, v0 + 0.02, v1 - 0.02, 0xeae6dc, false, Kit.FINISH.vct)    # tiled surround
		B(-28.7, -28.2, y0, y0 + 0.42, v1 - 0.75, v1 - 0.1, 0xf7f7f4, true)
		B(-28.7, -28.2, y0 + 0.42, y0 + 0.85, v1 - 0.28, v1 - 0.1, 0xf7f7f4)
		B(-27.3, -26.2, y0, y0 + 0.82, v1 - 0.55, v1 - 0.05, MAPLE, true)
		B(-27.32, -26.18, y0 + 0.82, y0 + 0.85, v1 - 0.57, v1 - 0.03, COUNTER)
		B(-27.0, -26.5, y0 + 0.85, y0 + 0.88, v1 - 0.45, v1 - 0.15, 0xf7f7f4)
		var vw: float = 10.2 if v1 < 11.0 else 11.9      # the wall behind the vanity: the mirror on it
		B(-27.2, -26.3, y0 + 1.1, y0 + 1.8, vw - 0.012, vw - 0.002, 0xb9cfd6)
		B(-29.3, -29.25, y0 + 1.2, y0 + 1.25, v0 + 0.05, v1 - 0.05, BRASS)
		B(-29.3, -29.27, y0 + 0.5, y0 + 1.22, v0 + 0.3, v0 + 0.9, 0x0f6b4c)
		B(-28.2, -27.6, yc - 0.03, yc, (v0 + v1) / 2 - 0.15, (v0 + v1) / 2 + 0.15, 0xfff0cf, false, 1.0, 1.5)
	# The hall: rug, sofa facing the TV on the east wall, coffee table, armchair, floor cushion, the corner fireplace.
	var tvv := 5.2
	B(-23.0, -18.6, y0, y0 + 0.012, 3.4, 7.0, 0x8d8474)
	var so := {"u0": -22.55, "u1": -21.55, "v0": 4.0, "v1": 6.4}
	B(so.u0, so.u1, y0, y0 + 0.44, so.v0, so.v1, 0x6d7076, true)
	B(so.u0, so.u0 + 0.26, y0 + 0.44, y0 + 0.92, so.v0, so.v1, 0x63666c, true)
	for v in [so.v0, so.v1 - 0.2]:
		B(so.u0, so.u1, y0 + 0.44, y0 + 0.66, v, v + 0.2, 0x63666c)
	B(so.u0 - 0.03, so.u0 + 0.3, y0 + 0.5, y0 + 0.95, 5.5, 6.25, 0x0f6b4c)
	B(so.u0 + 0.26, so.u0 + 0.5, y0 + 0.44, y0 + 0.47, 5.55, 6.2, 0x0f6b4c)
	B(-20.6, -20.0, y0 + 0.3, y0 + 0.36, 4.6, 5.8, DARKW, true)
	for p in [[-20.58, 4.62], [-20.08, 4.62], [-20.58, 5.72], [-20.08, 5.72]]:
		B(p[0], p[0] + 0.06, y0, y0 + 0.3, p[1], p[1] + 0.06, DARKW)
	B(-20.45, -20.3, y0 + 0.36, y0 + 0.47, 4.8, 4.9, 0xf2efe6)
	B(-20.3, -20.12, y0 + 0.36, y0 + 0.38, 5.2, 5.5, 0x23262b)
	B(-20.5, -20.4, y0 + 0.36, y0 + 0.45, 5.55, 5.65, 0xb5412e)
	B(-21.0, -20.2, y0, y0 + 0.42, 2.3, 3.1, 0x85705a, true)
	B(-21.0, -20.2, y0 + 0.42, y0 + 0.9, 2.3, 2.5, 0x7a6652)
	B(-21.25, -20.65, y0, y0 + 0.14, 6.95, 7.55, 0x9a5b4a)
	B(-17.56, -17.41, y0 + 0.92, y0 + 1.88, tvv - 0.85, tvv + 0.85, 0x111214)       # TV frame, on the east wall
	B(-17.95, -17.45, y0, y0 + 0.5, tvv - 1.0, tvv + 1.0, DARKW, true)               # its stand
	B(-17.9, -17.6, y0 + 0.5, y0 + 0.58, tvv - 0.5, tvv - 0.2, 0x1a1b1e)             # a games console
	# Corner gas fireplace (P3): set across the north-east corner, tiled surround with wood trim, a ledge above.
	var fp := Transform3D(F.basis * Basis(Vector3.UP, deg_to_rad(-135.0)), W3(-18.25, y0, 1.2))
	K.box(fp, Vector3(-0.75, 0.0, -0.35), Vector3(0.75, 1.32, 0.0), GREY_WALL, 1.0, 0.0, true)
	K.box(fp, Vector3(-0.62, 0.0, 0.0), Vector3(0.62, 1.12, 0.02), 0x9a8a78, Kit.FINISH.vct)
	K.box(fp, Vector3(-0.65, 1.12, 0.0), Vector3(0.65, 1.16, 0.03), 0xc9a978)
	K.box(fp, Vector3(-0.66, 0.0, 0.0), Vector3(-0.62, 1.16, 0.03), 0xc9a978)
	K.box(fp, Vector3(0.62, 0.0, 0.0), Vector3(0.66, 1.16, 0.03), 0xc9a978)
	K.box(fp, Vector3(-0.36, 0.12, 0.0), Vector3(0.36, 0.78, 0.025), 0x15120f)
	K.box(fp, Vector3(-0.26, 0.16, 0.025), Vector3(0.26, 0.34, 0.03), 0xff9a3c, 1.0, 1.8)
	K.box(fp, Vector3(-0.78, 1.32, -0.35), Vector3(0.78, 1.38, 0.06), TRIM)
	# The kitchen, open to the hall: maple cabinets, granite tops, stainless appliances (listing), an island.
	B(-18.1, -17.45, y0, y0 + 0.9, 7.6, 11.1, MAPLE, true)
	B(-18.14, -17.45, y0 + 0.9, y0 + 0.94, 7.56, 11.1, COUNTER)
	B(-20.2, -18.1, y0, y0 + 0.9, 11.2, 11.85, MAPLE, true)
	B(-20.24, -18.1, y0 + 0.9, y0 + 0.94, 11.16, 11.85, COUNTER)
	B(-18.1, -17.45, y0, y0 + 1.85, 11.1, 11.85, STEEL, true)                          # fridge
	B(-18.12, -18.1, y0 + 0.5, y0 + 1.5, 11.16, 11.2, 0x9a9c9e)
	B(-17.85, -17.45, y0 + 1.5, y0 + 2.25, 7.6, 11.1, MAPLE)
	B(-20.2, -18.1, y0 + 1.5, y0 + 2.25, 11.45, 11.85, MAPLE)
	B(-18.0, -17.6, y0 + 0.93, y0 + 0.95, 8.6, 9.3, 0x8f9498)                          # sink and tap
	B(-17.75, -17.7, y0 + 0.95, y0 + 1.2, 8.92, 8.97, 0xb9bcc0)
	B(-18.0, -17.6, y0 + 0.94, y0 + 0.96, 9.9, 10.6, 0x17181a)                         # hob
	B(-18.1, -18.06, y0 + 0.15, y0 + 0.8, 9.9, 10.6, STEEL)                            # oven door
	B(-17.85, -17.5, y0 + 1.25, y0 + 1.5, 9.95, 10.55, STEEL)                          # microwave
	B(-20.6, -19.4, y0, y0 + 0.92, 8.6, 10.0, 0xa58460, true)                          # island
	B(-20.66, -19.34, y0 + 0.92, y0 + 0.96, 8.54, 10.06, COUNTER)
	for v in [8.9, 9.7]:
		B(-21.05, -20.75, y0 + 0.62, y0 + 0.66, v - 0.15, v + 0.15, DARKW)
		B(-20.92, -20.88, y0, y0 + 0.62, v - 0.02, v + 0.02, 0x2a2a2c)
	for d in [[-20.3, 8.8, 0xf4f1e8, 0.02], [-20.28, 8.82, 0xf4f1e8, 0.04], [-19.8, 9.2, 0xf4f1e8, 0.02], [-19.7, 9.6, 0xd96a4a, 0.1], [-20.1, 9.7, 0x3d6a8a, 0.1], [-19.6, 8.75, 0xe9c46a, 0.07]]:
		var s := 0.24 if d[3] < 0.05 else 0.09
		B(d[0], d[0] + s, y0 + 0.96, y0 + 0.96 + d[3], d[1], d[1] + s, d[2])
	for d in [[7.8, 0xf4f1e8, 0.03], [8.15, 0xf4f1e8, 0.05], [9.45, 0x8a8f94, 0.12], [10.75, 0x2b2622, 0.25]]:
		B(-17.95, -17.7, y0 + 0.94, y0 + 0.94 + d[2], d[0], d[0] + 0.25, d[1])
	K.place("bin", Transform3D(F.basis * Basis(Vector3.UP, PI / 2), W3(-20.6, y0, 11.45)))
	# Washer and dryer, stacked (listing: in-suite; where: no reference).
	B(-24.45, -23.8, y0, y0 + 1.75, 11.15, 11.82, 0xf2f2f0, true)
	B(-24.45, -23.8, y0 + 0.87, y0 + 0.88, 11.14, 11.82, 0xb0b0b0)
	for yy in [0.45, 1.3]:
		K.k.add_cyl(W3(-24.12, y0 + yy, 11.15), W3(-24.12, y0 + yy, 11.13), 0.2, 0.2, 0x9fb4c0, 12)
	# Lived-in: shoes by the door, backpacks, a jacket on a hook, a laundry basket.
	for s in [[-22.9, 0xf2f2f0], [-23.25, 0x23262b], [-23.6, 0xb5412e], [-20.75, 0xf2f2f0]]:
		for dd in [0.0, 0.14]:
			B(s[0] + dd, s[0] + dd + 0.1, y0, y0 + 0.09, 11.4, 11.68, s[1])
	for bp in [[-24.9, 10.6, 0x23262b], [-24.9, 10.0, 0x0f6b4c], [-28.6, 3.0, 0x7a3b3b], [-25.6, 8.05, 0x3d6a8a], [-24.85, 2.85, 0x555a66]]:
		B(bp[0], bp[0] + 0.32, y0, y0 + 0.46, bp[1], bp[1] + 0.24, bp[2])
		B(bp[0] + 0.06, bp[0] + 0.26, y0 + 0.12, y0 + 0.3, bp[1] + 0.24, bp[1] + 0.29, bp[2])
	B(-20.35, -20.3, y0 + 1.7, y0 + 1.76, 11.74, 11.8, BRASS)
	B(-20.6, -20.05, y0 + 1.0, y0 + 1.72, 11.66, 11.76, 0x3d4a35)
	B(-26.3, -25.8, y0, y0 + 0.5, 0.6, 1.1, 0xd9cdb8)
	for p in [[-21.5, 2.6], [-21.5, 8.8], [-28.0, 2.4], [-28.0, 6.4]]:
		B(p[0] - 0.2, p[0] + 0.2, yc - 0.06, yc, p[1] - 0.2, p[1] + 0.2, 0xfff0cf, false, 1.0, 1.6)
	K.clock(at(A.part, y0, 5.3, 1, 0), {"y": 2.3, "live": true})
	# Door 301: a leaf on a hinge node that swings open as you come to it (home.gd turns it).
	var dn := Node3D.new()
	dn.name = "Door301"
	dn.transform = at(-22.0, y0, 11.9, 0, -1)
	var dk := PropKit.new()
	dk.add_aabb(Vector3(-1.0, 0.0, -0.025), Vector3(0.0, 2.14, 0.025), 0x3f2c20)
	dk.add_aabb(Vector3(-0.9, 0.98, 0.025), Vector3(-0.82, 1.06, 0.08), BRASS)
	var dm := MeshInstance3D.new()
	dm.name = "Leaf"
	dm.mesh = dk.mesh(Kit.material())
	dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dn.add_child(dm)
	nodes.append(dn)
	# The TV screen: a quad the home module paints (campus cams, the weather channel, a card).
	var tv := MeshInstance3D.new()
	tv.name = "TVScreen"
	var qm := QuadMesh.new()
	qm.size = Vector2(1.6, 0.9)
	tv.mesh = qm
	tv.transform = at(-17.63, y0 + 1.4, tvv, -1, 0)
	tv.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(0.04, 0.05, 0.08)
	tv.material_override = sm
	nodes.append(tv)
	# Zones (rooms are listed after the hall: they win).
	var yz0 := y0 - 0.5
	zone(A.part, A.u1, A.v0 - 0.2, 11.85, yz0, yc, hall, true)
	zone(-21.0, A.u1, 7.4, 11.85, yz0, yc, "Apartment 301, the kitchen, open to the hall: maple cabinets, granite tops, stainless appliances, ceramic tile and an in-suite washer and dryer are what the listing says the apartments have (Apartments.com, viewed 3 Dec 2026): approximate; the layout and sizes: the old game's guess.", true)
	zone(A.u0, A.part, A.v0, 4.4, yz0, yc, "Apartment 301, bedroom 1: two bunk beds (sleeps four), as the person who lived there described it: approximate. Sizes and furniture places: no reference. Window onto East 19th Street and Euclid: the real streamed city.", true)
	zone(A.u0, A.part, 4.4, 8.4, yz0, yc, "Apartment 301, bedroom 2: a bunk and a single (sleeps three), as described: approximate. Sizes: no reference. Window onto East 19th Street: the real streamed city.", true)
	zone(A.u0, A.part, 8.4, 10.2, yz0, yc, "Apartment 301, bathroom 1: tub, toilet, vanity; ceramic tile (listing). Fixtures and their places: no reference.")
	zone(A.u0, A.part, 10.2, 11.8, yz0, yc, "Apartment 301, bathroom 2: tub, toilet, vanity; ceramic tile (listing). Fixtures and their places: no reference.")
	# What the home module needs, in the building frame (lofts.js numbers).
	var lie := []
	for i in beds:
		lie.append(_lie[i])
	_meta_home = {"frame": F, "H": H, "Y3": Y3, "lie": lie, "corner_bed": _lie[corner], "tvv": tvv,
		"sofa": so, "locked": _locked, "floors": FLOORS}


var _meta_home := {}


func _bed(u0: float, v0: float, along_u: bool, head_low: bool, base: float, solid := true) -> int:
	var L := 2.0
	var wd := 0.98
	var u1 := u0 + (L if along_u else wd)
	var v1 := v0 + (wd if along_u else L)
	var y := Y3 + base
	var hue: int = BLANKETS[_bed_no % BLANKETS.size()]
	_bed_no += 1
	B(u0, u1, y, y + 0.12, v0, v1, DARKW, solid and base < 1.0)
	B(u0 + 0.03, u1 - 0.03, y + 0.12, y + 0.3, v0 + 0.03, v1 - 0.03, 0xeeeae0)
	var lo := u0 if along_u else v0
	var head := lo + 0.08 if head_low else lo + L - 0.48
	var cover := [lo + 0.62, lo + L - 0.04] if head_low else [lo + 0.04, lo + L - 0.62]
	if along_u:
		B(head, head + 0.4, y + 0.3, y + 0.4, v0 + 0.18, v1 - 0.18, 0xfbfaf5)
		B(cover[0], cover[1], y + 0.3, y + 0.36, v0 + 0.02, v1 - 0.02, hue)
	else:
		B(u0 + 0.18, u1 - 0.18, y + 0.3, y + 0.4, head, head + 0.4, 0xfbfaf5)
		B(u0 + 0.02, u1 - 0.02, y + 0.3, y + 0.36, cover[0], cover[1], hue)
	var mid := (v0 + v1) / 2.0 if along_u else (u0 + u1) / 2.0
	var feet := lo + L - 0.15 if head_low else lo + 0.15
	var d := 1.0 if head_low else -1.0
	if along_u:
		_lie.append({"u": feet, "v": mid, "du": d, "dv": 0.0, "y": base + 0.42})
	else:
		_lie.append({"u": mid, "v": feet, "du": 0.0, "dv": d, "y": base + 0.42})
	return _lie.size() - 1


func _bunk(u0: float, v0: float, head_low: bool) -> Array:
	var lo_i := _bed(u0, v0, true, head_low, 0.22)
	var up_i := _bed(u0, v0, true, head_low, 1.32, false)
	for p in [[u0, v0], [u0 + 1.94, v0], [u0, v0 + 0.92], [u0 + 1.94, v0 + 0.92]]:
		B(p[0], p[0] + 0.06, Y3, Y3 + 1.95, p[1], p[1] + 0.06, DARKW)
	B(u0, u0 + 2.0, Y3 + 1.75, Y3 + 1.8, v0, v0 + 0.04, DARKW)
	B(u0, u0 + 2.0, Y3 + 1.75, Y3 + 1.8, v0 + 0.94, v0 + 0.98, DARKW)
	var lx := u0 + 1.5 if head_low else u0 + 0.4
	var side := v0 - 0.05 if (v0 > 2.0 and v0 < 4.0) else v0 + 0.98
	for e in [lx, lx + 0.37]:
		B(e, e + 0.03, Y3, Y3 + 1.75, side, side + 0.05, DARKW)      # ladder rails
	for i in 4:
		B(lx, lx + 0.4, Y3 + 0.4 + i * 0.32, Y3 + 0.44 + i * 0.32, side, side + 0.05, DARKW)
	K._box_faces(F, Vector3(u0, Y3, v0), Vector3(u0 + 2.0, Y3 + 1.95, v0 + 0.98))
	return [lo_i, up_i]


# --- output --------------------------------------------------------------------------------------------------------

func _save() -> Dictionary:
	var root := Node3D.new()
	root.name = ID
	root.visible = false
	var tris := 0
	var nl := 0
	var all := Kit.new()          # only for the bounds below
	for name in order:
		var p: Dictionary = parts[name]
		var node := Node3D.new()
		node.name = name
		if p.range != Vector2.ZERO:
			node.set_meta("y_range", p.range)
		root.add_child(node)
		node.owner = root
		p.kit.attach(node)
		Kit._own(node, root)
		tris += p.kit.tris()
		nl += p.kit.labels.size()
		all.faces.append_array(p.kit.faces)
	for n in nodes:
		root.add_child(n)
		Kit._own(n, root)
	root.set_meta("zones", zones)
	root.set_meta("entrances", entrances)
	root.set_meta("rooms", [])
	root.set_meta("lofts", _meta_home)
	var ps := PackedScene.new()
	ps.pack(root)
	var path := "res://world/chunks/%s.scn" % ID
	ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
	var c := Vector2(F.origin.x, F.origin.z)
	var r := 0.0
	for z in zones:
		for q in z.poly:
			r = maxf(r, q.distance_to(c))
	print("  %s: %d tris (props included), %d collision faces, %d zones, %d parts, %d labels, %d bytes" % [ID, tris,
		all.faces.size() / 3, zones.size(), order.size(), nl, FileAccess.get_file_as_bytes(path).size()])
	root.free()
	return {"id": ID, "path": path, "kind": "interior", "cx": c.x, "cz": c.y, "r": r + 40.0, "top": FLOORS * H}
