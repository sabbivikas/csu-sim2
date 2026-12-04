extends RefCounted
## HealthLine stations on Euclid Avenue, ported from the three.js game's src/transit.js (the static part of
## createTransit): each mapped station gets a raised platform in the median with a shelter, benches, a ticket machine
## and a plain-text name sign on a post.
## Guessed, not surveyed: the platform and shelter shapes (old comment). The station names and positions are from the
## map (data/streets.json `stops`, matched to the Euclid carriageways as src/streets.js did, and posed in the bus lane
## as src/traffic.js stationSpots() did, with its tidy-up: one platform per direction, the missing opposite platform
## added across the median).
## Labels: positions and names from the map; platform, shelter, benches, machine and sign shapes approximate (guessed).
## Not ported (gameplay, later): the riders and the buses.
##
## One merged mesh per tile for the stations and one for the lettering.
const PropKit := preload("res://tools/outdoor/prop_kit.gd")

const STREETS_REACH := 760.0         # src/streets.js REACH
const TRAFFIC_RANGE := 750.0         # src/traffic.js createTraffic range
const SNOW_OFF := 0.3                # old material: snow 0.7
const SIGN := 0x5a2a78
const INK := 0xf4f1ea


func build(o) -> void:
	o.shadows("transit_text", false)
	var spots := station_spots(o)
	var text_cache := {}
	for S in spots:
		var xf := Transform3D(Basis(Vector3.UP, S.h), Vector3(S.px, 0, S.pz))
		var k: PropKit = o.geo(xf.origin, "transit_stations")
		# In a station's frame +x points away from the bus (deeper into the median), +z along the direction of travel.
		var box := func(along: float, y: float, out: float, w: float, h: float, d: float, hex: int) -> void:
			k.add_box(xf * Vector3(out, y, along), Vector3(d, h, w) * 0.5, hex, xf.basis, 0.0, SNOW_OFF)
		box.call(0, 0.15, 0, 24, 0.3, 2.3, 0xcfcac0)                    # platform
		box.call(0, 0.305, -1.0, 24, 0.012, 0.3, 0xe2c64a)              # tactile yellow edge
		for a in [-4.0, 0.0, 4.0]:
			box.call(a, 1.5, 0.95, 0.1, 2.4, 0.1, 0x3a3f44)
		box.call(0, 2.75, 0.45, 9.2, 0.1, 1.5, 0x3a3f44)               # roof
		box.call(0, 1.6, 1.0, 8, 1.7, 0.04, 0x9fc1cf)                  # a glass back
		box.call(-1.5, 0.75, 0.6, 2.2, 0.08, 0.45, 0x6d6f72)           # benches
		box.call(1.5, 0.75, 0.6, 2.2, 0.08, 0.45, 0x6d6f72)
		for a in [-2.4, -0.6, 0.6, 2.4]:
			box.call(a, 0.52, 0.6, 0.08, 0.44, 0.4, 0x3a3f44)
		box.call(7.5, 1.6, 0.6, 0.12, 2.6, 0.12, 0x3a3f44)              # name sign on a post
		box.call(7.5, 2.6, 0.6, 1.5, 0.42, 0.08, SIGN)
		box.call(-7.5, 1.0, 0.6, 0.5, 1.4, 0.4, 0x2f3438)              # ticket machine
		# Lettering on both faces of the sign: the old canvas had 34 px type in a 64 px row over a 0.36 m tall quad.
		# Unlike the old quads (whose u ran the same way on both faces), each face here reads left to right.
		var label := _short(S.name)
		if not text_cache.has(label):
			var tm := TextMesh.new()
			tm.text = label
			tm.depth = 0.0
			tm.curve_step = 5.0
			tm.pixel_size = 0.36 / 64.0
			tm.font_size = 34
			while tm.font_size > 16 and tm.get_aabb().size.x > 1.4:  # keep a long name on the 1.5 m sign
				tm.font_size -= 2
			var arr := tm.get_mesh_arrays()
			text_cache[label] = [arr[Mesh.ARRAY_VERTEX], arr[Mesh.ARRAY_INDEX]]
		var t: Array = text_cache[label]
		var tk: PropKit = o.geo(xf.origin, "transit_text")
		for face in [1.0, -1.0]:
			# the text plane is the station's (along, up) plane at out = 0.6 + face * 0.045, facing +x * face
			var basis := Basis(Vector3.UP, PI / 2.0 if face > 0 else -PI / 2.0)
			var lxf: Transform3D = xf * Transform3D(basis, Vector3(0.6 + face * 0.045, 2.6, 7.5))
			var nrm: Vector3 = (lxf.basis * Vector3(0, 0, 1)).normalized()
			var vs: PackedVector3Array = t[0]
			var idx: PackedInt32Array = t[1]
			for i in range(0, idx.size(), 3):
				tk.add_tri(lxf * vs[idx[i]], lxf * vs[idx[i + 1]], lxf * vs[idx[i + 2]], INK, 0.0, 1.0, nrm)
	print("transit: %d platforms: %s" % [spots.size(), ", ".join(spots.map(func(s): return "%s (%.1f, %.1f)" % [s.name, s.px, s.pz]))])


