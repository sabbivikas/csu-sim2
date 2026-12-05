extends RefCounted
## Cuyahoga County Soldiers' and Sailors' Monument (Levi Scofield, 1894), south-east quadrant of Public Square,
## Cleveland. Sources: research/downtown-2026-12-04-soldiers_sailors.md
## Verified (photos named in the research file): a raised sandstone esplanade, 30 m square, with a quarter-round
##   flight of steps at each corner between walled bastions; a square memorial building of rock-faced grey
##   granite with sandstone trim, round arches with blue stained glass (three on the north side with the door in
##   the middle, four on the east and west sides), a frieze of round badges, an arched panel with the name and
##   an eagle over the entrance side, corner posts with flagpoles; four bronze groups on big pedestals in the
##   MIDDLE of each side (Infantry north, Artillery east, Cavalry west, Navy south), not at the corners; a
##   sandstone drum carrying a polished dark granite shaft with dark bronze bands, a bronze capital and dome,
##   and the standing figure with a shield; clustered globe lamps on the bastion piers.
## Approximate: every dimension. Anchors: OpenStreetMap's esplanade outline, its pedestal positions, 1.75 m
##   esplanade height and 38 m to the top; the rest is scaled from photos. The shaft carries five bands here (the
##   real one has six name bands). The bronze groups, the eagles and the figure on top are plain massing with no
##   likeness. The south side's door, sign and eagle are assumed to mirror the north side (no photo of the south
##   side from the front was found). The low dark roof is read from two aerial photos only.
## No reference: the esplanade paving colour; the inner face of the parapet.
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const REPLACES := [430783849, 1078054875, 1078274608, 1078274609, 1078274610, 1078274611]

const C := Vector2(-1478.0, 330.0)     # the column's axis
const YAW := 0.578                      # the square's street grid: 33.1 degrees
const STONE := 0xdcc08a                 # the yellow-tan sandstone
const STONE_D := 0xc3a872
const GRAN := 0x8e9195                  # rock-faced bluish-grey granite walls
const BRONZE := 0x2b302d
const SHAFT := 0x3b3f45                 # polished dark granite
const BAND := 0x1d2021
const TERR := 1.75                      # esplanade level
const PAR := 2.65                       # top of its parapet

var U := Vector2(cos(YAW), -sin(YAW))   # "east" along the grid
var V := Vector2(sin(YAW), cos(YAW))    # "south" along the grid
var lm: LM


func w2(u: float, v: float) -> Vector2:
	return C + U * u + V * v


func w3(u: float, y: float, v: float) -> Vector3:
	var p := w2(u, v)
	return Vector3(p.x, y, p.y)


## The four sides: outward direction (du, dv) and the tangent (clockwise seen from above is not needed).
const SIDES := [[0.0, -1.0, "n"], [1.0, 0.0, "e"], [0.0, 1.0, "s"], [-1.0, 0.0, "w"]]


## A point d metres out from the axis on a side, s metres along it.
func side3(side: Array, d: float, s: float, y: float) -> Vector3:
	return w3(side[0] * d - side[1] * s, y, side[1] * d + side[0] * s)


## A box on a side: centred d out and s along, `hd` half depth (outwards), `hs` half width (along), y0..y1.
func sbox(kit, side: Array, d: float, s: float, y0: float, y1: float, hd: float, hs: float, colour: int, glow := 0.0) -> void:
	var out := Vector3(U.x * side[0] + V.x * side[1], 0, U.y * side[0] + V.y * side[1])
	var along := Vector3(-U.x * side[1] + V.x * side[0], 0, -U.y * side[1] + V.y * side[0])
	kit.add_box(side3(side, d, s, (y0 + y1) * 0.5), Vector3(hd, (y1 - y0) * 0.5, hs), colour, Basis(out, Vector3.UP, along), glow)


