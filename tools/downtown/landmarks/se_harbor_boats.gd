extends RefCounted
## Seasonal (key "harbor_boats", scripts/downtown/seasons.gd: 1 May to 31 Oct): North Coast Harbor Marina in
## season. Twelve boats in the slips of the floating docks, and the 2026 rentals: a rack of orange kayaks, one
## swan pedal boat and one duck pedal boat.
## Sources and labels: research/downtown-2026-12-05-harbor-seasons.md, section 2; what was built and why:
## research/downtown-2026-12-05-seasons-build-harbor.md.
## Verified (photos of 2019 to 2024): mostly white motor cruisers and express yachts, a minority of sailboats, an
##   occasional dark hull, larger yachts on the outer docks; the docks stand empty out of season. The 2026
##   rentals (photos of summer and 1 Oct 2026): orange sit-on-top kayaks stacked on a rack, a white swan pedal
##   boat with a black face and an orange-red bill, a yellow duck pedal boat with a brown deck, kept by the
##   marina office in the basin's south-east corner.
## Approximate: how many boats and which slips (an ordinary summer day: 12 in 53 slips, at the south end; the
##   real number changes daily); every boat's size and shape (plain forms by rule, varied by a hash: no real
##   boat is copied); the pedal boats' size (2.5 x 1.5 m, 1.7 m to the swan's head) and the kayaks' (3.2 m);
##   where the rack and the pedal boats are (the real rack is on the south dock beside the gangway: here it is
##   on the office's platform, which the map has as a fixed deck at street level; the pedal boats lie at the
##   nearest floating dock, stern to it).
## No reference: the rack's form and the number of kayaks on it (8).
## Left out on purpose: boat names and registration numbers, makers' marks, flags, people, the marina's work boat.
## The slips are those of the map's floating docks (tools/downtown/lake_shape.gd decks(): the dock lines below are
## the mapped ones, each 4 m wide): every boat lies in open water beside a finger, clear of docks and gangways.
## Hulls, decks and cabins are solid; masts, rails and the kayaks are not.
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const Lake := preload("res://tools/downtown/lake_shape.gd")

const HALF_DOCK := 2.0
const WHITE := 0xf4f4f0
const NAVY := 0x1c2d4a
const DARK := 0x262b31
const GLASS := 0x1a242e
const TEAK := 0xb89a72
const ALU := 0xcfd3d6
const COVER := 0x24509a               # sail covers and canvas
const ORANGE := 0xf07a1c

## The mapped floating docks used here (world x, z). A-dock: the middle spine, crossed by four fingers; the east
## dock along the pier (fingers B1 to B3 of seven, root on the spine, tip west); the west dock (fingers C4 and C5 of
## five, root on the spine, tip east; the spine itself); the dock along the basin's south wall.
const A_F2 := [Vector2(-1758.0, -792.2), Vector2(-1736.4, -806.5)]          # west tip, east tip
const A_F3 := [Vector2(-1751.6, -782.5), Vector2(-1730.1, -796.9)]
const A_F4 := [Vector2(-1745.2, -772.9), Vector2(-1723.7, -787.2)]
const SOUTH := [Vector2(-1727.6, -769.3), Vector2(-1690.1, -794.4)]
const B1 := [Vector2(-1695.8, -802.7), Vector2(-1704.4, -796.8)]
const B2 := [Vector2(-1700.9, -810.2), Vector2(-1709.3, -804.7)]
const B3 := [Vector2(-1706.2, -817.9), Vector2(-1714.6, -812.3)]
const C4 := [Vector2(-1775.0, -745.7), Vector2(-1764.3, -752.7)]
const C5 := [Vector2(-1768.6, -736.3), Vector2(-1757.7, -743.7)]
const C_SPINE := [Vector2(-1799.8, -782.7), Vector2(-1761.7, -726.0)]      # north end, south end
## The marina office's platform (a fixed deck at street level): its north edge, west corner to east corner.
const PLATFORM := [Vector2(-1740.4, -763.4), Vector2(-1730.0, -770.0)]

var lm: LM
var P
var X := Transform3D()                 # the boat being built: local (metres forward of its middle, above the water, to starboard) -> world
var hard := true                       # whether loft() and cap() add collision


