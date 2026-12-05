extends RefCounted
## Seasonal (key "harbor_goodtime", scripts/downtown/seasons.gd: 23 May to 10 Oct 2026): the excursion ship
## Goodtime III at its summer berth on the East 9th Street pier, with its ticket office and gangway.
## Sources and labels: research/downtown-2026-12-05-harbor-seasons.md, section 1; what was built and why:
## research/downtown-2026-12-05-seasons-build-harbor.md.
## Verified: 46.0 x 12.2 m (151 x 40 ft); four decks; white hull with one broad royal-blue band at main-deck window
##   level, red-orange boot-top with a thin black line; all-white superstructure, blue rail cloths, light-blue
##   seats, grey decks, dark windows; raked stem, square transom, decks stepping down aft; pilot house with a
##   visor roof, one raked mast, no funnel; a small red canopy aft of the mast; string lights from the jackstaff
##   to the mast to the stern; "GOODTIME III" on both bows (plain text here). The berth: east face of the pier,
##   port side to the quay, bow north (photo of Aug 2019, an undated aerial, the harbor district's page). The
##   ticket office: a single-storey blue-and-white modular building with a blue gable roof at the pier's east
##   edge, long axis north-south, just south of the stern (2025 photo).
## Approximate: every height (scaled from a photo: second deck 4 m, third 7 m, sun deck 9.4 m, pilot-house roof
##   10 m, mast top 15 m above the water); where each house and rail starts and ends along the length; the hull's
##   plan and flare; the foredeck, drawn at second-deck level behind the bulwark; the berth's place along the
##   pier (the stern 3 m north of the ticket office, which puts the bow 12 m north of the south side of Nuevo: the
##   research says "about level" with it); the office's place and size (the mapped building outline 925753252,
##   16.4 x 3.9 m, taken to be it); the office's door, windows and porch; the gangway (no clear photo): a low
##   boarding stage on the quay with a ramp up to it, and a gangway down to a door in the port side.
## No reference: the ship's draft (the hull goes 0.9 m under the water here); the door's place in the side.
## Left out on purpose: the circled "G" emblem at the stem (a brand mark), the web-address banner, flags, the
##   name boards on the pilot-house deck and the stern lettering, people.
## The hull is solid; the stage, ramp, gangway and office are solid. Nothing above the hull's sides is.
##
## ship() builds the vessel at any berth: tools/downtown/landmarks/se_harbor_goodtime_winter.gd reuses it.
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const Lake := preload("res://tools/downtown/lake_shape.gd")

const LEN := 46.0
const BEAM := 12.2
const WHITE := 0xf2f2ee
const BLUE := 0x1b4fa8
const BOOT := 0xc63f27                 # red-orange boot-top
const BLACK := 0x16181b
const GLASS := 0x1c2733
const DECK := 0x8b8e91
const SEAT := 0x9cc4e4
const RED := 0xc7332b
const CABLE := 0xd9b93a
const BULB := 0xfff3d6
const ROPE := 0xc9d3de
const STEEL := 0x9a9c9e
const ALU := 0xd7d9d6
const ROOF_BLUE := 0x2458a6
const INK := Color("#16356e")

## The summer berth. The pier's east face as mapped (tools/downtown/lake_shape.gd: the lake's outline), south to north.
const Q0 := Vector2(-1660.0, -812.7)
const Q1 := Vector2(-1708.9, -883.9)
const Q2 := Vector2(-1780.1, -989.8)
const STERN_AT := 60.0                 # metres along that face from Q0 to the stern
const OFF_QUAY := 0.8                  # water between the quay and the ship's side
## The ticket office: the mapped outline's corners (south-west, south-east, north-east, north-west).
const OFFICE := [Vector2(-1688.4, -842.2), Vector2(-1685.1, -844.3), Vector2(-1693.9, -858.1), Vector2(-1697.3, -856.0)]
## The hull's plan at the sheer: [metres from the stern, half breadth].
const ST := [[0.0, 5.75], [2.5, 6.05], [6.0, 6.1], [27.0, 6.1], [32.0, 5.8], [36.5, 5.0], [41.5, 3.25], [44.2, 1.75], [45.6, 0.6], [46.0, 0.12]]
const DOOR_U := 12.35                  # the boarding door in the port side, metres from the stern

var office_shift := Vector2.ZERO       # previews only: the office moved clear of the mapped block the bake has yet to remove
var P                                  # the kit being added to
var X := Transform3D()                 # ship: local (metres from the stern, metres above the water, metres to starboard) -> world


