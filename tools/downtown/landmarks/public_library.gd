extends RefCounted
## Cleveland Public Library, Main Library (1925, white marble Beaux-Arts block, 325 Superior Avenue) and its Louis
## Stokes Wing (1997, a dark glass oval tower rising out of rough marble corner blocks, 525 Superior Avenue), either
## side of the Eastman Reading Garden (the garden itself is drawn by the map). Sources and photo list:
## research/downtown-2026-12-04-public_library.md
##
## Verified (Commons photos named in the research file): Main Library: square block, rusticated base with a row of
##   arched windows, two-storey colonnade of ten columns between corner pavilions on the Superior and Rockwell (Mall)
##   fronts, flat pilasters on the east and west sides, deep entablature with the carved name on the Superior
##   frieze, parapet, green copper hipped roof around a central court, centre door up a flight of steps.
##   Stokes Wing: oval drum of dark bronze glass with a bronze band at every floor, lattice bays at the top floor and
##   mid-height, four rough-marble corner blocks, a tall stone slab on the East 6th side with a glass strip, a low
##   stone base on Rockwell, a stone entrance portal on Superior with the two names, round plant rooms on the roof.
##   Heights: Main Library 34.7 m (OpenStreetMap), Stokes Wing 163 ft = 49.7 m (Wikipedia).
## Approximate: every storey height (scaled from the photos), column and window sizes, the oval's axes (fitted to the
##   OSM rectangle), heights of the corner blocks (30 m), east slab (44.5 m) and Rockwell base (13.5 m), where the
##   lattice bays sit round the drum, roof court and plant, the steps' rise, all colours (judged by eye).
## No reference: the garden (west) foot of the drum, the Stokes roof beyond what one aerial shows; carving, statues,
##   lamps and balusters are left out (plain massing only).
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const REPLACES := [387414100, 333522117]

# Local frame of both buildings: origin at the Main Library's north-west corner (Rockwell and East 3rd), `a` runs
# east along Superior Avenue, `b` runs south from Rockwell towards Superior.
const O := Vector2(-1426.6, 139.7)
const U := Vector2(0.8336, -0.5520)
const V := Vector2(0.5520, 0.8336)
const YAW := 0.5848

const W := 62.5            # Main Library, along Superior
const D := 58.2            # Rockwell to Superior
const PAV := 7.2           # corner pavilion
const Y_BASE := 11.8       # top of the rusticated base (the colonnade's floor)
const Y_COL0 := 12.5
const Y_COL1 := 26.4       # underside of the entablature
const Y_ENT := 30.3        # top of the cornice
const Y_PAR := 33.0        # top of the parapet

const MARBLE := 0xd6d3c9
const MARBLE_B := 0xc9c6bc
const MARBLE_S := 0xb9b6ad
const MARBLE_W := 0xc2bfb5      # the wall behind the columns, a shade darker so they stand out
const COPPER := 0x86b8a6
const DARK := 0x1b2026
const ROOF := 0x74767a

const SA0 := 91.2          # Stokes Wing: west face (garden), east face (East 6th), north (Rockwell), south (Superior)
const SA1 := 129.8
const SB0 := -0.5
const SB1 := 58.6
const S_STONE := 0xb7b7b1
const S_SMOOTH := 0xd0d0ca
const S_GLASS := 0x2e2c2a
const S_BRONZE := 0x6b5b4d
const S_LATTICE := 0x927d69

var B := Basis(Vector3.UP, YAW)


func p2(a: float, b: float) -> Vector2:
	return O + U * a + V * b


func p3(a: float, b: float, y: float) -> Vector3:
	var q := p2(a, b)
	return Vector3(q.x, y, q.y)


func ring(a0: float, b0: float, a1: float, b1: float) -> PackedVector2Array:
	return PackedVector2Array([p2(a0, b0), p2(a1, b0), p2(a1, b1), p2(a0, b1)])


func box(k, a0: float, a1: float, b0: float, b1: float, y0: float, y1: float, colour: int, glow := 0.0) -> void:
	k.add_box(p3((a0 + a1) * 0.5, (b0 + b1) * 0.5, (y0 + y1) * 0.5), Vector3(absf(a1 - a0) * 0.5, (y1 - y0) * 0.5, absf(b1 - b0) * 0.5), colour, B, glow)


