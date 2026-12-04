extends SceneTree
## Bakes what the outdoor crowd needs into one small binary resource, res://scripts/crowds/nav.res, because
## data/world.json is not in the web export (same approach as tools/traffic/build_network.gd).
## Ported rule for rule from the three.js game's src/crowd.js createCrowd():
##   paths     campus footpaths (world.json roads k = "walk") that stay out of buildings, longer than 12 m, whose
##             middle point is inside the campus outline; each with the paths that meet each of its ends (< 3 m)
##   gates     where a path crosses a street at a traffic signal: [from, to] metres along the path and the zebra
##             crossing it uses (traffic's crossings, scripts/traffic/network.res; matched again by position at run
##             time). Old rule: the street being crossed is the arm most square to the path (|dot| < 0.6); here the
##             zebra itself is known, so a run of the path inside a zebra's band, running along it, is the gate.
##   stands    where groups stand and talk: building entrances (the old furniture pass: where a footpath ends at a
##             named campus building, 1.5 m out) and the real shop doors (2.6 m out), off buildings, < 520 m from
##             the origin
##   benches   every bench the furniture pass placed (tools/outdoor/furniture.gd, recorded, not rebuilt)
##   lawns     up to 6 spots on each campus lawn (80 at most), as the old lawnSpots
## Run:  godot --headless --path . --script res://tools/crowds/build_nav.gd
## (Writes only res://scripts/crowds/nav.res.)

