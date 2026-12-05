extends RefCounted
## Great Lakes Science Center (1996), North Coast Harbor, Cleveland: the long white panelled building between the
## harbour and Erieside Avenue, its bronze dome theatre at the east end, the glass atrium tower on the harbour side,
## the sloped glass entrance on the city side, and the wind turbine on the south lawn.
## Sources: research/downtown-2026-12-04-science_center.md
##
## Verified (photos named in the research file): white panel walls with grey granite blocks; the dome as a
##   bronze-brown shingled ball wider than its white drum, flattened at the top, at the south-east corner; the
##   tall glass atrium tower with a sloped glass top in the middle of the harbour side; terraces stepping down to
##   the harbour on the west half with tan portal frames; the open white pyramid frame and two glass skylight
##   roofs on top; the sloped glass entrance canopy on the south side; the white sign wall reading GREAT LAKES
##   Science Center in blue (plain text here, no emblem) and the granite block lettered NASA Glenn Visitor Center;
##   the row of solar panels on posts in front; the white three-bladed wind turbine (a Vestas V27 put up in 2006,
##   still standing in November 2026 though it has not turned since 2019: built with its rotor parked).
## Approximate: the ground plan is the OpenStreetMap outline (way 101458841) with small steps squared off;
##   heights are estimates from photos (main roof 16 m, OSM says 15.9; west end 9 m; terraces 5.5 and 10.5 m;
##   atrium tower 27 m from OSM part 1535041639; dome top 23.5 m, one source says 24.1 m); window spacing; the
##   exact line of the solar row; the turbine's spot (the round pad drawn in the OSM lawn, about (-1799, -461))
##   and size (hub 30.5 m, 27 m rotor, so 44 m to the blade tip: published "150 feet", 45.7 m); the skylights' and
##   frame's places on the roof; which way the rotor faces.
## No reference: the west end wall, roof plant, the drum's back, anything inside; the walkway to the steamship
##   Mather (OSM way 925750730, drawn 13.3 m high by rule, which hid the harbour side): rebuilt plain, 3.8 m high.
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const REPLACES := [101458841, 615052745, 925750730]

const WHITE := 0xe6e7e3
const WHITE2 := 0xdcddd9
const GRANITE := 0x9a9b9a
const FRAME := 0xf0f0ec
const TAN := 0xb5a88e           # the concrete portal frames on the terraces
const BRONZE := 0x77634f        # the dome's shingles
const PANEL_BLUE := 0x1f2a4d    # solar panels
const DARK := 0x23262a
const ROOF := 0x8d8f90

# The west half follows the street grid: W0 is its west tip, A runs along its harbour edge (east-north-east),
# S points into the building (south-south-east). Local (a, s) = W0 + A * a + S * s.
const W0 := Vector2(-1869.7, -560.9)
const A := Vector2(0.829, -0.560)
const S := Vector2(0.560, 0.829)
const DOME := Vector2(-1742.0, -533.7)
const TURBINE := Vector2(-1799.0, -461.5)