static func h01(i: int, salt: int) -> float:
	var h := (i * 73856093) ^ (salt * 19349663) ^ 0x5bd1e995
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xffff) / 65536.0


func L(s: float, y: float, t: float) -> Vector3:
	return X * Vector3(s, y, t)


func qo(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col, ref: Vector3, solid := false) -> void:
	var n := (b - a).cross(d - a)
	if n.length_squared() < 1e-10:
		n = (c - b).cross(d - b)
	n = n.normalized()
	if n.dot((a + b + c + d) * 0.25 - ref) < 0.0:
		n = -n
	P.add_quad(a, b, c, d, col, 0.0, 0.0, n)
	if solid:
		lm.collide.append_array([a, b, c, a, c, d])


func beam(p0: Vector3, p1: Vector3, hy: float, hz: float, col, side := Vector3.ZERO) -> void:
	var x := (p1 - p0).normalized()
	var z := side if side != Vector3.ZERO else Vector3.UP.cross(x)
	if z.length() < 0.01:
		z = Vector3(1, 0, 0)
	z = (z - x * z.dot(x)).normalized()
	P.add_box((p0 + p1) * 0.5, Vector3(p0.distance_to(p1) * 0.5, hy, hz), col, Basis(x, z.cross(x).normalized(), z))


func box(s0: float, s1: float, y0: float, y1: float, t0: float, t1: float, col) -> void:
	P.add_box(X * Vector3((s0 + s1) * 0.5, (y0 + y1) * 0.5, (t0 + t1) * 0.5), Vector3(absf(s1 - s0), absf(y1 - y0), absf(t1 - t0)) * 0.5, col, X.basis)


static func sym(st: Array, ks := 1.0, kt := 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for a in st:
		out.append(Vector2(a[0] * ks, a[1] * kt))
	for i in range(st.size() - 1, -1, -1):
		out.append(Vector2(st[i][0] * ks, -st[i][1] * kt))
	return out


func cap(ring: PackedVector2Array, y: float, col) -> void:
	var idx := Geometry2D.triangulate_polygon(ring)
	for i in range(0, idx.size(), 3):
		var a := L(ring[idx[i]].x, y, ring[idx[i]].y)
		var b := L(ring[idx[i + 1]].x, y, ring[idx[i + 1]].y)
		var c := L(ring[idx[i + 2]].x, y, ring[idx[i + 2]].y)
		P.add_tri(a, b, c, col, 0.0, 0.0, Vector3.UP)
		if hard:
			lm.collide.append_array([a, b, c])


## Walls from ring r0 at y0 up to ring r1 at y1, and a top if asked. `glass`: the edges drawn as dark glass.
func loft(r0: PackedVector2Array, y0: float, r1: PackedVector2Array, y1: float, col, top = null, glass := []) -> void:
	var n := r0.size()
	var c := Vector2.ZERO
	for p in r0:
		c += p
	c /= n
	var ref := L(c.x, (y0 + y1) * 0.5, c.y)
	for i in n:
		var j := (i + 1) % n
		qo(L(r0[i].x, y0, r0[i].y), L(r0[j].x, y0, r0[j].y), L(r1[j].x, y1, r1[j].y), L(r1[i].x, y1, r1[i].y), GLASS if glass.has(i) else col, ref, hard)
	if top != null:
		cap(r1, y1, top)


## A dark strip of windows on wall edge i of a loft, between the fractions v0 and v1 up the wall.
func strip(r0: PackedVector2Array, y0: float, r1: PackedVector2Array, y1: float, i: int, u0: float, u1: float, v0: float, v1: float) -> void:
	var j := (i + 1) % r0.size()
	var a := L(r0[i].x, y0, r0[i].y)
	var b := L(r0[j].x, y0, r0[j].y)
	var c := L(r1[j].x, y1, r1[j].y)
	var d := L(r1[i].x, y1, r1[i].y)
	var ctr := Vector2.ZERO
	for p in r0:
		ctr += p
	ctr /= r0.size()
	var ref := L(ctr.x, (y0 + y1) * 0.5, ctr.y)
	var nrm := (b - a).cross(d - a).normalized()
	if nrm.dot((a + b + c + d) * 0.25 - ref) < 0.0:
		nrm = -nrm
	var at := func(u: float, v: float) -> Vector3:
		return a.lerp(b, u).lerp(d.lerp(c, u), v) + nrm * 0.02
	P.add_quad(at.call(u0, v0), at.call(u1, v0), at.call(u1, v1), at.call(u0, v1), GLASS, 0.0, 1.0, nrm)


## The frame of a boat whose middle is at c (world x, z), bow towards dir.
func frame(c: Vector2, dir: Vector2) -> void:
	var d := dir.normalized()
	X = Transform3D(Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(-d.y, 0, d.x)), Vector3(c.x, Lake.WATER_Y, c.y))


