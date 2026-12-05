extends RefCounted
## North Coast Harbor: what the map lacks around the harbour basin north of the Rock Hall and the Science Center.
##   - SS William G. Mather, the 1925 Great Lakes bulk freighter (618 ft), a museum ship moored bow-south along the
##     dock north of the Science Center;
##   - USS Cod (SS-224), the Second World War submarine memorial east of East 9th Street, bow to the shore;
##   - the white script "Cleveland!" sign on its stepped plinth at the basin edge of Voinovich Bicentennial Park,
##     the brick promenade, the stone bollards and chain along that edge, lamp posts and benches;
##   - the North Coast Harbor pedestrian bridge (a double-leaf balance-beam drawbridge, shown lowered) between the
##     park and the rock mole, and the mole's bollards and lamps.
## Sources: research/downtown-2026-12-04-harbor.md
## Verified (photos viewed): the Mather's place, heading, black hull with a red band forward, red deck and hatch
##   covers, white forward cabins and pilothouse, white after cabin and black funnel, masts; the Cod's heading, grey
##   over black hull, black deck, grey sail with shears, after deck gun; the sign (white script rising to the
##   right, with the exclamation mark it carries in October 2026, three-step plinth, lit at night), the bollards
##   and chain, the brick paving, the tall white lamp columns and red benches beside the sign; the bridge's type,
##   pale pylons, cylinder counterweights and grey-green leaves.
## Approximate: every dimension not in the ships' published length and beam (deck heights, cabin sizes, hatch
##   spacing), the sign's exact spot along the edge (worked out from what lines up behind it in a photo, about
##   +-10 m) and its letter shapes (simple strokes, not the real script), the bridge's sizes, bollard spacing,
##   the promenade's width.
## No reference: the Mather's west (dock) side details, the mole lamps' exact places.
## Left out on purpose: the owner's name and diamond painted on the Mather's hull and the mark on its funnel
##   (brand marks), flags, the marina's boats.
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const REPLACES := [172623124, 166174337]

const BLACK := 0x17191c
const RED_OX := 0x6e2c24       # anti-fouling red at the waterline
const RED := 0xc4222b
const WHITE := 0xeeede8
const DECK := 0x6b3a30
const HATCH := 0x8f4534
const SUB_GREY := 0x8d949a
const STONE := 0xbdb5a6
const CHAIN := 0x1b1b1d
const STEEL := 0x6f7d78
const CONC := 0xd5d2c8

var lm: LM
var mather_shift := Vector2.ZERO      # previews only (tools/downtown/landmarks/_harbor_preview.gd): the ships moved
var cod_shift := Vector2.ZERO         # clear of the old map boxes until the bake removes those
var rows: Array = []                  # bollard rows placed so far: [a, b]
var gangs: Array = []                 # the gangways to the floating docks (tools/downtown/lake_shape.gd): rows stop at them


func v3(o: Vector2, d: Vector2, n: Vector2, s: float, t: float, y: float) -> Vector3:
	var q := o + d * s + n * t
	return Vector3(q.x, y, q.y)


## A box in a frame (origin o, along d, across n): from (s0, t0, y0) to (s1, t1, y1).
func fbox(k, o: Vector2, d: Vector2, n: Vector2, s0: float, s1: float, t0: float, t1: float, y0: float, y1: float, col: int, glow := 0.0) -> void:
	var c := v3(o, d, n, (s0 + s1) * 0.5, (t0 + t1) * 0.5, (y0 + y1) * 0.5)
	k.add_box(c, Vector3(absf(s1 - s0) * 0.5, absf(y1 - y0) * 0.5, absf(t1 - t0) * 0.5), col, Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(n.x, 0, n.y)), glow)


## A box beam from p0 to p1: half sizes hy (up) and hz (sideways).
func beam(k, p0: Vector3, p1: Vector3, hy: float, hz: float, col: int, side := Vector3.ZERO, glow := 0.0) -> void:
	var x := (p1 - p0).normalized()
	var z := side if side != Vector3.ZERO else Vector3.UP.cross(x)
	if z.length() < 0.01:
		z = Vector3(1, 0, 0)
	z = z.normalized()
	var y := z.cross(x).normalized()
	k.add_box((p0 + p1) * 0.5, Vector3(p0.distance_to(p1) * 0.5, hy, hz), col, Basis(x, y, z), glow)


