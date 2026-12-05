extends RefCounted
## Downtown's railway, as far as a tile can hold it (stage 4): rails on the ballast strips the tile bake already
## lays, the rapid transit's overhead-wire masts, its surface stations and the mouths of its tunnels. The trains
## themselves run at run time (scripts/downtown/street_rail.gd) on the same lines.
##   rails      two steel rails on every mapped track that is not in a tunnel (freight lines too): verified as mapped
##   masts      a mast with an arm every 45 m beside the rapid transit's open track: placed by rule (the Red, Blue
##              and Green lines all run under overhead wire; photos viewed 5 Dec 2026, research/..-streetlife.md).
##              The wire itself is not drawn (a 2 cm line shimmers at any distance).
##   stations   West 3rd, East 9th-North Coast, South Harbor, Flats East Bank, Settlers Landing: a low platform with
##              a yellow edge beside each track, a shelter and the station's name as plain text. Position verified
##              as mapped; the platform's length (60 m) and the shelter are approximate.
##   tunnel     where a line goes under a street or under Tower City the map says "tunnel"; the game's ground is
##   mouths     flat, so each end gets a concrete mouth standing on the ground that the train runs into and is
##              hidden by: approximate (the real line is in a cut below street level there).
const PropKit := preload("res://tools/outdoor/prop_kit.gd")
const Places := preload("res://tools/outdoor/places.gd")

const STEEL := 0x5b5049
const TIE := 0x4d453d
const CONCRETE := 0xa9a69c
const MAST := 0x3a4046
const YELLOW := 0xd9b21f
const GAUGE := 0.72               # half of 1435 mm