## One flat wall from local (a0, b0) to (a1, b1), facing local direction (na, nb).
func face(lm: LM, a0: float, b0: float, a1: float, b1: float, na: float, nb: float, y0: float, y1: float, fam: String, colour: int, opts: Dictionary) -> void:
	var pa := p2(a0, b0)
	var pb := p2(a1, b1)
	var d := pb - pa
	var out := U * na + V * nb
	opts["open"] = true
	if Vector2(d.y, -d.x).dot(out) > 0.0:
		lm.wall(PackedVector2Array([pa, pb]), y0, y1, fam, colour, opts)
	else:
		lm.wall(PackedVector2Array([pb, pa]), y0, y1, fam, colour, opts)


## A dark round-headed opening on a wall: centre (a, b) on the wall, the wall runs along local (ta, tb) and faces
## (na, nb). Sill, springing height, half width.
func arch(lm: LM, a: float, b: float, ta: float, tb: float, na: float, nb: float, sill: float, spring: float, r: float, colour: int, glow := 0.0) -> void:
	var a0 := a + na * 0.07
	var b0 := b + nb * 0.07
	var q := p2(na, nb) - O
	var nrm := Vector3(q.x, 0.0, q.y)
	lm.prop.add_quad(p3(a0 - ta * r, b0 - tb * r, sill), p3(a0 + ta * r, b0 + tb * r, sill), p3(a0 + ta * r, b0 + tb * r, spring), p3(a0 - ta * r, b0 - tb * r, spring), colour, glow, 1.0, nrm)
	var n := 6
	for i in n:
		var t0 := PI * i / n
		var t1 := PI * (i + 1) / n
		lm.prop.add_tri(p3(a0, b0, spring), p3(a0 + ta * r * cos(t0), b0 + tb * r * cos(t0), spring + r * sin(t0)),
			p3(a0 + ta * r * cos(t1), b0 + tb * r * cos(t1), spring + r * sin(t1)), colour, glow, 1.0, nrm)


## A projecting course right round a rectangle (a0..a1, b0..b1): `out` metres proud, from y0 to y1.
func course(lm: LM, a0: float, a1: float, b0: float, b1: float, out: float, y0: float, y1: float, colour: int) -> void:
	box(lm.prop, a0 - out, a1 + out, b0 - out, b0 + 0.3, y0, y1, colour)
	box(lm.prop, a0 - out, a1 + out, b1 - 0.3, b1 + out, y0, y1, colour)
	box(lm.prop, a0 - out, a0 + 0.3, b0, b1, y0, y1, colour)
	box(lm.prop, a1 - 0.3, a1 + out, b0, b1, y0, y1, colour)


func build(lm: LM) -> void:
	_main(lm)
	_stokes(lm)