## The outline of a hull from stations [s, half breadth]: up one side, back down the other.
func hull_ring(o: Vector2, d: Vector2, n: Vector2, st: Array, s_from := -INF, s_to := INF) -> PackedVector2Array:
	var out := PackedVector2Array()
	for a in st:
		if a[0] >= s_from and a[0] <= s_to:
			out.append(o + d * a[0] + n * a[1])
	for i in range(st.size() - 1, -1, -1):
		var a: Array = st[i]
		if a[0] >= s_from and a[0] <= s_to:
			out.append(o + d * a[0] - n * a[1])
	return out


func hull_side(o: Vector2, d: Vector2, n: Vector2, st: Array, sgn: float, s_from: float, s_to: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for a in st:
		if a[0] >= s_from and a[0] <= s_to:
			out.append(o + d * a[0] + n * (a[1] * sgn))
	if sgn < 0.0:
		out.reverse()
	return out


func build(lm_: LM) -> void:
	lm = lm_
	if lm.bake != null and ("world" in lm.bake) and (lm.bake.world is Dictionary) and lm.bake.world.has("coast"):
		gangs = load("res://tools/downtown/lake_shape.gd").gangways(lm.bake.world)
	_mather()
	_cod()
	_park_edge()
	_bridge()
	_mole()
	_basin_edge()


func _mather() -> void:
	var P := lm.prop
	var o := Vector2(-1909.3, -753.8) + mather_shift  # mid length (centre of the OSM outline's long axis)
	var d := Vector2(0.5694, 0.8221)                  # stern (north) to bow (south)
	var n := Vector2(d.y, -d.x)                       # the east side, towards the harbour mouth
	# Stations: distance along the hull, half breadth. 188.4 m long, 18.9 m beam, slab sides, bluff bow.
	var st := [[-94.2, 1.6], [-92.6, 4.6], [-88.5, 7.3], [-81.0, 8.9], [-72.0, 9.45], [-30.0, 9.45], [70.0, 9.45], [79.0, 8.9],
		[86.0, 7.0], [91.0, 4.0], [93.4, 1.8], [94.2, 0.35]]
	lm.label = 2
	var ring := hull_ring(o, d, n, st)
	lm.wall(ring, -3.2, 0.9, "shed", RED_OX, {"roof": -1, "parapet": false})        # down into the water (the lake lies 1.9 m below the quay)
	lm.wall(ring, 0.9, 4.5, "shed", BLACK, {"roof": -1, "parapet": false})
	# The red band runs from the bow about two thirds of the way aft; the stern is black.
	for sgn in [-1.0, 1.0]:
		lm.wall(hull_side(o, d, n, st, sgn, -30.0, 100.0), 4.5, 5.2, "shed", RED, {"open": true, "roof": -1, "parapet": false})
		lm.wall(hull_side(o, d, n, st, sgn, -100.0, -30.0), 4.5, 5.2, "shed", BLACK, {"open": true, "roof": -1, "parapet": false})
	# close the band's ends at bow and stern
	lm.wall(PackedVector2Array([o + d * 94.2 + n * 0.35, o + d * 94.2 - n * 0.35]), 4.5, 5.2, "shed", RED, {"open": true, "roof": -1, "parapet": false})
	lm.wall(PackedVector2Array([o - d * 94.2 - n * 1.6, o - d * 94.2 + n * 1.6]), 4.5, 5.2, "shed", BLACK, {"open": true, "roof": -1, "parapet": false})
	lm.wall(ring, 5.2, 7.8, "shed", BLACK, {"roof": DECK, "parapet": false})
	# The raised forecastle at the bow.
	var fc := hull_ring(o, d, n, [[69.0, 9.45], [70.0, 9.45], [79.0, 8.9], [86.0, 7.0], [91.0, 4.0], [93.4, 1.8], [94.2, 0.35]])
	lm.wall(fc, 7.8, 10.3, "shed", BLACK, {"roof": DECK, "parapet": false})
	# Hatch covers down the long deck (18, as built).
	for i in 18:
		var s := -56.0 + i * 7.0
		fbox(P, o, d, n, s - 1.9, s + 1.9, -6.3, 6.3, 7.8, 8.35, HATCH)
	# Deck-edge rails.
	for sgn in [-1.0, 1.0]:
		fbox(P, o, d, n, -72.0, 69.0, sgn * 9.3, sgn * 9.38, 8.75, 8.85, 0x3a3c3f)
		for i in 12:
			var s := -72.0 + i * 12.8
			fbox(P, o, d, n, s - 0.05, s + 0.05, sgn * 9.3, sgn * 9.38, 7.8, 8.8, 0x3a3c3f)
	# Forward: the white cabin on the forecastle with red deck edges, the pilothouse and the foremast.
	fbox(P, o, d, n, 71.5, 86.0, -6.4, 6.4, 10.3, 12.9, WHITE)
	fbox(P, o, d, n, 71.0, 87.0, -7.0, 7.0, 12.9, 13.12, RED)
	fbox(P, o, d, n, 76.5, 84.5, -4.5, 4.5, 13.12, 15.7, WHITE)
	fbox(P, o, d, n, 76.44, 84.56, -4.56, 4.56, 14.25, 15.1, 0x20262c)
	fbox(P, o, d, n, 75.8, 85.2, -5.1, 5.1, 15.7, 15.9, WHITE)
	for sgn in [-1.0, 1.0]:                                              # red bulwark along the forecastle's edge
		lm.wall(hull_side(o, d, n, st, sgn, 70.0, 100.0), 10.3, 10.75, "shed", RED, {"open": true, "roof": -1, "parapet": false, "solid": false})
	P.add_cyl(v3(o, d, n, 75.3, 0, 12.9), v3(o, d, n, 74.6, 0, 27.5), 0.24, 0.1, 0x26282b, 8)
	beam(P, v3(o, d, n, 74.8, -2.6, 23.5), v3(o, d, n, 74.8, 2.6, 23.5), 0.07, 0.07, 0x26282b)
	# Aft: the white after cabin, the boat-deck house, the black funnel, the mainmast.
	fbox(P, o, d, n, -88.0, -62.0, -7.3, 7.3, 7.8, 10.5, WHITE)
	fbox(P, o, d, n, -88.6, -61.4, -7.7, 7.7, 10.5, 10.7, WHITE)
	fbox(P, o, d, n, -84.0, -67.0, -4.8, 4.8, 10.7, 13.0, WHITE)
	fbox(P, o, d, n, -84.5, -66.5, -5.2, 5.2, 13.0, 13.15, WHITE)
	P.add_cyl(v3(o, d, n, -74.5, 0, 13.15), v3(o, d, n, -75.3, 0, 21.0), 2.2, 2.0, BLACK, 12)
	P.add_cyl(v3(o, d, n, -63.5, 0, 10.7), v3(o, d, n, -63.9, 0, 23.0), 0.2, 0.08, 0x26282b, 8)
	for sgn in [-1.0, 1.0]:                                              # lifeboats on the boat deck
		fbox(P, o, d, n, -81.0, -74.0, sgn * 5.3, sgn * 7.0, 11.2, 12.2, 0xdedcd4)
	# The ship's name, plain text, forward on both sides (the real lettering is nearer the stem).
	for sgn in [-1.0, 1.0]:
		var nn: Vector2 = n * sgn
		lm.sign("WILLIAM G. MATHER", v3(o, d, n, 62.0, sgn * 9.53, 6.35), atan2(nn.x, nn.y), 0.95, Color("#f2f0ea"))


func _cod() -> void:
	var P := lm.prop
	var o := Vector2(-1369.8, -838.05) + cod_shift
	var d := Vector2(-0.4158, 0.9094)                 # stern (north-east, lake end) to bow (south-west, shore end)
	var n := Vector2(d.y, -d.x)                       # the east side, towards USS Cod Park
	# Stations: distance along, half breadth, deck height. 95 m long, 8.3 m beam.
	var st := [[-47.5, 0.4, 2.0], [-41.0, 1.5, 2.3], [-29.0, 3.1, 2.7], [-13.0, 4.1, 2.9], [17.0, 4.1, 3.0],
		[31.0, 3.2, 3.5], [41.0, 1.8, 4.3], [47.5, 0.35, 5.0]]
	lm.label = 2
	lm.wall(hull_ring(o, d, n, st), -3.2, 1.2, "shed", BLACK, {"roof": -1, "parapet": false})
	for i in st.size() - 1:
		var a: Array = st[i]
		var b: Array = st[i + 1]
		for sgn in [-1.0, 1.0]:
			var side: Vector3 = Vector3(n.x, 0, n.y) * sgn
			var p0 := v3(o, d, n, a[0], sgn * a[1], 1.2)
			var p1 := v3(o, d, n, b[0], sgn * b[1], 1.2)
			var q0 := v3(o, d, n, a[0], sgn * a[1] * 0.78, a[2])
			var q1 := v3(o, d, n, b[0], sgn * b[1] * 0.78, b[2])
			P.add_quad(p0, p1, q1, q0, SUB_GREY, 0.0, 0.0, side)
		P.add_quad(v3(o, d, n, a[0], -a[1] * 0.78, a[2]), v3(o, d, n, b[0], -b[1] * 0.78, b[2]), v3(o, d, n, b[0], b[1] * 0.78, b[2]), v3(o, d, n, a[0], a[1] * 0.78, a[2]), 0x24272a, 0.0, 0.0, Vector3.UP)
	# The sail (fairwater) with its gun platforms fore and aft, the periscope shears and mast.
	var dk := 3.0
	fbox(P, o, d, n, 3.5, 11.5, -1.25, 1.25, dk, dk + 3.3, SUB_GREY)
	fbox(P, o, d, n, 5.0, 10.0, -1.0, 1.0, dk + 3.3, dk + 4.5, SUB_GREY)
	fbox(P, o, d, n, 11.5, 15.5, -1.7, 1.7, dk + 1.45, dk + 1.65, SUB_GREY)
	fbox(P, o, d, n, 11.5, 15.3, -0.9, 0.9, dk, dk + 1.45, SUB_GREY)
	fbox(P, o, d, n, -1.5, 3.5, -1.8, 1.8, dk + 1.45, dk + 1.65, SUB_GREY)
	fbox(P, o, d, n, -1.2, 3.5, -0.9, 0.9, dk, dk + 1.45, SUB_GREY)
	P.add_cyl(v3(o, d, n, 7.0, 0, dk + 4.5), v3(o, d, n, 7.0, 0, dk + 9.0), 0.28, 0.2, SUB_GREY, 8)
	P.add_cyl(v3(o, d, n, 8.5, 0, dk + 4.5), v3(o, d, n, 8.5, 0, dk + 8.2), 0.28, 0.2, SUB_GREY, 8)
	P.add_cyl(v3(o, d, n, 6.0, 0, dk + 4.5), v3(o, d, n, 6.0, 0, dk + 13.0), 0.08, 0.04, 0x3a3d40, 6)
	# Guns on the platforms (as simple barrels) and the 5-inch deck gun aft of the sail.
	beam(P, v3(o, d, n, 13.5, 0, dk + 2.3), v3(o, d, n, 16.0, 0, dk + 2.9), 0.08, 0.08, 0x3a3d40)
	beam(P, v3(o, d, n, 0.5, 0, dk + 2.3), v3(o, d, n, -2.2, 0, dk + 2.9), 0.08, 0.08, 0x3a3d40)
	fbox(P, o, d, n, -9.0, -7.6, -0.6, 0.6, 2.95, 4.1, 0x3a3d40)
	beam(P, v3(o, d, n, -8.6, 0, 4.0), v3(o, d, n, -12.2, 0, 4.5), 0.13, 0.13, 0x3a3d40)
	# The hull number, plain text on both sides of the sail.
	for sgn in [-1.0, 1.0]:
		var nn: Vector2 = n * sgn
		lm.sign("224", v3(o, d, n, 7.5, sgn * 1.29, dk + 2.0), atan2(nn.x, nn.y), 1.0, Color("#f2f0ea"))
	# The gangway from the park (east) to the deck aft of the sail.
	beam(P, v3(o, d, n, -4.0, 3.2, 3.1), v3(o, d, n, -4.0, 10.5, 0.4), 0.08, 0.7, 0xdad9d4)
	lm.sign("U.S.S. COD", v3(o, d, n, -3.25, 6.8, 2.2), atan2(-d.x, -d.y) + PI, 0.5, Color("#22262b"))


## A row of stone bollards joined by a chain, from a to b.
## A row of bollards and chain from a to b, left open 1.8 m either side of any gangway down to a floating dock.
func _bollards(a: Vector2, b: Vector2, spacing: float) -> void:
	rows.append([a, b])
	var len := a.distance_to(b)
	var d := (b - a) / maxf(len, 0.001)
	var cuts: Array = [0.0, len]
	for g in gangs:
		var c := Geometry2D.get_closest_point_to_segment(g.top, a, b)
		if c.distance_to(g.top) < 3.5:
			var s := c.distance_to(a)
			cuts.append_array([maxf(0.0, s - 1.8), minf(len, s + 1.8)])
	if cuts.size() == 2:
		_bollard_run(a, b, spacing)
		return
	cuts.sort()
	for k in range(0, cuts.size() - 1, 2):
		if cuts[k + 1] - cuts[k] >= 2.0:
			_bollard_run(a + d * cuts[k], a + d * cuts[k + 1], spacing)


func _bollard_run(a: Vector2, b: Vector2, spacing: float) -> void:
	var P := lm.prop
	var m := maxi(1, int(round(a.distance_to(b) / spacing)))
	var prev := Vector3.ZERO
	for i in m + 1:
		var p := a.lerp(b, float(i) / m)
		var base := Vector3(p.x, 0.0, p.y)
		P.add_cyl(base, base + Vector3(0, 0.44, 0), 0.27, 0.15, STONE, 6, 0.0, 0.0, false)
		P.add_cyl(base + Vector3(0, 0.44, 0), base + Vector3(0, 0.84, 0), 0.15, 0.25, STONE, 6)
		if i > 0:
			var mid := (prev + base) * 0.5 + Vector3(0, 0.36, 0)
			beam(P, prev + Vector3(0, 0.56, 0), mid, 0.045, 0.045, CHAIN)
			beam(P, mid, base + Vector3(0, 0.56, 0), 0.045, 0.045, CHAIN)
		prev = base


## A tall white lamp column with a lantern head (the kind that flanks the sign).
func _lamp(p: Vector2) -> void:
	var P := lm.prop
	var b := Vector3(p.x, 0, p.y)
	P.add_cyl(b, b + Vector3(0, 0.5, 0), 0.3, 0.26, 0xe6e4dd, 8)
	P.add_cyl(b + Vector3(0, 0.5, 0), b + Vector3(0, 5.3, 0), 0.2, 0.17, 0xe9e7e0, 8)
	P.add_cyl(b + Vector3(0, 5.3, 0), b + Vector3(0, 5.42, 0), 0.3, 0.3, 0x2c2f33, 8)
	P.add_cyl(b + Vector3(0, 5.42, 0), b + Vector3(0, 6.1, 0), 0.24, 0.24, 0xf4f0da, 8, 1.0, 1.0)
	P.add_cyl(b + Vector3(0, 6.1, 0), b + Vector3(0, 6.25, 0), 0.32, 0.2, 0x2c2f33, 8)


func _park_edge() -> void:
	var P := lm.prop
	# The basin edge of Voinovich Bicentennial Park (the coastline in the map), from the bridge end to the pier.
	var b0 := Vector2(-1841.3, -790.8)
	var e := Vector2(0.8307, -0.5566)                 # along the edge, away from the bridge
	var inl := Vector2(-0.5566, -0.8307)              # inland (north-north-west)
	lm.label = 1
	var up := Vector3.UP
	var a0 := b0 + e * 3.0
	var a1 := b0 + e * 112.0
	lm.flat.add_quad(Vector3(a0.x, 0.05, a0.y), Vector3(a1.x, 0.05, a1.y), Vector3(a1.x + inl.x * 15.0, 0.05, a1.y + inl.y * 15.0), Vector3(a0.x + inl.x * 15.0, 0.05, a0.y + inl.y * 15.0), 0xa88672, 0.0, 0.0, up)
	# The mapped promenade walk runs 1.8 to 3.6 m inland of the edge line: the bollards, sign, lamps and benches keep
	# to the water side of it (the downtown walk test walks that line), and the chain stops either side of the sign.
	_bollards(b0 + e * 7.0 + inl * 0.15, b0 + e * 30.4 + inl * 0.15, 2.6)
	_bollards(b0 + e * 37.4 + inl * 0.15, b0 + e * 124.0 + inl * 0.15, 2.6)
	# The sign: 33.7 m along the edge from the bridge corner, 1 m in from the water, facing inland.
	var so := b0 + e * 33.7 + inl * 1.0
	var tx := -e                                      # reading direction, as seen from inland: towards the bridge
	var t3 := Vector3(tx.x, 0, tx.y)
	var n3 := Vector3(inl.x, 0, inl.y)
	var bas := Basis(t3, up, n3)
	var pc := so + tx * -0.9
	for i in 3:                                       # the three-step plinth
		var hw := 2.3 - i * 0.3
		var hd := 0.95 - i * 0.24
		P.add_box(Vector3(pc.x, 0.085 + i * 0.17, pc.y), Vector3(hw, 0.085, hd), 0xc3c0b6, bas)
	_script(so, tx, inl)
	for s in [-8.0, 8.0, 36.0, 64.0]:
		_lamp(so + e * s + inl * -0.45)
	for s in [-5.6, 5.6]:                             # red benches either side
		var bp: Vector2 = so + e * s + inl * 0.1
		P.add_box(Vector3(bp.x, 0.45, bp.y), Vector3(0.95, 0.04, 0.24), 0xc7452c, bas)
		P.add_box(Vector3(bp.x - inl.x * 0.24, 0.72, bp.y - inl.y * 0.24), Vector3(0.95, 0.2, 0.03), 0xc7452c, bas)
		for q in [-0.8, 0.8]:
			P.add_box(Vector3(bp.x + tx.x * q, 0.22, bp.y + tx.y * q), Vector3(0.04, 0.22, 0.22), 0xc7452c, bas)


## "Cleveland!" as simple strokes: a big C with a tail under the first letters, the rest lower case, slanted and
## rising to the right as the real script does. so: centre on the ground; tx: reading direction; nrm: front.
func _script(so: Vector2, tx: Vector2, nrm: Vector2) -> void:
	var P := lm.prop
	var glyphs := {
		"C": [1.9, [[1.75, 2.2, 1.2, 2.65, 0.55, 2.4, 0.15, 1.6, 0.15, 0.6, 0.55, -0.1, 1.2, -0.35, 1.9, -0.2, 4.7, -0.32]]],
		"l": [0.5, [[0.25, 0.0, 0.25, 1.8]]],
		"e": [0.95, [[0.12, 0.52, 0.8, 0.52, 0.72, 0.88, 0.45, 1.0, 0.18, 0.82, 0.1, 0.4, 0.32, 0.05, 0.82, 0.12]]],
		"v": [0.9, [[0.05, 1.0, 0.45, 0.0, 0.85, 1.0]]],
		"a": [1.0, [[0.78, 0.72, 0.5, 1.0, 0.18, 0.8, 0.1, 0.3, 0.4, 0.0, 0.78, 0.28], [0.8, 1.0, 0.8, 0.0]]],
		"n": [0.95, [[0.15, 0.0, 0.15, 1.0], [0.15, 0.72, 0.5, 1.0, 0.8, 0.8, 0.8, 0.0]]],
		"d": [1.0, [[0.78, 0.72, 0.5, 1.0, 0.18, 0.8, 0.1, 0.3, 0.4, 0.0, 0.78, 0.28], [0.8, 1.8, 0.8, 0.0]]],
		"!": [0.5, [[0.3, 1.9, 0.3, 0.55], [0.3, 0.0, 0.3, 0.2]]],
	}
	var unit := 0.56
	var shear := 0.3
	var rise := deg_to_rad(11.0)
	var total := 0.0
	for ch in "Cleveland!":
		total += glyphs[ch][0] + 0.08
	var x0 := -total * unit * 0.5
	var y0 := 0.51 + 0.45
	var n3 := Vector3(nrm.x, 0, nrm.y)
	var cx := 0.0
	var first := true
	for ch in "Cleveland!":
		var g: Array = glyphs[ch]
		for line in g[1]:
			var prev := Vector3.ZERO
			for i in range(0, line.size(), 2):
				var gx: float = (cx + line[i] + shear * line[i + 1]) * unit
				var gy: float = line[i + 1] * unit
				var rx := gx * cos(rise) - gy * sin(rise) + x0
				var ry := gx * sin(rise) + gy * cos(rise) + y0
				var p := Vector3(so.x + tx.x * rx, ry, so.y + tx.y * rx)
				if i > 0:
					beam(P, prev, p, 0.14 if first else 0.1, 0.11, 0xf4f4f0, n3, 0.55)
				prev = p
		cx += g[0] + 0.08
		first = false
	# two posts from the plinth up to the letters
	for q in [-1.9, 0.2]:
		var b: Vector2 = so + tx * q
		P.add_cyl(Vector3(b.x, 0.5, b.y), Vector3(b.x, 1.05 + (q + 2.0) * 0.16, b.y), 0.05, 0.05, 0x8f9296, 6)


func _bridge() -> void:
	var P := lm.prop
	var o := Vector2(-1829.4, -746.4)                 # the mole end; the park end is 47.9 m along d
	var d := Vector2(-0.2612, -0.9653)
	var n := Vector2(d.y, -d.x)
	var L := 47.9
	lm.label = 1
	# Abutments and the two lowered leaves (one deck, walkable), with a short ramp at each end.
	fbox(P, o, d, n, 0.0, 10.0, -3.4, 3.4, -3.2, 0.25, CONC)
	fbox(P, o, d, n, L - 10.0, L, -3.4, 3.4, -3.2, 0.25, CONC)
	fbox(P, o, d, n, 10.0, L - 10.0, -2.1, 2.1, 0.02, 0.25, 0x8f9391)
	beam(P, v3(o, d, n, -2.2, 0, 0.0), v3(o, d, n, 0.15, 0, 0.245), 0.02, 3.4, CONC, Vector3(n.x, 0, n.y))
	beam(P, v3(o, d, n, L + 2.2, 0, 0.0), v3(o, d, n, L - 0.15, 0, 0.245), 0.02, 3.4, CONC, Vector3(n.x, 0, n.y))
	for sgn in [-1.0, 1.0]:
		fbox(P, o, d, n, 10.0, L - 10.0, sgn * 2.1, sgn * 2.45, -0.35, 0.45, STEEL)              # leaf girders
		fbox(P, o, d, n, 1.0, L - 1.0, sgn * 2.5, sgn * 2.56, 1.25, 1.33, STEEL)                 # hand rail
		fbox(P, o, d, n, 1.0, L - 1.0, sgn * 2.51, sgn * 2.55, 0.3, 1.25, 0x8b9691)              # mesh infill
		for end in [0.0, 1.0]:
			var sp: float = 11.5 if end == 0.0 else L - 11.5
			var fw: float = 1.0 if end == 0.0 else -1.0
			fbox(P, o, d, n, sp - 0.45, sp + 0.45, sgn * 3.0, sgn * 3.9, 0.0, 7.7, CONC)          # pylon
			var rear := v3(o, d, n, sp - fw * 6.5, sgn * 3.45, 7.5)
			var tip := v3(o, d, n, sp + fw * 12.0, sgn * 3.45, 8.7)
			beam(P, rear, tip, 0.3, 0.2, STEEL)                                                 # balance beam
			P.add_cyl(tip, v3(o, d, n, sp + fw * 12.0, sgn * 2.3, 0.4), 0.06, 0.06, STEEL, 6)    # hanger
	for end in [0.0, 1.0]:
		var sp: float = 11.5 if end == 0.0 else L - 11.5
		var fw: float = 1.0 if end == 0.0 else -1.0
		P.add_cyl(v3(o, d, n, sp - fw * 6.5, -3.9, 7.5), v3(o, d, n, sp - fw * 6.5, 3.9, 7.5), 0.8, 0.8, 0xdddcd5, 10)   # counterweight
		beam(P, v3(o, d, n, sp + fw * 12.0, -3.45, 8.7), v3(o, d, n, sp + fw * 12.0, 3.45, 8.7), 0.15, 0.15, STEEL)
		beam(P, v3(o, d, n, sp, -3.45, 7.9), v3(o, d, n, sp, 3.45, 7.9), 0.15, 0.15, STEEL)
	# The operator's booth at the park end.
	fbox(P, o, d, n, L - 6.5, L - 3.5, 4.2, 7.0, 0.0, 2.7, 0x8fb5a6)
	fbox(P, o, d, n, L - 6.8, L - 3.2, 3.9, 7.3, 2.7, 2.9, 0xe4e3dd)


func _mole() -> void:
	# The rock mole south of the bridge: bollards and chain on its harbour side, three black globe lamps.
	lm.label = 1
	var pts := [Vector2(-1813.8, -694.8), Vector2(-1833.5, -726.8), Vector2(-1830.2, -742.0)]
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var side := Vector2(-(b - a).y, (b - a).x).normalized()
		if side.x < 0.0:
			side = -side
		_bollards(a + side * 2.2, b + side * 2.2, 2.6)
	var P := lm.prop
	for p in [Vector2(-1818.5, -700.0), Vector2(-1830.0, -722.0), Vector2(-1833.5, -738.0)]:
		var b := Vector3(p.x, 0, p.y)
		P.add_cyl(b, b + Vector3(0, 3.4, 0), 0.09, 0.06, 0x1f2124, 6)
		P.add_sphere(b + Vector3(0, 3.62, 0), 0.24, 0xf2eeda, 1.0, 1.0)


## The rest of the harbour's edge (stage 3): the same concrete bollards and black chain run round the whole basin,
## the marina side and the pier's east face (photos of 2009 to 2025: no railing anywhere but at the excursion boat's
## boarding place). Follows the mapped water's edge (tools/downtown/lake_shape.gd), 0.6 m in from it, wherever
## _park_edge and _mole have not already placed a row, and leaves the gangways to the floating docks open.
func _basin_edge() -> void:
	if lm.bake == null or not ("world" in lm.bake) or not (lm.bake.world is Dictionary) or not lm.bake.world.has("coast"):
		return                        # a preview without the map
	var Shape = load("res://tools/downtown/lake_shape.gd")
	var water: PackedVector2Array = Shape.lake(lm.bake.world)
	var area := 0.0
	for i in water.size():
		area += water[i].cross(water[(i + 1) % water.size()])
	var inward := 1.0 if area > 0.0 else -1.0
	var box := Rect2(-1830.0, -995.0, 190.0, 425.0)
	var before: Array = rows.duplicate()
	lm.label = 1
	for i in water.size():
		var a := water[i]
		var b := water[(i + 1) % water.size()]
		if not (box.has_point(a) and box.has_point(b)) or a.distance_to(b) < 5.0:
			continue
		var d := (b - a).normalized()
		var inl := -Vector2(-d.y, d.x) * inward
		var m := (a + b) * 0.5
		var taken := false
		for r in before:
			if Geometry2D.get_closest_point_to_segment(m, r[0], r[1]).distance_to(m) < 4.0:
				taken = true
		if taken:
			continue
		if a.distance_to(b) >= 4.1:
			_bollards(a + d * 0.8 + inl * 0.6, b - d * 0.8 + inl * 0.6, 3.0)
