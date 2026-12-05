extends RefCounted
## East 4th Street: the pedestrian restaurant street between Euclid Avenue and Prospect Avenue, downtown Cleveland.
## A streetscape, not a building: brick paving, the strings of bulbs across the street, the two lit entrance pylons,
## patio railings with basket posts, tables and umbrellas, and plain-text signs for the businesses open in
## December 2026. The buildings stay as OpenStreetMap shapes (nothing is replaced).
## Sources: research/downtown-2026-12-04-east_4th.md
## Verified (a photo I viewed shows it): brick paving with a pale wavy line; bulb strings zigzagging across the whole
##   length; tapered lit pylon at the west corner on Euclid and the east corner on Prospect (photos 2014-2019);
##   black patio railings with flower-basket posts; which side each long-standing sign is on and its form: House of
##   Blues blue vertical blade (west), Pickwick vertical blade with flame top and the Hilarities marquee (east),
##   Wonder Bar round sign (west), The Corner Alley (east corner at Euclid), CLE Clothing Co. (west corner at
##   Euclid), Flannery's (west corner at Prospect), Cordelia's green projecting sign at 2058 (west, photo 2022).
## Approximate: every position along the street (placed by street number and by the photos, +-6 m); sizes of signs,
##   pylons and patios; string height and spacing; paving band rhythm; the bollards at Prospect (a text source says
##   "barricade"); tenant list is from the district's own directory read on 2026-12-04/05.
## No reference (generic): the look of the signs of Jolene's, Mabel's BBQ, Butcher and the Brewer, Good
##   Pizza, Saigon, Society Lounge, Blue Agave (name, side and order are sourced; the sign shape is a plain blade);
##   table layouts.
## Not shown: 2079 at the Prospect corner (Goma closed August 2026; its successor Casa Nostra is not open yet: blank
##   front). The Dugout, a seasonal outdoor bar on the former valet stand, is open but neither its spot nor its
##   form was seen in any source, so it is left out rather than invented.
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const REPLACES := []

const C0 := Vector2(-1259.75, 318.2)      # centre of the street on the Euclid building line
const U := Vector2(0.2026, 0.9793)        # along the street, towards Prospect (south)
const P := Vector2(0.9793, -0.2026)       # across the street, towards the east side
const LEN := 136.0                        # Euclid building line to Prospect building line
const FACE := 6.4                         # centre line to either building face
const RAIL := 2.9                         # centre line to the patio railings: a 5.8 m walking lane
const YS := 0.204                         # yaw of a sign facing south along the street
const BLACK := 0x1c1c1e

var lm: LM
var bx: Basis


func build(l: LM) -> void:
	lm = l
	bx = Basis(Vector3(P.x, 0, P.y), Vector3.UP, Vector3(U.x, 0, U.y))
	_paving()
	_lights()
	_pylon(-2.6, -5.2)
	_pylon(LEN + 0.2, 5.8)                               # clear of the mapped Prospect pavement walk (walk test)
	_patios()
	_signs()
	lm.label = 1
	for i in 5:                                           # bollards across the Prospect end (closed to cars 2026)
		var t := -4.6 + i * 2.3
		lm.prop.add_cyl(pt(LEN - 0.4, t, 0.0), pt(LEN - 0.4, t, 0.95), 0.11, 0.11, BLACK, 6)


func pt(s: float, t: float, y: float) -> Vector3:
	var q := C0 + U * s + P * t
	return Vector3(q.x, y, q.y)


