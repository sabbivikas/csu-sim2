extends SceneTree
## The Wolstein Center arena set for commencement (overnight build, 4 Dec 2026; school agent), baked into one
## streamed interior chunk: world/chunks/in_WC_arena.scn, listed in world/manifest_parts/wolstein.json.
##     gtimeout 600 godot --headless --path . --script res://tools/interiors/wolstein.gd
## What it is: the arena bowl inside the existing exterior model (tools/blender/wolstein_center.py, OSM way
## 53639570), set up the way CSU holds commencement there (research/school-2026-12-04.md C10-C12: undergraduate and
## master's ceremonies at the Wolstein Center; names read as graduates cross the stage): the event floor with rows
## of graduates' chairs, a stage with a podium and steps up and down, seating tiers on three sides for families and
## friends, plain-text banners (no logos), scoreboards, open roof trusses with catwalks and light rigs.
## Labels: the building and its use are verified (C10); the layout is approximate: an octagonal bowl fitted inside
## the OSM footprint. No floor plan was used. The stage is at the WEST end, backed by the arena's dark green curtain
## (gap search, 4 Dec 2026: CSU's own Flickr album of the 13 Dec 2025 ceremony, WC-5..WC-8, and the Fall 2025 and
## Spring 2026 ceremony videos; the end is worked out from the curtain and the scoreboards, not from a seating chart).
## Photo pass (4 Dec 2026, research/interiors-photos-2026-12-04.md WC-1..WC-4): dark slate-green seats in two
## separated tiers (a lower bowl, a walkway ring, an upper tier behind a white fascia), a dark green curtain at the
## west end over the upper tier, a maple court with green lanes and apron, no centre-hung board (scoreboards in the
## upper NE and SE corners, boards hung in front of the curtain), open black roof trusses with catwalks, a white
## fascia round the floor. The court is shown bare: a ceremony floor covering is not in the photos.
## polish: streamed zones for the bowl and walk-in event concourse, the exterior door, and "graduation" {frame, spawn, exit, stage: [up_bottom, up_top, podium, down_top, down_bottom],
## grad_seats [[x,y,z,fx,fz]], crowd_seats [[x,y,z,fx,fz]], board} for scripts/features/graduation.gd.
const ArenaEntry := preload("res://tools/polish/arena_entry.gd") # polish
const Kit := preload("res://tools/interiors/kit.gd")
const ID := "in_WC_arena"
const O := Vector2(-152.5, 361.0)                  # bowl centre (world x, z)
const U_RAW := Vector2(65.7, -10.0)                # along the footprint's long south wall (OSM)
const ROOF := 20.0
const FLOOR_A := 24.0                              # event floor half length (local a)
const FLOOR_B := 14.0                              # event floor half width (local b)
const ROWS := 8                                    # rows in each of the two tiers (WC-2: "a separated, two tier seating bowl")
const STEP_D := 0.9
const STEP_H := 0.45
const RING := 2.0                                  # the walkway between the tiers
const FASCIA := 1.4                                # white fascia at the front of the upper tier
const CURTAIN_A := -27.0                           # the curtain across the west end, behind the stage
const STAGE := [-17.0, -26.0, -12.5, 12.5, 1.2]    # front (towards the floor), back, b0, b1, height: west end (WC-5)

const C_WALL := 0x3b3e42
const C_CEIL := 0x17191c
const C_CONC := 0x8c8a86
const C_TIER := 0x505458
const C_SEAT := 0x1f4a3e          # dark slate-green plastic seats (WC-2, estimate off photos)
const C_MAPLE := 0xd8a868         # maple court (WC-2)
const C_LANE := 0x1e5a3c          # green lanes and apron (WC-2)
const C_CURTAIN := 0x1e3a2c       # the dark green curtain at the west end (WC-2)
const C_FASCIA := 0xf0f0ec        # white fascia (WC-1, WC-2)
const C_TRUSS := 0x0e0e10         # open black roof trusses (WC-1)
const C_STAGE := 0x1a1a1c        # black stage skirt (WC-6)
const C_COVER := 0x3a3b3d        # dark grey floor covering over the court (WC-5)
const C_BANNER := 0x0e6b45       # green banners on poles (WC-6)
const C_OAK := 0xb07a3c          # oak lecterns (WC-6)
const C_GREEN := 0x00573f
const C_WOOD := 0x8a6038