func L(s: float, y: float, t: float) -> Vector3:
	return X * Vector3(s, y, t)


## A quad a-b-c-d facing away from `ref` (a point behind it).
func qo(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col, ref: Vector3, glow := 0.0, nosnow := 0.0) -> Vector3:
	var n := (b - a).cross(d - a)
	if n.length_squared() < 1e-10:
		n = (c - b).cross(d - b)
	n = n.normalized()
	if n.dot((a + b + c + d) * 0.25 - ref) < 0.0:
		n = -n
	P.add_quad(a, b, c, d, col, glow, nosnow, n)
	return n


## A box beam from p0 to p1: half sizes hy (up) and hz (sideways).
func beam(p0: Vector3, p1: Vector3, hy: float, hz: float, col, side := Vector3.ZERO, glow := 0.0, nosnow := 0.0) -> void:
	var x := (p1 - p0).normalized()
	var z := side if side != Vector3.ZERO else Vector3.UP.cross(x)
	if z.length() < 0.01:
		z = Vector3(1, 0, 0)
	z = (z - x * z.dot(x)).normalized()
	var y := z.cross(x).normalized()
	P.add_box((p0 + p1) * 0.5, Vector3(p0.distance_to(p1) * 0.5, hy, hz), col, Basis(x, y, z), glow, nosnow)


## A box in a frame: from (s0, y0, t0) to (s1, y1, t1).
func box(xf: Transform3D, s0: float, s1: float, y0: float, y1: float, t0: float, t1: float, col, glow := 0.0, nosnow := 0.0) -> void:
	P.add_box(xf * Vector3((s0 + s1) * 0.5, (y0 + y1) * 0.5, (t0 + t1) * 0.5), Vector3(absf(s1 - s0), absf(y1 - y0), absf(t1 - t0)) * 0.5, col, xf.basis, glow, nosnow)


