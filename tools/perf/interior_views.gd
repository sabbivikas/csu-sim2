extends SceneTree
## One standing place per kit-built interior for the frame-rate test (tools/perf/interiors_fps.mjs): the biggest room
## (zone) of each chunk in world/furniture/<id>.bin, at a free spot near its middle, facing its far side.
##   godot --headless --path . --script res://tools/perf/interior_views.gd
## Writes tools/perf/interior_views.json: [{id, name, at: [x, y, z, yaw]}]. A few named views are added by hand
## (the places the owner looked at: The Lumen's leasing office, Bombay Chaat).


func _initialize() -> void:
	var out := []
	var files := Array(DirAccess.get_files_at("res://world/furniture"))
	files.sort()
	for f in files:
		if not String(f).ends_with(".bin"):
			continue
		var fa := FileAccess.open_compressed("res://world/furniture/" + f, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		var d: Dictionary = fa.get_var()
		var solids := []
		for r in d.recs:
			var X: Transform3D = r.get("xf", Transform3D())
			for it in r.items:
				var xf: Transform3D = X * (it[2] as Transform3D)
				var bb := AABB(xf * (it[3] as Vector3), Vector3.ZERO).expand(xf * (it[4] as Vector3))
				if bb.size.y > 0.3:
					solids.append(bb)
		var best: Dictionary = {}
		var best_a := 0.0
		for z in d.zones:
			var poly := PackedVector2Array(z.poly)
			var a := absf(_area(poly))
			# prefer the ground floor a little: big upper-floor rooms count 70 %
			if float(z.y0) > 1.0:
				a *= 0.7
			if a > best_a:
				best_a = a
				best = z
		if best.is_empty():
			continue
		var poly := PackedVector2Array(best.poly)
		var y := float(best.y0) + 0.5 + 0.1
		var spot = _free_spot(poly, y, solids, 0.6)
		if spot == null:
			spot = _free_spot(poly, y, solids, 0.3)
		if spot == null:
			print("no free spot in ", d.id)
			continue
		var far := spot as Vector2
		for q in poly:
			if q.distance_to(spot) > far.distance_to(spot):
				far = q
		var dir := (far - (spot as Vector2)).normalized()
		out.append({"id": d.id, "name": d.id, "at": [snappedf(spot.x, 0.01), snappedf(y, 0.01), snappedf(spot.y, 0.01), snappedf(_yaw(dir), 0.01)]})
		# Garages: also the open roof deck, where the most city is in view (the hardest open-zone case).
		if String(d.id).begins_with("in_G_"):
			var top: Dictionary = {}
			for z in d.zones:
				if top.is_empty() or float(z.y0) > float(top.y0) + 0.5 or (absf(float(z.y0) - float(top.y0)) <= 0.5 and absf(_area(PackedVector2Array(z.poly))) > absf(_area(PackedVector2Array(top.poly)))):
					top = z
			var tp := PackedVector2Array(top.poly)
			var ty := float(top.y0) + 0.5 + 0.1
			var ts = _free_spot(tp, ty, solids, 0.6)
			if ts != null:
				var tf := ts as Vector2
				for q in tp:
					if q.distance_to(ts) > tf.distance_to(ts):
						tf = q
				out.append({"id": d.id, "name": String(d.id) + "_roof", "at": [snappedf(ts.x, 0.01), snappedf(ty, 0.01), snappedf(ts.y, 0.01), snappedf(_yaw((tf - (ts as Vector2)).normalized()), 0.01)]})
	# Named views: where the owner saw the low frame rates (housing.json office, restaurants.json view).
	var hb: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/manifest_parts/housing.json"))
	for o in hb.offices:
		if o.kind == "lumen":
			var p := Vector3(o.at[0], o.at[1], o.at[2])
			out.append({"id": "in_HOUSING_lumen", "name": "lumen_leasing", "at": [p.x + 1.5, p.y + 0.1, p.z + 1.5, 3.93]})
	var rs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/manifest_parts/restaurants.json"))
	var v: Array = rs.views.bombay
	var dir2 := Vector2(v[3] - v[0], v[5] - v[2]).normalized()
	out.append({"id": "in_R_bombay", "name": "bombay_chaat", "at": [v[0], v[1] - 1.6, v[2], snappedf(_yaw(dir2), 0.01)]})
	# The Student Center's heaviest place a player can stand: the floor-3 gallery at the atrium's rail, facing across
	# the atrium (the biggest-room spot above falls in a shut office cell, which no player reaches; floor 3 is an
	# open zone, so the city is drawn from both).
	var sv = _atrium_view()
	if sv != null:
		out.append(sv)
	var fo := FileAccess.open("res://tools/perf/interior_views.json", FileAccess.WRITE)
	fo.store_string(JSON.stringify(out, "\t"))
	fo.close()
	print("interior views: %d" % out.size())
	quit()


## The player's yaw facing direction d (x, z): the player looks along Basis(UP, yaw) * -Z (scripts/player.gd).
func _yaw(d: Vector2) -> float:
	return atan2(-d.x, -d.y)


func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size():
		a += p[i].cross(p[(i + 1) % p.size()])
	return a / 2.0


## A point in poly, r clear of solid things at standing height, near the middle: the centroid if free, else the
## free triangle centroid closest to it.
func _free_spot(poly: PackedVector2Array, y: float, solids: Array, r: float):
	var c := Vector2.ZERO
	for q in poly:
		c += q
	c /= poly.size()
	var cands := [c]
	var tri := Geometry2D.triangulate_polygon(poly)
	for i in range(0, tri.size(), 3):
		cands.append((poly[tri[i]] + poly[tri[i + 1]] + poly[tri[i + 2]]) / 3.0)
	cands.sort_custom(func(a, b): return a.distance_to(c) < b.distance_to(c))
	for p in cands:
		if not Geometry2D.is_point_in_polygon(p, poly):
			continue
		var ok := true
		var probe := AABB(Vector3(p.x - r, y + 0.2, p.y - r), Vector3(2.0 * r, 1.4, 2.0 * r))
		for bb in solids:
			if (bb as AABB).intersects(probe):
				ok = false
				break
		if ok:
			return p
	return null


func _atrium_view():
	var fa := FileAccess.open_compressed("res://world/furniture/in_SC_hall.bin", FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if fa == null:
		return null
	var d: Dictionary = fa.get_var()
	var void_poly := PackedVector2Array()
	var plates := []
	for z in d.zones:
		if String(z.text).begins_with("Student Center atrium:"):
			void_poly = PackedVector2Array(z.poly)
		elif String(z.text).begins_with("Student Center floor 3:"):
			plates.append(z)
	if void_poly.is_empty() or plates.is_empty():
		return null
	var c := Vector2.ZERO
	for q in void_poly:
		c += q
	c /= void_poly.size()
	for k in 16:
		var dir := Vector2.from_angle(TAU * k / 16.0)
		var p := c
		while Geometry2D.is_point_in_polygon(p, void_poly):
			p += dir * 0.25
		p += dir * 1.2      # 1.2 m back from the rail
		for z in plates:
			if Geometry2D.is_point_in_polygon(p, PackedVector2Array(z.poly)):
				var y := float(z.y0) + 0.5 + 0.1
				return {"id": "in_SC_hall", "name": "sc_atrium_floor3", "at": [snappedf(p.x, 0.01), snappedf(y, 0.01), snappedf(p.y, 0.01), snappedf(_yaw(-dir), 0.01)]}
	return null