func build(o) -> void:
	var street = JSON.parse_string(FileAccess.get_file_as_string("res://data/downtown/street.json"))
	o.shadows("dt_rail", false)
	var n_seg := 0
	for r in o.world.rails:
		if r.has("tu"):
			continue
		var pts := Geo.ring(r.p)
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			if a.distance_to(b) < 0.05:
				continue
			var k: PropKit = o.geo((a + b) * 0.5, "dt_rail")
			k.collide = false
			var d := (b - a).normalized()
			var s := Vector3(-d.z, 0, d.x)
			k.add_quad(a - s * 1.25 + Vector3.UP * 0.03, b - s * 1.25 + Vector3.UP * 0.03, b + s * 1.25 + Vector3.UP * 0.03,
				a + s * 1.25 + Vector3.UP * 0.03, TIE, 0.0, 0.0, Vector3.UP)
			for side in [-1.0, 1.0]:
				var o0: Vector3 = s * (GAUGE * side)
				k.add_quad(a + o0 - s * 0.04 + Vector3.UP * 0.16, b + o0 - s * 0.04 + Vector3.UP * 0.16,
					b + o0 + s * 0.04 + Vector3.UP * 0.16, a + o0 + s * 0.04 + Vector3.UP * 0.16, STEEL, 0.0, 1.0, Vector3.UP)
				for e in [-1.0, 1.0]:
					k.add_quad(a + o0 + s * 0.04 * e + Vector3.UP * 0.03, b + o0 + s * 0.04 * e + Vector3.UP * 0.03,
						b + o0 + s * 0.04 * e + Vector3.UP * 0.16, a + o0 + s * 0.04 * e + Vector3.UP * 0.16, STEEL, 0.0, 1.0, s * e)
			n_seg += 1
	if street == null:
		print("dt_rail: %d rail segments (no data/downtown/street.json: no masts, stations or tunnel mouths)" % n_seg)
		return

	# Masts, platforms and tunnel mouths, from the lines the trains run.
	var n_mast := 0
	var done_st := []                  # station platforms already built: [name, Vector2]
	var mouths := []                   # {p: Vector2 (on the track), into: Vector2 (unit, into the tunnel)}
	var seen_track := []               # sample points of track already given masts (lines share track)
	for line in street.rail:
		var p := PackedVector2Array()
		for i in range(0, line.p.size() - 1, 2):
			p.append(Vector2(line.p[i], line.p[i + 1]))
		var cum := PackedFloat32Array([0.0])
		for i in p.size() - 1:
			cum.append(cum[i] + p[i].distance_to(p[i + 1]))
		var total: float = cum[cum.size() - 1]
		var hidden: Array = line.hidden
		var d := 20.0
		while d < total - 10.0:
			var q := _at(p, cum, d)
			var dir := (_at(p, cum, d + 1.0) - _at(p, cum, d - 1.0)).normalized()
			var open := not _in(hidden, d)
			var dup := false
			for sp in seen_track:
				if (sp as Vector2).distance_to(q) < 20.0:
					dup = true
					break
			if open and not dup and o.building_at(q.x, q.y).is_empty():
				seen_track.append(q)
				var side := Vector2(-dir.y, dir.x) * 2.7
				var base := Vector3(q.x + side.x, 0, q.y + side.y)
				if o.building_at(base.x, base.z).is_empty():
					var k: PropKit = o.geo(base, "dt_rail")
					k.add_cyl(base, base + Vector3(0, 6.6, 0), 0.13, 0.1, MAST, 6)
					k.add_cyl(base + Vector3(0, 5.7, 0), Vector3(q.x, 5.9, q.y) - Vector3(side.x, 0, side.y) * 0.1, 0.05, 0.04, MAST, 5)
					n_mast += 1
			d += 45.0
		for h in hidden:
			for e in [[float(h[0]), 1.0], [float(h[1]), -1.0]]:
				var dd: float = e[0]
				if dd < 6.0 or dd > total - 6.0:
					continue
				var q := _at(p, cum, dd)
				var dir: Vector2 = (_at(p, cum, dd + 1.0) - _at(p, cum, dd - 1.0)).normalized() * float(e[1])
				mouths.append({"p": q, "into": dir})
		for st in line.stations:
			if _in(hidden, float(st.d)):
				continue                                       # Tower City: underground
			var q := _at(p, cum, float(st.d))
			var dup := false
			for ds in done_st:
				if ds[0] == st.name and (ds[1] as Vector2).distance_to(q) < 9.0:
					dup = true
			if dup:
				continue
			done_st.append([st.name, q])
			_platform(o, p, cum, float(st.d), String(st.name))

	# The HealthLine's downtown stations: an island where the buses stop (scripts/traffic/sim.gd pose() and
	# station_spots(): on a one-way roadway the bus keeps to the left lane and the platform is 2.75 m to its left).
	var n_hl := 0
	var done_hl := []
	for R in street.net.roads:
		if int(R.o) == 0:
			continue
		for st in R.stations:
			var rp := PackedVector2Array()
			for i in range(0, R.p.size() - 1, 2):
				rp.append(Vector2(R.p[i], R.p[i + 1]))
			var rc := PackedFloat32Array([0.0])
			for i in rp.size() - 1:
				rc.append(rc[i] + rp[i].distance_to(rp[i + 1]))
			var dir: Vector2 = (_at(rp, rc, float(st.d) + 1.0) - _at(rp, rc, float(st.d) - 1.0)).normalized() * float(R.o)
			var lane: float = (float(R.w) / 2.0 - float(R.w) / float(R.lanes) / 2.0) if int(R.lanes) >= 2 else 0.0     # the bus keeps left
			var c: Vector2 = _at(rp, rc, float(st.d)) + Vector2(dir.y, -dir.x) * (lane + 2.75)
			var dup := false
			for q in done_hl:
				if (q as Vector2).distance_to(c) < 6.0:
					dup = true
			if dup:
				continue
			done_hl.append(c)
			_bus_island(o, c, dir, String(st.name))
			n_hl += 1
	print("dt_rail: %d HealthLine station islands" % n_hl)

	# One mouth per portal: the two tracks' ends lie a few metres apart.
	var n_mouth := 0
	var used := {}
	for i in mouths.size():
		if used.has(i):
			continue
		var group := [mouths[i]]
		for j in range(i + 1, mouths.size()):
			if not used.has(j) and (mouths[j].p as Vector2).distance_to(mouths[i].p) < 16.0 and (mouths[j].into as Vector2).dot(mouths[i].into) > 0.5:
				group.append(mouths[j])
				used[j] = true
		var c := Vector2.ZERO
		var into := Vector2.ZERO
		for g in group:
			c += g.p
			into += g.into
		c /= group.size()
		into = into.normalized()
		var side := Vector2(-into.y, into.x)
		var half := 2.6
		for g in group:
			half = maxf(half, absf((g.p - c).dot(side)) + 2.6)
		_mouth(o, c, into, half)
		n_mouth += 1
	print("dt_rail: %d rail segments, %d masts, %d station platforms, %d tunnel mouths" % [n_seg, n_mast, done_st.size(), n_mouth])


static func _in(hidden: Array, d: float) -> bool:
	for h in hidden:
		if d >= float(h[0]) and d <= float(h[1]):
			return true
	return false


static func _at(p: PackedVector2Array, cum: PackedFloat32Array, d: float) -> Vector2:
	d = clampf(d, 0.0, cum[cum.size() - 1])
	var i := 0
	while i < cum.size() - 2 and d > cum[i + 1]:
		i += 1
	var l := cum[i + 1] - cum[i]
	return p[i].lerp(p[i + 1], (d - cum[i]) / l if l > 0.0 else 0.0)