func _main(lm: LM) -> void:
	lm.label = 2
	# Rusticated base: blank stone (the arched openings are added below), its top is the colonnade's floor.
	lm.wall(ring(0, 0, W, D), 0.0, Y_BASE, "limestone", MARBLE_B, {"glass": 0.0, "parapet": false, "roof": MARBLE_S})
	course(lm, 0, W, 0, D, 0.25, 1.9, 2.3, MARBLE_S)                      # water table
	for k in 7:                                                            # rustication joints
		course(lm, 0, W, 0, D, 0.03, 3.4 + k * 1.2, 3.48 + k * 1.2, 0xa9a69d)
	course(lm, 0, W, 0, D, 0.35, Y_BASE - 0.55, Y_BASE + 0.1, MARBLE)      # balcony course under the columns

	# Corner pavilions, two windows high.
	for c in [[0.0, 0.0], [W - PAV, 0.0], [0.0, D - PAV], [W - PAV, D - PAV]]:
		lm.wall(ring(c[0], c[1], c[0] + PAV, c[1] + PAV), Y_BASE, Y_COL1, "limestone", MARBLE, {"floor_h": 7.3, "bay": PAV, "glass": 0.27, "parapet": false, "roof": -1})

	# The walls behind the columns: a low window, a spandrel panel, then a tall window in every bay.
	var bay_ns := (W - 2.0 * PAV) / 9.0
	var bay_ew := (D - 2.0 * PAV) / 8.0
	var lo := {"floor_h": 6.6, "glass": 0.5, "parapet": false}
	var hi := {"floor_h": 15.0, "glass": 0.5, "parapet": false}
	for s in [[D - 1.1, 1.0], [1.1, -1.0]]:                               # Superior front, Rockwell (Mall) front
		var b: float = s[0]
		var nb: float = s[1]
		var o := lo.duplicate(); o["bay"] = bay_ns
		face(lm, PAV, b + nb * 0.15, W - PAV, b + nb * 0.15, 0, nb, Y_BASE - 1.9, Y_BASE + 4.7, "limestone", MARBLE_W, o)
		o = hi.duplicate(); o["bay"] = bay_ns
		face(lm, PAV, b, W - PAV, b, 0, nb, Y_BASE + 1.7, Y_BASE + 16.7, "limestone", MARBLE_W, o)
		box(lm.prop, PAV, W - PAV, b, b + nb * 0.15, Y_BASE + 4.5, Y_BASE + 4.7, MARBLE)
	for s in [[0.5, -1.0], [W - 0.5, 1.0]]:                               # East 3rd side, garden side
		var a: float = s[0]
		var na: float = s[1]
		var o := lo.duplicate(); o["bay"] = bay_ew
		face(lm, a + na * 0.15, PAV, a + na * 0.15, D - PAV, na, 0, Y_BASE - 1.9, Y_BASE + 4.7, "limestone", MARBLE_W, o)
		o = hi.duplicate(); o["bay"] = bay_ew
		face(lm, a, PAV, a, D - PAV, na, 0, Y_BASE + 1.7, Y_BASE + 16.7, "limestone", MARBLE_W, o)
		box(lm.prop, a, a + na * 0.15, PAV, D - PAV, Y_BASE + 4.5, Y_BASE + 4.7, MARBLE)
		for j in range(1, 8):                                              # flat pilasters
			var b := PAV + j * bay_ew
			box(lm.prop, minf(a, a + na * 0.5), maxf(a, a + na * 0.5), b - 0.6, b + 0.6, Y_BASE, Y_COL1, MARBLE)

	# Ten columns on each long front, standing on the balcony course.
	var col_step := (W - 2.0 * PAV - 1.5) / 9.0
	for b in [D - 0.5, 0.5]:
		for i in 10:
			var a := PAV + 0.75 + i * col_step
			box(lm.prop, a - 0.8, a + 0.8, b - 0.8, b + 0.8, Y_BASE, Y_COL0, MARBLE)
			lm.prop.add_cyl(p3(a, b, Y_COL0), p3(a, b, Y_COL1 - 1.2), 0.64, 0.55, MARBLE, 10, 0.0, 0.0, false)
			box(lm.prop, a - 0.78, a + 0.78, b - 0.78, b + 0.78, Y_COL1 - 1.2, Y_COL1, MARBLE)
		var nb := 1.0 if b > 1.0 else -1.0
		box(lm.prop, PAV, W - PAV, b + nb * 0.25, b + nb * 0.5, Y_BASE, Y_BASE + 0.95, MARBLE_B)   # balustrade

	# Entablature, cornice and parapet.
	lm.wall(ring(0, 0, W, D), Y_COL1, Y_ENT - 0.7, "limestone", MARBLE, {"glass": 0.0, "parapet": false, "floor": true, "roof": -1})
	course(lm, 0, W, 0, D, 0.15, Y_COL1 + 1.2, Y_COL1 + 1.45, MARBLE)     # architrave line
	box(lm.prop, -0.85, W + 0.85, -0.85, D + 0.85, Y_ENT - 0.7, Y_ENT, MARBLE)
	box(lm.prop, -0.45, W + 0.45, -0.45, D + 0.45, Y_ENT - 1.15, Y_ENT - 0.7, MARBLE_B)
	lm.wall(ring(0.5, 0.5, W - 0.5, D - 0.5), Y_ENT, Y_PAR, "limestone", MARBLE, {"glass": 0.0, "roof": ROOF})
	for c in [[0.0, 0.0], [W - PAV, 0.0], [0.0, D - PAV], [W - PAV, D - PAV]]:     # the pavilions' carved crests
		var a0: float = c[0]
		var b0: float = c[1]
		var ob := b0 if b0 < 1.0 else b0 + PAV - 1.0
		var oa := a0 if a0 < 1.0 else a0 + PAV - 1.0
		box(lm.prop, a0 + 1.7, a0 + PAV - 1.7, ob + 0.1, ob + 0.9, Y_PAR, 34.7, MARBLE)
		box(lm.prop, oa + 0.1, oa + 0.9, b0 + 1.7, b0 + PAV - 1.7, Y_PAR, 34.7, MARBLE)

	# Copper roof: a hipped ring round the central court.
	lm.label = 1
	var r0 := [3.0, Y_PAR - 0.6]
	var r1 := [10.0, Y_PAR + 3.6]
	var r2 := [13.5, Y_PAR + 3.6]
	var r3 := [15.5, Y_PAR + 1.2]
	for seg in [[r0, r1], [r1, r2], [r2, r3]]:
		var i0: float = seg[0][0]
		var y0: float = seg[0][1]
		var i1: float = seg[1][0]
		var y1: float = seg[1][1]
		var q0 := [p3(i0, i0, y0), p3(W - i0, i0, y0), p3(W - i0, D - i0, y0), p3(i0, D - i0, y0)]
		var q1 := [p3(i1, i1, y1), p3(W - i1, i1, y1), p3(W - i1, D - i1, y1), p3(i1, D - i1, y1)]
		for k in 4:
			lm.prop.add_quad(q0[k], q0[(k + 1) % 4], q1[(k + 1) % 4], q1[k], COPPER, 0.0, 0.0, Vector3.UP)
	lm.prop.add_quad(p3(15.5, 15.5, Y_PAR + 1.2), p3(W - 15.5, 15.5, Y_PAR + 1.2), p3(W - 15.5, D - 15.5, Y_PAR + 1.2), p3(15.5, D - 15.5, Y_PAR + 1.2), ROOF, 0.0, 0.0, Vector3.UP)
	box(lm.glass, 22.0, W - 22.0, 20.0, D - 20.0, Y_PAR + 1.2, Y_PAR + 2.6, 0x9fb7c4)             # court skylight
	lm.prop.add_cyl(p3(W * 0.5, D - 4.0, Y_PAR), p3(W * 0.5, D - 4.0, Y_PAR + 11.0), 0.09, 0.05, 0x8a8a86, 6)

	# Openings of the base. Rockwell front and both sides: an arched window per bay and one in each pavilion.
	lm.label = 2
	var sill := 4.3
	var spring := 7.7
	for i in 9:
		var a := PAV + (i + 0.5) * bay_ns
		arch(lm, a, 0.0, 1, 0, 0, -1, sill, spring, 1.5, DARK, 0.35 if i % 3 == 1 else 0.0)
		if i < 3 or i > 5:
			arch(lm, a, D, 1, 0, 0, 1, sill, spring, 1.5, DARK, 0.35 if i % 4 == 1 else 0.0)
	for i in 8:
		var b := PAV + (i + 0.5) * bay_ew
		arch(lm, 0.0, b, 0, 1, -1, 0, sill, spring, 1.5, DARK, 0.35 if i % 3 == 2 else 0.0)
		arch(lm, W, b, 0, 1, 1, 0, sill, spring, 1.5, DARK)
	for t in [PAV * 0.5, W - PAV * 0.5]:
		arch(lm, t, 0.0, 1, 0, 0, -1, sill, spring, 1.5, DARK)
		arch(lm, t, D, 1, 0, 0, 1, sill, spring, 1.5, DARK)
	for t in [PAV * 0.5, D - PAV * 0.5]:
		arch(lm, 0.0, t, 0, 1, -1, 0, sill, spring, 1.5, DARK)
		arch(lm, W, t, 0, 1, 1, 0, sill, spring, 1.5, DARK)

	# Superior Avenue entrance: steps up to a tall arched doorway between two small framed windows.
	var mid := W * 0.5
	box(lm.prop, mid - 2.6, mid + 2.6, D, D + 0.45, 2.2, 10.2, MARBLE)                            # door surround
	arch(lm, mid, D + 0.45, 1, 0, 0, 1, 2.2, 7.4, 1.75, DARK)
	box(lm.prop, mid - 1.6, mid + 1.6, D + 0.4, D + 0.56, 2.2, 5.0, 0x4a3f33)                     # bronze doors, shut
	for s in [-1.0, 1.0]:
		var a: float = mid + s * bay_ns
		box(lm.prop, a - 1.5, a + 1.5, D, D + 0.4, 3.4, 9.4, MARBLE)
		box(lm.prop, a - 0.8, a + 0.8, D + 0.38, D + 0.46, 4.9, 7.6, DARK)
		box(lm.prop, a - 1.8, a + 1.8, D, D + 3.4, 0.0, 2.9, MARBLE_B)                             # stair cheek blocks
		if s < 0.0:
			box(lm.prop, 0.0, a - 1.8, D + 2.0, D + 2.4, 0.0, 1.15, MARBLE_B)                       # areaway balustrade
		else:
			box(lm.prop, a + 1.8, W, D + 2.0, D + 2.4, 0.0, 1.15, MARBLE_B)
	var sa0 := mid - bay_ns + 1.8
	var sa1 := mid + bay_ns - 1.8
	box(lm.prop, sa0, sa1, D, D + 2.4, 0.0, 2.2, MARBLE_S)
	box(lm.prop, sa0, sa1, D + 2.4, D + 4.2, 0.0, 1.47, MARBLE_S)
	box(lm.prop, sa0, sa1, D + 4.2, D + 6.0, 0.0, 0.73, MARBLE_S)
	lm.sign("THE CLEVELAND PUBLIC LIBRARY", p3(mid, D + 0.06, Y_COL1 + 2.25), YAW, 1.05, Color("#8f8c83"))