var U: Vector2
var V: Vector2
var K: Kit
var FR: Transform3D
var poly: PackedVector2Array      # bowl outline (local)
var event_entry := {} # polish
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
	_curtain()
	_roof()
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
	event_entry = ArenaEntry.build(self, foot) # polish: a walk-in vestibule continuous with the event floor.
	print("  bowl scale %.2f (footprint points %d)" % [s, foot.size()])


func _shell() -> void:
	var wp := WP(poly)
	K.flooring(wp, 0.0, "terrazzo", C_CONC)
	K.ceiling(wp, ROOF, "plain", C_CEIL)
	for i in wp.size():
		var openings := []
		if i == 6: # polish: the west wall runs towards decreasing b.
			openings.append(Kit.opening(poly[6].y - ArenaEntry.AISLE, 2.0 * ArenaEntry.HALF, 0.0, ArenaEntry.HEIGHT))
		K.wall(wp[i], wp[(i + 1) % wp.size()], 0.0, ROOF, C_WALL, openings, true, Kit.FINISH.block)
	# Light rigs: glowing bars hung under the trusses (the arena's lights; positions approximate).
	for a in [-30.0, -15.0, 0.0, 15.0, 30.0]:
		K.box(F(a, ROOF - 3.4, 0.0, 1, 0), Vector3(-28, -0.15, -0.5), Vector3(28, 0.15, 0.5), 0xfff6e0, 1.0, 2.2)
		for hb in [-20.0, 0.0, 20.0]:                # hung from the roof on rods (they floated: furniture check)
			K.box(F(a, ROOF - 3.25, hb, 1, 0), Vector3(-0.015, 0.0, -0.015), Vector3(0.015, 3.25, 0.015), 0x2a2a2c)


## The event floor: green apron, maple court (28.65 x 15.24 m, NCAA) with green lanes and white lines (WC-2).
func _floor() -> void:
	K.flooring(WP(R(-FLOOR_A, -FLOOR_B, FLOOR_A, FLOOR_B)), 0.02, "plain", C_LANE, false)
	var ca := 14.33
	var cb := 7.62
	K.flooring(WP(R(-ca, -cb, ca, cb)), 0.025, "wood", C_MAPLE, false, 0.25)
	for s in [-1.0, 1.0]:
		K.flooring(WP(R(minf(s * ca, s * (ca - 5.79)), -2.44, maxf(s * ca, s * (ca - 5.79)), 2.44)), 0.03, "plain", C_LANE, false)
	var lw := 0.05
	for ln in [[-ca, -cb, ca, -cb + lw], [-ca, cb - lw, ca, cb], [-ca, -cb, -ca + lw, cb], [ca - lw, -cb, ca, cb], [-lw / 2, -cb, lw / 2, cb]]:
		K.box(FR, Vector3(ln[0], 0.026, ln[1]), Vector3(ln[2], 0.034, ln[3]), 0xf4f4f0)
	# WC-5 (Dec 2025): a dark grey covering over the event floor for the ceremony (the court is under it).
	K.flooring(WP(R(STAGE[0], -FLOOR_B + 0.2, FLOOR_A - 0.2, FLOOR_B - 0.2)), 0.045, "plain", C_COVER, false)
	for k in 12:                                     # the centre circle, as short straight pieces
		var t0 := TAU * k / 12.0
		var t1 := TAU * (k + 1) / 12.0
		var p0 := Vector2(cos(t0), sin(t0)) * 1.83
		var p1 := Vector2(cos(t1), sin(t1)) * 1.83
		var m := (p0 + p1) / 2.0
		K.box(F(m.x, 0.026, m.y, p1.x - p0.x, p1.y - p0.y), Vector3(-lw / 2, 0, -p0.distance_to(p1) / 2), Vector3(lw / 2, 0.008, p0.distance_to(p1) / 2), 0xf4f4f0)