# The OpenStreetMap outline, clockwise from the west tip (index = point number - 1).
const OUT := [
	Vector2(-1869.7, -560.9), Vector2(-1834.2, -584.9), Vector2(-1832.6, -588.7), Vector2(-1824.9, -593.5), Vector2(-1818.4, -592.2),
	Vector2(-1812.5, -584.3), Vector2(-1813.2, -581.2), Vector2(-1799.8, -561.9), Vector2(-1796.8, -564.1), Vector2(-1794.0, -560.8),
	Vector2(-1788.5, -559.5), Vector2(-1787.8, -562.8), Vector2(-1782.0, -566.8), Vector2(-1774.4, -565.7), Vector2(-1770.2, -559.3),
	Vector2(-1770.9, -555.9), Vector2(-1765.5, -554.9), Vector2(-1758.7, -559.9), Vector2(-1757.8, -564.5), Vector2(-1754.0, -567.1),
	Vector2(-1748.7, -566.1), Vector2(-1746.2, -562.4), Vector2(-1747.0, -557.5), Vector2(-1741.4, -556.5), Vector2(-1738.4, -552.2),
	Vector2(-1734.9, -550.8), Vector2(-1733.8, -551.4), Vector2(-1730.9, -549.9), Vector2(-1727.3, -545.8), Vector2(-1724.1, -537.0),
	Vector2(-1724.4, -532.5), Vector2(-1725.5, -528.4), Vector2(-1729.6, -522.6), Vector2(-1733.3, -519.7), Vector2(-1740.6, -517.4),
	Vector2(-1741.1, -519.0), Vector2(-1744.6, -519.0), Vector2(-1746.1, -518.3), Vector2(-1753.2, -522.4), Vector2(-1757.1, -526.7),
	Vector2(-1759.3, -531.3), Vector2(-1776.8, -534.6), Vector2(-1778.4, -533.7), Vector2(-1779.0, -530.5), Vector2(-1775.1, -525.6),
	Vector2(-1780.8, -522.3), Vector2(-1792.3, -524.5), Vector2(-1795.9, -529.1), Vector2(-1790.9, -532.7), Vector2(-1790.5, -535.0),
	Vector2(-1792.5, -536.2), Vector2(-1803.3, -528.8), Vector2(-1806.0, -532.7), Vector2(-1819.7, -523.5), Vector2(-1828.6, -537.2),
	Vector2(-1831.9, -535.2), Vector2(-1834.4, -538.9), Vector2(-1847.8, -530.0), Vector2(-1857.1, -543.9), Vector2(-1860.7, -541.5),
	Vector2(-1862.7, -544.5), Vector2(-1859.3, -546.8)]

var _lm: LM


func _l(a: float, s: float) -> Vector2:
	return W0 + A * a + S * s


func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


func _l3(a: float, y: float, s: float) -> Vector3:
	return _v(_l(a, s), y)


func _lrect(a0: float, a1: float, s0: float, s1: float) -> PackedVector2Array:
	return PackedVector2Array([_l(a0, s0), _l(a1, s0), _l(a1, s1), _l(a0, s1)])


func _tube(a: Vector3, b: Vector3, r: float, colour: int) -> void:
	_lm.prop.add_cyl(a, b, r, r, colour, 5, 0.0, 0.0, false)


func _basis() -> Basis:
	return Basis(Vector3(A.x, 0, A.y), Vector3.UP, Vector3(S.x, 0, S.y))


func build(lm: LM) -> void:
	_lm = lm
	_main()
	_roofs()
	_atrium()
	_entrance()
	_dome()
	_solar()
	_turbine()