## A low side platform on the right of the track (the direction of travel), 60 m long, with a shelter and a name.
func _platform(o, p: PackedVector2Array, cum: PackedFloat32Array, d: float, name: String) -> void:
	var total := cum[cum.size() - 1]
	var d0 := clampf(d - 30.0, 0.0, total)
	var d1 := clampf(d + 30.0, 0.0, total)
	if d1 - d0 < 20.0:
		return
	var steps := 6
	for i in steps:
		var a := _at(p, cum, lerpf(d0, d1, float(i) / steps))
		var b := _at(p, cum, lerpf(d0, d1, float(i + 1) / steps))
		var dir := (b - a).normalized()
		var s := Vector2(-dir.y, dir.x)                      # right of travel (x east, z south: +90 degrees)
		var k: PropKit = o.geo(Vector3((a.x + b.x) * 0.5, 0, (a.y + b.y) * 0.5), "dt_rail_solid")
		var q := [a + s * 1.65, b + s * 1.65, b + s * 4.9, a + s * 4.9]
		var top := 0.16
		var v := []
		for c in q:
			v.append(Vector3(c.x, top, c.y))
		k.add_quad(v[0], v[1], v[2], v[3], CONCRETE, 0.0, 0.0, Vector3.UP)
		k.add_quad(Vector3(q[0].x, 0, q[0].y), Vector3(q[1].x, 0, q[1].y), v[1], v[0], CONCRETE, 0.0, 0.0, Vector3(-s.x, 0, -s.y))
		k.add_quad(Vector3(q[3].x, 0, q[3].y), Vector3(q[2].x, 0, q[2].y), v[2], v[3], CONCRETE, 0.0, 0.0, Vector3(s.x, 0, s.y))
		var e0 := a + s * 1.7
		var e1 := b + s * 1.7
		var e2 := b + s * 2.25
		var e3 := a + s * 2.25
		k.add_quad(Vector3(e0.x, top + 0.01, e0.y), Vector3(e1.x, top + 0.01, e1.y), Vector3(e2.x, top + 0.01, e2.y),
			Vector3(e3.x, top + 0.01, e3.y), YELLOW, 0.0, 1.0, Vector3.UP)
		k.solid.append_array([v[0], v[1], v[2], v[0], v[2], v[3]])
	# the shelter: four posts, a flat roof, a glass-grey back; the name on a board under the roof
	var m := _at(p, cum, d)
	var dir := (_at(p, cum, d + 1.0) - _at(p, cum, d - 1.0)).normalized()
	var s := Vector2(-dir.y, dir.x)
	var c := m + s * 3.9
	var basis := Basis(Vector3(dir.x, 0, dir.y), Vector3.UP, Vector3(dir.x, 0, dir.y).cross(Vector3.UP))
	var k: PropKit = o.geo(Vector3(c.x, 0, c.y), "dt_rail_solid")
	for along in [-4.0, 4.0]:
		for out in [-0.8, 0.8]:
			var b := Vector3(c.x + dir.x * along + s.x * out, 0, c.y + dir.y * along + s.y * out)
			k.add_cyl(b + Vector3(0, 0.16, 0), b + Vector3(0, 2.9, 0), 0.06, 0.06, MAST, 6)
	k.add_box(Vector3(c.x, 3.0, c.y), Vector3(4.6, 0.07, 1.25), 0x4a5057, basis)
	k.add_box(Vector3(c.x + s.x * 0.85, 1.55, c.y + s.y * 0.85), Vector3(4.0, 1.25, 0.03), 0x8fa3ad, basis)
	var board := Vector3(c.x, 3.38, c.y)                    # above the roof, read from both sides
	k.add_box(board, Vector3(2.4, 0.26, 0.04), 0x23272c, basis, 0.0, 1.0)
	for f in [-1.0, 1.0]:                                   # read from the track and from behind
		var n: Vector3 = Vector3(-s.x, 0, -s.y) * f
		var lb := Basis(Vector3.UP.cross(n), Vector3.UP, n)
		var l: Label3D = Places._label(name, 40, 0.0075, Color.html("#f3f1ea"), lb, 2)
		l.name = "dt_station_label"
		o.node(board + n * 0.05, l)