func _stage() -> void:
	# WC-5/WC-6 (CSU Flickr, 13 Dec 2025): a stage about 1.2 m high with a black skirt nearly the full width of the
	# curtain, stair units at both ends, a back row of grey chairs, eight green banners on poles in two groups of four,
	# flags in the middle, an oak lectern at the centre and a second one to the north (where names are read), a low
	# table, potted poinsettias along the front edge, an LED screen hung centred above (teal side panels).
	var fa: float = STAGE[0]
	var ba: float = STAGE[1]
	var b0: float = STAGE[2]
	var b1: float = STAGE[3]
	var h: float = STAGE[4]
	K.box(FR, Vector3(ba, 0, b0), Vector3(fa, h, b1), C_STAGE, 1.0, 0.0, true)
	K.flooring(WP(R(ba, b0, fa, b1)), h + 0.005, "carpet", 0x2a2c2e, false)
	# Stair units up (north end, b -9) and down (south end, b +9): 4 risers of 0.3 m on the floor side of the stage.
	# Walked on an invisible ramp through the steps' noses (Kit.RAMP_LAYER); the treads' collision is for the feet.
	for side in [-1.0, 1.0]:
		K.tread = true
		for k in 4:
			var aa := fa + 0.6 * (4 - k)
			K.box(FR, Vector3(fa, 0.045, side * 9.0 - 1.0), Vector3(aa, 0.3 * (k + 1), side * 9.0 + 1.0), C_STAGE)
		K.tread = false
		var z0: float = side * 9.0 - 1.0
		var z1: float = side * 9.0 + 1.0
		K.ramp(FR * Vector3(fa + 3.0, 0.0, z0), FR * Vector3(fa + 3.0, 0.0, z1), FR * Vector3(fa + 0.6, 1.2, z1), FR * Vector3(fa + 0.6, 1.2, z0))
		K.ramp(FR * Vector3(fa + 0.6, 1.2, z0), FR * Vector3(fa + 0.6, 1.2, z1), FR * Vector3(fa, 1.2, z1), FR * Vector3(fa, 1.2, z0))
	# The centre lectern, facing the floor (+a), and the reader's lectern to the north.
	var pa := fa - 2.0
	for lb in [0.0, -6.5]:
		K.box(F(pa, h, lb, 1, 0), Vector3(-0.45, 0, -0.35), Vector3(0.45, 1.15, 0.35), C_OAK, Kit.FINISH.wood_panel, 0.0, true)
	K.box(F(pa + 0.9, h, 0.0, 1, 0), Vector3(-0.9, 0, -0.3), Vector3(0.9, 0.45, 0.3), C_OAK, Kit.FINISH.wood_panel)
	# Poinsettias along the front edge (December; red and cream-yellow).
	var pb := b0 + 0.6
	var k2 := 0
	while pb < b1 - 0.3:
		var pf := F(fa - 0.35, h, pb, 1, 0)
		K.box(pf, Vector3(-0.15, 0, -0.15), Vector3(0.15, 0.25, 0.15), 0x2a2a2a)
		K.box(pf, Vector3(-0.25, 0.25, -0.25), Vector3(0.25, 0.55, 0.25), 0xc81e28 if k2 % 2 == 0 else 0xe8dc8a)
		pb += 1.1
		k2 += 1
	# Platform party chairs along the back (grey; nobody named).
	var cb := b0 + 1.0
	while cb < b1 - 0.9:
		K.place("chair_class", F(ba + 1.6, h, cb, 1, 0))
		cb += 0.85
	# Banners on poles (plain green, no text copied) in two groups of four, plain flags on poles in the middle.
	for gb in [[-11.0, -8.6, -6.2, -3.8], [3.8, 6.2, 8.6, 11.0]]:
		for bb in gb:
			var f := F(ba + 0.8, h, bb, 1, 0)
			K.box(f, Vector3(-0.025, 0, -0.025), Vector3(0.025, 4.2, 0.025), 0xc8b070) # polish: supported by the stage
			K.box(f, Vector3(-0.42, 1.7, 0.018), Vector3(0.42, 3.9, 0.05), C_BANNER)
	for fb in [[-1.6, 0xb8202a], [-0.55, 0xc8202a], [0.55, 0x1a3a7a], [1.6, C_BANNER]]:
		var pole := F(ba + 1.0, h, fb[0], 0, 1)
		K.box(pole, Vector3(-0.025, 0, -0.025), Vector3(0.025, 4, 0.025), 0xc8b070) # polish
		K.box(pole, Vector3(-0.02, 2.9, 0), Vector3(0.02, 3.9, 0.9), fb[1])
	# The LED screen hung centred above the stage: teal side panels round a dark centre (plain text only).
	var sf := F(ba + 0.5, 0, 0.0, 1, 0)
	K.box(sf, Vector3(-9.0, 9.0, -0.3), Vector3(9.0, 14.2, 0.0), 0x0a0a0a)
	for sx in [[-8.8, -5.6], [5.6, 8.8]]:
		K.panel(sf, sx[0], 9.2, sx[1], 14.0, 0.01, 0x1ba39c, 1.0, 0.6)
		K.text(sf, Vector3((sx[0] + sx[1]) / 2.0, 11.4, 0.03), "Cleveland State\nUniversity", 0.4, Color(1, 1, 1))
	K.panel(sf, -5.5, 9.2, 5.5, 14.0, 0.01, 0x101a20, 1.0, 0.5)
	K.text(sf, Vector3(0, 12.2, 0.03), "Fall 2026 Commencement", 0.75, Color(1, 1, 1))
	K.box(sf, Vector3(-9.6, 14.2, -0.6), Vector3(9.6, 14.9, 0.1), 0x0e0e10)                  # the black-skirted truss