## A box in the grid frame turned by `ang` (radians, 0 = long side along U).
func gbox(kit, u: float, v: float, y0: float, y1: float, ha: float, hb: float, colour: int, ang := 0.0) -> void:
	var a := U * cos(ang) + V * sin(ang)
	var b := -U * sin(ang) + V * cos(ang)
	kit.add_box(w3(u, (y0 + y1) * 0.5, v), Vector3(ha, (y1 - y0) * 0.5, hb), colour,
		Basis(Vector3(a.x, 0, a.y), Vector3.UP, Vector3(b.x, 0, b.y)))


func sq(half: float) -> PackedVector2Array:
	return PackedVector2Array([w2(-half, -half), w2(half, -half), w2(half, half), w2(-half, half)])


func build(l: LM) -> void:
	lm = l
	lm.label = 1
	_esplanade()
	_building()
	_column()
	for i in 4:
		_group(SIDES[i], i)
	_lamps()


# --- the esplanade: 30 m square; each side is a walled bastion, each corner a quarter-round flight of steps ------

const STEPS := 9          # treads below the esplanade level (10 risers of 17.5 cm)
const TREAD := 0.3
const BAST := 6.7         # half length of a side's bastion; the steps turn about the point (BAST, BAST)
const R_TOP := 5.6        # radius of the head of a flight
const SEG := 8            # facets in a quarter turn


func _corner(k: int, p: Vector2) -> Vector2:      # turn a (u, v) point of the south-east corner by k quarter turns
	for i in k:
		p = Vector2(-p.y, p.x)
	return p


func _arc(k: int, r: float, j: int) -> Vector2:   # facet point j of corner k's arc of radius r
	var ang := (k + float(j) / SEG) * PI * 0.5
	var c := _corner(k, Vector2(BAST, BAST))
	return c + Vector2(cos(ang), sin(ang)) * r


func _esplanade() -> void:
	var ring := PackedVector2Array()
	for k in 4:
		var q := _corner(k, Vector2(15.0, BAST))
		ring.append(w2(q.x, q.y))
		for j in SEG + 1:
			var a := _arc(k, R_TOP, j)
			ring.append(w2(a.x, a.y))
		q = _corner(k, Vector2(BAST, 15.0))
		ring.append(w2(q.x, q.y))
	lm.wall(ring, 0.0, TERR, "limestone", STONE, {"glass": 0.0, "roof": 0xc49a82, "parapet": false})
	for k in 4:
		for i in STEPS:
			var r0 := R_TOP + (STEPS - i) * TREAD          # this step's nosing
			var r1 := r0 - TREAD
			var y0 := i * 0.175
			var y1 := y0 + 0.175
			for j in SEG:
				var a0 := _arc(k, r0, j)
				var a1 := _arc(k, r0, j + 1)
				var b0 := _arc(k, r1, j)
				var b1 := _arc(k, r1, j + 1)
				lm.prop.add_quad(w3(a0.x, y0, a0.y), w3(a1.x, y0, a1.y), w3(a1.x, y1, a1.y), w3(a0.x, y1, a0.y), 0xb98f78)
				lm.prop.add_quad(w3(a0.x, y1, a0.y), w3(a1.x, y1, a1.y), w3(b1.x, y1, b1.y), w3(b0.x, y1, b0.y), 0xc8a088, 0.0, 0.0, Vector3.UP)
		# a cone under the steps so walking up is smooth (collision only)
		for j in SEG:
			var a0 := _arc(k, R_TOP + STEPS * TREAD + 0.25, j)
			var a1 := _arc(k, R_TOP + STEPS * TREAD + 0.25, j + 1)
			var b0 := _arc(k, R_TOP, j)
			var b1 := _arc(k, R_TOP, j + 1)
			var q0 := w3(a0.x, 0.0, a0.y)
			var q1 := w3(a1.x, 0.0, a1.y)
			var q2 := w3(b1.x, TERR, b1.y)
			var q3 := w3(b0.x, TERR, b0.y)
			lm.collide.append_array([q0, q1, q2, q0, q2, q3])
		# a handrail down the middle of the flight
		var h0 := _arc(k, R_TOP + STEPS * TREAD - 0.2, SEG / 2)
		var h1 := _arc(k, R_TOP - 0.3, SEG / 2)
		lm.prop.add_cyl(w3(h0.x, 0.95, h0.y), w3(h1.x, TERR + 0.95, h1.y), 0.03, 0.03, 0x2a2f33, 5)
		lm.prop.add_cyl(w3(h0.x, 0.0, h0.y), w3(h0.x, 0.95, h0.y), 0.03, 0.03, 0x2a2f33, 5)
		lm.prop.add_cyl(w3(h1.x, TERR, h1.y), w3(h1.x, TERR + 0.95, h1.y), 0.03, 0.03, 0x2a2f33, 5)
	for side in SIDES:
		# the bastion's parapet: the long outer wall, the two returns, a pier at each end; a coping on top
		sbox(lm.prop, side, 14.78, 0.0, TERR, PAR, 0.22, BAST, STONE)
		sbox(lm.prop, side, 14.78, 0.0, PAR, PAR + 0.12, 0.3, BAST + 0.08, STONE_D)
		for e in [-1.0, 1.0]:
			sbox(lm.prop, side, 13.65, e * (BAST - 0.22), TERR, PAR, 1.35, 0.22, STONE)
			sbox(lm.prop, side, 13.65, e * (BAST - 0.22), PAR, PAR + 0.12, 1.4, 0.3, STONE_D)
			sbox(lm.prop, side, 12.7, e * (BAST - 0.4), TERR, PAR + 0.3, 0.42, 0.42, STONE)
			sbox(lm.prop, side, 14.6, e * (BAST - 0.4), TERR, PAR + 0.3, 0.42, 0.42, STONE)
		# the stepped base courses of the wall below it, and the middle of the wall standing forward
		sbox(lm.prop, side, 15.14, 0.0, 0.0, 0.5, 0.28, BAST + 0.1, STONE_D)
		sbox(lm.prop, side, 15.08, 0.0, 0.5, 1.15, 0.16, BAST + 0.05, STONE)
		sbox(lm.prop, side, 15.2, 0.0, 0.0, PAR, 0.3, 3.7, STONE)
		sbox(lm.prop, side, 15.3, 0.0, 0.0, 0.5, 0.36, 3.85, STONE_D)
		sbox(lm.prop, side, 15.25, 0.0, PAR, PAR + 0.14, 0.36, 3.8, STONE_D)