## Paving sits 4-6 cm up (the guide's floor for flat work). The map's own ground layers are pulled towards the camera
## by a share of their distance, so from more than about 17 m above the street the map's grey footway (6 m wide,
## down the middle) shows through the brick; from the street it never does.
func _paving() -> void:
	var f := lm.flat
	f.add_quad(pt(-0.5, -FACE - 0.3, 0.04), pt(-0.5, FACE + 0.3, 0.04), pt(LEN + 0.5, FACE + 0.3, 0.04), pt(LEN + 0.5, -FACE - 0.3, 0.04), 0x8b5a49, 0.0, 0.0, Vector3.UP)
	var s := 3.0
	while s < LEN:                                        # darker header courses across the street
		f.add_quad(pt(s, -FACE, 0.05), pt(s, FACE, 0.05), pt(s + 0.45, FACE, 0.05), pt(s + 0.45, -FACE, 0.05), 0x744a3d, 0.0, 0.0, Vector3.UP)
		s += 6.0
	for side in [-1.0, 1.0]:                              # paler patio zones against the buildings
		f.add_quad(pt(0.0, side * RAIL, 0.045), pt(0.0, side * FACE, 0.045), pt(LEN, side * FACE, 0.045), pt(LEN, side * RAIL, 0.045), 0x96685a, 0.0, 0.0, Vector3.UP)
	var line := PackedVector2Array()                      # the pale stone line that wanders down the middle
	for i in 41:
		var ss := LEN * i / 40.0
		var q := C0 + U * ss + P * (1.1 * sin(ss * TAU / 46.0))
		line.append(q)
	f.add_ribbon(line, 0.28, 0.06, 0xa9a297)


## Strings of warm bulbs zigzagging between the facades, each sagging in the middle.
func _lights() -> void:
	var k := lm.prop
	var was := k.collide
	k.collide = false
	var step := 4.5
	var n := int(LEN / step)
	for i in n:
		var s0 := 1.5 + i * step
		var s1 := s0 + step
		var t0 := -FACE + 0.1 if i % 2 == 0 else FACE - 0.1
		var t1 := -t0
		var sw := s0 if t0 < 0.0 else s1                  # where this string meets the west side
		if sw > 99.0 and sw < 111.0:                      # the alley gap: nothing to hang from
			continue
		var prev := Vector3.ZERO
		for j in 11:
			var a := j / 10.0
			var p := pt(lerpf(s0, s1, a), lerpf(t0, t1, a), 8.3 - 1.4 * 4.0 * a * (1.0 - a))
			if j > 0 and j % 2 == 0:                      # the wire, as a thin dark strip seen from both sides
				var q := prev
				k.add_quad(q, p, p + Vector3(0, 0.035, 0), q + Vector3(0, 0.035, 0), 0x2a2a2a, 0.0, 1.0, Vector3(U.x, 0, U.y))
				k.add_quad(q, p, p + Vector3(0, 0.035, 0), q + Vector3(0, 0.035, 0), 0x2a2a2a, 0.0, 1.0, Vector3(-U.x, 0, -U.y))
				prev = p
			elif j == 0:
				prev = p
		for j in 14:
			var a := (j + 0.5) / 14.0
			var p := pt(lerpf(s0, s1, a), lerpf(t0, t1, a), 8.3 - 1.4 * 4.0 * a * (1.0 - a) - 0.1)
			k.add_sphere(p, 0.12, 0xdcae68, 1.0, 1.0, 4, 2)
	k.collide = was