func _chairs() -> void:
	# Graduates' rows on the floor, facing the stage, with a centre aisle.
	var a := -12.0
	while a <= 21.0:
		var b := -11.5
		while b <= 11.6:
			if absf(b) > 1.2:
				K.place("chair_class", F(a, 0.045, b, -1, 0))        # on the floor covering (0.045)
				var w := W3(a, 0.045, b)
				var d := -U
				grad_seats.append([snappedf(w.x, 0.01), 0.045, snappedf(w.z, 0.01), snappedf(d.x, 0.001), snappedf(d.y, 0.001)])
			b += 0.75
		a += 1.5


## Seating on three sides: north (b < 0), south (b > 0) and east (a > 0), in two separated tiers (WC-2): a lower
## bowl stepping up from the floor, a walkway ring, then an upper tier behind a white fascia. The west end is behind
## the curtain (WC-5: it closes off that end from floor to roof; its seats are not built).
func _tiers() -> void:
	var sides := [
		{"n": Vector2(0, -1), "from": Vector2(CURTAIN_A + 0.3, -FLOOR_B), "to": Vector2(FLOOR_A, -FLOOR_B), "west": false},
		{"n": Vector2(0, 1), "from": Vector2(CURTAIN_A + 0.3, FLOOR_B), "to": Vector2(FLOOR_A, FLOOR_B), "west": false},
		{"n": Vector2(1, 0), "from": Vector2(FLOOR_A, -FLOOR_B), "to": Vector2(FLOOR_A, FLOOR_B), "west": false},
	]
	var top_lo := STEP_H * ROWS
	var d_ring := 1.5 + ROWS * STEP_D
	var d_up := d_ring + RING
	for sd in sides:
		var n: Vector2 = sd.n
		var p0: Vector2 = sd.from
		var p1: Vector2 = sd.to
		var along := (p1 - p0).normalized()
		var length := p0.distance_to(p1)
		for tier in 2:
			for k in ROWS:
				var d0 := (1.5 if tier == 0 else d_up) + k * STEP_D
				var top := STEP_H * (k + 1) if tier == 0 else top_lo + FASCIA + STEP_H * k
				var q0 := p0 + n * d0
				var q1 := p1 + n * (d0 + STEP_D)
				var lo := Vector3(minf(q0.x, q1.x), 0, minf(q0.y, q1.y))
				var hi := Vector3(maxf(q0.x, q1.x), top, maxf(q0.y, q1.y))
				K.box(FR, lo, hi, C_TIER, 1.0, 0.0, true)
				if tier == 1 and sd.west:
					continue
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
		# The walkway ring between the tiers, and the white fascia at the front of the upper tier.
		var r0 := p0 + n * d_ring
		var r1 := p1 + n * d_up
		K.box(FR, Vector3(minf(r0.x, r1.x), 0, minf(r0.y, r1.y)), Vector3(maxf(r0.x, r1.x), top_lo, maxf(r0.y, r1.y)), C_CONC, 1.0, 0.0, true)
		var f0 := p0 + n * (d_up - 0.06)
		var f1 := p1 + n * d_up
		K.box(FR, Vector3(minf(f0.x, f1.x), top_lo, minf(f0.y, f1.y)), Vector3(maxf(f0.x, f1.x), top_lo + FASCIA + 0.2, maxf(f0.y, f1.y)), C_FASCIA)
		# The white fascia round the floor (the lower bowl's front wall).
		var rf0 := p0 + n * 1.4
		var rf1 := p1 + n * 1.5
		K.box(FR, Vector3(minf(rf0.x, rf1.x), 0, minf(rf0.y, rf1.y)), Vector3(maxf(rf0.x, rf1.x), 1.0, maxf(rf0.y, rf1.y)), C_FASCIA, 1.0, 0.0, true)