## A hull: plan stations [fraction of the length from the middle, fraction of the half beam], freeboard aft and at
## the bow. Two bands of colour (the bottom paint and the topsides), a transom and a deck. Returns the sheer's
## height at a station.
func hull(st: Array, len: float, beam_w: float, fa: float, fb: float, col, bottom, deck_col) -> Callable:
	var sheer := func(s: float) -> float:
		var f := clampf((s / len + 0.15) / 0.65, 0.0, 1.0)
		return lerpf(fa, fb, f * f)
	var n := st.size()
	var pt := func(i: int, sgn: float, lev: int) -> Vector3:      # 0: under water, 1: top of the bottom paint, 2: the sheer
		var s: float = st[i][0] * len
		var t: float = st[i][1] * beam_w * 0.5 * sgn
		var top: float = sheer.call(s)
		var s_wl: float = s - (0.09 * len * maxf(0.0, st[i][0] - 0.1) / 0.4)      # the stem rakes
		var low := Vector3(s_wl, -0.3, t * 0.8)
		var hi := Vector3(s, top, t)
		if lev == 0:
			return X * low
		if lev == 2:
			return X * hi
		return X * low.lerp(hi, 0.42 / (top + 0.3))
	for i in n - 1:
		for sgn in [-1.0, 1.0]:
			for lev in 2:
				var a: Vector3 = pt.call(i, sgn, lev)
				var b: Vector3 = pt.call(i + 1, sgn, lev)
				var c: Vector3 = pt.call(i + 1, sgn, lev + 1)
				var d: Vector3 = pt.call(i, sgn, lev + 1)
				var m := (a + b + c + d) * 0.25
				qo(a, b, c, d, bottom if lev == 0 else col, X * ((X.affine_inverse() * m) * Vector3(1, 1, 0)), true)
	for lev in 2:                                                # the transom
		qo(pt.call(0, -1.0, lev), pt.call(0, 1.0, lev), pt.call(0, 1.0, lev + 1), pt.call(0, -1.0, lev + 1), bottom if lev == 0 else col, L(0, 0.5, 0), true)
	var ring := sym(st, len, beam_w * 0.5)
	var idx := Geometry2D.triangulate_polygon(ring)
	for i in range(0, idx.size(), 3):
		var tri := []
		for k in 3:
			var q: Vector2 = ring[idx[i + k]]
			tri.append(L(q.x, sheer.call(q.x), q.y))
		P.add_tri(tri[0], tri[1], tri[2], deck_col, 0.0, 0.0, Vector3.UP)
		lm.collide.append_array(tri)
	return sheer


## A rail round the foredeck: a bar on short posts from `from` (fraction of the length) round the bow.
func pulpit(st: Array, len: float, beam_w: float, sheer: Callable, from: float, h: float) -> void:
	for sgn in [-1.0, 1.0]:
		var prev := Vector3.ZERO
		var have := false
		for a in st:
			if a[0] < from:
				continue
			var s: float = a[0] * len
			var p := L(s - 0.04 * len * (1.0 if a[0] > 0.45 else 0.0), sheer.call(s), a[1] * beam_w * 0.5 * sgn * 0.94)
			P.add_cyl(p, p + Vector3(0, h, 0), 0.018, 0.018, ALU, 3, 0.0, 0.0, false)
			if have:
				P.add_cyl(prev + Vector3(0, h, 0), p + Vector3(0, h, 0), 0.018, 0.018, ALU, 3, 0.0, 0.0, false)
			prev = p
			have = true