## The tall lit pylon at an entrance: a foot, a body that widens upwards, a cluster of metal leaves on top.
func _pylon(s: float, t: float) -> void:
	lm.label = 1
	var k := lm.prop
	k.add_cyl(pt(s, t, 0.0), pt(s, t, 0.4), 0.6, 0.34, 0x6f6a60, 8)
	var w0 := 0.26
	var w1 := 0.58
	var y0 := 0.4
	var y1 := 6.0
	var cs := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for i in 4:
		var a: Vector2 = cs[i]
		var b: Vector2 = cs[(i + 1) % 4]
		var col := 0xdcc083 if i % 2 == 0 else 0xcf9550
		k.add_quad(pt(s + a.x * w0, t + a.y * w0, y0), pt(s + b.x * w0, t + b.y * w0, y0), pt(s + b.x * w1, t + b.y * w1, y1), pt(s + a.x * w1, t + a.y * w1, y1), col, 0.7, 1.0)
		k.add_quad(pt(s + a.x * w0, t + a.y * w0, y0), pt(s + a.x * w1, t + a.y * w1, y1), pt(s + b.x * w1, t + b.y * w1, y1), pt(s + b.x * w0, t + b.y * w0, y0), col, 0.7, 1.0)
	k.add_box(pt(s, t, 3.2), Vector3(0.46, 0.05, 0.46), 0x77726a, bx)
	k.add_box(pt(s, t, y1 + 0.06), Vector3(w1 + 0.04, 0.06, w1 + 0.04), 0x77726a, bx)
	k.add_box(pt(s, t, 3.1), Vector3(0.2, 2.7, 0.2), 0x5c5850, bx)          # a core, so the player bumps into it
	for d in [Vector3(0.0, 1.0, 0.0), Vector3(0.28, 1.0, 0.1), Vector3(-0.25, 1.0, -0.18), Vector3(0.05, 1.0, -0.3)]:
		var tip: Vector3 = pt(s, t, y1 + 0.1) + d * (1.7 if d.x == 0.0 and d.z == 0.0 else 1.2)
		k.add_cone(pt(s + d.x * 0.6, t + d.z * 0.6, y1 + 0.1), tip, 0.2, 0xbdb8a9, 5)


## One straight run of railing: top, middle and bottom rails and posts.
func _rail(a: Vector3, b: Vector3) -> void:
	var k := lm.prop
	var d := b - a
	var n := maxi(1, int(ceil(d.length() / 2.3)))
	for y in [0.12, 0.56, 1.0]:
		k.add_cyl(a + Vector3(0, y, 0), b + Vector3(0, y, 0), 0.03, 0.03, BLACK, 4, 0.0, 0.0, false)
	for i in n + 1:
		var p := a + d * (float(i) / n)
		k.add_cyl(p, p + Vector3(0, 1.05, 0), 0.035, 0.035, BLACK, 4, 0.0, 0.0, false)


## A post carrying a wire basket of plants, as stand along the patio railings.
func _basket(s: float, t: float) -> void:
	var k := lm.prop
	k.add_cyl(pt(s, t, 0.0), pt(s, t, 2.1), 0.045, 0.045, BLACK, 4, 0.0, 0.0, false)
	k.add_cone(pt(s, t, 2.5), pt(s, t, 2.05), 0.4, 0x8c6b3e, 7)
	k.add_sphere(pt(s, t, 2.6), 0.42, 0x3d6a35, 0.0, 0.0, 6, 3, Vector3(1.0, 0.62, 1.0))
	k.add_sphere(pt(s + 0.2, t + 0.12, 2.74), 0.13, 0xc8303a, 0.0, 0.0, 4, 2)
	k.add_sphere(pt(s - 0.18, t - 0.15, 2.72), 0.13, 0xece8e0, 0.0, 0.0, 4, 2)


func _table(s: float, t: float, umbrella: int) -> void:
	var k := lm.prop
	k.add_cyl(pt(s, t, 0.72), pt(s, t, 0.76), 0.42, 0.42, 0x3a3532, 7)
	k.add_cyl(pt(s, t, 0.0), pt(s, t, 0.72), 0.05, 0.05, 0x2a2a2c, 4, 0.0, 0.0, false)
	for ds in [-0.72, 0.72]:
		k.add_box(pt(s + ds, t, 0.24), Vector3(0.2, 0.24, 0.2), 0x4a403a, bx)
		k.add_box(pt(s + ds * 1.26, t, 0.68), Vector3(0.2, 0.2, 0.025), 0x4a403a, bx)
	if umbrella >= 0:
		k.add_cyl(pt(s, t, 0.76), pt(s, t, 2.75), 0.03, 0.03, 0x2a2a2c, 4, 0.0, 0.0, false)
		k.add_cone(pt(s, t, 2.25), pt(s, t, 2.8), 1.35, umbrella, 8)