static func _short(n: String) -> String:
	if n.begins_with("East "):
		n = "E " + n.substr(5)
	if n.ends_with(" Street"):
		n = n.substr(0, n.length() - 7) + " St"
	return n


static func _jsround(v: float) -> int:
	return floori(v + 0.5)


## Where each station platform stands: [{name, px, pz, h}], as src/traffic.js stationSpots() computed it.
static func station_spots(o) -> Array:
	var data_roads: Array = o.world.roads
	# src/streets.js: roads near campus, and stations as distances along each Euclid carriageway.
	var sroads := []
	for idx in data_roads.size():
		var r: Dictionary = data_roads[idx]
		if r.k != "road":
			continue
		var p := Geo.ring2d(r.p)
		var near := false
		for q in p:
			if q.length() < STREETS_REACH:
				near = true
				break
		if not near:
			continue
		var cum := PackedFloat32Array([0.0])
		for i in p.size() - 1:
			cum.append(cum[i] + p[i].distance_to(p[i + 1]))
		sroads.append({"idx": idx, "p": p, "cum": cum, "name": str(r.get("n", "")) if r.get("n") else ""})
	var stations := {}
	var seen := {}
	for s in o.streets.get("stops", []):
		var sp := Vector2(s.x, s.z)
		for R in sroads:
			if R.name.to_lower().find("euclid") < 0:
				continue
			var p: PackedVector2Array = R.p
			for k in p.size() - 1:
				var a := p[k]
				var d := p[k + 1] - a
				var l2 := d.length_squared()
				if l2 == 0.0: l2 = 1e-9
				var t := clampf((sp - a).dot(d) / l2, 0.0, 1.0)
				if (a + d * t).distance_to(sp) > 9.0:
					continue
				var key := "%d:%s" % [R.idx, s.n]
				if seen.has(key):
					continue
				seen[key] = true
				if not stations.has(R.idx):
					stations[R.idx] = []
				stations[R.idx].append({"d": R.cum[k] + sqrt(l2) * t, "name": s.n})

	# src/traffic.js: the roads vehicles drive (Euclid's narrow carriageways too).
	var roads := []
	for idx in data_roads.size():
		var r: Dictionary = data_roads[idx]
		var name: String = str(r.get("n", "")) if r.get("n") else ""
		var euclid := name.to_lower().find("euclid") >= 0
		if r.k != "road" or (r.w < 6 and not euclid):
			continue
		var p := Geo.ring2d(r.p)
		var near := false
		for q in p:
			if q.length() < TRAFFIC_RANGE:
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
		if len > 8.0:
			var lanes: int = int(r.l) if r.get("l") else maxi(1, _jsround(r.w / 3.4))
			roads.append({"p": p, "seg": seg, "len": len, "w": float(r.w), "o": int(r.get("o", 0)) if r.get("o") else 0,
				"lanes": lanes, "euclid": euclid, "stations": stations.get(idx, []).duplicate()})

	# Tidy the stations: keep one per direction, and add the missing opposite platform across the median.
	var mapped := []
	for i in roads.size():
		var R: Dictionary = roads[i]
		if not R.o:
			R.stations = []
			continue
		var kept := []
		for st in R.stations:
			var ps := _pose(R, R.o, st.d)
			var dup := false
			for m in mapped:
				if m.name == st.name and cos(m.h - ps[2]) > 0 and Vector2(m.x - ps[0], m.z - ps[1]).length() < 30.0:
					dup = true
					break
			if dup:
				continue
			mapped.append({"name": st.name, "x": ps[0], "z": ps[1], "h": ps[2]})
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

	var out := []
	for R in roads:
		if not R.o:
			continue
		for st in R.stations:
			var ps := _pose(R, R.o, st.d)
			var h: float = ps[2]
			out.append({"name": st.name, "x": ps[0], "z": ps[1], "h": h, "px": ps[0] + cos(h) * 2.75, "pz": ps[1] - sin(h) * 2.75})
	return out


## src/traffic.js pose() for a HealthLine bus: [x, z, heading] `at` metres along road R, travelling in `dir`.
static func _pose(R: Dictionary, dir: int, at: float) -> Array:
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
	# one-way: HealthLine buses take the median lane; two-way: 2 m right of the centre line
	var lane: float = ((-1.0 * (R.w / 2.0 - lane_w / 2.0)) if R.lanes >= 2 else 0.0) if R.o else 2.0
	return [a.x + (b.x - a.x) * t - dz * lane, a.y + (b.y - a.y) * t + dx * lane, atan2(dx, dz)]
