extends "res://tools/outdoor/flora.gd"
## Downtown trees: the campus tree builder (tools/outdoor/flora.gd: the same species, shapes, shaders and levels of
## detail) with downtown's own spots:
##   - every tree OSM maps downtown (natural=tree nodes)
##   - scatter in parks and lawns, one tree per 320 m² of lawn or 70 m² of wood, at most 60 per area (the campus rule)
##   - street trees every 16-24 m on both kerbs of streets 8 m+ wide, 2.2 m beyond the kerb (the campus rule, wider
##     apart and without its 520 m limit), never inside a building (downtown's or the campus map's) or within 1.4 m
##     of a road
##   - then thinned: no rule-placed tree within 7 m of another, at most 80 trees within any 150 m (the speed budget)
## Rule-placed trees are "placed by rule": not a survey of the real trees. No grass tufts downtown yet (the lawn mask
## the campus grass uses covers the campus map only): lawns are flat green.


func _spots(world: Dictionary) -> Array:
	var campus: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var both := {"buildings": world.buildings + campus.buildings}
	_index_buildings(both)
	var spots := []
	var tr := PropKit.Rng.new(3003)
	for i in range(0, world.trees.size(), 2):
		spots.append([world.trees[i] / 10.0, world.trees[i + 1] / 10.0])
	var mapped := spots.size()
	for a in world.areas:
		if a.k != "grass" and a.k != "wood":
			continue
		var xs := PackedFloat64Array()
		var zs := PackedFloat64Array()
		for i in range(0, a.r.size(), 2):
			xs.append(a.r[i] / 10.0)
			zs.append(a.r[i + 1] / 10.0)
		var min_x := INF; var min_z := INF; var max_x := -INF; var max_z := -INF; var area := 0.0
		for i in xs.size():
			var j := (i + 1) % xs.size()
			area += xs[i] * zs[j] - xs[j] * zs[i]
			min_x = minf(min_x, xs[i]); max_x = maxf(max_x, xs[i]); min_z = minf(min_z, zs[i]); max_z = maxf(max_z, zs[i])
		var want := mini(60, int(floor(absf(area) / 2.0 / (70.0 if a.k == "wood" else 320.0) + 0.5)))
		var n := 0
		var tries := 0
		while n < want and tries < want * 6:
			var x := min_x + tr.next() * (max_x - min_x)
			var z := min_z + tr.next() * (max_z - min_z)
			if _in_poly(xs, zs, x, z) and not _building_at(x, z):
				spots.append([x, z])
				n += 1
			tries += 1
	var scattered := spots.size() - mapped
	const RC := 4.0
	var occ := {}
	for rd in world.roads + campus.roads:
		if rd.k != "road":
			continue
		var p: Array = rd.p
		for i in range(0, p.size() - 2, 2):
			var ax: float = p[i] / 10.0
			var az: float = p[i + 1] / 10.0
			var bx: float = p[i + 2] / 10.0
			var bz: float = p[i + 3] / 10.0
			var l := sqrt((bx - ax) ** 2 + (bz - az) ** 2)
			var ll := l if l != 0.0 else 1.0
			var s := 0.0
			while s <= l:
				var k := Vector2i(floori((ax + (bx - ax) * s / ll) / RC), floori((az + (bz - az) * s / ll) / RC))
				if not occ.has(k):
					occ[k] = PackedFloat64Array()
				occ[k].append_array([ax + (bx - ax) * s / ll, az + (bz - az) * s / ll, rd.w / 2.0])
				s += 2.0
	var on_road := func(x: float, z: float, pad: float) -> bool:
		var cx := floori(x / RC)
		var cz := floori(z / RC)
		for ix in range(-3, 4):
			for iz in range(-3, 4):
				var L = occ.get(Vector2i(cx + ix, cz + iz))
				if L:
					for i in range(0, L.size(), 3):
						if sqrt((L[i] - x) ** 2 + (L[i + 1] - z) ** 2) < L[i + 2] + pad:
							return true
		return false
	var st := PropKit.Rng.new(7077)
	for rd in world.roads:
		if rd.k != "road" or rd.w < 8 or rd.has("br") or rd.get("c", "") in ["motorway", "trunk"]:
			continue
		var p: Array = rd.p
		for i in range(0, p.size() - 2, 2):
			var ax: float = p[i] / 10.0
			var az: float = p[i + 1] / 10.0
			var bx: float = p[i + 2] / 10.0
			var bz: float = p[i + 3] / 10.0
			var l := sqrt((bx - ax) ** 2 + (bz - az) ** 2)
			var s := 6.0 + st.next() * 6.0
			if l == 0.0:
				continue
			var dx := (bx - ax) / l
			var dz := (bz - az) / l
			while s < l - 4.0:
				for side in [-1.0, 1.0]:
					var off: float = rd.w / 2.0 + 2.2
					var x: float = ax + dx * s - dz * off * side
					var z: float = az + dz * s + dx * off * side
					if not _building_at(x, z) and not on_road.call(x, z, 1.4):
						spots.append([x, z])
				s += 16.0 + st.next() * 8.0
	# Thin the rule-placed trees: none within 7 m of another tree, and never more than NEAR_CAP trees within the
	# 150 m the full-detail tree mesh is drawn in (about 2,000 triangles a tree, again in each shadow pass: 390 of
	# them round Public Square cost 2.3 million triangles a frame). Mapped trees all stay; the rest are taken in a
	# seeded shuffle so parks and streets thin evenly.
	const NEAR_CAP := 80
	var clear := clearings("clear_trees")       # landmark models keep rule-placed trees off their paving
	const CELL := 50.0
	var grid := {}
	var kept := []
	var add := func(x: float, z: float) -> void:
		var k := Vector2i(floori(x / CELL), floori(z / CELL))
		if not grid.has(k):
			grid[k] = PackedVector2Array()
		grid[k].append(Vector2(x, z))
		kept.append([x, z])
	for i in mapped:
		add.call(spots[i][0], spots[i][1])
	var order := range(mapped, spots.size())
	var sh := PropKit.Rng.new(9119)
	for i in range(order.size() - 1, 0, -1):
		var j := int(floorf(sh.next() * (i + 1)))
		var t: int = order[i]; order[i] = order[j]; order[j] = t
	var dropped := 0
	for i in order:
		var x: float = spots[i][0]
		var z: float = spots[i][1]
		var cx := floori(x / CELL)
		var cz := floori(z / CELL)
		var near := 0
		var crowded := false
		for ix in range(cx - 3, cx + 4):
			for iz in range(cz - 3, cz + 4):
				var L = grid.get(Vector2i(ix, iz))
				if L == null:
					continue
				for q in L:
					var d2: float = (q.x - x) ** 2 + (q.y - z) ** 2
					if d2 < 49.0:
						crowded = true
					if d2 < 150.0 * 150.0:
						near += 1
		if crowded or near >= NEAR_CAP or _cleared(clear, x, z):
			dropped += 1
			continue
		add.call(x, z)
	print("dt_flora: %d trees (%d mapped, %d by rule in parks, %d by rule on streets, before thinning; %d thinned out)" % [kept.size(), mapped, scattered, spots.size() - mapped - scattered, dropped])
	return kept


func _build_grass(_o) -> void:
	pass


## Circles [x, z, r] a landmark keeps clear of things placed by rule (tools/downtown/landmarks/index.json:
## "clear_trees", "clear_lamps" per landmark). Mapped trees and lamps are never cleared by "clear_trees"; a lamp the
## landmark draws itself is cleared with "clear_lamps".
static func clearings(key: String) -> Array:
	var out := []
	var idx = JSON.parse_string(FileAccess.get_file_as_string("res://tools/downtown/landmarks/index.json"))
	if idx is Dictionary:
		for name in idx:
			if idx[name] is Dictionary:
				out.append_array(idx[name].get(key, []))
	return out


static func _cleared(clear: Array, x: float, z: float) -> bool:
	for c in clear:
		if (x - float(c[0])) ** 2 + (z - float(c[1])) ** 2 < float(c[2]) ** 2:
			return true
	return false