func _main() -> void:
	var lm := _lm
	lm.label = 1
	var win := {"glass": 0.42, "bay": 4.2, "floor_h": 4.0, "roof": ROOF}
	# The full-height body: the outline without the harbour terraces, the low west end, the entrance and the dome.
	var high := PackedVector2Array([_l(17.0, 17.0), _l(58.3, 17.0)])
	for i in range(7, 25):
		if i < 11 or i > 14:              # the atrium tower's bay is built on its own
			high.append(OUT[i])
	high.append_array([Vector2(-1740.0, -549.0), Vector2(-1752.5, -547.5), Vector2(-1758.0, -540.5)])
	for i in range(40, 43):
		high.append(OUT[i])
	for i in range(49, 57):
		high.append(OUT[i])
	lm.wall(high, 0.0, 16.0, "panel", WHITE, win)
	# The low west end (two storeys).
	var west := PackedVector2Array([OUT[61], _l(17.0, 17.0), OUT[56], OUT[57], OUT[58], OUT[59], OUT[60]])
	lm.wall(west, 0.0, 9.0, "panel", WHITE, win)
	# Terraces stepping down to the harbour, the low round pavilion at the corner, and the portal frames on the upper terrace.
	lm.wall(_lrect(0.0, 58.3, 8.0, 17.0), 0.0, 10.5, "panel", WHITE, win)
	lm.wall(_lrect(0.0, 43.0, 0.0, 8.0), 0.0, 5.5, "panel", WHITE2, {"glass": 0.35, "bay": 3.4, "floor_h": 5.5, "roof": ROOF})
	var st := _l(53.0, 5.0)
	lm.wall(lm.circle(st.x, st.y, 8.0, 16), 0.0, 6.0, "panel", WHITE, {"glass": 0.5, "bay": 3.1, "floor_h": 6.0, "roof": ROOF})
	var b := _basis()
	for a in [10.0, 24.0, 38.0]:
		for s in [9.2, 16.0]:
			lm.prop.add_box(_l3(a, 12.6, s), Vector3(0.3, 2.1, 0.3), TAN, b)
			lm.prop.add_box(_l3(a + 8.0, 12.6, s), Vector3(0.3, 2.1, 0.3), TAN, b)
			lm.prop.add_box(_l3(a + 4.0, 14.9, s), Vector3(4.6, 0.35, 0.3), TAN, b)
	# The covered walkway from the north-west corner to the Steamship William G. Mather's berth (OSM way 925750730,
	# which the map would otherwise draw 13 m high by rule). No photo viewed shows it closely: kept plain and low.
	lm.label = 0
	var walk := PackedVector2Array([Vector2(-1822.9, -593.1), Vector2(-1841.3, -621.9), Vector2(-1841.7, -629.8), Vector2(-1856.0, -628.7),
		Vector2(-1896.2, -688.4), Vector2(-1900.4, -685.8), Vector2(-1857.4, -620.4), Vector2(-1846.1, -621.3), Vector2(-1826.6, -592.4), Vector2(-1824.9, -593.5)])
	lm.wall(walk, 0.0, 3.8, "panel", WHITE, {"glass": 0.5, "bay": 3.0, "floor_h": 3.8, "roof": 0xd9d9d4})
	# Granite return wall at the west end of the sign wall.
	lm.label = 2
	lm.wall(_lrect(20.35, 21.6, 42.6, 58.7), 0.0, 16.3, "limestone", GRANITE, {"glass": 0.1, "bay": 4.5, "floor_h": 4.1, "roof": ROOF})
	# The grey granite block west of the entrance, lettered for the NASA Glenn Visitor Center.
	lm.label = 2
	lm.wall(_lrect(36.8, 50.5, 54.0, 64.2), 0.0, 16.5, "limestone", GRANITE, {"glass": 0.1, "bay": 4.5, "floor_h": 4.1, "roof": ROOF})
	var yaw := atan2(S.x, S.y)
	var np := _l(43.6, 64.3)
	lm.sign("NASA GLENN VISITOR CENTER", Vector3(np.x, 12.6, np.y), yaw, 0.9, Color("#2b2d31"))
	# The white sign wall: plain blue letters (the real wall also carries the centre's emblem, not drawn).
	lm.prop.add_box(_l3(28.8, 9.0, 59.12), Vector3(8.0, 6.6, 0.06), WHITE, b)
	var sp := _l(28.8, 59.25)
	lm.sign("GREAT LAKES\nSCIENCE CENTER", Vector3(sp.x, 10.2, sp.y), yaw, 1.7, Color("#2a3f9a"))
	# The open frame of posts along the top of the sign wall.
	for i in 6:
		lm.prop.add_box(_l3(21.4 + i * 3.0, 17.6, 59.3), Vector3(0.35, 1.6, 0.35), WHITE, b)
	lm.prop.add_box(_l3(28.9, 19.4, 59.3), Vector3(8.2, 0.3, 0.45), WHITE, b)
	lm.prop.add_box(_l3(28.9, 19.4, 55.3), Vector3(8.2, 0.3, 0.45), WHITE, b)
	lm.prop.add_box(_l3(21.4, 19.4, 57.3), Vector3(0.35, 0.3, 2.3), WHITE, b)
	lm.prop.add_box(_l3(36.4, 19.4, 57.3), Vector3(0.35, 0.3, 2.3), WHITE, b)
	# The theatre's name on the wall between the entrance and the dome (plain text).
	var d := (OUT[40] - OUT[41]).normalized()
	var dn := Vector2(-d.y, d.x)
	if dn.y < 0.0:
		dn = -dn
	var tp := (OUT[40] + OUT[41]) * 0.5 + dn * 0.12
	lm.sign("CLEVELAND CLINIC\nDOME THEATER", Vector3(tp.x, 9.0, tp.y), atan2(dn.x, dn.y), 1.0, Color("#2b2d31"))