# --- the memorial building -------------------------------------------------------------------------------------

const BH := 6.6           # half width of the building (scaled from the 2016 aerial photo against the 30 m esplanade)
const SPRING := 4.0       # arches spring here
const ARCH_R := 1.42
const FRIEZE := 5.7
const CORNICE := 6.9
const ATTIC := 7.5


func _building() -> void:
	lm.wall(sq(BH + 0.15), TERR, 2.45, "limestone", STONE, {"glass": 0.0, "roof": -1, "parapet": false})
	lm.wall(sq(BH), 2.45, FRIEZE, "limestone", GRAN, {"glass": 0.0, "roof": -1, "parapet": false, "floor_h": 0.6})
	lm.wall(sq(BH + 0.1), FRIEZE, CORNICE, "limestone", STONE, {"glass": 0.0, "roof": -1, "parapet": false, "floor": true})
	lm.wall(sq(BH + 0.55), CORNICE, ATTIC, "limestone", STONE, {"glass": 0.0, "roof": STONE_D, "floor": true, "parapet": false})
	lm.wall(sq(BH + 0.2), ATTIC, ATTIC + 0.4, "limestone", STONE, {"glass": 0.0, "roof": STONE_D})
	# the low roof: dark panels rising to the foot of the column, crossed by a stone ridge behind each arched panel
	var r0 := BH - 0.1
	var r1 := 2.6
	var top := 9.3
	for k in 4:
		var a := _corner(k, Vector2(r0, -r0))
		var b := _corner(k, Vector2(r0, r0))
		var c := _corner(k, Vector2(r1, r1))
		var d := _corner(k, Vector2(r1, -r1))
		var q0 := w3(a.x, ATTIC + 0.35, a.y)
		var q1 := w3(b.x, ATTIC + 0.35, b.y)
		var q2 := w3(c.x, top, c.y)
		var nrm := (q1 - q0).cross(q2 - q0).normalized()
		lm.prop.add_quad(q0, q1, q2, w3(d.x, top, d.y), 0x596068, 0.0, 0.0, nrm if nrm.y > 0.0 else -nrm)
	for side in SIDES:
		var door: bool = side[2] == "n" or side[2] == "s"
		var bays: Array = [-4.4, 0.0, 4.4] if door else [-4.65, -1.55, 1.55, 4.65]
		for s in bays:
			var is_door: bool = door and s == 0.0
			var rr := ARCH_R + (0.35 if is_door else 0.0)
			var sp := SPRING + (0.25 if is_door else 0.0)
			# the sandstone arch and what fills it
			lm.prop.add_cyl(side3(side, BH - 0.2, s, sp), side3(side, BH + 0.14, s, sp), rr, rr, STONE, 12)
			lm.prop.add_cyl(side3(side, BH, s, sp), side3(side, BH + 0.2, s, sp), rr - 0.45, rr - 0.45, 0x4f7396, 10, 0.0 if is_door else 0.55)
			if is_door:
				sbox(lm.prop, side, BH + 0.07, s, TERR, sp, 0.07, rr, STONE)
				sbox(lm.prop, side, BH + 0.16, s, TERR, sp + 0.05, 0.1, rr - 0.42, 0x2e2c27)
				sbox(lm.prop, side, BH + 0.2, s, TERR, sp - 0.5, 0.1, 0.03, 0x4a463c)
			else:
				sbox(lm.prop, side, BH + 0.13, s, sp - 1.15, sp + 0.02, 0.13, rr, STONE)
				sbox(lm.prop, side, BH + 0.2, s, sp - 1.2, sp - 1.02, 0.22, rr + 0.08, STONE_D)
		# pilasters at the corners
		for e in [-1.0, 1.0]:
			sbox(lm.prop, side, BH + 0.02, e * (BH - 0.3), 2.45, FRIEZE, 0.12, 0.42, STONE)
		# the frieze of round army corps badges
		for s in [-5.4, -4.0, -2.6, 2.6, 4.0, 5.4]:
			lm.prop.add_cyl(side3(side, BH + 0.05, s, 6.3), side3(side, BH + 0.2, s, 6.3), 0.4, 0.4, STONE_D, 10)
		# the arched panel over the side, the stone ridge behind it
		lm.prop.add_cyl(side3(side, BH - 0.6, 0.0, 5.75), side3(side, BH - 0.05, 0.0, 5.75), 3.45, 3.45, STONE, 24)
		lm.prop.add_cyl(side3(side, BH - 0.1, 0.0, 8.35), side3(side, BH + 0.0, 0.0, 8.35), 0.42, 0.42, STONE_D, 8)
		sbox(lm.prop, side, (BH + 2.0) * 0.5, 0.0, ATTIC, 8.75, (BH - 2.0) * 0.5 - 0.2, 1.5, STONE)
		if door:
			var o := side3(side, 1.0, 0.0, 0.0) - side3(side, 0.0, 0.0, 0.0)
			lm.sign("SOLDIERS AND SAILORS MONUMENT", side3(side, BH - 0.03, 0.0, 8.92), atan2(o.x, o.z), 0.17, Color("#4a3f2a"))
			# an eagle with spread wings on a ball at the top of the panel
			lm.prop.add_sphere(side3(side, BH - 0.35, 0.0, 9.4), 0.3, STONE_D, 0.0, 0.0, 6, 4)
			lm.prop.add_sphere(side3(side, BH - 0.35, 0.0, 10.05), 0.4, BRONZE, 0.0, 0.0, 6, 4, Vector3(0.8, 1.0, 0.8))
			for e in [-1.0, 1.0]:
				lm.prop.add_cyl(side3(side, BH - 0.35, e * 0.25, 10.1), side3(side, BH - 0.35, e * 1.35, 10.8), 0.32, 0.1, BRONZE, 4)
	# corner posts and their flagpoles
	for cu in [-1.0, 1.0]:
		for cv in [-1.0, 1.0]:
			var u: float = cu * (BH + 0.15)
			var v: float = cv * (BH + 0.15)
			lm.prop.add_cyl(w3(u, ATTIC, v), w3(u, 8.5, v), 0.5, 0.42, STONE, 8)
			lm.prop.add_cyl(w3(u, 8.5, v), w3(u, 8.65, v), 0.55, 0.55, STONE_D, 8)
			lm.prop.add_cone(w3(u, 8.65, v), w3(u, 9.2, v), 0.42, 0x6f8f80, 8)
			lm.prop.add_cyl(w3(u, 9.1, v), w3(u, 16.0, v), 0.05, 0.035, 0xd9d9d4, 5)
			_flag(w3(u, 15.8, v))