func _oval(ca: float, cb: float, ra: float, rb: float, sides: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in sides:
		var t := TAU * i / sides
		out.append(p2(ca + ra * cos(t), cb + rb * sin(t)))
	return out


func _stokes(lm: LM) -> void:
	var ca := (SA0 + SA1) * 0.5 - 0.9
	var cb := (SB0 + SB1) * 0.5
	var ra := 18.0
	var rb := 28.3
	var top := 49.7
	var fh := top / 10.0

	# The oval drum: dark bronze glass, a bronze band at every floor.
	lm.label = 2
	lm.wall(_oval(ca, cb, ra, rb, 44), 0.0, top, "curtain", S_GLASS, {"floor_h": fh, "bay": 1.8, "glass": 0.94, "parapet": false, "roof": ROOF})
	for k in range(1, 11):
		var y := k * fh
		var y0 := y - 0.55 if k == 10 else y - 0.17
		var y1 := y + 0.15 if k == 10 else y + 0.17
		lm.wall(_oval(ca, cb, ra + 0.22, rb + 0.22, 44), y0, y1, "shed", S_BRONZE, {"roof": ROOF if k == 10 else -1, "solid": false, "parapet": false})

	# Lattice bays on the drum: round the top floor, and tall strips at mid-height on the two ends.
	lm.label = 1
	var bays := []
	for d in [-44.0, -22.0, 0.0, 22.0, 44.0]:
		bays.append([90.0 + d, fh * 9.0 + 0.5, fh * 10.0 - 0.9, 1.7])
		bays.append([270.0 + d, fh * 9.0 + 0.5, fh * 10.0 - 0.9, 1.7])
	for d in [-24.0, 0.0, 24.0]:
		bays.append([180.0 + d, fh * 9.0 + 0.5, fh * 10.0 - 0.9, 1.7])
	for d in [-21.0, 0.0, 21.0]:
		bays.append([90.0 + d, fh * 3.0 + 0.4, fh * 6.0 - 0.4, 1.5])
		bays.append([270.0 + d, fh * 3.0 + 0.4, fh * 6.0 - 0.4, 1.5])
	for d in [-30.0, 30.0]:
		bays.append([180.0 + d, fh * 3.0 + 0.4, fh * 6.0 - 0.4, 1.5])
	for bb in bays:
		var t := deg_to_rad(bb[0])
		var nw := (U * (cos(t) / ra) + V * (sin(t) / rb)).normalized()
		var z := Vector3(nw.x, 0.0, nw.y)
		var x := Vector3.UP.cross(z)
		var basis := Basis(x, Vector3.UP, z)
		var y0: float = bb[1]
		var y1: float = bb[2]
		var hw: float = bb[3]
		var c := p3(ca + ra * cos(t), cb + rb * sin(t), (y0 + y1) * 0.5) + z * 0.3
		for i in 5:                                                        # an open bronze grid over the glass
			lm.prop.add_box(c + x * (hw * (i - 2) / 2.0), Vector3(0.09, (y1 - y0) * 0.5, 0.2), S_LATTICE, basis)
		var n := int(round((y1 - y0) / 1.65))
		for j in n + 1:
			lm.prop.add_box(c + Vector3.UP * ((y1 - y0) * (float(j) / n - 0.5)), Vector3(hw, 0.08, 0.2), S_LATTICE, basis)

	# Rough marble corner blocks, one window wide, with a smooth blank top.
	lm.label = 2
	for c in [[SA0, SB0], [SA1 - 10.0, SB0], [SA0, SB1 - 10.0], [SA1 - 10.0, SB1 - 10.0]]:
		var r := ring(c[0], c[1], c[0] + 10.0, c[1] + 10.0)
		lm.wall(r, 0.0, 25.8, "tanBrick", S_STONE, {"floor_h": 4.3, "bay": 10.0, "glass": 0.2, "parapet": false, "roof": -1})
		lm.wall(r, 25.8, 30.0, "limestone", S_SMOOTH, {"glass": 0.0, "roof": ROOF})

	# The tall slab on East 6th Street, with its strip of glass.
	lm.label = 1
	lm.wall(ring(SA1 - 7.2, SB0 + 10.0, SA1 - 0.7, SB1 - 10.0), 0.0, 44.5, "tanBrick", S_STONE, {"floor_h": 4.45, "bay": 4.9, "glass": 0.3, "roof": ROOF})
	box(lm.prop, SA1 - 0.72, SA1 - 0.6, cb - 2.4, cb + 2.4, 17.8, 40.0, 0x2a2d30)
	box(lm.prop, SA1 - 0.9, SA1 - 0.5, SB0 + 10.0, SB1 - 10.0, 13.0, 14.2, S_SMOOTH)

	# Rockwell side: a three-storey stone base between the corner blocks.
	lm.wall(ring(SA0 + 10.0, SB0 + 1.5, SA1 - 10.0, SB0 + 10.0), 0.0, 13.5, "tanBrick", S_STONE, {"floor_h": 4.5, "bay": 3.1, "glass": 0.4, "roof": ROOF})
	box(lm.prop, SA0 + 10.0, SA1 - 10.0, SB0 + 1.3, SB0 + 1.6, 12.3, 13.5, S_SMOOTH)

	# Superior Avenue: the stone entrance portal standing in front of the drum.
	lm.label = 2
	lm.wall(ring(ca - 7.0, SB1 - 4.5, ca + 7.0, SB1), 0.0, 9.6, "limestone", S_SMOOTH, {"glass": 0.0, "roof": ROOF})
	box(lm.prop, ca - 4.3, ca + 4.3, SB1 - 0.02, SB1 + 0.06, 0.0, 4.3, 0x23272a)                  # doors in shadow, shut
	box(lm.prop, ca - 5.2, ca + 5.2, SB1, SB1 + 0.35, 4.3, 7.3, 0xb1b1ab)                         # name panel
	lm.sign("LOUIS STOKES WING", p3(ca, SB1 + 0.1, 3.75), YAW, 0.34, Color("#c9c6bd"))
	lm.sign("CLEVELAND PUBLIC LIBRARY", p3(ca, SB1 + 0.4, 5.8), YAW, 0.62, Color("#8a8882"))

	# Roof plant: two round housings (seen in one aerial).
	lm.label = 1
	lm.prop.add_cyl(p3(ca, cb + 4.0, top), p3(ca, cb + 4.0, top + 3.6), 6.0, 6.0, 0x8d8983, 14)
	lm.prop.add_cyl(p3(ca, cb - 11.0, top), p3(ca, cb - 11.0, top + 2.6), 3.6, 3.6, 0x8d8983, 12)
	lm.prop.add_cyl(p3(ca - 3.0, cb + 16.0, top), p3(ca - 3.0, cb + 16.0, top + 9.0), 0.08, 0.05, 0x8a8a86, 6)
