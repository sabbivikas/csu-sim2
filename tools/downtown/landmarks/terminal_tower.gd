extends RefCounted
## Terminal Tower (1927-30, 52 storeys, 708 ft / 215.8 m to the tip of the spire, 771 ft / 235 m with the flagpole) and
## its base on the south corner of Public Square, Cleveland: the arched portico that is the Public Square front door
## of Tower City Center. Sources and the photo list: research/downtown-2026-12-04-terminal_tower.md
##
## Verified (photos named in the research file): the square limestone shaft; the arched loggia band under the main
##   cornice; the stepped crown (square stage, four corner turrets, eight-sided stage, round colonnaded stage, drum
##   with round windows, small colonnaded cupola, cone roof, gold finial, flagpole) and its proportions (measured off
##   a telephoto elevation and scaled to the published 708 ft); the portico of five tall arches between engaged
##   columns with one more arch on each angled flank; the clock over the portico; the frieze lettering
##   TOWER / CITY / CENTER over the three middle arches (2015 photo; the mall's official site still uses the name
##   "Tower City Center" on 2026-12-05; no dated close-up after 2015 was found, so the lettering is
##   verified for 2015 and assumed unchanged); the taller twin blocks on the Prospect Avenue side with columns at the top;
##   the crown and the loggia lit at night (LEDs since 2014, colours change nightly).
## Approximate: every footprint is the OpenStreetMap ring (way 333475727 and its 8 parts), squared up in the tower's
##   own axes; base heights are estimates from photos (portico 19.5 m, links 54 m, pavilions 62 m, Prospect blocks
##   85 m: OSM says 20 / 60 / 60 / 60); window counts and spacing; portico bay 7 m and arch 4.6 x 11 m; the number
##   of columns in the two colonnades (16 and 12); the night glow is the game's warm lamp colour at low strength,
##   not any one LED scheme.
## No reference: the west face of the west link (hidden from every photo viewed), the roofs, the skylight dome
##   (from the OSM tag "roof:shape=dome" only).
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const REPLACES := [333475727]

# The tower's own axes: O is the centre of the shaft, U runs along the Public Square front (to the east), N points
# out of the front towards the square (north, 4.5 degrees east). Local (a, b) = O + U * a + N * b.
const O := Vector2(-1559.7, 467.7)
const U := Vector2(0.99689, 0.07879)
const N := Vector2(0.07879, -0.99689)

const STONE := 0xd0c3a4          # Indiana limestone, warm grey-buff (the walls)
const CROWN := 0xc6b99b          # the same stone on the crown (prop geometry draws a little lighter than walls)
const TRIM := 0xd2c6a8           # cornices, columns
const SHADE := 0xa39a88          # drums behind the colonnades
const DARK := 0x33322e           # window and arch openings
const GLAZE := 0x3f3d36          # the glazed portico arches (dark bronze grilles over glass)
const BRONZE := 0x9a7a3c         # the portico doors
const GOLD := 0xc9a23f           # the finial
const ROOF := 0x8d8779
const CONE := 0xb9ae96           # the cone roof
const G := 0.3                   # night glow of the floodlit crown (restrained)

var _lm: LM
var _b: Basis


func _p(a: float, b: float) -> Vector2:
	return O + U * a + N * b


func _p3(a: float, y: float, b: float) -> Vector3:
	var p := _p(a, b)
	return Vector3(p.x, y, p.y)


func _d3(a: float, b: float) -> Vector3:
	var p := U * a + N * b
	return Vector3(p.x, 0.0, p.y)