## A national flag as flat stripes with a blue canton, flying towards +U (reference only for its shape).
func _flag(top: Vector3) -> void:
	var fly := Vector3(U.x, 0, U.y)
	var w := 1.9
	var h := 1.05
	for i in 5:
		var y1 := top.y - h * i / 5.0
		var y0 := top.y - h * (i + 1) / 5.0
		var colour := 0xb2333a if i % 2 == 0 else 0xeeeeea
		var x0 := 0.8 if i < 3 else 0.0
		for flip in [false, true]:
			var a := top + fly * x0
			var b := top + fly * w
			var q := [Vector3(a.x, y0, a.z), Vector3(b.x, y0, b.z), Vector3(b.x, y1, b.z), Vector3(a.x, y1, a.z)]
			if flip:
				q.reverse()
			lm.prop.add_quad(q[0], q[1], q[2], q[3], colour)
	for flip in [false, true]:
		var b := top + fly * 0.8
		var q := [Vector3(top.x, top.y - h * 0.6, top.z), Vector3(b.x, top.y - h * 0.6, b.z), Vector3(b.x, top.y, b.z), Vector3(top.x, top.y, top.z)]
		if flip:
			q.reverse()
		lm.prop.add_quad(q[0], q[1], q[2], q[3], 0x2d3e6e)