## Patios: [side (-1 west, 1 east), from, to, umbrella colour or -1, rail offset, (door)]. Each has a gap in the
## lane-side rail: in the middle, or opposite the door of a place that can be walked into (stage 4: the door's
## distance along the street, from tools/downtown/interiors/east_4th.gd), where no table stands either. At the Euclid end the map's street keeps its curbs (a real carriageway is there): rails stand behind them.
func _patios() -> void:
	lm.label = 1
	var list := [
		[-1, 26.0, 38.5, -1, 4.5],          # House of Blues restaurant
		[-1, 40.5, 47.5, -1, RAIL],          # Jolene's
		[-1, 51.5, 60.5, 0x2f5a46, RAIL],    # Wonder Bar: green umbrellas (photo)
		[-1, 63.5, 73.0, -1, RAIL],          # Mabel's BBQ
		[-1, 79.5, 94.0, 0xb9a98a, RAIL, 91.3],    # Cordelia (door at 2058)
		[1, 4.0, 19.0, 0xc22a2a, 3.6],      # The Corner Alley: red umbrellas (photo)
		[1, 26.5, 41.0, -1, 3.6],           # Pickwick & Frolic
		[1, 48.0, 60.5, 0xb9a98a, RAIL, 55.24],     # Butcher and the Brewer (door at 2043)
		[1, 87.5, 99.0, -1, RAIL],           # Saigon, Society Lounge
		[1, 113.0, 125.0, 0x2a66a8, RAIL],   # Blue Agave
	]
	for e in list:
		var side: float = e[0]
		var s0: float = e[1]
		var s1: float = e[2]
		var door: float = e[5] if e.size() > 5 else -1.0
		var sm: float = door if door > 0.0 else (s0 + s1) * 0.5
		var gap := 1.2 if door > 0.0 else 0.8
		var tr: float = side * float(e[4])
		_rail(pt(s0, tr, 0.0), pt(sm - gap, tr, 0.0))
		_rail(pt(sm + gap, tr, 0.0), pt(s1, tr, 0.0))
		_rail(pt(s0, tr, 0.0), pt(s0, side * (FACE - 0.25), 0.0))
		_rail(pt(s1, tr, 0.0), pt(s1, side * (FACE - 0.25), 0.0))
		_basket(s0, tr)
		_basket(s1, tr)
		if s1 - s0 > 11.0:
			_basket(sm - gap, tr)
		var n := maxi(1, int((s1 - s0 - 2.0) / 3.4))
		for i in n:
			var s := s0 + 1.8 + (s1 - s0 - 3.6) * (float(i) / maxf(1.0, n - 1.0) if n > 1 else 0.5)
			if door > 0.0 and absf(s - door) < 2.3:          # the way from the lane to the door stays clear
				continue
			_table(s, side * (5.1 if i % 2 == 0 else 4.7), int(e[3]) if i % 2 == 0 else -1)


## A sign that sticks out from a facade, read from up and down the street.
func _blade(side: float, s: float, y: float, proj: float, h: float, text: String, th: float, box_col: int, text_col: Color, glow := 0.0) -> void:
	var t := side * (FACE - 0.1 - proj * 0.5)
	var was := lm.prop.collide
	lm.prop.collide = false
	lm.prop.add_box(pt(s, t, y), Vector3(proj * 0.5, h * 0.5, 0.09), box_col, bx, glow, 1.0)
	lm.prop.add_box(pt(s, side * (FACE - 0.1), y + h * 0.5 - 0.1), Vector3(0.14, 0.04, 0.04), 0x2a2a2c, bx)
	lm.prop.collide = was
	lm.sign(text, pt(s + 0.1, t, y), YS, th, text_col)
	lm.sign(text, pt(s - 0.1, t, y), YS + PI, th, text_col)