func _ring(ab: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in ab:
		out.append(_p(q[0], q[1]))
	return out


func _rect(a0: float, a1: float, b0: float, b1: float) -> PackedVector2Array:
	return _ring([[a0, b0], [a1, b0], [a1, b1], [a0, b1]])


func _area(r: PackedVector2Array) -> float:
	var s := 0.0
	for i in r.size():
		s += r[i].cross(r[(i + 1) % r.size()])
	return absf(s) * 0.5


## The ring grown outwards by m metres, whichever way it is wound.
func _grow(ring: PackedVector2Array, m: float) -> PackedVector2Array:
	var out: PackedVector2Array = LM.inset(ring, -m)
	if _area(out) < _area(ring):
		var rev := ring.duplicate()
		rev.reverse()
		out = LM.inset(rev, -m)
	return out


## A projecting stone course around a ring: cornice, belt course, coping.
func _band(ring: PackedVector2Array, y0: float, y1: float, out: float, colour := TRIM) -> void:
	_lm.wall(_grow(ring, out), y0, y1, "limestone", colour, {"glass": 0.0, "floor": true, "roof": colour, "parapet": false, "solid": false})


func _box(a0: float, a1: float, y0: float, y1: float, b0: float, b1: float, colour, glow := 0.0) -> void:
	_lm.prop.add_box(_p3((a0 + a1) * 0.5, (y0 + y1) * 0.5, (b0 + b1) * 0.5),
		Vector3(absf(a1 - a0) * 0.5, (y1 - y0) * 0.5, absf(b1 - b0) * 0.5), colour, _b, glow)


## A dark arched opening drawn on a wall: c is its bottom centre on the wall, `right` runs along the wall, `out` is
## the wall's outward direction. w wide, h high to the crown of the arch.
func _arch(c: Vector3, right: Vector3, out: Vector3, w: float, h: float, colour, glow := 0.0, off := 0.1, from := 0.0) -> void:
	var r := w * 0.5
	var hs := h - r
	var o := c + out * off
	var up := Vector3.UP
	_lm.prop.add_quad(o - right * r + up * from, o + right * r + up * from, o + right * r + up * hs, o - right * r + up * hs, colour, glow, 1.0, out)
	var cc := o + up * hs
	for i in 6:
		var t0 := PI * i / 6.0
		var t1 := PI * (i + 1) / 6.0
		_lm.prop.add_tri(cc, cc + right * cos(t0) * r + up * sin(t0) * r, cc + right * cos(t1) * r + up * sin(t1) * r, colour, glow, 1.0, out)


## A row of dark window panes on a wall of prop geometry: c is the row's centre on the wall.
func _windows(c: Vector3, right: Vector3, out: Vector3, count: int, pitch: float, w: float, h: float) -> void:
	for i in count:
		var o := c + right * (i - (count - 1) * 0.5) * pitch + out * 0.08
		_lm.prop.add_quad(o - right * w * 0.5 - Vector3.UP * h * 0.5, o + right * w * 0.5 - Vector3.UP * h * 0.5,
			o + right * w * 0.5 + Vector3.UP * h * 0.5, o - right * w * 0.5 + Vector3.UP * h * 0.5, DARK, 0.0, 1.0, out)


func _drum(r0: float, r1: float, y0: float, y1: float, colour, glow := 0.0, sides := 16) -> void:
	_lm.prop.add_cyl(_p3(0.0, y0, 0.0), _p3(0.0, y1, 0.0), r0, r1, colour, sides, glow)


func _colonnade(count: int, ring_r: float, col_r: float, y0: float, y1: float, glow: float) -> void:
	for i in count:
		var t := TAU * (i + 0.5) / count
		var a := cos(t) * ring_r
		var b := sin(t) * ring_r
		_lm.prop.add_cyl(_p3(a, y0, b), _p3(a, y1, b), col_r, col_r * 0.88, TRIM, 6, glow, 0.0, false)


func build(lm: LM) -> void:
	_lm = lm
	_b = Basis(Vector3(U.x, 0.0, U.y), Vector3.UP, Vector3(-N.x, 0.0, -N.y))
	var u3 := _d3(1.0, 0.0)
	var n3 := _d3(0.0, 1.0)
	var win := {"floor_h": 3.6, "bay": 3.3, "glass": 0.36, "parapet": false}

	# ---- the shaft (OSM part 333475728: 31.1 x 33.1 m; here 29.6 x 30.6 m square to the tower's axes) ----
	lm.label = 2
	var shaft := _rect(-14.8, 14.8, -15.3, 15.3)
	lm.wall(shaft, 0.0, 132.4, "limestone", STONE, win)
	_band(shaft, 132.4, 133.2, 0.35)
	lm.wall(shaft, 133.2, 146.5, "limestone", STONE, {"floor_h": 3.3, "bay": 3.3, "glass": 0.3, "parapet": false, "roof": -1})
	_band(shaft, 146.5, 147.6, 0.6)
	_band(shaft, 147.6, 149.4, 1.1)
	# The loggia: five arches in the middle of each face, lit at night.
	for f in [[0.0, 1.0], [1.0, 0.0], [0.0, -1.0], [-1.0, 0.0]]:
		var out := _d3(f[0], f[1])
		var right := _d3(-f[1], f[0])
		var half: float = 15.3 if f[0] == 0.0 else 14.8
		for i in 5:
			_arch(_p3(0.0, 133.9, 0.0) + out * half + right * (i - 2) * 3.1, right, out, 2.2, 6.3, DARK, 0.3, 0.12)

	# ---- the crown: prop geometry so the whole of it can glow at night ----
	# Square stage with two rows of windows and a balustrade.
	_box(-12.45, 12.45, 149.4, 158.9, -12.45, 12.45, CROWN, G)
	_box(-12.85, 12.85, 158.9, 159.7, -12.85, 12.85, TRIM, G)
	for f in [[0.0, 1.0], [1.0, 0.0], [0.0, -1.0], [-1.0, 0.0]]:
		var out := _d3(f[0], f[1])
		var right := _d3(-f[1], f[0])
		for y in [152.3, 156.2]:
			_windows(_p3(0.0, y, 0.0) + out * 12.45, right, out, 6, 3.5, 1.4, 2.1)
	# Four corner turrets with pointed roofs.
	for sa in [-1.0, 1.0]:
		for sb in [-1.0, 1.0]:
			var c := _p3(sa * 9.8, 159.7, sb * 9.8)
			lm.prop.add_cyl(c, c + Vector3.UP * 5.6, 2.1, 2.1, CROWN, 8, G)
			lm.prop.add_cyl(c + Vector3.UP * 5.6, c + Vector3.UP * 6.1, 2.4, 2.4, TRIM, 8, G)
			lm.prop.add_cone(c + Vector3.UP * 6.1, c + Vector3.UP * 9.6, 2.2, TRIM, 8, G)
			lm.prop.add_sphere(c + Vector3.UP * 9.7, 0.35, TRIM, G, 0.0, 6, 4)
	# Eight-sided stage (a square with cut corners, the turrets standing in front of the cuts), three rows of windows.
	var oct := [[8.35, -5.0], [8.35, 5.0], [5.0, 8.35], [-5.0, 8.35], [-8.35, 5.0], [-8.35, -5.0], [-5.0, -8.35], [5.0, -8.35]]
	for i in 8:
		var q0: Array = oct[i]
		var q1: Array = oct[(i + 1) % 8]
		var e0 := _p3(q0[0], 159.7, q0[1])
		var e1 := _p3(q1[0], 159.7, q1[1])
		var up := Vector3.UP * 10.9
		var out := _d3(q0[0] + q1[0], q0[1] + q1[1]).normalized()
		lm.prop.add_quad(e0, e1, e1 + up, e0 + up, CROWN, G, 0.0, out)
		lm.prop.add_tri(_p3(0.0, 170.6, 0.0), e0 + up, e1 + up, CROWN, G, 0.0, Vector3.UP)
	for f in [[0.0, 1.0], [1.0, 0.0], [0.0, -1.0], [-1.0, 0.0]]:
		var out := _d3(f[0], f[1])
		var right := _d3(-f[1], f[0])
		for y in [162.2, 165.7, 169.0]:
			_windows(_p3(0.0, y, 0.0) + out * 8.35, right, out, 3, 2.9, 1.25, 1.9)
	# Round colonnaded stage (OSM part 333475732: 12.6 m across, top at 180 m).
	_drum(8.6, 8.6, 170.6, 171.6, TRIM, G)
	_drum(6.2, 6.2, 171.6, 180.2, SHADE, G * 0.6)
	_colonnade(16, 7.6, 0.5, 171.6, 180.2, G)
	for i in 8:
		var t := TAU * i / 8.0
		var out := _d3(cos(t), sin(t))
		_arch(_p3(0.0, 172.6, 0.0) + out * 6.2, _d3(-sin(t), cos(t)), out, 1.7, 6.6, DARK, 0.0, 0.08)
	_drum(8.3, 8.3, 180.2, 181.6, TRIM, G)
	_drum(8.8, 8.8, 181.6, 182.2, TRIM, G)
	for i in 8:
		var t := TAU * (i + 0.5) / 8.0
		var c := _p3(cos(t) * 8.2, 182.2, sin(t) * 8.2)
		lm.prop.add_cone(c, c + Vector3.UP * 1.7, 0.45, TRIM, 6, G)
	# Drum with round windows.
	_drum(5.45, 5.45, 182.2, 188.5, CROWN, G)
	for i in 8:
		var t := TAU * i / 8.0
		var out := _d3(cos(t), sin(t))
		var c := _p3(0.0, 185.6, 0.0) + out * 5.3
		lm.prop.add_cyl(c, c + out * 0.22, 0.7, 0.7, DARK, 8, 0.0, 1.0)
	_drum(5.9, 5.9, 188.5, 189.1, TRIM, G)
	# Small colonnaded cupola.
	_drum(3.5, 3.5, 189.1, 195.6, SHADE, G * 0.6, 12)
	_colonnade(12, 4.5, 0.32, 189.1, 195.6, G)
	for i in 6:
		var t := TAU * i / 6.0
		var out := _d3(cos(t), sin(t))
		_arch(_p3(0.0, 189.8, 0.0) + out * 3.5, _d3(-sin(t), cos(t)), out, 1.2, 5.0, DARK, 0.0, 0.08)
	_drum(5.0, 5.0, 195.6, 196.8, TRIM, G)
	# Attic drum, cone roof, gold finial, flagpole (771 ft / 235 m to its top).
	_drum(4.4, 4.25, 196.8, 201.3, CROWN, G, 12)
	_drum(4.25, 1.45, 201.3, 207.2, CONE, G, 12)
	_drum(1.55, 1.35, 207.2, 208.8, GOLD, 0.5, 8)
	_drum(1.5, 0.2, 208.8, 215.8, GOLD, 0.5, 8)
	_drum(0.22, 0.1, 215.8, 235.0, 0x8a8a86, 0.0, 6)

	# ---- the base on Public Square ----
	# The portico block (OSM part 333475734, 20 m): a blank stone front with the arches drawn on it.
	lm.label = 1
	var blank := {"glass": 0.0, "parapet": false}
	var portico := _rect(-22.7, 24.3, 14.9, 28.2)
	lm.wall(portico, 0.0, 19.5, "limestone", STONE, {"glass": 0.0, "roof": ROOF})
	_band(portico, 13.3, 15.9, 0.45)
	_band(portico, 18.9, 19.6, 0.25)
	var centre := _rect(-18.3, 18.3, 27.0, 28.9)       # the five-arch centre stands 0.7 m forward
	lm.wall(centre, 0.0, 19.5, "limestone", STONE, {"glass": 0.0, "roof": ROOF})
	_band(centre, 13.3, 15.3, 0.5)
	_band(centre, 15.3, 15.9, 0.9)
	_band(centre, 18.9, 19.6, 0.25)
	lm.label = 2
	for i in 5:
		var a := (i - 2) * 7.0
		# The middle arch is the way in (stage 4: the walk-in tower passage, tools/downtown/interiors/tower_city.gd):
		# nothing drawn below the transom, the doors folded back against the jambs.
		var way_in := i == 2
		_arch(_p3(a, 0.0, 28.9), u3, n3, 4.6, 11.0, GLAZE, 0.25, 0.1, 3.5 if way_in else 0.0)
		for k in 3:                                                               # the bronze window grille
			_box(a - 1.21 + k * 1.15, a - 1.09 + k * 1.15, 3.5, 10.2 if k == 1 else 9.6, 28.9, 29.06, 0x5c4a28)
		for y in [5.6, 7.7]:
			_box(a - 2.3, a + 2.3, y - 0.06, y + 0.06, 28.9, 29.06, 0x5c4a28)
		_box(a - 2.3, a + 2.3, 3.2, 3.5, 28.85, 29.15, 0x6f5a30)
		if way_in:
			for e in [-1.0, 1.0]:                                                 # the doors, open
				_box(a + e * 2.24, a + e * 2.3, 0.0, 3.2, 29.08, 30.0, BRONZE)
			continue
		_box(a - 2.1, a + 2.1, 0.0, 3.2, 28.85, 29.08, BRONZE)                  # the doors, shut
		for k in 3:
			_box(a - 1.08 + k * 1.05, a - 1.02 + k * 1.05, 0.0, 3.2, 28.85, 29.11, 0x4a3c20)
	for i in 6:
		var a := -17.5 + i * 7.0
		_box(a - 0.8, a + 0.8, 0.0, 1.5, 28.85, 29.85, TRIM)
		lm.prop.add_cyl(_p3(a, 1.5, 29.1), _p3(a, 12.5, 29.1), 0.62, 0.54, TRIM, 8)
		_box(a - 0.85, a + 0.85, 12.5, 13.3, 28.85, 29.8, TRIM)
	# The clock over the middle arch.
	lm.prop.add_cyl(_p3(0.0, 17.5, 28.9), _p3(0.0, 17.5, 28.98), 1.15, 1.15, 0x4a4538, 12)
	lm.prop.add_cyl(_p3(0.0, 17.5, 28.9), _p3(0.0, 17.5, 29.04), 0.95, 0.95, 0xe9e4d4, 12, 0.5, 1.0)
	# The frieze lettering, one word over each of the three middle arches (plain text, bronze).
	var yaw := atan2(N.x, N.y)
	var gold := Color("#7a5c26")
	lm.sign("TOWER", _p3(7.0, 14.3, 29.43), yaw, 0.95, gold)
	lm.sign("CITY", _p3(0.0, 14.3, 29.43), yaw, 0.95, gold)
	lm.sign("CENTER", _p3(-7.0, 14.3, 29.43), yaw, 0.95, gold)

	# The two pavilions that turn the front towards the hotel (west) and the former Higbee store (east), each with
	# one more arch on its angled face. OSM rings; they share their outer walls with the neighbours.
	lm.label = 1
	var pav_w := _ring([[-22.6, 28.4], [-32.8, 42.0], [-41.5, 36.1], [-31.0, 23.0], [-31.5, 15.4], [-22.6, 15.4]])
	var pav_e := _ring([[24.2, 28.1], [37.4, 38.9], [53.9, 19.5], [44.8, 12.3], [24.2, 12.3]])
	for pav in [pav_w, pav_e]:
		lm.wall(pav, 0.0, 19.5, "limestone", STONE, blank)
		lm.wall(pav, 19.5, 62.0, "limestone", STONE, {"floor_h": 3.7, "bay": 3.3, "glass": 0.36, "roof": ROOF})
		_band(pav, 13.3, 15.9, 0.45)
		_band(pav, 52.6, 53.3, 0.3)
		_band(pav, 60.4, 62.2, 0.6)
	for f in [[[-22.6, 28.4], [-32.8, 42.0], 1.0], [[24.2, 28.1], [37.4, 38.9], -1.0]]:
		var a0 := Vector2(f[0][0], f[0][1])
		var a1 := Vector2(f[1][0], f[1][1])
		var d := (a1 - a0).normalized()
		var o: Vector2 = Vector2(d.y, -d.x) * float(f[2])
		var m := (a0 + a1) * 0.5
		_arch(_p3(m.x, 0.0, m.y), _d3(d.x, d.y), _d3(o.x, o.y), 5.2, 11.0, GLAZE, 0.25)

	# The links either side of the shaft and the two taller blocks on the Prospect Avenue side (OSM part
	# 333475730, tagged 60 m throughout; photos show the Prospect blocks well above the Public Square side).
	var body := {"floor_h": 3.7, "bay": 3.3, "glass": 0.36, "roof": ROOF}
	var link_w := _rect(-31.5, -14.3, -18.4, 15.4)
	var link_e := _ring([[14.3, 15.4], [40.0, 15.4], [44.8, 12.3], [47.5, 9.2], [46.69, -15.5], [14.3, -15.5]])
	lm.wall(link_w, 0.0, 54.0, "limestone", STONE, body)
	lm.wall(link_e, 0.0, 54.0, "limestone", STONE, body)
	var south_w := _ring([[-34.2, -18.4], [-14.3, -18.4], [-14.1, -48.4], [-34.2, -48.2]])
	var south_e := _ring([[14.3, -15.5], [46.69, -15.5], [45.6, -48.7], [14.5, -48.6]])
	for blk in [south_w, south_e]:
		lm.wall(blk, 0.0, 85.0, "limestone", STONE, body)
		_band(blk, 15.0, 15.8, 0.3)
		_band(blk, 70.2, 71.0, 0.4)
		_band(blk, 83.4, 85.2, 0.7)
	for ca in [-24.2, 30.2]:                          # four columns under the cornice of each Prospect block
		for i in 4:
			var a: float = ca + (i - 1.5) * 3.4
			lm.prop.add_cyl(_p3(a, 71.0, -48.75), _p3(a, 83.4, -48.75), 0.75, 0.68, TRIM, 8, 0.0, 0.0, false)
	# The low part between the Prospect blocks (OSM part 333475729, 15 m) and its skylight (333475731).
	lm.wall(_rect(-14.6, 14.8, -48.5, -14.8), 0.0, 15.0, "limestone", STONE, {"floor_h": 5.0, "bay": 3.6, "glass": 0.4, "roof": ROOF})
	lm.label = 0
	lm.glass.add_sphere(_p3(-1.3, 15.0, -26.6), 8.8, 0x9fb7c4, 0.0, 0.0, 12, 6, Vector3(1.0, 0.28, 1.0))