## A ring that is the same on both sides of the centre line, from [[s, half breadth], ...]: up the starboard side
## and back down the port side.
static func sym(st: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for a in st:
		out.append(Vector2(a[0], a[1]))
	for i in range(st.size() - 1, -1, -1):
		out.append(Vector2(st[i][0], -st[i][1]))
	return out


func cap(ring: PackedVector2Array, y: float, col, up: bool) -> void:
	var idx := Geometry2D.triangulate_polygon(ring)
	for i in range(0, idx.size(), 3):
		P.add_tri(L(ring[idx[i]].x, y, ring[idx[i]].y), L(ring[idx[i + 1]].x, y, ring[idx[i + 1]].y), L(ring[idx[i + 2]].x, y, ring[idx[i + 2]].y),
			col, 0.0, 0.0, Vector3.UP if up else Vector3.DOWN)


## Walls from ring r0 at y0 up to ring r1 at y1 (the same number of corners), with a top and an underside if asked.
func loft(r0: PackedVector2Array, y0: float, r1: PackedVector2Array, y1: float, col, top = null, bot = null) -> void:
	var n := r0.size()
	var c := Vector2.ZERO
	for p in r0:
		c += p
	c /= n
	var ref := L(c.x, (y0 + y1) * 0.5, c.y)
	for i in n:
		var j := (i + 1) % n
		if r0[i].distance_to(r0[j]) < 0.01 and r1[i].distance_to(r1[j]) < 0.01:
			continue
		qo(L(r0[i].x, y0, r0[i].y), L(r0[j].x, y0, r0[j].y), L(r1[j].x, y1, r1[j].y), L(r1[i].x, y1, r1[i].y), col, ref)
	if top != null:
		cap(r1, y1, top, true)
	if bot != null:
		cap(r0, y0, bot, false)


## Panes of glass on a wall: the wall's corners (bottom a to b, top d above a, c above b), `n` panes side by side
## between the fractions u0 and u1 along it and v0 and v1 up it.
func panes(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: int, u0: float, u1: float, v0: float, v1: float, ref: Vector3, col = GLASS, glow := 0.0) -> void:
	var nrm := (b - a).cross(d - a).normalized()
	if nrm.dot((a + b + c + d) * 0.25 - ref) < 0.0:
		nrm = -nrm
	var off := nrm * 0.025
	var at := func(u: float, v: float) -> Vector3:
		return a.lerp(b, u).lerp(d.lerp(c, u), v) + off
	var w := (u1 - u0) / n
	for k in n:
		var x0: float = u0 + w * (k + 0.1)
		var x1: float = u0 + w * (k + 0.9)
		P.add_quad(at.call(x0, v0), at.call(x1, v0), at.call(x1, v1), at.call(x0, v1), col, glow, 1.0, nrm)


## A rail along a line of points: a top bar, a post at every point, and a cloth panel below the bar if `cloth`.
func rail(pts: Array, h: float, cloth: bool) -> void:
	for i in pts.size():
		var p: Vector3 = pts[i]
		P.add_cyl(p, p + Vector3(0, h, 0), 0.03, 0.03, WHITE, 4, 0.0, 0.0, false)
		if i == 0:
			continue
		var q: Vector3 = pts[i - 1]
		beam(q + Vector3(0, h, 0), p + Vector3(0, h, 0), 0.03, 0.03, WHITE)
		if cloth:
			beam(q + Vector3(0, h * 0.5, 0), p + Vector3(0, h * 0.5, 0), h * 0.5 - 0.06, 0.012, BLUE)


static func hb(u: float) -> float:
	for i in ST.size() - 1:
		if u <= ST[i + 1][0]:
			return lerpf(ST[i][1], ST[i + 1][1], clampf((u - ST[i][0]) / (ST[i + 1][0] - ST[i][0]), 0.0, 1.0))
	return ST[ST.size() - 1][1]


## How far the sheer has risen towards the bow.
static func rise(u: float) -> float:
	var f := clampf((u - 30.0) / 16.0, 0.0, 1.0)
	return f * f


## The heights of the hull's bands above the water at station u: under the water, the top of the boot-top, of the
## black line, of the lower white, of the blue band, and the sheer.
static func band(j: int, u: float) -> float:
	match j:
		0: return -0.9
		1: return 0.32
		2: return 0.42
		3: return 1.5 + 0.35 * rise(u)
		4: return 2.9 + 0.6 * rise(u)
	return 4.0 + rise(u)


## A point on the hull's skin, in the ship's own frame: station u (metres from the stern at the sheer), height y,
## side (+1 starboard). Forward of the long straight middle the stem rakes aft and the sides draw in towards the water.
static func hl(u: float, y: float, sgn: float) -> Vector3:
	var s := u
	var m := 1.0
	if u > 27.0:
		var stem := LEN - 0.62 * (5.0 - minf(y, 5.0))
		s = 27.0 + (u - 27.0) * (stem - 27.0) / 19.0
		m = 1.0 - 0.3 * ((u - 27.0) / 19.0) * (1.0 - clampf(y / 3.2, 0.0, 1.0))
	return Vector3(s, y, sgn * hb(u) * m)


func hw(u: float, y: float, sgn: float) -> Vector3:
	return X * hl(u, y, sgn)


## The ship. stern: the middle of the transom at the water (world x, z); dir: the way the bow points.
## opts: lit (true: cabin windows glow at night), moor ([bow, stern]: world points on the quay the two lines run to;
## the ship lies port side to).
func ship(lm: LM, stern: Vector2, dir: Vector2, opts := {}) -> void:
	var d := dir.normalized()
	var stb := Vector2(-d.y, d.x)
	X = Transform3D(Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(stb.x, 0, stb.y)), Vector3(stern.x, Lake.WATER_Y, stern.y))
	P = lm.prop
	var was: bool = P.collide
	P.collide = false
	var win_glow: float = 0.45 if opts.get("lit", false) else 0.0
	var nu := ST.size()

	# --- the hull: five bands of colour up each side, the transom, the stem (solid)
	var cols := [BOOT, BLACK, WHITE, BLUE, WHITE]
	for i in nu - 1:
		var u0: float = ST[i][0]
		var u1: float = ST[i + 1][0]
		for j in 5:
			for sgn in [-1.0, 1.0]:
				var a := hw(u0, band(j, u0), sgn)
				var b := hw(u1, band(j, u1), sgn)
				var c := hw(u1, band(j + 1, u1), sgn)
				var e := hw(u0, band(j + 1, u0), sgn)
				var ref := (a + b + c + e) * 0.25
				ref = X * ((X.affine_inverse() * ref) * Vector3(1, 1, 0))
				qo(a, b, c, e, cols[j], ref)
				lm.collide.append_array([a, b, c, a, c, e])
	for j in 5:
		for end in [0, nu - 1]:
			var u: float = ST[end][0]
			var a := hw(u, band(j, u), -1.0)
			var b := hw(u, band(j, u), 1.0)
			var c := hw(u, band(j + 1, u), 1.0)
			var e := hw(u, band(j + 1, u), -1.0)
			qo(a, b, c, e, cols[j], L(LEN * 0.5, 2.0, 0.0))
			lm.collide.append_array([a, b, c, a, c, e])

	# --- the deck at second-deck level, stem to stern; forward it lies behind the bulwark
	var deck := PackedVector2Array()
	for i in nu:
		var p := hl(ST[i][0], 4.0, 1.0)
		deck.append(Vector2(p.x, p.z))
	for i in range(nu - 1, -1, -1):
		var p := hl(ST[i][0], 4.0, -1.0)
		deck.append(Vector2(p.x, p.z))
	cap(deck, 4.0, DECK, true)
	for i in nu - 1:                                      # the inside of the bulwark
		var u0: float = ST[i][0]
		var u1: float = ST[i + 1][0]
		if rise(u1) < 0.01:
			continue
		for sgn in [-1.0, 1.0]:
			var a := hw(u0, 4.0, sgn)
			var b := hw(u1, 4.0, sgn)
			qo(a, b, hw(u1, band(5, u1), sgn), hw(u0, band(5, u0), sgn), WHITE, a + (a - L(LEN * 0.5, 4.0, 0.0)) * 2.0)
	for sgn in [-1.0, 1.0]:                               # the pipe rail on the bulwark
		var pts := []
		for u in [30.0, 33.0, 36.5, 39.0, 41.5, 44.2, 45.7]:
			pts.append(hw(u, band(5, u), sgn))
		rail(pts, 0.55, false)

	# --- main-deck windows in the blue band, and the boarding door in the port side
	for sgn in [-1.0, 1.0]:
		for k in 16:
			var u0: float = 5.2 + 1.65 * k
			var u1: float = u0 + 1.1
			var is_door: bool = sgn < 0.0 and absf((u0 + u1) * 0.5 - DOOR_U) < 0.8
			if is_door:
				u0 = DOOR_U - 0.65
				u1 = DOOR_U + 0.65
			var y0: float = 1.32 if is_door else 1.85 + 0.35 * rise(u0)
			var y1: float = 3.3 if is_door else 2.62 + 0.6 * rise(u0)
			var a := hw(u0, y0, sgn)
			var b := hw(u1, y0, sgn)
			panes(a, b, hw(u1, y1, sgn), hw(u0, y1, sgn), 1, -0.125, 1.125, 0.0, 1.0, L(LEN * 0.5, 2.0, 0.0), 0x101a26 if is_door else GLASS, 0.0 if is_door else win_glow)

	# --- second deck: blue rail cloths round the open after part, posts and two raked braces up to the third deck
	for sgn in [-1.0, 1.0]:
		var pts := []
		for u in [29.4, 27.0, 23.5, 20.0, 16.5, 13.0, 9.5, 6.0, 2.5, 0.35]:
			pts.append(hw(u, 4.0, sgn) - X.basis.z * (0.06 * sgn))
		rail(pts, 1.05, true)
		for u in [6.6, 10.0, 13.5, 17.0, 20.5, 24.0, 27.0]:
			P.add_cyl(L(u, 4.0, 5.9 * sgn), L(u, 6.85, 5.9 * sgn), 0.07, 0.07, WHITE, 5, 0.0, 0.0, false)
		beam(L(25.6, 6.85, 5.95 * sgn), L(22.4, 4.05, 5.95 * sgn), 0.36, 0.07, WHITE, X.basis.z)
		beam(L(13.2, 6.85, 5.95 * sgn), L(10.0, 4.05, 5.95 * sgn), 0.36, 0.07, WHITE, X.basis.z)
	rail([hw(0.35, 4.0, -1.0) + X.basis.z * 0.06, hw(0.35, 4.0, 1.0) - X.basis.z * 0.06], 1.05, true)

	# --- the forward lounge on the second deck: raked front windows, side windows
	var lo0 := sym([[29.4, 5.0], [33.5, 4.75], [36.4, 3.7], [37.3, 2.9]])
	var lo1 := sym([[29.4, 5.0], [33.5, 4.75], [35.9, 3.7], [36.5, 2.9]])
	loft(lo0, 4.0, lo1, 6.85, WHITE)
	var lref := L(33.0, 5.4, 0.0)
	for i in 8:
		var j := (i + 1) % 8
		var a := L(lo0[i].x, 4.0, lo0[i].y)
		var b := L(lo0[j].x, 4.0, lo0[j].y)
		var c := L(lo1[j].x, 6.85, lo1[j].y)
		var e := L(lo1[i].x, 6.85, lo1[i].y)
		match i:
			0, 6: panes(a, b, c, e, 3, 0.06, 0.97, 0.33, 0.8, lref, GLASS, win_glow)
			1, 5: panes(a, b, c, e, 2, 0.03, 0.97, 0.33, 0.8, lref, GLASS, win_glow)
			2, 4: panes(a, b, c, e, 1, 0.0, 1.0, 0.3, 0.84, lref, GLASS, win_glow)
			3: panes(a, b, c, e, 4, 0.02, 0.98, 0.3, 0.84, lref, GLASS, win_glow)
			7: panes(a, b, c, e, 1, 0.42, 0.58, 0.02, 0.72, lref, 0x101a26)

	# --- third deck: the slab (its underside is the second deck's ceiling), rails, seats on the open after part
	var d3 := sym([[6.0, 6.1], [27.0, 6.1], [32.0, 5.6], [35.5, 4.6], [37.9, 3.2]])
	loft(d3, 6.85, d3, 7.0, WHITE, DECK, WHITE)
	for sgn in [-1.0, 1.0]:
		var pts := []
		for st in [[31.0, 5.72], [27.0, 6.04], [23.5, 6.04], [20.0, 6.04], [16.5, 6.04], [13.0, 6.04], [9.5, 6.04], [6.06, 6.04]]:
			pts.append(L(st[0], 7.0, st[1] * sgn))
		rail(pts, 1.0, true)
		rail([L(31.0, 7.0, 5.72 * sgn), L(32.0, 7.0, 5.54 * sgn), L(35.5, 7.0, 4.54 * sgn), L(37.84, 7.0, 3.16 * sgn)], 1.0, false)
		for k in 7:
			var u: float = 7.6 + 1.65 * k
			box(X, u, u + 0.45, 7.0, 7.42, 0.7 * sgn, 5.2 * sgn, SEAT)
			box(X, u, u + 0.07, 7.42, 7.85, 0.7 * sgn, 5.2 * sgn, SEAT)
	rail([L(6.06, 7.0, -6.04), L(6.06, 7.0, -2.0), L(6.06, 7.0, 2.0), L(6.06, 7.0, 6.04)], 1.0, true)
	rail([L(37.84, 7.0, -3.16), L(37.84, 7.0, 0.0), L(37.84, 7.0, 3.16)], 1.0, false)

	# --- the house behind the pilot house; its roof is the sun deck (the fourth deck)
	var hs := sym([[19.8, 4.2], [31.3, 4.2]])
	loft(hs, 7.0, hs, 9.4, WHITE, DECK)
	var href := L(25.5, 8.2, 0.0)
	for sgn in [-1.0, 1.0]:
		panes(L(19.8, 7.0, 4.2 * sgn), L(31.3, 7.0, 4.2 * sgn), L(31.3, 9.4, 4.2 * sgn), L(19.8, 9.4, 4.2 * sgn), 6, 0.04, 0.96, 0.38, 0.8, href, GLASS, win_glow)
		rail([L(31.2, 9.4, 4.14 * sgn), L(27.4, 9.4, 4.14 * sgn), L(23.6, 9.4, 4.14 * sgn), L(19.86, 9.4, 4.14 * sgn)], 1.0, true)
		for k in 3:
			var u: float = 21.0 + 1.7 * k
			box(X, u, u + 0.45, 9.4, 9.82, 0.6 * sgn, 3.5 * sgn, SEAT)
			box(X, u, u + 0.07, 9.82, 10.25, 0.6 * sgn, 3.5 * sgn, SEAT)
	rail([L(19.86, 9.4, -4.14), L(19.86, 9.4, 0.0), L(19.86, 9.4, 4.14)], 1.0, true)
	panes(L(19.8, 7.0, 4.2), L(19.8, 7.0, -4.2), L(19.8, 9.4, -4.2), L(19.8, 9.4, 4.2), 1, 0.44, 0.56, 0.02, 0.85, href, 0x101a26)
	# the red canopy aft of the mast
	box(X, 27.4, 30.6, 11.5, 11.6, -2.3, 2.3, RED)
	for sgn in [-1.0, 1.0]:
		for u in [27.6, 30.4]:
			P.add_cyl(L(u, 9.4, 2.15 * sgn), L(u, 11.5, 2.15 * sgn), 0.04, 0.04, WHITE, 4, 0.0, 0.0, false)

	# --- the pilot house: windows all round, the visor roof, the mast
	var ph := sym([[31.3, 4.2], [35.0, 3.9], [36.9, 2.4]])
	loft(ph, 7.0, ph, 9.9, WHITE)
	var pref := L(34.0, 8.5, 0.0)
	for i in 6:
		var j := (i + 1) % 6
		if i == 5:
			continue                                     # the after wall is the house
		var a := L(ph[i].x, 7.0, ph[i].y)
		var b := L(ph[j].x, 7.0, ph[j].y)
		panes(a, b, b + Vector3(0, 2.9, 0), a + Vector3(0, 2.9, 0), [3, 2, 4, 2, 3][i], 0.04, 0.96, 0.44, 0.86, pref, GLASS, win_glow * 0.5)
	var vis := sym([[30.9, 4.75], [35.4, 4.55], [37.8, 2.8]])
	loft(vis, 9.9, vis, 10.12, WHITE, WHITE, WHITE)
	var mast0 := L(33.2, 10.12, 0.0)
	var mast1 := L(32.0, 15.0, 0.0)
	P.add_cyl(mast0, mast1, 0.17, 0.07, WHITE, 6)
	beam(L(32.55, 12.8, -1.3), L(32.55, 12.8, 1.3), 0.05, 0.05, WHITE)
	box(X, 33.2, 33.5, 11.25, 11.4, -0.75, 0.75, WHITE)          # the radar scanner
	box(X, 32.9, 33.3, 11.1, 11.25, -0.1, 0.1, WHITE)

	# --- the jackstaff, the stern staff and the string of lights between them over the mast (lit at night)
	var jack0 := hw(45.3, band(5, 45.3), 0.0)
	var jack1 := L(46.5, 7.6, 0.0)
	P.add_cyl(jack0, jack1, 0.05, 0.03, WHITE, 5)
	var staff1 := L(-0.9, 7.3, 0.0)
	P.add_cyl(L(0.3, 4.0, 0.0), staff1, 0.045, 0.03, WHITE, 5)
	for run in [[jack1, mast1, 0.6], [mast1, staff1, 1.4]]:
		var a: Vector3 = run[0]
		var b: Vector3 = run[1]
		var n := int(round(a.distance_to(b) / 0.8))
		var prev := a
		for k in range(1, n + 1):
			var f := float(k) / n
			var p := a.lerp(b, f) - Vector3(0, float(run[2]) * 4.0 * f * (1.0 - f), 0)
			if k % 3 == 0 or k == n:
				P.add_cyl(prev, p, 0.018, 0.018, CABLE, 3, 0.0, 1.0, false)
				prev = p
			if k < n:
				P.add_sphere(p - Vector3(0, 0.07, 0), 0.06, BULB, 1.0, 1.0, 4, 2)

	# --- the name on both bows, plain text on the white strake above the blue band, lying on the plating
	for sgn in [-1.0, 1.0]:
		var ua := 36.9
		var ub := 41.1
		var p00 := hw(ua, band(4, ua) + 0.2, sgn)
		var p10 := hw(ub, band(4, ub) + 0.2, sgn)
		var p01 := hw(ua, band(5, ua) - 0.2, sgn)
		var p11 := hw(ub, band(5, ub) - 0.2, sgn)
		var nrm := (p10 - p00).cross(p01 - p00).normalized()
		if nrm.dot(X.basis.z) * sgn < 0.0:
			nrm = -nrm
		var up := ((p01 + p11) - (p00 + p10)).normalized()
		up = (up - nrm * up.dot(nrm)).normalized()
		var lab: Label3D = lm.sign("GOODTIME III", (p00 + p10 + p01 + p11) * 0.25 + nrm * 0.05, 0.0, 0.62, Color("#1b2430"))
		lab.basis = Basis(up.cross(nrm), up, nrm)
		lab.name = "Sign_GOODTIME_III_%s" % ("stbd" if sgn > 0.0 else "port")

	# --- the mooring lines, bow and stern, from the port side to the quay
	var moor: Array = opts.get("moor", [])
	if moor.size() == 2:
		P.add_cyl(hw(42.6, band(5, 42.6) - 0.15, -1.0), moor[0], 0.035, 0.035, ROPE, 4, 0.0, 0.0, false)
		P.add_cyl(hw(0.9, 3.4, -1.0), moor[1], 0.035, 0.035, ROPE, 4, 0.0, 0.0, false)
	P.collide = was


