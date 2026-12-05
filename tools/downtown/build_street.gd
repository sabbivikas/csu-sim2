extends SceneTree
## Packs data/downtown/street.json (tools/downtown/build_street.py) and the street-life rules
## (data/downtown/streetlife.json, data/downtown/shops.json where they exist) into one binary resource,
## res://scripts/downtown/street.res, because the web export ships no data/downtown/*.json. Record shapes are the
## game's own: meta "net" as scripts/traffic/network.res, meta "nav" as scripts/crowds/nav.res; plus "rail" and
## "life". Run through tools/downtown/bake_street.sh.

const OUT := "res://scripts/downtown/street.res"


func _init() -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/downtown/street.json"))
	var roads := []
	for r in j.net.roads:
		var p := _line(r.p)
		var seg := PackedFloat32Array()
		var length := 0.0
		for i in p.size() - 1:
			seg.append(p[i].distance_to(p[i + 1]))
			length += seg[i]
		var stops := []
		for s in r.stops:
			stops.append({"d": float(s.d), "rad": float(s.rad), "sig": int(s.sig), "axis": int(s.axis)})
		var st := []
		for s in r.stations:
			st.append({"d": float(s.d), "name": String(s.name)})
		var c := Vector2.ZERO
		for q in p:
			c += q
		c /= p.size()
		var reach := 0.0
		for q in p:
			reach = maxf(reach, q.distance_to(c))
		roads.append({"p": p, "seg": seg, "len": length, "w": float(r.w), "o": int(r.o), "lanes": int(r.lanes), "c": String(r.c),
			"name": String(r.name), "euclid": bool(r.euclid), "chester": bool(r.chester), "busonly": bool(r.get("busonly", false)), "routes": _ints(r.routes),
			"limit": float(r.limit), "parked": bool(r.parked), "stops": stops, "stations": st, "br": int(r.br),
			"mid": c, "reach": reach})
	var links := []
	for l in j.net.links:
		links.append([_ints(l[0]), _ints(l[1])])
	var signals := []
	for s in j.net.signals:
		signals.append({"x": float(s.x), "z": float(s.z), "offset": float(s.offset), "rad": float(s.rad)})
	var crossings := []
	for c in j.net.crossings:
		crossings.append({"x": float(c.x), "z": float(c.z), "a": Vector2(c.a[0], c.a[1]), "b": Vector2(c.b[0], c.b[1]),
			"sig": int(c.sig), "axis": int(c.axis), "road": String(c.road)})
	var net := {"version": 1, "roads": roads, "links": links, "signals": signals, "crossings": crossings, "garages": [],
		"parked": PackedFloat32Array(j.net.parked), "dropoffs": PackedVector2Array(), "bus_routes": j.net.bus_routes}

	var paths := []
	var lens := PackedFloat32Array()
	for q in j.nav.paths:
		var p := _line(q)
		var length := 0.0
		for i in p.size() - 1:
			length += p[i].distance_to(p[i + 1])
		paths.append(p)
		lens.append(length)
	var plinks := []
	for l in j.nav.links:
		plinks.append([_ints(l[0]), _ints(l[1])])
	var gates := []
	for g in j.nav.gates:
		gates.append(PackedFloat32Array(g))
	var extra: Dictionary = j.get("life", {})
	var nav := {"version": 1, "paths": paths, "lens": lens, "links": plinks, "gates": gates,
		"widths": PackedFloat32Array(j.nav.widths), "names": PackedStringArray(j.nav.names),
		"stands": _line(extra.get("stands", [])), "benches": PackedFloat32Array(extra.get("benches", [])),
		"lawns": PackedFloat32Array()}

	var rail := []
	for r in j.rail:
		var hidden := PackedFloat32Array()
		for h in r.hidden:
			hidden.append_array([float(h[0]), float(h[1])])
		var st := []
		for s in r.stations:
			st.append({"d": float(s.d), "name": String(s.name)})
		var p := _line(r.p)
		var cum := PackedFloat32Array([0.0])
		for i in p.size() - 1:
			cum.append(cum[i] + p[i].distance_to(p[i + 1]))
		rail.append({"line": String(r.line), "name": String(r.name), "p": p, "cum": cum, "len": cum[cum.size() - 1],
			"hidden": hidden, "stations": st})

	var res := Resource.new()
	res.set_meta("net", net)
	res.set_meta("nav", nav)
	res.set_meta("rail", rail)
	res.set_meta("life", extra)
	var err := ResourceSaver.save(res, OUT, ResourceSaver.FLAG_COMPRESS)
	print("street: %d roads, %d signals, %d crossings, %d parked spots, %d paths, %d rail lines; save %s, %d bytes" % [
		roads.size(), signals.size(), crossings.size(), net.parked.size() / 4, paths.size(), rail.size(), error_string(err),
		FileAccess.get_file_as_bytes(OUT).size()])
	quit()


static func _line(flat: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(0, flat.size() - 1, 2):
		p.append(Vector2(flat[i], flat[i + 1]))
	return p


static func _ints(a: Array) -> PackedInt32Array:
	var o := PackedInt32Array()
	for v in a:
		o.append(int(v))
	return o