# --- the column: heights scaled from photos against 38.1 m (125 ft) to the top ----------------------------------

const SHAFT0 := 14.7      # the dark shaft starts
const SHAFT1 := 27.1      # and ends under the capital


func _column() -> void:
	var p := lm.prop
	gbox(p, 0.0, 0.0, 9.0, 10.2, 2.5, 2.5, STONE)
	p.add_cyl(w3(0, 10.2, 0), w3(0, 11.2, 0), 2.25, 1.7, STONE, 16)             # the flared foot
	p.add_cyl(w3(0, 11.2, 0), w3(0, 12.6, 0), 1.68, 1.65, STONE, 16)
	p.add_cyl(w3(0, 12.6, 0), w3(0, 13.4, 0), 1.85, 1.85, STONE_D, 16)          # the fret band
	p.add_cyl(w3(0, 13.4, 0), w3(0, 14.2, 0), 1.55, 1.45, STONE, 16)
	p.add_cyl(w3(0, 14.2, 0), w3(0, SHAFT0, 0), 1.6, 1.25, STONE_D, 16)
	p.add_cyl(w3(0, SHAFT0, 0), w3(0, SHAFT1, 0), 1.08, 0.92, SHAFT, 16, 0.0, 0.0, false)
	for i in 5:                                                                  # bronze bands of battle names
		var y := SHAFT0 + 1.6 + i * 1.8
		var r := 1.08 - 0.16 * (y - SHAFT0) / (SHAFT1 - SHAFT0)
		p.add_cyl(w3(0, y, 0), w3(0, y + 0.42, 0), r + 0.08, r + 0.075, BAND, 16, 0.0, 0.0, false)
	p.add_cyl(w3(0, 24.1, 0), w3(0, SHAFT1, 0), 1.02, 1.0, BAND, 16, 0.0, 0.0, false)    # the ornamented neck
	p.add_cyl(w3(0, SHAFT1, 0), w3(0, 28.5, 0), 1.0, 1.4, BRONZE, 12)                    # the capital's bell
	gbox(p, 0.0, 0.0, 28.5, 29.5, 1.3, 1.3, BRONZE)
	for cu in [-1.0, 1.0]:
		for cv in [-1.0, 1.0]:                                                   # the four scrolls
			p.add_sphere(w3(cu * 1.3, 28.9, cv * 1.3), 0.55, BRONZE, 0.0, 0.0, 6, 4)
	p.add_cyl(w3(0, 29.5, 0), w3(0, 31.0, 0), 1.2, 1.12, BRONZE, 12)
	p.add_cyl(w3(0, 30.2, 0), w3(0, 30.5, 0), 1.3, 1.3, BRONZE, 12)
	p.add_sphere(w3(0, 31.0, 0), 1.12, BRONZE, 0.0, 0.0, 12, 6, Vector3(1.0, 1.9, 1.0))   # the dome
	p.add_cyl(w3(0, 33.0, 0), w3(0, 33.6, 0), 0.75, 0.6, BRONZE, 8)
	# the standing figure, about 4.5 m, facing north with a shield at its left: plain massing, no likeness
	var y0 := 33.6
	p.add_cyl(w3(0, y0, 0), w3(0, y0 + 2.8, 0), 0.72, 0.42, BRONZE, 8)
	p.add_cyl(w3(0, y0 + 2.8, 0), w3(0, y0 + 3.65, 0), 0.5, 0.34, BRONZE, 8)
	p.add_sphere(w3(0, y0 + 4.05, 0), 0.36, BRONZE, 0.0, 0.0, 6, 4)
	gbox(p, -0.7, -0.25, y0 + 1.0, y0 + 2.8, 0.1, 0.5, BRONZE)
	p.add_cyl(w3(0.6, y0 + 3.3, 0), w3(0.85, y0 + 1.6, -0.5), 0.12, 0.08, BRONZE, 5)