## A motor cruiser. kind 0: express (low cabin, a radar arch over the cockpit); 1: flybridge (an upper helm under a
## canvas top); 2: hardtop (a long cabin).
func cruiser(len: float, beam_w: float, kind: int, hull_col: int, bottom: int, k: float) -> void:
	var st := [[-0.5, 0.86], [-0.42, 0.97], [-0.1, 1.0], [0.15, 0.93], [0.32, 0.68], [0.43, 0.36], [0.5, 0.03]]
	var fa := 0.075 * len + 0.3
	var sheer := hull(st, len, beam_w, fa, fa + 0.04 * len, hull_col, bottom, WHITE)
	var hb := beam_w * 0.5
	box(-0.5 * len - 0.55, -0.5 * len, 0.22, 0.3, -hb * 0.8, hb * 0.8, TEAK)          # the swim platform
	var aft: float = -0.3 if kind == 2 else -0.12 - 0.06 * k
	var hc := 0.95 + 0.022 * len
	var y0 := fa - 0.05
	var r0 := sym([[aft, 0.74], [0.2, 0.7], [0.31, 0.42]], len, hb)
	var r1 := sym([[aft, 0.7], [0.13, 0.64], [0.2, 0.4]], len, hb)
	loft(r0, y0, r1, y0 + hc, WHITE, WHITE, [1, 2, 3])                              # the windscreen wraps the front
	for i in [0, 4]:
		strip(r0, y0, r1, y0 + hc, i, 0.1, 0.94, 0.45, 0.82)
	var roof := y0 + hc
	match kind:
		0:
			var s := (aft - 0.1) * len
			for sgn in [-1.0, 1.0]:
				beam(L(s - 0.25, fa, hb * 0.78 * sgn), L(s + 0.35, roof + 0.55, hb * 0.62 * sgn), 0.05, 0.16, WHITE, X.basis.x)
			beam(L(s + 0.35, roof + 0.55, -hb * 0.62), L(s + 0.35, roof + 0.55, hb * 0.62), 0.05, 0.16, WHITE, X.basis.x)
		1:
			var f0 := sym([[aft + 0.02, 0.6], [0.08, 0.56], [0.13, 0.36]], len, hb)
			var f1 := sym([[aft + 0.02, 0.6], [0.05, 0.56], [0.08, 0.36]], len, hb)
			loft(f0, roof, f1, roof + 0.7, WHITE, null, [1, 2, 3])
			box((aft + 0.01) * len, 0.07 * len, roof + 1.85, roof + 1.93, -hb * 0.66, hb * 0.66, COVER if k > 0.5 else WHITE)
			for sgn in [-1.0, 1.0]:
				for s in [(aft + 0.03) * len, 0.05 * len]:
					P.add_cyl(L(s, roof, hb * 0.6 * sgn), L(s, roof + 1.85, hb * 0.6 * sgn), 0.025, 0.025, ALU, 3, 0.0, 0.0, false)
		2:
			box(-0.31 * len, 0.16 * len, roof, roof + 0.07, -hb * 0.78, hb * 0.78, WHITE)
			P.add_cyl(L(-0.05 * len, roof, 0.0), L(-0.08 * len, roof + 0.9, 0.0), 0.05, 0.03, WHITE, 4, 0.0, 0.0, false)
			box(-0.08 * len - 0.25, -0.08 * len + 0.25, roof + 0.9, roof + 1.0, -0.06, 0.06, WHITE)
	pulpit(st, len, beam_w, sheer, 0.14, 0.55)