## A sign band flat on a facade above the shopfront, facing the street.
func _fascia(side: float, s: float, y: float, w: float, h: float, text: String, th: float, box_col: int, text_col: Color) -> void:
	var was := lm.prop.collide
	lm.prop.collide = false
	lm.prop.add_box(pt(s, side * (FACE - 0.02), y), Vector3(0.2, h * 0.5, w * 0.5), box_col, bx, 0.0, 1.0)
	lm.prop.collide = was
	lm.sign(text, pt(s, side * (FACE - 0.24), y), YS - side * PI * 0.5, th, text_col)


## A sloped cloth awning over a shopfront.
func _awning(side: float, s: float, w: float, col: int) -> void:
	var k := lm.prop
	var a := pt(s - w * 0.5, side * (FACE - 0.05), 3.45)
	var b := pt(s + w * 0.5, side * (FACE - 0.05), 3.45)
	var c := pt(s + w * 0.5, side * (FACE - 1.35), 2.85)
	var d := pt(s - w * 0.5, side * (FACE - 1.35), 2.85)
	var dn := Vector3(0, 0.28, 0)
	var out := Vector3(-side * P.x, 0, -side * P.y)
	k.add_quad(a, b, c, d, col, 0.0, 0.0, (Vector3.UP + out * 0.4).normalized())
	k.add_quad(a, b, c, d, col, 0.0, 1.0, (Vector3.DOWN - out * 0.4).normalized())
	k.add_quad(d, c, c - dn, d - dn, col, 0.0, 1.0, out)
	k.add_quad(d, c, c - dn, d - dn, col, 0.0, 1.0, -out)


func _vertical(text: String) -> String:
	var out := ""
	for i in text.length():
		out += text[i] + ("\n" if i < text.length() - 1 else "")
	return out


