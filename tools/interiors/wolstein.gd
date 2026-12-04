extends SceneTree
## The Wolstein Center arena set for commencement (overnight build, 4 Dec 2026; school agent), baked into one
## streamed interior chunk: world/chunks/in_WC_arena.scn, listed in world/manifest_parts/wolstein.json.
##     gtimeout 600 godot --headless --path . --script res://tools/interiors/wolstein.gd
## What it is: the arena bowl inside the existing exterior model (tools/blender/wolstein_center.py, OSM way
## 53639570), set up the way CSU holds commencement there (research/school-2026-12-04.md C10-C12: undergraduate and
## master's ceremonies at the Wolstein Center; names read as graduates cross the stage): the event floor with rows
## of graduates' chairs, a stage with a podium and steps up and down, seating tiers on three sides for families and
## friends, plain-text banners (no logos), a centre-hung board, light rigs.
## Labels: the building and its use are verified (C10); the layout is approximate: an octagonal bowl fitted inside
## the OSM footprint, 12 rows of tiers, the stage at the east end. No floor plan was used (none viewed tonight).
## Meta on the root (scripts/world/interiors.gd contract): zones (one, open false: the outdoors is hidden inside),
## entrances [] (you enter through scripts/features/graduation.gd's door prompt: the exterior shell has no baked
## doorway), plus "graduation" {frame, spawn, exit, stage: [up_bottom, up_top, podium, down_top, down_bottom],
## grad_seats [[x,y,z,fx,fz]], crowd_seats [[x,y,z,fx,fz]], board} for scripts/features/graduation.gd.
const Kit := preload("res://tools/interiors/kit.gd")
const ID := "in_WC_arena"
const O := Vector2(-152.5, 361.0)                  # bowl centre (world x, z)
const U_RAW := Vector2(65.7, -10.0)                # along the footprint's long south wall (OSM)
const ROOF := 20.0
const FLOOR_A := 24.0                              # event floor half length (local a)
const FLOOR_B := 14.0                              # event floor half width (local b)
const ROWS := 12
const STEP_D := 0.9
const STEP_H := 0.45
const STAGE := [17.0, 26.0, -10.0, 10.0, 1.2]      # a0, a1, b0, b1, height

const C_WALL := 0x3b3e42
const C_CEIL := 0x17191c
const C_CONC := 0x8c8a86
const C_TIER := 0x505458
const C_SEAT := 0x0b5a40          # CSU green seats (approximate)
const C_FLOOR := 0x1d4a37         # floor covering, green (approximate)
const C_STAGE := 0x26282b
const C_GREEN := 0x00573f
const C_WOOD := 0x8a6038

var U: Vector2
var V: Vector2
var K: Kit
var FR: Transform3D
var poly: PackedVector2Array      # bowl outline (local)
var grad_seats := []
var crowd_seats := []


func W(a: float, b: float) -> Vector2:
	return O + U * a + V * b


func W3(a: float, y: float, b: float) -> Vector3:
	var p := W(a, b)
	return Vector3(p.x, y, p.y)