## A sailboat at rest: a low cabin trunk, a bare mast with its stays, the sail furled on the boom under a blue cover.
func sailboat(len: float, beam_w: float, hull_col: int, bottom: int) -> void:
	var st := [[-0.5, 0.6], [-0.4, 0.86], [-0.05, 1.0], [0.25, 0.76], [0.42, 0.34], [0.5, 0.03]]
	var fa := 0.06 * len + 0.35
	var sheer := hull(st, len, beam_w, fa, fa + 0.03 * len, hull_col, bottom, WHITE)
	var hb := beam_w * 0.5
	var y0 := fa - 0.05
	var r0 := sym([[-0.14, 0.62], [0.12, 0.56], [0.24, 0.26]], len, hb)
	var r1 := sym([[-0.14, 0.54], [0.1, 0.48], [0.19, 0.22]], len, hb)
	loft(r0, y0, r1, y0 + 0.55, WHITE, WHITE)
	for i in [0, 4]:
		strip(r0, y0, r1, y0 + 0.55, i, 0.12, 0.88, 0.4, 0.78)
	box(-0.36 * len, -0.16 * len, fa - 0.02, fa + 0.1, -hb * 0.5, hb * 0.5, TEAK)   # the cockpit's seats
	var foot := L(0.09 * len, y0 + 0.55, 0.0)
	var top := L(0.09 * len, fa + 1.22 * len, 0.0)
	P.add_cyl(foot, top, 0.085, 0.055, ALU, 5)
	var gooseneck := L(0.09 * len, y0 + 1.5, 0.0)
	var boom_end := L(-0.3 * len, y0 + 1.42, 0.0)
	beam(gooseneck, boom_end, 0.15, 0.13, COVER)
	var mid := foot.lerp(top, 0.52)
	beam(mid - X.basis.z * hb * 0.45, mid + X.basis.z * hb * 0.45, 0.025, 0.04, ALU)
	for q in [L(0.5 * len, sheer.call(0.5 * len), 0.0), L(-0.5 * len, fa, 0.0), L(0.03 * len, fa, hb * 0.93), L(0.03 * len, fa, -hb * 0.93)]:
		P.add_cyl(top.lerp(foot, 0.03), q, 0.014, 0.014, ALU, 3, 0.0, 0.0, false)
	pulpit(st, len, beam_w, sheer, 0.2, 0.5)


## A larger motor yacht: a long deck house with dark glass, an upper deck that runs aft as a hardtop, a small upper helm.
func yacht(len: float, beam_w: float, hull_col: int, bottom: int) -> void:
	var st := [[-0.5, 0.88], [-0.42, 0.98], [-0.05, 1.0], [0.2, 0.92], [0.34, 0.68], [0.44, 0.36], [0.5, 0.03]]
	var fa := 1.75
	var sheer := hull(st, len, beam_w, fa, 2.6, hull_col, bottom, TEAK)
	var hb := beam_w * 0.5
	box(-0.5 * len - 0.9, -0.5 * len, 0.25, 0.35, -hb * 0.85, hb * 0.85, TEAK)
	var y0 := fa - 0.05
	var r0 := sym([[-0.24, 0.84], [0.2, 0.8], [0.33, 0.46]], len, hb)
	var r1 := sym([[-0.24, 0.84], [0.13, 0.78], [0.22, 0.44]], len, hb)
	loft(r0, y0, r1, y0 + 2.15, WHITE, null, [1, 2, 3])
	for i in [0, 4]:
		strip(r0, y0, r1, y0 + 2.15, i, 0.05, 0.97, 0.42, 0.82)
	var up := y0 + 2.15
	var slab := sym([[-0.4, 0.86], [0.14, 0.82], [0.24, 0.46]], len, hb)
	loft(slab, up, slab, up + 0.12, WHITE, WHITE)
	for sgn in [-1.0, 1.0]:
		P.add_cyl(L(-0.39 * len, fa, hb * 0.8 * sgn), L(-0.39 * len, up, hb * 0.8 * sgn), 0.06, 0.06, WHITE, 4, 0.0, 0.0, false)
	var f0 := sym([[-0.1, 0.52], [0.07, 0.48], [0.13, 0.3]], len, hb)
	var f1 := sym([[-0.1, 0.5], [0.04, 0.46], [0.08, 0.28]], len, hb)
	loft(f0, up + 0.12, f1, up + 1.25, WHITE, null, [1, 2, 3])
	box(-0.16 * len, 0.07 * len, up + 1.25, up + 1.35, -hb * 0.6, hb * 0.6, WHITE)
	P.add_cyl(L(-0.1 * len, up + 1.35, 0.0), L(-0.13 * len, up + 2.5, 0.0), 0.07, 0.04, WHITE, 4, 0.0, 0.0, false)
	box(-0.13 * len - 0.35, -0.13 * len + 0.35, up + 2.1, up + 2.2, -0.08, 0.08, WHITE)
	pulpit(st, len, beam_w, sheer, 0.1, 0.7)