func build(lm: LM) -> void:
	lm.label = 1
	P = lm.prop
	var d1 := (Q1 - Q0).normalized()
	var d2 := (Q2 - Q1).normalized()
	var len1 := Q0.distance_to(Q1)
	# The ship lies along the chord of the quay face between its stern and its bow (the face bends half a degree
	# at Q1), OFF_QUAY clear of it.
	var stern_q := Q0 + d1 * STERN_AT
	var bow_q := Q1 + d2 * (STERN_AT + LEN - len1)
	var dir := (bow_q - stern_q).normalized()
	var east := Vector2(-dir.y, dir.x)
	var stern := stern_q + east * (OFF_QUAY + BEAM * 0.5)
	# The quay's bollards (tools/downtown/landmarks/harbor.gd: every 3 m, 0.6 m in from the edge): the lines go to
	# the one just ahead of the bow and the one just astern.
	var w1 := Vector2(d1.y, -d1.x)
	var w2 := Vector2(d2.y, -d2.x)
	var gap1 := (len1 - 1.6) / roundf((len1 - 1.6) / 3.0)
	var len2 := Q1.distance_to(Q2)
	var gap2 := (len2 - 1.6) / roundf((len2 - 1.6) / 3.0)
	var k_bow := ceilf((STERN_AT + LEN + 1.5 - len1 - 0.8) / gap2)
	var k_stern := floorf((STERN_AT - 1.0 - 0.8) / gap1)
	var bow_b := Q1 + d2 * (0.8 + k_bow * gap2) + w2 * 0.6
	var stern_b := Q0 + d1 * (0.8 + k_stern * gap1) + w1 * 0.6
	ship(lm, stern, dir, {"lit": true, "moor": [Vector3(bow_b.x, 0.6, bow_b.y), Vector3(stern_b.x, 0.6, stern_b.y)]})
	_boarding(d1, gap1)
	# (the ticket office stands all year: tools/downtown/landmarks/harbor_office.gd builds it with office() below)