# --- the four bronze groups ------------------------------------------------------------------------------------

const PED := 10.9         # pedestal centre, metres out from the axis
const PTOP := 4.5          # OpenStreetMap: 4.5 m


func _figure(side: Array, d: float, s: float, h := 2.1, lean := 0.0) -> void:
	var foot := side3(side, d, s, PTOP)
	var head := side3(side, d, s + lean, PTOP + h - 0.4)
	lm.prop.add_cyl(foot, head, 0.3, 0.24, BRONZE, 6)
	lm.prop.add_sphere(head + Vector3(0, 0.22, 0), 0.21, BRONZE, 0.0, 0.0, 6, 4)


func _group(side: Array, i: int) -> void:
	var p := lm.prop
	sbox(p, side, PED, 0.0, TERR, PTOP - 0.25, 1.38, 3.18, STONE)
	sbox(p, side, PED, 0.0, TERR, TERR + 0.5, 1.5, 3.3, STONE_D)
	sbox(p, side, PED, 0.0, PTOP - 0.7, PTOP - 0.25, 1.55, 3.4, STONE_D)
	sbox(p, side, PED, 0.0, PTOP - 0.25, PTOP + 0.08, 1.42, 3.22, BRONZE)
	sbox(p, side, PED + 1.4, 0.0, TERR + 0.7, TERR + 1.6, 0.04, 0.95, BRONZE)        # the bronze relief panel
	match i:
		0:      # Infantry, "The Color Guard": a rank of men round a leaning flag
			for s in [-2.3, -1.5, -0.8, 0.5, 1.2, 1.9]:
				_figure(side, PED + (0.3 if int(absf(s) * 10.0) % 2 == 0 else -0.2), s)
			_figure(side, PED + 0.5, 2.6, 1.2)
			p.add_cyl(side3(side, PED, 0.3, PTOP + 0.3), side3(side, PED, -1.6, PTOP + 4.6), 0.05, 0.05, BRONZE, 5)
			var top: Vector3 = side3(side, PED, -1.6, PTOP + 4.6)          # the flag hangs below the leaning staff
			var low: Vector3 = side3(side, PED, -0.75, PTOP + 2.65)
			var h1: Vector3 = side3(side, PED + 0.1, -1.5, PTOP + 2.9)
			var h2: Vector3 = side3(side, PED + 0.1, -0.7, PTOP + 1.7)
			p.add_quad(top, low, h2, h1, BRONZE)
			p.add_quad(h1, h2, low, top, BRONZE)
		1:      # Artillery: a field gun and its crew
			for e in [-1.0, 1.0]:
				p.add_cyl(side3(side, PED + e * 0.75, -0.6, PTOP + 0.8), side3(side, PED + e * 0.9, -0.6, PTOP + 0.8), 0.8, 0.8, BRONZE, 12)
			p.add_cyl(side3(side, PED, -1.9, PTOP + 1.25), side3(side, PED, 0.4, PTOP + 0.85), 0.14, 0.22, BRONZE, 8)
			for s in [-2.6, 0.9, 1.7, 2.5]:
				_figure(side, PED + (0.35 if s > 1.0 and s < 2.0 else -0.2), s)
			_figure(side, PED + 0.6, 0.3, 1.3)
		2:      # Navy, "Mortar Practice": a mortar on its bed and the crew
			sbox(p, side, PED, -0.3, PTOP, PTOP + 0.9, 0.8, 1.2, BRONZE)
			p.add_cyl(side3(side, PED, -0.5, PTOP + 0.8), side3(side, PED, 0.5, PTOP + 1.9), 0.6, 0.55, BRONZE, 10)
			for s in [-2.6, -1.9, 1.5, 2.2]:
				_figure(side, PED + (0.3 if s < -2.0 else -0.25), s)
			_figure(side, PED + 0.5, 2.8, 1.3)
		3:      # Cavalry, "The Advance Guard": a horse and rider among men on foot
			sbox(p, side, PED, 0.4, PTOP + 1.1, PTOP + 1.9, 0.38, 1.1, BRONZE)
			for s in [-0.4, 1.2]:
				p.add_cyl(side3(side, PED, s, PTOP), side3(side, PED, s, PTOP + 1.2), 0.16, 0.2, BRONZE, 5)
			p.add_cyl(side3(side, PED, -0.5, PTOP + 1.7), side3(side, PED, -1.2, PTOP + 2.6), 0.3, 0.2, BRONZE, 6)
			p.add_sphere(side3(side, PED, 0.4, PTOP + 2.75), 0.21, BRONZE, 0.0, 0.0, 6, 4)
			p.add_cyl(side3(side, PED, 0.4, PTOP + 1.8), side3(side, PED, 0.4, PTOP + 2.6), 0.3, 0.24, BRONZE, 6)
			for s in [-2.6, -1.9, 2.1, 2.7]:
				_figure(side, PED + (0.3 if s < -2.0 else -0.2), s)