## Where a boat lies beside a finger: `root` on the spine's centre line, `tip` the finger's far end; side +1 is the
## right-hand side looking from root to tip. Its stern is `inset` clear of the spine's edge. Sets the frame.
func berth(root: Vector2, tip: Vector2, side: float, len: float, beam_w: float, bow_out: bool, inset := 0.8) -> void:
	var f := (tip - root).normalized()
	var nrm := Vector2(-f.y, f.x) * side
	var c := root + f * (HALF_DOCK + inset + len * 0.5) + nrm * (HALF_DOCK + 0.35 + beam_w * 0.5)
	frame(c, f if bow_out else -f)


func build(lm_: LM) -> void:
	lm = lm_
	lm.label = 1
	P = lm.prop
	var was: bool = P.collide
	P.collide = false
	var mid2 := (A_F2[0] + A_F2[1]) * 0.5
	var mid3 := (A_F3[0] + A_F3[1]) * 0.5
	var mid4 := (A_F4[0] + A_F4[1]) * 0.5
	# [root, tip, side, length, kind (0-2 cruisers, 3 sailboat)]: the slips taken, from the south end of each dock.
	var slips := [
		[mid4, A_F4[1], 1.0, 10.4, 1],          # A-dock, east of the spine: between finger 4 and the south dock
		[SOUTH[0], SOUTH[1], -1.0, 8.6, 0],
		[mid3, A_F3[1], 1.0, 13.2, 2],          # between fingers 3 and 4
		[mid4, A_F4[0], 1.0, 10.2, 3],          # west of the spine, between fingers 3 and 4: a sailboat and a small cruiser
		[mid3, A_F3[0], -1.0, 8.2, 0],
		[mid2, A_F2[1], 1.0, 9.6, 1],           # east of the spine, between fingers 2 and 3
		[B1[0], B1[1], -1.0, 9.0, 2],           # the east dock: between the south dock and finger 1
		[B2[0], B2[1], -1.0, 9.4, 3],           # a sailboat
		[B3[0], B3[1], -1.0, 8.8, 0],
		[C5[0], C5[1], 1.0, 13.0, 1],           # the west dock: south of finger 5
		[C4[0], C4[1], 1.0, 10.8, 0],
	]
	var draws := []
	for i in slips.size():
		draws.append(h01(i, 2))
	draws.sort()
	for i in slips.size():
		var s: Array = slips[i]
		var kind: int = s[4]
		var len: float = s[3] - 0.5 * h01(i, 1)
		var dark: bool = h01(i, 2) <= draws[2]                   # three of them have a navy or dark hull
		var hull_col: int = (NAVY if h01(i, 3) < 0.6 else DARK) if dark else WHITE
		var bottom: int = [0x1d2d44, 0x16181b, 0x8e2f25, 0x2a4c7c][int(h01(i, 4) * 4.0)]
		if kind == 3:
			var bw := 0.31 * len
			berth(s[0], s[1], s[2], len, bw, h01(i, 5) < 0.5)
			sailboat(len, bw, hull_col, bottom)
		else:
			var bw := (0.34 - 0.004 * len) * len
			berth(s[0], s[1], s[2], len, bw, h01(i, 5) < 0.7)
			cruiser(len, bw, kind, hull_col, bottom, h01(i, 6))
	# the larger yacht on the outside (west side) of the west dock's spine, towards its south end, bow north
	var ds: Vector2 = (C_SPINE[1] - C_SPINE[0]).normalized()
	var west := Vector2(-ds.y, ds.x)
	frame(C_SPINE[0] + ds * 44.0 + west * (HALF_DOCK + 0.4 + 2.75), -ds)
	yacht(20.4, 5.5, WHITE, NAVY)
	_pedal_boats(mid4)
	_kayaks()
	P.collide = was