func WP(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in p:
		out.append(W(q.x, q.y))
	return out


## A frame at local (a, y, b) whose +z points along local direction (da, db).
func F(a: float, y: float, b: float, da: float, db: float) -> Transform3D:
	var d := (U * da + V * db).normalized()
	var z := Vector3(d.x, 0, d.y)
	var x := Vector3.UP.cross(z).normalized()
	return Transform3D(Basis(x, Vector3.UP, z), W3(a, y, b))


static func R(a0: float, b0: float, a1: float, b1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(a0, b0), Vector2(a1, b0), Vector2(a1, b1), Vector2(a0, b1)])


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	U = U_RAW.normalized()
	V = Vector2(-U.y, U.x)
	FR = Transform3D(Basis(Vector3(U.x, 0, U.y), Vector3.UP, Vector3(V.x, 0, V.y)), Vector3(O.x, 0, O.y))
	K = Kit.new()
	_outline()
	_shell()
	_floor()
	_stage()
	_chairs()
	_tiers()
	_banners()
	_board()
	var entry := _save()
	var f := FileAccess.open("res://world/manifest_parts/wolstein.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"about": "Wolstein Center arena set for commencement (tools/interiors/wolstein.gd, docs/overnight/school.md)", "chunks": [entry]}, "\t"))
	f.close()
	print("wolstein: baked in %d ms" % (Time.get_ticks_msec() - t0))
	quit()


## An octagonal bowl fitted inside the OSM footprint (shrunk until every corner is 2 m inside it).
func _outline() -> void:
	var foot := PackedVector2Array()
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	for b in world.buildings:
		if int(b.id) == 53639570:
			foot = Geo.ring2d(b.r)
	var s := 1.0
	while s > 0.5:
		var A := 54.0 * s
		var B := 42.0 * s
		var c := 15.0 * s
		poly = PackedVector2Array([Vector2(-A + c, -B), Vector2(A - c, -B), Vector2(A, -B + c), Vector2(A, B - c),
			Vector2(A - c, B), Vector2(-A + c, B), Vector2(-A, B - c), Vector2(-A, -B + c)])
		var fits := true
		if foot.size() > 2:
			for q in poly:
				var w := W(q.x * 1.0 + signf(q.x) * 2.0, q.y + signf(q.y) * 2.0)
				if not Geometry2D.is_point_in_polygon(w, foot):
					fits = false
					break
		if fits:
			break
		s -= 0.03
	print("  bowl scale %.2f (footprint points %d)" % [s, foot.size()])


func _shell() -> void:
	var wp := WP(poly)
	K.flooring(wp, 0.0, "terrazzo", C_CONC)
	K.ceiling(wp, ROOF, "plain", C_CEIL)
	for i in wp.size():
		K.wall(wp[i], wp[(i + 1) % wp.size()], 0.0, ROOF, C_WALL, [], true, Kit.FINISH.block)
	# Light rigs: glowing bars under the roof (the arena's lights; approximate).
	for a in [-30.0, -15.0, 0.0, 15.0, 30.0]:
		K.box(F(a, ROOF - 1.2, 0.0, 1, 0), Vector3(-30, -0.15, -0.6), Vector3(30, 0.15, 0.6), 0xfff6e0, 1.0, 2.2)


func _floor() -> void:
	K.flooring(WP(R(-FLOOR_A, -FLOOR_B, FLOOR_A, FLOOR_B)), 0.02, "carpet", C_FLOOR, false)


func _stage() -> void:
	var a0: float = STAGE[0]
	var a1: float = STAGE[1]
	var b0: float = STAGE[2]
	var b1: float = STAGE[3]
	var h: float = STAGE[4]
	K.box(FR, Vector3(a0, 0, b0), Vector3(a1, h, b1), C_STAGE, 1.0, 0.0, true)
	K.flooring(WP(R(a0, b0, a1, b1)), h + 0.005, "carpet", C_GREEN, false)
	# Steps up (north side, b -9) and down (south side, b +9), 4 risers of 0.3 m on the floor side of the stage.
	for side in [-1.0, 1.0]:
		for k in 4:
			var aa := a0 - 0.6 * (4 - k)
			K.box(FR, Vector3(aa, 0, side * 9.0 - 1.0), Vector3(a0, 0.3 * (k + 1), side * 9.0 + 1.0), C_STAGE, 1.0, 0.0, true)
	# Podium at the front middle, facing the floor (-a).
	var pa := a0 + 2.0
	K.box(F(pa, h, 0.0, -1, 0), Vector3(-0.45, 0, -0.35), Vector3(0.45, 1.15, 0.35), C_WOOD, Kit.FINISH.wood_panel, 0.0, true)
	K.text(F(pa - 0.36, h, 0.0, -1, 0), Vector3(0, 0.8, 0.01), "Cleveland State University", 0.07, Color(1, 1, 1))
	# Backdrop: a green wall behind the stage with the ceremony's name in plain text.
	K.box(FR, Vector3(a1 - 0.3, 0, -14), Vector3(a1, 9.0, 14), C_GREEN, 1.0, 0.0, true)
	var bf := F(a1 - 0.32, 0, 0, -1, 0)
	K.text(bf, Vector3(0, 6.6, 0.01), "Fall 2026 Commencement", 0.9, Color(1, 1, 1))
	K.text(bf, Vector3(0, 5.2, 0.01), "Cleveland State University", 0.5, Color(1, 1, 1))
	# Chairs on stage for the platform party (fictional; nobody named).
	for b in [-6.0, -4.5, -3.0, 3.0, 4.5, 6.0]:
		K.place("chair_class", F(a1 - 2.0, h, b, -1, 0))


func _chairs() -> void:
	# Graduates' rows on the floor, facing the stage, with a centre aisle.
	var a := -21.0
	while a <= 12.0:
		var b := -11.5
		while b <= 11.6:
			if absf(b) > 1.2:
				K.place("chair_class", F(a, 0.02, b, 1, 0))
				var w := W3(a, 0.02, b)
				var d := U
				grad_seats.append([snappedf(w.x, 0.01), 0.02, snappedf(w.z, 0.01), snappedf(d.x, 0.001), snappedf(d.y, 0.001)])
			b += 0.75
		a += 1.5


## Seating tiers on three sides: north (b < 0), south (b > 0) and west (a < 0), stepping up and back.
func _tiers() -> void:
	var sides := [
		{"n": Vector2(0, -1), "from": Vector2(-FLOOR_A, -FLOOR_B), "to": Vector2(STAGE[0], -FLOOR_B)},
		{"n": Vector2(0, 1), "from": Vector2(-FLOOR_A, FLOOR_B), "to": Vector2(STAGE[0], FLOOR_B)},
		{"n": Vector2(-1, 0), "from": Vector2(-FLOOR_A, -FLOOR_B), "to": Vector2(-FLOOR_A, FLOOR_B)},
	]
	for sd in sides:
		var n: Vector2 = sd.n
		var p0: Vector2 = sd.from
		var p1: Vector2 = sd.to
		var along := (p1 - p0).normalized()
		var length := p0.distance_to(p1)
		for k in ROWS:
			var d0 := 1.5 + k * STEP_D
			var top := STEP_H * (k + 1)
			var q0 := p0 + n * d0
			var q1 := p1 + n * (d0 + STEP_D)
			var lo := Vector3(minf(q0.x, q1.x), 0, minf(q0.y, q1.y))
			var hi := Vector3(maxf(q0.x, q1.x), top, maxf(q0.y, q1.y))
			K.box(FR, lo, hi, C_TIER, 1.0, 0.0, true)
			# Seat strip (back half of the step) and seat positions for the crowd, facing the floor.
			var s0 := p0 + n * (d0 + STEP_D * 0.45)
			var s1 := p1 + n * (d0 + STEP_D * 0.95)
			K.box(FR, Vector3(minf(s0.x, s1.x), top, minf(s0.y, s1.y)), Vector3(maxf(s0.x, s1.x), top + 0.42, maxf(s0.y, s1.y)), C_SEAT)
			var t := 0.6
			while t < length - 0.3:
				var sp := p0 + along * t + n * (d0 + STEP_D * 0.55)
				var w := W3(sp.x, top + 0.42, sp.y)
				var f := -(U * n.x + V * n.y)
				crowd_seats.append([snappedf(w.x, 0.01), snappedf(top + 0.42, 0.01), snappedf(w.z, 0.01), snappedf(f.x, 0.001), snappedf(f.y, 0.001)])
				t += 0.55
		# A rail along the front.
		var rf0 := p0 + n * 1.4
		var rf1 := p1 + n * 1.5
		K.box(FR, Vector3(minf(rf0.x, rf1.x), 0, minf(rf0.y, rf1.y)), Vector3(maxf(rf0.x, rf1.x), 1.0, maxf(rf0.y, rf1.y)), 0x2a2c30, 1.0, 0.0, true)


func _banners() -> void:
	var texts := [["Congratulations, Graduates", -1], ["Class of 2026", 1]]
	for tb in texts:
		var side: float = tb[1]
		var b := side * (FLOOR_B + 1.5 + ROWS * STEP_D + 1.2)
		var f := F(-4.0, 0, b, 0, -side)
		K.box(f, Vector3(-14, 11.0, -0.1), Vector3(14, 14.0, 0.0), C_GREEN)
		K.text(f, Vector3(0, 12.2, 0.02), tb[0], 1.1, Color(1, 1, 1))
	var west := F(-(FLOOR_A + 1.5 + ROWS * STEP_D + 1.2), 0, 0, 1, 0)
	K.box(west, Vector3(-12, 11.0, -0.1), Vector3(12, 14.0, 0.0), C_GREEN)
	K.text(west, Vector3(0, 12.2, 0.02), "Cleveland State University · Wolstein Center", 0.8, Color(1, 1, 1))


## A board hung over the centre of the floor.
func _board() -> void:
	var y0 := 12.0
	K.box(FR, Vector3(-3, y0, -2.2), Vector3(3, y0 + 3.0, 2.2), 0x111214)
	for dir in [[1, 0, 3.01], [-1, 0, 3.01], [0, 1, 2.21], [0, -1, 2.21]]:
		var f := F(dir[0] * dir[2], 0, dir[1] * dir[2], dir[0], dir[1])
		K.panel(f, -1.8 if dir[0] == 0 else -2.6, y0 + 0.3, 1.8 if dir[0] == 0 else 2.6, y0 + 2.7, 0.0, 0x0a3a2a, 1.0, 0.6)
		K.text(f, Vector3(0, y0 + 1.9, 0.02), "Commencement", 0.45, Color(1, 1, 1))
		K.text(f, Vector3(0, y0 + 1.1, 0.02), "Fall 2026", 0.4, Color(0.8, 1.0, 0.85))
	K.box(FR, Vector3(-0.05, y0 + 3.0, -0.05), Vector3(0.05, ROOF, 0.05), 0x333333)


func _save() -> Dictionary:
	var root := Node3D.new()
	root.name = ID
	root.visible = false
	K.attach(root)
	var wp := WP(poly)
	var zone_text := "Wolstein Center arena, set for commencement. The building and its use for CSU's ceremonies: verified (CSU commencement page, viewed 4 Dec 2026). Layout, seats, stage and banners: approximate (no floor plan viewed); plain text, no logos."
	root.set_meta("zones", [{"poly": wp, "y0": -0.5, "y1": ROOF + 1.0, "text": zone_text, "open": false}])
	root.set_meta("entrances", [])
	root.set_meta("doors", [])
	root.set_meta("rooms", [{"num": "WC Arena", "name": "Wolstein Center arena", "building": "WC", "poly": wp, "y0": -0.5, "y1": ROOF, "seats": grad_seats.size() + crowd_seats.size(), "kind": "arena"}])
	var a0: float = STAGE[0]
	var h: float = STAGE[4]
	var v3 := func(p: Vector3) -> Array:
		return [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]
	root.set_meta("graduation", {
		"frame": {"o": [O.x, O.y], "u": [U.x, U.y], "v": [V.x, V.y]},
		"spawn": v3.call(W3(-30.0, 0.1, 0.0)),
		"exit": v3.call(W3(-66.0, 0.3, 0.0)),
		"stage": [v3.call(W3(a0 - 3.0, 0.1, -9.0)), v3.call(W3(a0 + 0.6, h + 0.05, -9.0)), v3.call(W3(a0 + 1.2, h + 0.05, 0.0)),
			v3.call(W3(a0 + 0.6, h + 0.05, 9.0)), v3.call(W3(a0 - 3.0, 0.1, 9.0))],
		"podium": v3.call(W3(a0 + 2.0, h, 0.0)),
		"board": v3.call(W3(0.0, 13.5, 0.0)),
		"grad_seats": grad_seats, "crowd_seats": crowd_seats})
	var ps := PackedScene.new()
	ps.pack(root)
	var path := "res://world/chunks/%s.scn" % ID
	ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
	var r := 0.0
	for p in wp:
		r = maxf(r, p.distance_to(O))
	print("  %s: %d tris (%d multimesh kinds), %d collision faces, %d graduate seats, %d crowd seats, %d labels, %.1f KB" % [ID, K.tris(),
		K.multi.size(), K.faces.size() / 3, grad_seats.size(), crowd_seats.size(), K.labels.size(), FileAccess.get_file_as_bytes(path).size() / 1024.0])
	root.free()
	return {"id": ID, "path": path, "kind": "interior", "cx": O.x, "cz": O.y, "r": r + 40.0, "top": ROOF}