func _roofs() -> void:
	var lm := _lm
	lm.label = 1
	# Penthouse, and the open pyramid frame over it.
	lm.wall(_lrect(22.0, 48.0, 24.0, 40.0), 16.0, 20.5, "panel", WHITE, {"glass": 0.25, "bay": 3.4, "floor_h": 4.5, "roof": ROOF})
	var c := [_l3(28.0, 20.5, 26.0), _l3(41.0, 20.5, 26.0), _l3(41.0, 20.5, 39.0), _l3(28.0, 20.5, 39.0)]
	var top := _l3(34.5, 29.5, 32.5)
	for i in 4:
		_tube(c[i], top, 0.22, FRAME)
		_tube(c[i] + Vector3.UP * 0.4, c[(i + 1) % 4] + Vector3.UP * 0.4, 0.2, FRAME)
		_tube((c[i] + top) * 0.5, (c[(i + 1) % 4] + top) * 0.5, 0.15, FRAME)
	# Two glass skylight roofs over the middle of the building.
	for sk in [[Vector2(-1787.0, -546.0), 6.0, 5.5], [Vector2(-1772.5, -545.0), 7.5, 7.0]]:
		var o: Vector2 = sk[0]
		var h: float = sk[1]
		var rise: float = sk[2]
		var ex := Vector2(0.983, 0.185) * h
		var ez := Vector2(-0.185, 0.983) * h
		var q := [_v(o - ex - ez, 16.0), _v(o + ex - ez, 16.0), _v(o + ex + ez, 16.0), _v(o - ex + ez, 16.0)]
		lm.wall(PackedVector2Array([o - ex - ez, o + ex - ez, o + ex + ez, o - ex + ez]), 16.0, 17.2, "panel", WHITE, {"glass": 0.0, "roof": -1, "parapet": false})
		var ap := _v(o, 17.2 + rise)
		for i in 4:
			var p0: Vector3 = q[i] + Vector3.UP * 1.2
			var p1: Vector3 = q[(i + 1) % 4] + Vector3.UP * 1.2
			lm.glass.add_tri(p0, p1, ap, 0x9fc4d8)
			var nrm := (p1 - p0).cross(ap - p0).normalized()
			if nrm.y < 0.0:
				nrm = -nrm
			lm.prop.add_tri(p0 - nrm * 0.4, p1 - nrm * 0.4, ap - nrm * 0.4, 0x51677a, 0.0, 1.0, nrm)
			_tube(p0, ap, 0.16, FRAME)
			_tube(p0, p1, 0.16, FRAME)
			_tube(p0.lerp(ap, 0.5), p1.lerp(ap, 0.5), 0.1, FRAME)