## The boarding stage, ramp and gangway. The stage stands between two bollards and covers the chain between them;
## the ramp comes up to it from the south along the chain's landward side; the gangway goes down from it, slanting
## forward, to the door in the ship's port side.
func _boarding(d1: Vector2, gap1: float) -> void:
	var k := floorf((STERN_AT + DOOR_U - 3.4 - 0.8) / gap1)
	var s_mid := 0.8 + (k + 0.5) * gap1                    # half way between two bollards
	var e1 := Vector2(-d1.y, d1.x)
	var Q := Transform3D(Basis(Vector3(d1.x, 0, d1.y), Vector3.UP, Vector3(e1.x, 0, e1.y)), Vector3(Q0.x, 0.0, Q0.y))
	var top := 0.62
	var s0 := s_mid - 1.2
	var s1 := s_mid + 1.2
	box(Q, s0, s1, 0.0, top, -1.95, -0.15, STEEL)
	# the ramp: a deck on two side walls
	var r0 := s0 - 3.4
	for t in [-1.95, -0.95]:
		P.add_tri(Q * Vector3(r0, 0.0, t), Q * Vector3(s0, 0.0, t), Q * Vector3(s0, top, t), STEEL, 0.0, 0.0, Q.basis.z * (-1.0 if t < -1.5 else 1.0))
	beam(Q * Vector3(r0, 0.0, -1.45), Q * Vector3(s0, top, -1.45), 0.025, 0.5, STEEL, Q.basis.z)
	for t in [-1.92, -0.98]:
		_handrail(Q * Vector3(r0 + 0.2, 0.04, t), Q * Vector3(s0, top, t), 3)
	_handrail(Q * Vector3(s0, top, -1.92), Q * Vector3(s1 - 0.03, top, -1.92), 2)
	_handrail(Q * Vector3(s1 - 0.03, top, -1.92), Q * Vector3(s1 - 0.03, top, -0.2), 2)
	_handrail(Q * Vector3(s0, top, -0.98), Q * Vector3(s0, top, -0.2), 1)
	# the gangway
	var a := Q * Vector3(s_mid - 0.3, top + 0.03, -0.45)
	var b := hw(DOOR_U, 1.36, -1.0) + X.basis.z * 0.25
	var side := Vector3.UP.cross((b - a).normalized()).normalized()
	beam(a, b, 0.035, 0.55, ALU, side)
	for sgn in [-1.0, 1.0]:
		_handrail(a + side * (0.52 * sgn), b + side * (0.52 * sgn) - X.basis.z * 0.3, 3, ALU)