## The dark green curtain across the west end, floor to roof truss, behind the stage (WC-2 for basketball; WC-5:
## the same curtain closes the end behind the commencement stage).
func _curtain() -> void:
	var half := FLOOR_B + 1.5 + 2.0 * ROWS * STEP_D + RING
	var f := F(CURTAIN_A, 0, 0, 1, 0)
	# polish: this frame's x points toward -b. A gap in the curtain leads beside the stage.
	var opening := -ArenaEntry.AISLE
	K.box(f, Vector3(-half, 0.0, -0.08), Vector3(opening - ArenaEntry.HALF, ROOF - 0.5, 0.0), C_CURTAIN, 1.0, 0.0, true)
	K.box(f, Vector3(opening + ArenaEntry.HALF, 0.0, -0.08), Vector3(half, ROOF - 0.5, 0.0), C_CURTAIN, 1.0, 0.0, true)
	K.box(f, Vector3(opening - ArenaEntry.HALF, ArenaEntry.HEIGHT, -0.08), Vector3(opening + ArenaEntry.HALF, ROOF - 0.5, 0.0), C_CURTAIN)
	var x := -half + 0.6
	while x < half:                                  # folds
		if absf(x - opening) > ArenaEntry.HALF + 0.12:
			K.box(f, Vector3(x - 0.12, 0.0, 0.0), Vector3(x + 0.12, ROOF - 0.5, 0.08), 0x16301f)
		x += 1.6


## Open black roof trusses across the bowl with two catwalks along it (WC-1): kit boxes, no meshes.
func _roof() -> void:
	var y0 := ROOF - 2.6
	var y1 := ROOF - 0.3
	var bmax: float = poly[1].y * -1.0 - 3.0
	var a := -36.0
	while a <= 36.0:
		var f := F(a, 0, 0, 0, 1)
		K.box(f, Vector3(-0.15, y0, -bmax), Vector3(0.15, y0 + 0.25, bmax), C_TRUSS)
		K.box(f, Vector3(-0.15, y1 - 0.25, -bmax), Vector3(0.15, y1, bmax), C_TRUSS)
		var b := -bmax
		while b <= bmax:
			K.box(f, Vector3(-0.08, y0 + 0.25, b - 0.08), Vector3(0.08, y1 - 0.25, b + 0.08), C_TRUSS)
			b += 4.5
		a += 9.0
	for cb in [-7.0, 7.0]:
		var f := F(0, 0, cb, 1, 0)
		K.box(f, Vector3(-0.45, y0 - 0.45, -36.0), Vector3(0.45, y0 - 0.38, 36.0), 0x3a3c40)
		for s in [-0.45, 0.45]:
			K.box(f, Vector3(s - 0.02, y0 - 0.38, -36.0), Vector3(s + 0.02, y0 + 0.6, 36.0), C_TRUSS)


func _banners() -> void:
	var texts := [["Congratulations, Graduates", -1], ["Class of 2026", 1]]
	for tb in texts:
		var side: float = tb[1]
		var b := side * (FLOOR_B + 1.5 + 2.0 * ROWS * STEP_D + RING + 1.2)
		var f := F(4.0, 0, b, 0, -side)
		K.box(f, Vector3(-14, 11.0, -0.1), Vector3(14, 14.0, 0.0), C_GREEN)
		for cx in [-13.0, 0.0, 13.0]:                # on cables from the roof
			K.box(f, Vector3(cx - 0.01, 14.0, -0.06), Vector3(cx + 0.01, ROOF, -0.04), 0x2a2a2c)
		K.text(f, Vector3(0, 12.2, 0.02), tb[0], 1.1, Color(1, 1, 1))