## The swan and the duck, stern to the south side of A-dock's finger 4 (west of the spine, clear of the gangway
## that comes down onto the spine from the office's platform), facing the office.
func _pedal_boats(mid4: Vector2) -> void:
	var f := (A_F4[0] - mid4).normalized()                     # along the finger, west
	var south := Vector2(f.y, -f.x)
	for i in 2:
		var c := mid4 + f * (4.7 + 2.3 * i) + south * (HALF_DOCK + 0.3 + 1.25)
		frame(c, south)
		var swan := i == 0
		var body: int = WHITE if swan else 0xf2c91d
		var st := [[-1.25, 0.58], [-0.95, 0.75], [0.45, 0.75], [0.95, 0.5], [1.25, 0.14]]
		var r0 := sym(st, 1.0, 0.86)
		var r1 := sym(st)
		loft(r0, -0.15, r1, 0.5, body, WHITE if swan else 0x7a5a3a)
		for s in [-0.75, 0.0]:                                  # two benches
			box(s, s + 0.36, 0.5, 0.78, -0.6, 0.6, WHITE)
			box(s - 0.06, s, 0.5, 0.98, -0.6, 0.6, WHITE)
		for sgn in [-1.0, 1.0]:                                 # the wings: a raised panel each side
			beam(L(-1.0, 0.68, 0.72 * sgn), L(0.4, 0.74, 0.72 * sgn), 0.22, 0.05, body, X.basis.z)
		P.add_cone(L(-1.05, 0.5, 0.0), L(-1.42, 1.0, 0.0), 0.26, body, 6)       # the tail
		if swan:
			var neck := [L(0.85, 0.45, 0), L(1.22, 0.82, 0), L(1.24, 1.2, 0), L(1.04, 1.5, 0)]
			for j in 3:
				P.add_cyl(neck[j], neck[j + 1], 0.18 - 0.02 * j, 0.16 - 0.02 * j, WHITE, 6)
			P.add_sphere(L(1.1, 1.56, 0), 0.17, WHITE, 0.0, 0.0, 6, 4)
			P.add_sphere(L(1.23, 1.53, 0), 0.115, 0x15171a, 0.0, 0.0, 6, 4)
			P.add_cone(L(1.29, 1.51, 0), L(1.58, 1.4, 0), 0.075, 0xe8502a, 5)
		else:
			P.add_cyl(L(0.95, 0.5, 0), L(1.02, 1.05, 0), 0.2, 0.17, body, 6)
			P.add_sphere(L(1.06, 1.24, 0), 0.27, body, 0.0, 0.0, 6, 4)
			box(1.26, 1.56, 1.14, 1.21, -0.14, 0.14, 0xe8602a)
			for sgn in [-1.0, 1.0]:
				P.add_sphere(L(1.2, 1.36, 0.19 * sgn), 0.04, 0x15171a, 0.0, 0.0, 4, 2)


## The kayak rack on the office's platform, at the west end of its north edge: two posts with arms, eight orange
## sit-on-top kayaks lying flat, four high on each side.
func _kayaks() -> void:
	var u: Vector2 = (PLATFORM[1] - PLATFORM[0]).normalized()
	var v := Vector2(-u.y, u.x)                                 # in from the edge, towards the office
	var c: Vector2 = PLATFORM[0] + u * 3.0 + v * 1.3
	var B := Basis(Vector3(u.x, 0, u.y), Vector3.UP, Vector3(v.x, 0, v.y))
	var R := Transform3D(B, Vector3(c.x, 0.0, c.y))
	P.collide = true
	for s in [-0.95, 0.95]:
		P.add_box(R * Vector3(s, 0.85, 0.0), Vector3(0.04, 0.85, 0.04), 0x55595c, B)
		P.add_box(R * Vector3(s, 0.03, 0.0), Vector3(0.04, 0.03, 0.8), 0x55595c, B)
		for k in 4:
			P.add_box(R * Vector3(s, 0.3 + 0.42 * k, 0.0), Vector3(0.03, 0.025, 0.8), 0x55595c, B)
	P.collide = false
	var kayak := LM.PropKit.new()
	kayak.collide = false
	kayak.add_sphere(Vector3.ZERO, 1.0, ORANGE, 0.0, 0.0, 6, 4, Vector3(1.6, 0.15, 0.37))
	kayak.add_box(Vector3(-0.25, 0.13, 0.0), Vector3(0.22, 0.04, 0.2), 0x2b2e32)        # the seat
	for k in 4:
		for sgn in [-1.0, 1.0]:
			P.add_kit(kayak, Transform3D(B, R * Vector3(0.05 * sgn * (k % 2), 0.3 + 0.42 * k + 0.175, 0.42 * sgn)))