func _atrium() -> void:
	var lm := _lm
	lm.label = 2
	# The glass atrium tower on the harbour side (OSM part 1535041639, 27 m), with its sloped glass top.
	var ring := PackedVector2Array([Vector2(-1782.0, -566.8), Vector2(-1774.9, -565.7), Vector2(-1770.2, -559.3), Vector2(-1770.9, -555.9), Vector2(-1788.5, -559.7), Vector2(-1787.8, -562.8)])
	lm.wall(ring, 0.0, 22.0, "curtain", 0xa9bdc9, {"glass": 0.92, "bay": 2.4, "floor_h": 3.7, "roof": -1, "parapet": false})
	var back := Vector2(-0.185, 0.983)           # from the harbour edge back towards the building
	var lo := INF
	var hi := -INF
	for p in ring:
		lo = minf(lo, p.dot(back))
		hi = maxf(hi, p.dot(back))
	var top: Array = []
	for p in ring:
		top.append(_v(p, 22.0 + 5.0 * (p.dot(back) - lo) / (hi - lo)))
	var mid := Vector3.ZERO
	for p in top:
		mid += (p as Vector3) / top.size()
	for i in ring.size():
		var j := (i + 1) % ring.size()
		lm.prop.add_tri(top[i], top[j], mid, 0x8ea7ba, 0.0, 0.0, Vector3.UP)
		var e: Vector3 = top[j] - top[i]
		var nrm := Vector3(e.z, 0.0, -e.x).normalized()
		if nrm.dot(top[i] - mid) < 0.0:
			nrm = -nrm
		lm.prop.add_quad(_v(ring[i], 22.0), _v(ring[j], 22.0), top[j], top[i], 0x7f98ab, 0.0, 0.0, nrm)
		_tube(top[i], top[j], 0.18, FRAME)
		_tube(_v(ring[i], 0.0), top[i], 0.2, FRAME)


func _entrance() -> void:
	var lm := _lm
	lm.label = 2
	# The sloped glass entrance on the city side: a glass shed from the wall (13 m) down to a low glass front.
	var b1: Vector2 = OUT[42]
	var b2: Vector2 = OUT[49]
	var o1: Vector2 = OUT[44]
	var o2: Vector2 = OUT[45]
	var o3: Vector2 = OUT[46]
	var o4: Vector2 = OUT[47]
	lm.wall(PackedVector2Array([b2, o4, o3, o2, o1, b1]), 0.0, 4.6, "curtain", 0xdde2e6, {"glass": 0.86, "bay": 2.3, "floor_h": 4.6, "roof": -1, "parapet": false, "open": true})
	var t1 := _v(b1, 13.0)
	var t2 := _v(b2, 13.0)
	var e: Array = [_v(o1, 4.6), _v(o2, 4.6), _v(o3, 4.6), _v(o4, 4.6)]
	lm.glass.add_quad(t1, t2, e[2], e[1], 0x9fc4d8)
	lm.glass.add_tri(t1, e[0], e[1], 0x9fc4d8)
	lm.glass.add_tri(t2, e[3], e[2], 0x9fc4d8)
	lm.glass.add_tri(t1, _v(b1, 4.6), e[0], 0x9fc4d8)
	lm.glass.add_tri(t2, _v(b2, 4.6), e[3], 0x9fc4d8)
	for k in [[t1, t2], [t1, e[0]], [t1, e[1]], [t2, e[2]], [t2, e[3]], [e[0], e[1]], [e[1], e[2]], [e[2], e[3]]]:
		_tube(k[0], k[1], 0.16, FRAME)
	for f in [0.25, 0.5, 0.75]:
		_tube(t1.lerp(t2, f), (e[1] as Vector3).lerp(e[2], f), 0.1, FRAME)
	_tube(t1.lerp(e[1], 0.5), t2.lerp(e[2], 0.5), 0.1, FRAME)
	# The glass bay above the entrance, on the wall.
	var up := PackedVector2Array([b1, b2, b2 + Vector2(0.185, -0.983) * 1.0, b1 + Vector2(0.185, -0.983) * 1.0])
	lm.wall(lm.inset(up, -0.6), 13.0, 18.5, "curtain", 0xdde2e6, {"glass": 0.86, "bay": 2.4, "floor_h": 5.5, "roof": 0x8ea7ba})