## A HealthLine station: a raised island 24 m long and 2.6 m wide with a yellow edge on the bus's side, a canopy
## on posts and the station's name as plain text above it (read from both sides). Its place is the timetable's
## platform position carried onto the mapped roadway (approximate); the form is a plain one by rule (the real
## stations have a glass canopy and a pylon: photos of the campus stations, not of these).
func _bus_island(o, c: Vector2, dir: Vector2, name: String) -> void:
	var s := Vector2(-dir.y, dir.x)                          # towards the bus (the bus is on the island's right)
	var basis := Basis(Vector3(dir.x, 0, dir.y), Vector3.UP, Vector3(dir.x, 0, dir.y).cross(Vector3.UP))
	var k: PropKit = o.geo(Vector3(c.x, 0, c.y), "dt_rail_solid")
	var top := 0.3
	k.add_box(Vector3(c.x, top * 0.5, c.y), Vector3(12.0, top * 0.5, 1.3), CONCRETE, basis)
	var e := c + s * 1.05
	k.add_box(Vector3(e.x, top + 0.005, e.y), Vector3(12.0, 0.006, 0.22), YELLOW, basis, 0.0, 1.0)
	for end in [-1.0, 1.0]:                                  # a ramp at each end
		var a: Vector2 = c + dir * (12.0 * float(end))
		var b: Vector2 = c + dir * (13.6 * float(end))
		var w: Vector2 = s * 1.3
		var q := [Vector3(a.x - w.x, top, a.y - w.y), Vector3(a.x + w.x, top, a.y + w.y), Vector3(b.x + w.x, 0.0, b.y + w.y), Vector3(b.x - w.x, 0.0, b.y - w.y)]
		if end > 0.0:
			k.add_quad(q[0], q[1], q[2], q[3], CONCRETE, 0.0, 0.0, Vector3.UP)
		else:
			k.add_quad(q[1], q[0], q[3], q[2], CONCRETE, 0.0, 0.0, Vector3.UP)
		k.solid.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
	var tl := Vector3(c.x, top, c.y)
	var along := Vector3(dir.x, 0, dir.y) * 12.0
	var side := Vector3(s.x, 0, s.y) * 1.3
	k.solid.append_array([tl - along - side, tl + along - side, tl + along + side, tl - along - side, tl + along + side, tl - along + side])
	for al in [-5.0, 0.0, 5.0]:
		var b := Vector3(c.x + dir.x * al - s.x * 0.7, 0, c.y + dir.y * al - s.y * 0.7)
		k.add_cyl(b + Vector3(0, top, 0), b + Vector3(0, 3.0, 0), 0.07, 0.07, MAST, 6)
	k.add_box(Vector3(c.x, 3.05, c.y), Vector3(6.2, 0.06, 1.15), 0x4a5057, basis)
	var board := Vector3(c.x, 3.4, c.y)
	k.add_box(board, Vector3(2.6, 0.24, 0.04), 0x23272c, basis, 0.0, 1.0)
	for f in [-1.0, 1.0]:
		var n: Vector3 = Vector3(s.x, 0, s.y) * f
		var lb := Basis(Vector3.UP.cross(n), Vector3.UP, n)
		var l: Label3D = Places._label(name, 40, 0.0065, Color.html("#f3f1ea"), lb, 2)
		l.name = "dt_station_label"
		o.node(board + n * 0.05, l)


## A tunnel mouth standing on the flat ground: two walls, a roof slab and a dark far end, `half` metres to each
## side of the centre line and 26 m deep, so a whole car is inside before it is taken away
## (street_rail.gd hides a car 13 m past the mouth's edge).
func _mouth(o, c: Vector2, into: Vector2, half: float) -> void:
	var mid := c + into * 13.0
	if not o.building_at(mid.x, mid.y).is_empty() or not o.building_at(c.x + into.x * 4.0, c.y + into.y * 4.0).is_empty():
		return                                             # the line runs into a building here: its wall is the mouth
	var k: PropKit = o.geo(Vector3(mid.x, 0, mid.y), "dt_rail_solid")
	var fwd := Vector3(into.x, 0, into.y)
	var basis := Basis(Vector3.UP.cross(fwd), Vector3.UP, fwd)               # local z = into the tunnel
	var side := Vector3(-into.y, 0, into.x)
	var centre := Vector3(mid.x, 0, mid.y)
	for sgn in [-1.0, 1.0]:
		k.add_box(centre + side * (half + 0.45) * sgn + Vector3(0, 2.9, 0), Vector3(0.45, 2.9, 13.0), CONCRETE, basis)
	k.add_box(centre + Vector3(0, 6.0, 0), Vector3(half + 0.9, 0.4, 13.0), CONCRETE, basis)
	k.add_box(centre + fwd * 12.7 + Vector3(0, 2.8, 0), Vector3(half, 2.8, 0.3), 0x0b0c0e, basis, 0.0, 1.0)     # the dark
	k.add_box(centre - fwd * 12.8 + Vector3(0, 6.1, 0), Vector3(half + 0.9, 0.7, 0.25), 0x8f8c83, basis)        # a lintel band