func _handrail(a: Vector3, b: Vector3, posts: int, col = 0x2b2e32) -> void:
	var up := Vector3(0, 1.0, 0)
	beam(a + up, b + up, 0.03, 0.03, col)
	for i in posts + 1:
		var p := a.lerp(b, float(i) / posts)
		P.add_cyl(p, p + up, 0.03, 0.03, col, 4, 0.0, 0.0, false)


## The ticket office: a single-storey modular building, blue below and white above, with a blue gable roof; the
## door, the ticket window and a small railed porch at its north end, towards the ship.
func office(lm: LM) -> void:
	var c := Vector2.ZERO
	for p in OFFICE:
		c += p + office_shift
	c /= 4.0
	var south: Vector2 = (OFFICE[0] + OFFICE[1]) * 0.5
	var north: Vector2 = (OFFICE[2] + OFFICE[3]) * 0.5
	var ax := (north - south).normalized()
	var ea := Vector2(-ax.y, ax.x)
	var hl_ := south.distance_to(north) * 0.5
	var hw_ := OFFICE[0].distance_to(OFFICE[1]) * 0.5
	var O := Transform3D(Basis(Vector3(ax.x, 0, ax.y), Vector3.UP, Vector3(ea.x, 0, ea.y)), Vector3(c.x, 0.0, c.y))
	box(O, -hl_, hl_, 0.0, 0.4, -hw_, hw_, WHITE)
	box(O, -hl_, hl_, 0.4, 2.05, -hw_, hw_, 0x2a5fb4)
	box(O, -hl_, hl_, 2.05, 2.75, -hw_, hw_, WHITE)
	var ridge := 3.72
	for sgn in [-1.0, 1.0]:
		beam(O * Vector3(0.0, 2.64, (hw_ + 0.28) * sgn), O * Vector3(0.0, ridge + 0.03, 0.0), 0.04, hl_ + 0.3, ROOF_BLUE, O.basis.x)
		P.add_tri(O * Vector3(hl_ * sgn, 2.75, -hw_), O * Vector3(hl_ * sgn, 2.75, hw_), O * Vector3(hl_ * sgn, ridge, 0.0), WHITE, 0.0, 0.0, O.basis.x * sgn)
	var ref := O * Vector3(0, 1.5, 0)
	# east and west walls: windows
	for sgn in [-1.0, 1.0]:
		panes(O * Vector3(-hl_, 0.0, hw_ * sgn), O * Vector3(hl_, 0.0, hw_ * sgn), O * Vector3(hl_, 2.75, hw_ * sgn), O * Vector3(-hl_, 2.75, hw_ * sgn),
			5, 0.08, 0.92, 0.42, 0.7, ref, GLASS, 0.3)
	# the north end: door and ticket window; the south end: a window
	var n0 := O * Vector3(hl_, 0.0, -hw_)
	var n1 := O * Vector3(hl_, 0.0, hw_)
	var up := Vector3(0, 2.75, 0)
	panes(n0, n1, n1 + up, n0 + up, 1, 0.14, 0.4, 0.15, 0.78, ref, 0x16263c)
	panes(n0, n1, n1 + up, n0 + up, 1, 0.52, 0.86, 0.4, 0.7, ref, GLASS, 0.5)
	var s0 := O * Vector3(-hl_, 0.0, hw_)
	var s1 := O * Vector3(-hl_, 0.0, -hw_)
	panes(s0, s1, s1 + up, s0 + up, 1, 0.3, 0.7, 0.42, 0.7, ref, GLASS, 0.3)
	# the porch: a low deck, white rails, a step down to the quay on its north side
	var p0 := hl_
	var p1 := hl_ + 1.5
	box(O, p0, p1, 0.0, 0.4, -hw_, hw_, 0xdcdad2)
	box(O, p1, p1 + 0.35, 0.0, 0.2, -hw_ + 0.2, 0.3, 0xdcdad2)
	for sgn in [-1.0, 1.0]:
		_handrail(O * Vector3(p0, 0.4, (hw_ - 0.05) * sgn), O * Vector3(p1 - 0.05, 0.4, (hw_ - 0.05) * sgn), 2, WHITE)
	_handrail(O * Vector3(p1 - 0.05, 0.4, 0.4), O * Vector3(p1 - 0.05, 0.4, hw_ - 0.05), 1, WHITE)
	# the name on both gable ends and TICKETS on the north end and on the side towards the ship, plain text
	for sgn in [-1.0, 1.0]:
		var f: Vector2 = ax * sgn
		var at := O * Vector3((hl_ + 0.03) * sgn, 3.02, 0.0)
		lm.sign("GOODTIME III", at, atan2(f.x, f.y), 0.3, INK)
	lm.sign("TICKETS", O * Vector3(hl_ + 0.03, 2.4, 0.9), atan2(ax.x, ax.y), 0.3, INK)
	lm.sign("TICKETS", O * Vector3(0.0, 2.4, hw_ + 0.03), atan2(ea.x, ea.y), 0.36, INK)
