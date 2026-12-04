extends SceneTree
## Bakes the street network that traffic drives on (scripts/features/traffic.gd) into one small binary resource,
## res://scripts/traffic/network.res, because data/world.json and data/streets.json are not in the web export.
## Everything here is what the three.js game computed once at start-up, ported rule for rule:
##   src/traffic.js  createTraffic(): the roads vehicles drive (range 750 m), their links, lanes, speed limits,
##                   the HealthLine stations on each Euclid carriageway (with the tidy-up), parked-car spots
##   src/streets.js  createStreets(): junctions (REACH 760 m), signal phases (offset, main road axis), where a road
##                   must stop for a light (stopsFor), and the zebra crossings at signals (for walkers)
##   src/garageTraffic.js garageDriveways(): the garage mouths on their streets
## Run:  godot --headless --path . --script res://tools/traffic/build_network.gd
## (Writes only res://scripts/traffic/network.res. It does not touch world/ or the manifest.)

const PropKit := preload("res://tools/outdoor/prop_kit.gd")

const RANGE := 750.0          # src/traffic.js createTraffic range
const REACH := 760.0          # src/streets.js REACH
const OUT := "res://scripts/traffic/network.res"

# src/garageTraffic.js: [OSM building id, the street its entrance is on, CSU's garage code]. Street names come
# from CSU's parking directory (old comment); offsets along those streets are estimates.
const GARAGES := [
	[137993275, "21st", "CG"], [120933098, "chester", "EG"], [116620435, "17th", "WG"],
	[53639569, "21st", "SG"], [363490981, "prospect", "PG"], [353119400, "22nd", "22"],
	[353119401, "22nd", "MG"], [353120090, "chester", "RG"], [133048099, "13th", "13"],
	[0, "chester", "UG"],
]


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var streets: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/streets.json"))
	var places: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/places.json"))

	# --- src/streets.js: roads near campus as measured lines, keyed by their index in world.roads ---------------
	var sroads := {}
	for idx in world.roads.size():
		var r: Dictionary = world.roads[idx]
		if r.k != "road":
			continue
		var p := Geo.ring2d(r.p)
		var near := false
		for q in p:
			if q.length() < REACH:
				near = true
				break
		if not near:
			continue
		var cum := PackedFloat32Array([0.0])
		for i in p.size() - 1:
			cum.append(cum[i] + p[i].distance_to(p[i + 1]))
		sroads[idx] = {"idx": idx, "p": p, "cum": cum, "len": cum[cum.size() - 1], "w": float(r.w),
			"o": int(r.get("o", 0)) if r.get("o") else 0, "name": str(r.n) if r.get("n") else "", "cuts": []}

	# Junctions, their signal phase offset and which road gets the first green (Euclid, else the widest).
	var junctions := []
	for j in streets.junctions:
		var arms := []
		for a in j.r:
			if sroads.has(int(a[0])):
				arms.append([int(a[0]), float(a[1])])
		if arms.size() < 2 or Vector2(j.x, j.z).length() > REACH:
			continue
		var widest = arms[0]
		var euclid = null
		var maxw := 0.0
		for a in arms:
			if sroads[a[0]].w > sroads[widest[0]].w:
				widest = a
			if euclid == null and sroads[a[0]].name.to_lower().contains("euclid"):
				euclid = a
			maxw = maxf(maxw, sroads[a[0]].w)
		var main: String = sroads[(euclid if euclid != null else widest)[0]].name
		var J := {"x": float(j.x), "z": float(j.z), "sig": bool(j.get("sig", 0)), "rad": minf(11.0, maxf(3.5, maxw / 2.0 + 1.5)),
			"offset": (float(j.x) + float(j.z)) * 0.035, "arms": [], "i": junctions.size()}
		for a in arms:
			var R: Dictionary = sroads[a[0]]
			var axis := 0 if main != "" and R.name == main else 1
			R.cuts.append({"d": a[1], "rad": J.rad, "J": J.i, "axis": axis})
			J.arms.append({"R": R, "d": a[1], "axis": axis})
		junctions.append(J)
	for idx in sroads:
		sroads[idx].cuts.sort_custom(func(a, b): return a.d < b.d)
	# Signals get compact indices: the runtime only needs the signalised junctions.
	var sig_index := {}
	var signals := []
	for J in junctions:
		if J.sig:
			sig_index[J.i] = signals.size()
			signals.append({"x": J.x, "z": J.z, "offset": J.offset, "rad": J.rad})

	# HealthLine stations: mapped stops within 9 m of a Euclid carriageway, as distances along it.
	var stations := {}
	var seen := {}
	for s in streets.stops:
		var sp := Vector2(s.x, s.z)
		for idx in sroads:
			var R: Dictionary = sroads[idx]
			if not R.name.to_lower().contains("euclid"):
				continue
			for k in R.p.size() - 1:
				var a: Vector2 = R.p[k]
				var d: Vector2 = R.p[k + 1] - a
				var l2 := d.length_squared()
				if l2 == 0.0: l2 = 1e-9
				var t := clampf((sp - a).dot(d) / l2, 0.0, 1.0)
				if (a + d * t).distance_to(sp) > 9.0:
					continue
				var key := "%d:%s" % [idx, s.n]
				if seen.has(key):
					continue
				seen[key] = true
				if not stations.has(idx):
					stations[idx] = []
				stations[idx].append({"d": R.cum[k] + sqrt(l2) * t, "name": str(s.n)})

	# Walkers' crossings at signals: the zebra across each arm (streets.js zebra placement), and which phase lets
	# people walk (the crossed road's red). crowd.js made its gates the same way, from J.rad and J.arms.
	var crossings := []
	for J in junctions:
		if not J.sig:
			continue
		for arm in J.arms:
			var R: Dictionary = arm.R
			var d: float = arm.d
			for dir in [-1.0, 1.0]:
				var walk: float = d + dir * (J.rad + 1.8)
				if walk < 1.0 or walk > R.len - 1.0:
					continue
				var inner := false
				for c in R.cuts:
					if c.J != J.i and junctions[c.J].sig and (c.d - d) * dir > 0.0 and absf(c.d - d) < 34.0:
						inner = true
				if inner:
					continue
				var a := _at(R, walk, -R.w / 2.0)
				var b := _at(R, walk, R.w / 2.0)
				crossings.append({"x": (a.x + b.x) / 2.0, "z": (a.y + b.y) / 2.0, "a": a, "b": b, "sig": sig_index[J.i],
					"axis": arm.axis, "road": str(R.name)})

	# --- src/traffic.js: the roads vehicles drive ---------------------------------------------------------------
	var roads := []
	for idx in world.roads.size():
		var r: Dictionary = world.roads[idx]
		var name: String = str(r.n) if r.get("n") else ""
		if r.k != "road" or (float(r.w) < 6.0 and not name.to_lower().contains("euclid")):
			continue
		var p := Geo.ring2d(r.p)
		var near := false
		for q in p:
			if q.length() < RANGE:
				near = true
				break
		if not near:
			continue
		var seg := PackedFloat32Array()
		var len := 0.0
		for i in p.size() - 1:
			var l := p[i].distance_to(p[i + 1])
			seg.append(l)
			len += l
		if len <= 8.0:
			continue
		var c: String = str(r.c) if r.get("c") else ""
		var main := c.begins_with("primary") or c.begins_with("secondary") or c.begins_with("trunk")
		var stops := []
		if sroads.has(idx):
			for cut in sroads[idx].cuts:
				if junctions[cut.J].sig:
					stops.append({"d": cut.d, "rad": cut.rad, "sig": sig_index[cut.J], "axis": cut.axis})
		roads.append({"idx": idx, "p": p, "seg": seg, "len": len, "w": float(r.w), "o": int(r.get("o", 0)) if r.get("o") else 0,
			"lanes": int(r.l) if r.get("l") else maxi(1, floori(float(r.w) / 3.4 + 0.5)), "c": c, "name": name,
			"euclid": name.to_lower().contains("euclid"), "chester": name.to_lower().contains("chester"),
			"limit": 17.0 if c.contains("motorway") else (11.0 if main else 8.5), "parked": false,
			"stops": stops, "stations": (stations.get(idx, []) as Array).duplicate(true)})
	# Links: road ends within 4 m (Manhattan) of another road's end.
	var links := []
	for ai in roads.size():
		var A: Dictionary = roads[ai]
		var ends := [A.p[0], A.p[A.p.size() - 1]]
		var pair := []
		for e in ends:
			var out := PackedInt32Array()
			for bi in roads.size():
				if bi == ai:
					continue
				var B: Dictionary = roads[bi]
				var be := [B.p[0], B.p[B.p.size() - 1]]
				for k in 2:
					if absf(be[k].x - e.x) + absf(be[k].y - e.y) < 4.0:
						out.append(bi)
						out.append(k)
			pair.append(out)
		links.append(pair)

	# Tidy the stations: keep one per direction, add the missing opposite platform across the median.
	var mapped := []
	for i in roads.size():
		var R: Dictionary = roads[i]
		if not R.o:
			R.stations = []
			continue
		var kept := []
		for st in R.stations:
			var ps := _pose(R, R.o, st.d, true)
			var dup := false
			for m in mapped:
				if m.name == st.name and cos(m.h - ps.z) > 0 and Vector2(m.x - ps.x, m.z - ps.y).length() < 30.0:
					dup = true
					break
			if dup:
				continue
			mapped.append({"name": st.name, "x": ps.x, "z": ps.y, "h": ps.z})
			kept.append(st)
		R.stations = kept
	for m in mapped.duplicate():
		var has_opp := false
		for q in mapped:
			if q.name == m.name and cos(q.h - m.h) < 0:
				has_opp = true
				break
		if has_opp:
			continue
		var best = null
		var bd := 30.0
		for R in roads:
			if not R.euclid or not R.o:
				continue
			var d0 := 0.0
			for k in R.seg.size():
				var a: Vector2 = R.p[k]
				var b: Vector2 = R.p[k + 1]
				var l: float = R.seg[k] if R.seg[k] else 1.0
				var dx := (b.x - a.x) / l
				var dz := (b.y - a.y) / l
				var t: float = (m.x - a.x) * dx + (m.z - a.y) * dz
				var lat := absf((m.x - a.x) * dz - (m.z - a.y) * dx)
				if t >= 0 and t <= l and lat < bd and (dx * sin(m.h) + dz * cos(m.h)) * R.o < -0.7:
					bd = lat
					best = [R, d0 + t]
				d0 += l
		if best != null:
			best[0].stations.append({"d": best[1], "name": m.name, "added": true})
			mapped.append({"name": m.name, "x": m.x, "z": m.z, "h": m.h + PI})

	# --- src/garageTraffic.js garageDriveways(): the mouth of each garage on its street --------------------------
	var by_id := {}
	for b in world.buildings:
		by_id[int(b.id)] = b
	var garages := []
	for g in GARAGES:
		var mouths := []
		if g[0] == 0:
			mouths.append(Vector2(129, -145))
		elif by_id.has(g[0]):
			var o: Array = by_id[g[0]].r
			for i in range(0, o.size(), 2):
				var j := (i + 2) % o.size()
				if Vector2(o[i] - o[j], o[i + 1] - o[j + 1]).length() < 48:
					continue
				mouths.append(Vector2((o[i] + o[j]) / 20.0, (o[i + 1] + o[j + 1]) / 20.0))
		var chosen = null
		for ri in roads.size():
			var R: Dictionary = roads[ri]
			if not R.name.to_lower().contains(g[1]):
				continue
			var along := 0.0
			for k in R.seg.size():
				var a: Vector2 = R.p[k]
				var b: Vector2 = R.p[k + 1]
				var length: float = R.seg[k] if R.seg[k] else 1.0
				var ux := (b.x - a.x) / length
				var uz := (b.y - a.y) / length
				for mo: Vector2 in mouths:
					var t := clampf((mo.x - a.x) * ux + (mo.y - a.y) * uz, 0.0, length)
					var at := along + t
					var side := (mo.x - a.x) * (-uz) + (mo.y - a.y) * ux
					var dir: int = R.o if R.o else (int(signf(side)) if side != 0.0 else 1)
					if at < 6 or at > R.len - 6 or (not R.o and dir * side < 0):
						continue
					var ps := _pose(R, dir, at, false)
					var gap := Vector2(mo.x - ps.x, mo.y - ps.y).length()
					if gap < 2 or gap > 43 or (chosen != null and chosen.gap <= gap):
						continue
					chosen = {"code": g[2], "road": ri, "dir": dir, "at": at, "gap": gap, "mx": mo.x, "mz": mo.y,
						"ux": (mo.x - ps.x) / gap, "uz": (mo.y - ps.y) / gap}
				along += R.seg[k]
		if chosen != null:
			garages.append(chosen)

	# --- parked cars: in the mapped surface lots and along the wider side streets --------------------------------
	var parked := []
	var pr := PropKit.Rng.new(1900)
	for a in world.areas:
		if a.k != "parking":
			continue
		var ring := Geo.ring2d(a.r)
		if ring[0].length() >= 640.0:
			continue
		var best := 0.0
		var u := Vector2(1, 0)
		for i in ring.size():
			var p0 := ring[i]
			var p1 := ring[(i + 1) % ring.size()]
			var l := p0.distance_to(p1)
			if l > best:
				best = l
				u = (p1 - p0) / l
		var v := Vector2(-u.y, u.x)
		var s0 := INF
		var s1 := -INF
		var t0_ := INF
		var t1 := -INF
		for q in ring:
			s0 = minf(s0, q.dot(u)); s1 = maxf(s1, q.dot(u))
			t0_ = minf(t0_, q.dot(v)); t1 = maxf(t1, q.dot(v))
		var row := 0
		var tt := t0_ + 3.2
		while tt < t1 - 2.8:
			var ss := s0 + 2.0
			while ss < s1 - 1.5:
				if pr.next() > 0.72:
					ss += 2.75
					continue
				var q := u * ss + v * tt
				var ok := true
				for c in [[1, 2.3], [-1, 2.3], [1, -2.3], [-1, -2.3]]:
					if not Geometry2D.is_point_in_polygon(q + u * c[0] + v * c[1], ring):
						ok = false
						break
				if ok:
					parked.append({"x": q.x, "z": q.y, "h": atan2(v.x, v.y) + (PI if row % 2 else 0.0), "rank": pr.next()})
				ss += 2.75
			tt += 11.5 if row % 2 else 5.6
			row += 1
	var sig_xz := []
	for J in junctions:
		sig_xz.append([J.x, J.z, J.rad])
	for R in roads:                       # kerbside on two-way streets wide enough to pass a parked car
		if R.o or R.w < 10 or R.euclid or R.c.contains("primary") or R.c.contains("motorway") or R.c.contains("trunk"):
			continue
		R.parked = true
		var d := 0.0
		for i in R.seg.size():
			var a: Vector2 = R.p[i]
			var b: Vector2 = R.p[i + 1]
			var l: float = R.seg[i] if R.seg[i] else 1.0
			var dx := (b.x - a.x) / l
			var dz := (b.y - a.y) / l
			var k := 3.0
			while k < l - 3.0:
				var along := d + k
				if along < 14 or along > R.len - 14 or pr.next() > 0.5:
					k += 6.3
					continue
				for side in [1.0, -1.0]:
					if pr.next() > 0.6:
						continue
					var off: float = side * (R.w / 2.0 - 1.05)
					var x := a.x + dx * k - dz * off
					var z := a.y + dz * k + dx * off
					var clear := true
					for J in sig_xz:
						if Vector2(J[0] - x, J[1] - z).length() < J[2] + 7.0:
							clear = false
							break
					if clear:
						parked.append({"x": x, "z": z, "h": atan2(dx * side, dz * side), "rank": pr.next()})
				k += 6.3
			d += R.seg[i]
	parked.sort_custom(func(a, b): return a.rank < b.rank)
	parked.resize(mini(parked.size(), 460))          # the old cap (desktop; phones show the first 140)
	var parked_buf := PackedFloat32Array()
	for c in parked:
		parked_buf.append_array([c.x, c.z, c.h, c.rank])

	# Showtime drop-offs by the Playhouse Square theatres (places.json `theatre` entries; old: the theatre doors).
	var dropoffs := PackedVector2Array()
	for p in places.places:
		if p.get("k") == "theatre":
			dropoffs.append(Vector2(p.at[0], p.at[1]))

	# Pack the roads compactly.
	var out_roads := []
	for R in roads:
		var st := []
		for s in R.stations:
			st.append({"d": s.d, "name": s.name})
		out_roads.append({"p": R.p, "seg": R.seg, "len": R.len, "w": R.w, "o": R.o, "lanes": R.lanes, "c": R.c, "name": R.name,
			"euclid": R.euclid, "chester": R.chester, "limit": R.limit, "parked": R.parked, "stops": R.stops, "stations": st})
	var net := {"version": 1, "roads": out_roads, "links": links, "signals": signals, "crossings": crossings,
		"garages": garages, "parked": parked_buf, "dropoffs": dropoffs}
	var res := Resource.new()
	res.set_meta("net", net)
	var err := ResourceSaver.save(res, OUT, ResourceSaver.FLAG_COMPRESS)
	var n_st := 0
	for R in roads:
		n_st += R.stations.size()
	print("traffic network: %d roads, %d signals, %d crossings, %d station platforms, %d garage mouths (%s), %d parked spots, %d drop-offs; save %s, %d bytes, %d ms" % [
		roads.size(), signals.size(), crossings.size(), n_st, garages.size(), ",".join(garages.map(func(g): return g.code)),
		parked.size(), dropoffs.size(), error_string(err), FileAccess.get_file_as_bytes(OUT).size(), Time.get_ticks_msec() - t0])
	quit()