func _dome() -> void:
	var lm := _lm
	lm.label = 2
	lm.wall(lm.circle(DOME.x, DOME.y, 13.5, 28), 0.0, 6.2, "panel", WHITE, {"glass": 0.0, "roof": -1, "parapet": false})
	lm.prop.add_cyl(_v(DOME, 4.6), _v(DOME, 6.0), 13.62, 13.62, DARK, 28, 0.0, 1.0, false)     # the banner band
	lm.prop.add_sphere(_v(DOME, 11.0), 14.7, BRONZE, 0.0, 0.0, 22, 12, Vector3(1.0, 0.85, 1.0))
	lm.prop.add_cyl(_v(DOME, 19.75), _v(DOME, 20.05), 9.65, 9.3, 0xa08a70, 22, 0.0, 0.0, false)   # the ring below the cap


func _solar() -> void:
	var lm := _lm
	lm.label = 1
	# The row of solar panels on white posts along the south front.
	var o := Vector2(-1827.0, -515.5)
	var u := Vector2(0.983, 0.185)
	var w := Vector2(-0.185, 0.983)
	var tilt := Basis(Vector3(u.x, 0, u.y), Vector3(-w.x * 0.42, 0.91, -w.y * 0.42).normalized(), Vector3(w.x * 0.91, 0.42, w.y * 0.91).normalized())
	for i in 8:
		var c := o + u * (4.0 + i * 8.4)
		lm.prop.add_box(_v(c, 4.3), Vector3(3.8, 0.06, 1.7), PANEL_BLUE, tilt, 0.0, 1.0)
		lm.prop.add_cyl(_v(c - w * 0.3, 0.0), _v(c - w * 0.3, 4.4), 0.14, 0.14, FRAME, 6)


func _turbine() -> void:
	var lm := _lm
	lm.label = 2
	var seg := 16
	for i in seg:      # the round pad in the lawn
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		lm.flat.add_tri(_v(TURBINE, 0.05), _v(TURBINE + Vector2(cos(a0), sin(a0)) * 6.5, 0.05), _v(TURBINE + Vector2(cos(a1), sin(a1)) * 6.5, 0.05), 0xc9c5ba, 0.0, 0.0, Vector3.UP)
	var hub_h := 30.5
	lm.prop.add_cyl(_v(TURBINE, 0.0), _v(TURBINE, hub_h - 0.6), 1.25, 0.7, 0xf1f1ee, 14)
	var face := Vector3(-0.26, 0.0, 0.966)         # the rotor looks south-south-west (parked)
	var side := face.cross(Vector3.UP).normalized()
	var top := _v(TURBINE, hub_h)
	lm.prop.add_box(top - face * 0.6, Vector3(0.95, 0.85, 2.3), 0xf1f1ee, Basis(side, Vector3.UP, face))
	var hub := top + face * 2.1
	lm.prop.add_sphere(hub, 0.85, 0xf1f1ee, 0.0, 0.0, 8, 6)
	for k in 3:
		var ang := deg_to_rad(100.0 + 120.0 * k)
		var dir := (side * cos(ang) + Vector3.UP * sin(ang)).normalized()
		var across := face.cross(dir).normalized()
		var root := hub + dir * 0.6
		var tip := hub + dir * 13.5
		var m := root.lerp(tip, 0.22)
		# a tapered flat blade: wide near the root, narrow at the tip
		for sgn in [1.0, -1.0]:
			var f: Vector3 = face * 0.12 * sgn
			lm.prop.add_quad(root - across * 0.35 + f, m - across * 0.75 + f, m + across * 0.45 + f, root + across * 0.35 + f, 0xf4f4f1, 0.0, 0.0, face * sgn)
			lm.prop.add_quad(m - across * 0.75 + f, tip - across * 0.12 + f, tip + across * 0.12 + f, m + across * 0.45 + f, 0xf4f4f1, 0.0, 0.0, face * sgn)