func _signs() -> void:
	var cream := Color("#f2efe6")
	var plain := 0x26262a
	# ---- west side (even numbers), Euclid to Prospect ----
	lm.label = 2
	_fascia(-1, 5.0, 3.75, 8.0, 0.7, "CLE CLOTHING CO.", 0.42, 0x18181a, cream)                    # 342 Euclid, corner
	lm.sign("CLE CLOTHING CO.", Vector3(-1269.9, 3.75, 319.72), PI + 0.176, 0.42, cream)        # its Euclid front
	_awning(-1, 12.0, 4.0, 0x1a1a1c)
	_blade(-1, 35.5, 7.6, 1.0, 6.6, _vertical("HOUSE OF BLUES"), 0.33, 0x1d4c9e, cream, 1.45)       # blue vertical blade
	_fascia(-1, 30.5, 3.8, 9.0, 0.8, "HOUSE OF BLUES RESTAURANT & BAR", 0.36, 0x7a2a22, cream)
	lm.label = 1
	_blade(-1, 43.5, 5.4, 1.9, 1.3, "JOLENE'S\nHONKY TONK", 0.27, plain, cream)                    # 2038
	lm.label = 2
	var wb := pt(56.0, -(FACE - 1.15), 5.0)                                                        # 2044: round sign
	var was := lm.prop.collide
	lm.prop.collide = false
	lm.prop.add_cyl(wb - Vector3(U.x, 0, U.y) * 0.09, wb + Vector3(U.x, 0, U.y) * 0.09, 1.0, 1.0, 0x141414, 12, 0.0, 1.0)
	lm.prop.collide = was
	lm.sign("WONDER\nBAR", wb + Vector3(U.x, 0, U.y) * 0.1, YS, 0.4, Color("#58d06a"))
	lm.sign("WONDER\nBAR", wb - Vector3(U.x, 0, U.y) * 0.1, YS + PI, 0.4, Color("#58d06a"))
	lm.label = 1
	_blade(-1, 68.0, 5.2, 1.6, 1.3, "MABEL'S\nBBQ", 0.33, plain, cream)                             # 2050
	_fascia(-1, 68.0, 3.75, 6.0, 0.7, "MABEL'S BBQ", 0.4, plain, cream)
	lm.label = 2
	_blade(-1, 84.0, 5.6, 2.3, 1.3, "CORDELIA\nFOOD & SPIRITS", 0.25, 0x1f9f78, Color("#f0d68a"), 1.25)   # 2058: green oval sign
	_fascia(-1, 89.0, 4.0, 5.0, 0.8, "CORDELIA", 0.5, 0xe6e3dc, Color("#1f8f6c"))                    # on white-painted brick
	_blade(-1, 132.5, 7.0, 0.9, 5.6, _vertical("FLANNERY'S"), 0.36, 0x173a2a, Color("#e6c36a"))    # 323 Prospect, corner
	_fascia(-1, 127.0, 3.75, 9.0, 0.7, "FLANNERY'S PUB", 0.42, 0x173a2a, Color("#e6c36a"))
	lm.sign("FLANNERY'S PUB", Vector3(-1244.6, 3.75, 454.05), 0.215, 0.42, Color("#e6c36a"))    # its Prospect front
	# ---- east side (odd numbers), Euclid to Prospect ----
	_blade(1, 13.5, 6.6, 1.6, 2.6, "THE\nCORNER\nALLEY", 0.38, 0xb3202a, cream, 1.45)                # 402 Euclid, corner
	_fascia(1, 9.0, 3.8, 9.0, 0.8, "THE CORNER ALLEY", 0.45, 0x2a2224, cream)
	lm.sign("THE CORNER ALLEY", Vector3(-1247.0, 3.8, 315.75), PI + 0.176, 0.45, cream)         # its Euclid front
	_blade(1, 33.0, 7.4, 0.95, 5.4, _vertical("PICKWICK"), 0.42, 0x141414, Color("#8fe07a"), 0.0)  # 2035
	lm.prop.add_cone(pt(33.0, FACE - 0.58, 10.15), pt(33.0, FACE - 0.58, 10.95), 0.26, 0xffa030, 6, 1.8, 1.0)   # the flame
	var mq := pt(36.5, FACE - 1.0, 4.0)                                                            # the theatre marquee
	lm.prop.add_box(mq, Vector3(0.9, 0.6, 1.6), 0x1a1a1e, bx, 0.0, 1.0)
	lm.sign("HILARITIES\n4TH STREET THEATRE", pt(36.5, FACE - 1.92, 4.0), YS - PI * 0.5, 0.26, cream)
	lm.sign("PICKWICK\n& FROLIC", pt(34.88, FACE - 1.0, 4.0), YS + PI, 0.26, Color("#ff8a70"))
	lm.sign("PICKWICK\n& FROLIC", pt(38.12, FACE - 1.0, 4.0), YS, 0.26, Color("#ff8a70"))
	for sa in [28.5, 42.0]:
		_awning(1, sa, 4.2, 0xa8324a)
	lm.label = 1
	_blade(1, 54.0, 5.3, 2.1, 1.2, "BUTCHER AND\nTHE BREWER", 0.27, plain, cream)                  # 2043
	_fascia(1, 54.0, 3.8, 9.0, 0.7, "BUTCHER AND THE BREWER", 0.4, 0x2c3a2e, cream)
	_blade(1, 83.0, 5.0, 1.5, 1.2, "GOOD\nPIZZA", 0.4, plain, cream)                               # 2057
	_blade(1, 91.0, 5.4, 1.5, 0.8, "SAIGON", 0.34, plain, cream)                                    # 2061
	_fascia(1, 91.0, 3.75, 5.0, 0.7, "SAIGON RESTAURANT & BAR", 0.3, plain, cream)
	_blade(1, 96.5, 4.6, 1.5, 1.1, "SOCIETY\nLOUNGE", 0.3, plain, cream)                          # 2063, downstairs
	_blade(1, 114.5, 5.3, 1.5, 1.3, "BLUE\nAGAVE", 0.42, 0x1f4f8a, cream)                          # 2071
	_fascia(1, 118.0, 3.75, 6.0, 0.7, "BLUE AGAVE", 0.42, 0x1f4f8a, cream)
	# 2079 (corner at Prospect): Goma closed in August 2026 and its successor is not open: no sign.