# --- lamps: an iron post with a cluster of white globes on the pier at each outer corner of each bastion ---------
# (OpenStreetMap maps these eight lamps; the base map also draws its generic street lamp at each of them.)

func _lamps() -> void:
	var p := lm.prop
	for side in SIDES:
		for e in [-1.0, 1.0]:
			var b: Vector3 = side3(side, 14.6, e * (BAST - 0.4), PAR + 0.3)
			p.add_cyl(b, b + Vector3(0, 0.8, 0), 0.2, 0.14, 0x23272a, 6)
			p.add_cyl(b + Vector3(0, 0.8, 0), b + Vector3(0, 4.3, 0), 0.09, 0.07, 0x23272a, 5, 0.0, 0.0, false)
			p.add_sphere(b + Vector3(0, 4.75, 0), 0.3, 0xf3efe2, 1.0, 1.0, 5, 3)
			for q in 4:
				var arm := Vector3(cos(q * PI * 0.5 + YAW), 0, sin(q * PI * 0.5 + YAW)) * 0.5
				p.add_cyl(b + Vector3(0, 3.7, 0), b + arm + Vector3(0, 3.8, 0), 0.035, 0.035, 0x23272a, 3, 0.0, 0.0, false)
				p.add_sphere(b + arm + Vector3(0, 4.05, 0), 0.24, 0xf3efe2, 1.0, 1.0, 5, 3)