## src/streets.js at(): point d metres along road R (with cum), `side` metres right of the mapped direction.
static func _at(R: Dictionary, d: float, side := 0.0) -> Vector2:
	var cum: PackedFloat32Array = R.cum
	d = clampf(d, 0.0, R.len)
	var i := 0
	while i < cum.size() - 2 and d > cum[i + 1]:
		i += 1
	var a: Vector2 = R.p[i]
	var b: Vector2 = R.p[i + 1]
	var l: float = cum[i + 1] - cum[i]
	if l == 0.0:
		l = 1.0
	var t := (d - cum[i]) / l
	var dx := (b.x - a.x) / l
	var dz := (b.y - a.y) / l
	return Vector2(a.x + (b.x - a.x) * t - dz * side, a.y + (b.y - a.y) * t + dx * side)


## src/traffic.js pose(): (x, z, heading) `at` metres along road R travelling in `dir`.
static func _pose(R: Dictionary, dir: int, at: float, bus: bool) -> Vector3:
	var d := clampf(at, 0.0, R.len)
	var i := 0
	while i < R.seg.size() - 1 and d > R.seg[i]:
		d -= R.seg[i]
		i += 1
	var a: Vector2 = R.p[i]
	var b: Vector2 = R.p[i + 1]
	var l: float = R.seg[i] if R.seg[i] else 1.0
	var t := minf(1.0, d / l)
	var dx := (b.x - a.x) / l
	var dz := (b.y - a.y) / l
	if dir < 0:
		dx = -dx
		dz = -dz
	var lane_w: float = R.w / R.lanes
	var lane: float
	if R.o:
		lane = ((-1.0 if bus else 1.0) * (R.w / 2.0 - lane_w / 2.0)) if R.lanes >= 2 else 0.0
	else:
		lane = 2.0 if bus else maxf(1.6, R.w / 4.0 - (0.5 if R.parked else 0.0))
	return Vector3(a.x + (b.x - a.x) * t - dz * lane, a.y + (b.y - a.y) * t + dx * lane, atan2(dx, dz))