const Outdoor := preload("res://tools/outdoor/outdoor.gd")
const OUT := "res://scripts/crowds/nav.res"


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var o = Outdoor.new(world)
	var furn = load("res://tools/outdoor/furniture.gd").new()
	furn.build(o)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2121

	# Paths.
	var paths: Array = []          # PackedVector2Array
	var lens := PackedFloat32Array()
	for r in world.roads:
		if r.k != "walk":
			continue
		var p := Geo.ring2d(r.p)
		if p.size() < 2:
			continue
		var len := 0.0
		var ok := true
		for i in p.size() - 1:
			var s := 0.25
			while s < 1.0 and ok:
				var q := p[i].lerp(p[i + 1], s)
				if furn._at(q.x, q.y) >= 0:
					ok = false
				s += 0.25
			if not ok:
				break
			len += p[i].distance_to(p[i + 1])
		var mid := p[p.size() / 2]
		if ok and len > 12.0 and furn._in_poly(o.campus, mid.x, mid.y):
			paths.append(p)
			lens.append(len)
	# Links at the ends.
	var links: Array = []           # per path: [PackedInt32Array end0 (b * 2 + bend), PackedInt32Array end1]
	for ai in paths.size():
		var pa: PackedVector2Array = paths[ai]
		var both := []
		for e in [pa[0], pa[pa.size() - 1]]:
			var out := PackedInt32Array()
			for bi in paths.size():
				if bi == ai:
					continue
				var pb: PackedVector2Array = paths[bi]
				var ends := [pb[0], pb[pb.size() - 1]]
				for bend in 2:
					var q: Vector2 = ends[bend]
					if absf(q.x - e.x) + absf(q.y - e.y) < 3.0:
						out.append(bi * 2 + bend)
			both.append(out)
		links.append(both)

	# Gates at signal crossings.
	var net: Dictionary = load("res://scripts/traffic/network.res").get_meta("net")
	var crossings: Array = net.crossings
	var gates: Array = []           # per path: PackedFloat32Array [from, to, cx, cz] * n
	var n_gates := 0
	var used := {}
	for pi in paths.size():
		var p: PackedVector2Array = paths[pi]
		var cum := PackedFloat32Array([0.0])
		for i in p.size() - 1:
			cum.append(cum[i] + p[i].distance_to(p[i + 1]))
		var L: float = cum[cum.size() - 1]
		var box := Rect2(p[0], Vector2.ZERO)
		for q in p:
			box = box.expand(q)
		box = box.grow(25.0)
		var g := PackedFloat32Array()
		for ci in crossings.size():
			var c: Dictionary = crossings[ci]
			if not box.has_point(Vector2(c.x, c.z)):
				continue
			var a: Vector2 = c.a
			var b: Vector2 = c.b
			var ab := b - a
			var abl := ab.length()
			if abl < 2.0:
				continue
			var u := ab / abl
			var from := -1.0
			var d := 0.0
			while d <= L + 1.0:
				var dd := minf(d, L)
				var q := _point(p, cum, dd)
				var t := (q - a).dot(u)
				var off := absf((q - a).dot(Vector2(-u.y, u.x)))
				var inside := d <= L and off < 3.0 and t > -1.5 and t < abl + 1.5
				if inside and from < 0.0:
					from = dd
				if (not inside or d > L) and from >= 0.0:
					var to := minf(L, d - 1.0)
					var qa := _point(p, cum, from)
					var qb := _point(p, cum, to)
					var run := qb - qa
					if run.length() > 2.0 and absf(run.normalized().dot(u)) > 0.6:
						# Stand back a step from the kerb: the gate starts 1 m before the band.
						g.append_array([maxf(0.0, from - 1.0), to, c.x, c.z])
						n_gates += 1
						used[ci] = true
					from = -1.0
				d += 1.0
		gates.append(g)

	# Stands: entrances (as furniture.gd finds them) and shop doors.
	var named := {}
	for i in world.buildings.size():
		var b: Dictionary = world.buildings[i]
		if b.get("n", "") != "" and furn._in_poly(o.campus, furn.bc[i].x, furn.bc[i].y):
			named[i] = true
	var stands := PackedVector2Array()
	var stand_names := PackedStringArray()
	for W in furn.walks:
		var p: PackedVector2Array = W.p
		for end in [0, p.size() - 1]:
			var e := p[end]
			var q := p[1 if end == 0 else p.size() - 2]
			var il := e.distance_to(q)
			if il == 0.0:
				il = 1.0
			var ix := (e.x - q.x) / il
			var iz := (e.y - q.y) / il
			var bi := -1
			for k in [0.0, 1.5, 3.0, 4.5]:
				var hit: int = furn._at(e.x + ix * k, e.y + iz * k)
				if hit >= 0 and named.has(hit):
					bi = hit
					break
			if bi < 0:
				continue
			var d := 0.0
			while d < 12.0 and furn._at(e.x - ix * d, e.y - iz * d) >= 0:
				d += 0.5
			var x := e.x - ix * (d + 2.5) - ix * 1.5
			var z := e.y - iz * (d + 2.5) - iz * 1.5
			if furn._at(x, z) >= 0 or Vector2(x, z).length() > 520.0:
				continue
			var by_door := false
			for od in furn.doors:
				if (od as Vector2).distance_to(Vector2(x, z)) < 2.6:
					by_door = true
			if by_door:
				continue
			var near := false
			for s in stands:
				if s.distance_to(Vector2(x, z)) < 14.0:
					near = true
			if not near:
				stands.append(Vector2(x, z))
				stand_names.append(String(world.buildings[bi].n))
	var n_entr := stands.size()
	var places: Array = o.places.get("places", [])
	# Every street door (shops and housing): a talking group (0.75 m round its spot) must leave each one clear, now
	# that people are solid; at 1.6 m a group by Pizza Hut blocked The Langston's door (4 Dec 2026).
	var all_doors: Array = []
	for dpt in furn.doors:
		all_doors.append(dpt)
	if FileAccess.file_exists("res://world/manifest_parts/housing.json"):
		var hs = JSON.parse_string(FileAccess.get_file_as_string("res://world/manifest_parts/housing.json"))
		for hd in hs.get("doors", []):
			if hd.has("street"):
				all_doors.append(Vector2(float(hd.street[0]), float(hd.street[2])))
	var di := 0
	for dpt in furn.doors:
		# furniture.gd keeps the door spot 1.2 m out; the old crowd stood 2.6 m out: step out to a free spot at least
		# 2.6 m from every door.
		var best: Vector2 = Vector2.INF
		for r in [2.6, 3.4]:
			for k in 16:
				var a := TAU * k / 16.0
				var q: Vector2 = dpt + Vector2(sin(a), cos(a)) * r
				if furn._at(q.x, q.y) >= 0 or furn._at(dpt.x + sin(a) * 0.4, dpt.y + cos(a) * 0.4) >= 0:
					continue
				var clear := true
				for od in all_doors:
					if (od as Vector2).distance_to(q) < 2.6:
						clear = false
						break
				if clear:
					best = q
					break
			if best != Vector2.INF:
				break
		var kind := ""
		if di < places.size():
			kind = String(places[di].get("k", ""))
		di += 1
		if best == Vector2.INF or kind in ["apartments", "residence_hall", "lease", "theatre"] or best.length() > 520.0:
			continue
		stands.append(best)
		stand_names.append("door")

	# Benches from the furniture pass.
	var benches := PackedFloat32Array()
	for key in o.tile_keys():
		var t: Dictionary = o._tiles[key]
		if t.inst.has("furniture_benches"):
			for xf in t.inst["furniture_benches"][1]:
				var f: Vector3 = xf.basis.z           # bench mesh faces +z (furniture.gd)
				benches.append_array([xf.origin.x, xf.origin.z, atan2(f.x, f.z)])

	# Lawn spots.
	var lawns := PackedFloat32Array()
	var n_lawn := 0
	for a in world.areas:
		if a.k != "grass":
			continue
		var pts := Geo.ring2d(a.r)
		var box := Rect2(pts[0], Vector2.ZERO)
		for q in pts:
			box = box.expand(q)
		var c := box.get_center()
		if not furn._in_poly(o.campus, c.x, c.y):
			continue
		for k in 6:
			if n_lawn >= 80:
				break
			var x := box.position.x + rng.randf() * box.size.x
			var z := box.position.y + rng.randf() * box.size.y
			if furn._in_poly(pts, x, z) and furn._at(x, z) < 0:
				lawns.append_array([x, z, rng.randf() * TAU])
				n_lawn += 1

	var flat_paths: Array = []
	for p in paths:
		flat_paths.append(p)
	var nav := {"version": 1, "paths": flat_paths, "lens": lens, "links": links, "gates": gates, "stands": stands,
		"stand_names": stand_names, "n_entrances": n_entr, "benches": benches, "lawns": lawns,
		"crossings_used": used.size()}
	var res := Resource.new()
	res.set_meta("nav", nav)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scripts/crowds"))
	var err := ResourceSaver.save(res, OUT, ResourceSaver.FLAG_COMPRESS)
	var bytes := FileAccess.get_file_as_bytes(OUT).size()
	var total := 0.0
	for l in lens:
		total += l
	print("crowd nav: %d paths (%.1f km), %d gates on %d of %d signal crossings, %d stands (%d entrances, %d shop doors), %d benches, %d lawn spots; save %s, %d bytes, %d ms" % [
		paths.size(), total / 1000.0, n_gates, used.size(), crossings.size(), stands.size(), n_entr, stands.size() - n_entr,
		benches.size() / 3, n_lawn, error_string(err), bytes, Time.get_ticks_msec() - t0])
	quit()


static func _point(p: PackedVector2Array, cum: PackedFloat32Array, d: float) -> Vector2:
	var i := 0
	while i < p.size() - 2 and d > cum[i + 1]:
		i += 1
	var l := cum[i + 1] - cum[i]
	var t := (d - cum[i]) / l if l > 0.0 else 0.0
	return p[i].lerp(p[i + 1], clampf(t, 0.0, 1.0))