## No centre-hung board (WC-2: the arena "lacks a center court videoboard"): scoreboards in the upper NE and SE
## corners facing the floor (behind the families: the east end, opposite the stage). Plain text only.
var _board_at := Vector3.ZERO
func _board() -> void:
	var A: float = poly[3].x
	var B: float = poly[5].y
	var c: float = A - poly[4].x
	for s in [-1.0, 1.0]:                            # s -1: north (NE corner), +1: south (SE corner)
		var p := Vector2(A - c / 2.0, s * (B - c / 2.0)) * 0.84
		var face := -p.normalized()
		var f := F(p.x, 0, p.y, face.x, face.y)
		K.box(f, Vector3(-3.2, 10.0, -0.6), Vector3(3.2, 13.6, 0.0), 0x111214)
		for cx in [-2.6, 2.6]:                       # on cables from the roof
			K.box(f, Vector3(cx - 0.02, 13.6, -0.32), Vector3(cx + 0.02, ROOF, -0.28), 0x2a2a2c)
		K.panel(f, -2.9, 10.3, 2.9, 13.3, 0.01, 0x0a1a14, 1.0, 0.6)
		K.text(f, Vector3(0, 12.4, 0.03), "Commencement", 0.5, Color(1, 1, 1))
		K.text(f, Vector3(0, 11.3, 0.03), "Fall 2026", 0.45, Color(0.8, 1.0, 0.85))
		if s < 0.0:
			_board_at = W3(p.x, 11.8, p.y)


func _save() -> Dictionary:
	var root := Node3D.new()
	root.name = ID
	root.visible = false
	K.attach(root)
	var wp := WP(poly)
	var zone_text := "Wolstein Center arena, set for commencement (Fall Commencement here on 12 Dec 2026: Cleveland 19, 14 Aug 2026). The building and its use for CSU's ceremonies: verified (CSU commencement page, viewed 4 Dec 2026). From photos (research/interiors-photos-2026-12-04.md WC-1, a May 2023 commencement on Google Maps; WC-2, Stadium Journey, 2021-24): dark slate-green seats in two separated tiers, a maple court with green lanes, no centre-hung board (scoreboards in the upper NE and SE corners), open black roof trusses with catwalks, a white fascia round the floor. The ceremony set from CSU's own photos of the 13 Dec 2025 commencement (Flickr, WC-5..WC-8): the stage across the WEST end in front of the dark green curtain (floor to roof), about 1.2 m high with a black skirt, stair units at both ends, a back row of chairs, green banners on poles, flags, oak lecterns, poinsettias along the front, an LED screen with teal side panels hung above; graduates in rows on a dark grey floor covering facing it, families in the tiers on the other three sides. Still approximate: the bowl's shape and size (no floor plan), the row counts, the compass end (worked out from the curtain and the NE/SE scoreboards, not a seating chart), banner, flag and screen text (plain, no logos or seals)."
	root.set_meta("zones", [{"poly": wp, "y0": -0.5, "y1": ROOF + 1.0, "text": zone_text, "open": false}, event_entry.zone]) # polish
	root.set_meta("entrances", [event_entry.entrance]) # polish
	root.set_meta("doors", [])
	root.set_meta("rooms", [{"num": "WC Arena", "name": "Wolstein Center arena", "building": "WC", "poly": wp, "y0": -0.5, "y1": ROOF, "seats": grad_seats.size() + crowd_seats.size(), "kind": "arena"}])
	var a0: float = STAGE[0]                         # the stage's front edge (it faces +a, east)
	var h: float = STAGE[4]
	var v3 := func(p: Vector3) -> Array:
		return [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]
	root.set_meta("graduation", {
		"frame": {"o": [O.x, O.y], "u": [-U.x, -U.y], "v": [-V.x, -V.y]},      # u: towards the stage (west)
		"spawn": v3.call(W3(22.5, 0.1, 0.0)),
		"exit": v3.call(W3(-66.0, 0.3, 0.0)),
		"stage": [v3.call(W3(a0 + 3.0, 0.1, -9.0)), v3.call(W3(a0 - 0.6, h + 0.05, -9.0)), v3.call(W3(a0 - 1.2, h + 0.05, 0.0)),
			v3.call(W3(a0 - 0.6, h + 0.05, 9.0)), v3.call(W3(a0 + 3.0, 0.1, 9.0))],
		"podium": v3.call(W3(a0 - 2.0, h, 0.0)),
		"board": v3.call(_board_at),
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
