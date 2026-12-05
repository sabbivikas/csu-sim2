extends "res://tools/bake_collision.gd"
## Downtown shells (stage 4): opens the downtown buildings' collision where a walk-in interior stands, the way
## tools/bake_collision.gd does for the campus tiles, with that tool's own rules (this script extends it and changes
## nothing in it).
##   godot --headless --path . --script res://tools/downtown/shells.gd        (tools/downtown/bake.sh runs it)
## Run after tools/bake_collision.gd has been over the downtown interiors (world/chunks/in_DT_*.scn: their solids,
## boxed walls and door gates come from that pass), and after every downtown bake (the bake writes whole tiles).
##
## For every downtown tile and landmark chunk (dt_*.scn) whose collision comes near an interior: the triangles near
## the interior's zones and street doors are cut to pieces of at most PIECE metres (only there: the rest of a wall or
## roof stays whole), and each piece the interior replaces (bake_collision.gd _claim: inside a zone, just outside one
## where the interior has its own wall behind it, or in a street door) moves to a CollisionShape3D "Shell_<n>" with
## meta "interiors". scripts/downtown/downtown.gd switches a piece off while one of those interiors is loaded
## (scripts/world/interiors.gd does that for the campus tiles only). The ground (level triangles at y 0) stays,
## except over a basement zone.


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var files := Array(DirAccess.get_files_at(DIR)).filter(func(f): return f.ends_with(".scn"))
	files.sort()
	for f in files:
		if not f.begins_with("in_DT_"):
			continue
		var id := String(f).get_basename()
		var r: Node3D = (load(DIR + "/" + f) as PackedScene).instantiate()
		if not r.has_meta("collision_pass"):
			print("dt shells: FAILED: %s has not been through tools/bake_collision.gd" % id)
			quit(1)
			return
		var info := {"root": r, "zones": [], "basement": [], "doors": [], "ents": r.get_meta("entrances", []), "done": true}
		var zs: Array = r.get_meta("zones", [])
		for i in zs.size():
			var z: Dictionary = zs[i]
			var poly: PackedVector2Array = z.poly
			info.zones.append({"poly": poly, "y0": float(z.y0), "y1": float(z.y1), "key": _zone_key(id, r, z), "box": _rect(poly)})
			if float(z.y0) < -1.0:
				info.basement.append(poly)
		interiors[id] = info
	for id in interiors:
		root.add_child(interiors[id].root)
	for i in 3:
		await physics_frame
	var done := 0
	var pieces := 0
	for f in files:
		if not f.begins_with("dt_") or interiors.is_empty():
			continue
		var chunk: Node3D = (load(DIR + "/" + f) as PackedScene).instantiate()
		var body := chunk.get_node_or_null("Collision") as StaticBody3D
		if body == null or body.get_child_count() != 1 or chunk.has_meta("dt_shells"):
			chunk.free()
			continue
		var n := _dt_shells(chunk, body)
		if n > 0:
			chunk.set_meta("dt_shells", true)
			_save(chunk, DIR + "/" + f)                 # (frees it)
			print("dt shells: %s: %d pieces" % [String(f).get_basename(), n])
			done += 1
			pieces += n
		else:
			chunk.free()
	print("dt shells: %d interiors, %d chunks opened, %d shell pieces, in %.1f s" % [interiors.size(), done, pieces, (Time.get_ticks_msec() - t0) / 1000.0])
	quit()


## Cut one chunk's collision; returns how many triangles moved to shell pieces.
func _dt_shells(chunk: Node3D, body: StaticBody3D) -> int:
	var cs0 := body.get_child(0) as CollisionShape3D
	var xf: Transform3D = chunk.transform * body.transform * cs0.transform
	var faces := (cs0.shape as ConcavePolygonShape3D).get_faces()
	if faces.is_empty():
		return 0
	if xf != Transform3D.IDENTITY:
		for i in faces.size():
			faces[i] = xf * faces[i]
	var reach := Rect2(Vector2(faces[0].x, faces[0].z), Vector2.ZERO)
	for f in faces:
		reach = reach.expand(Vector2(f.x, f.z))
	var near := []
	var boxes: Array[AABB] = []
	var cellars := []
	for id in interiors:
		var hit := false
		for z in interiors[id].zones:
			if (z.box as Rect2).grow(GROW + 2.0).intersects(reach):
				hit = true
				break
		if not hit:
			continue
		near.append(id)
		var g := GROW + 0.5
		for z in interiors[id].zones:
			var b: Rect2 = z.box
			boxes.append(AABB(Vector3(b.position.x - g, float(z.y0) - 0.6, b.position.y - g), Vector3(b.size.x + g * 2.0, float(z.y1) - float(z.y0) + 1.2, b.size.y + g * 2.0)))
		for e in interiors[id].ents:
			var por: Vector4 = e.portal
			var py: Vector3 = e.portal_y
			boxes.append(AABB(Vector3(por.x - 3.0, py.x - 0.6, por.y - 3.0), Vector3(6.0, py.y - py.x + 1.2, 6.0)))
		for poly in interiors[id].basement:
			cellars.append([id, Geometry2D.offset_polygon(poly, 0.5)[0]])
	if near.is_empty():
		return 0
	var keep := PackedVector3Array()
	var groups := {}
	for i in range(0, faces.size(), 3):
		var tri := [faces[i], faces[i + 1], faces[i + 2]]
		var level := absf(tri[0].y) < 0.01 and absf(tri[1].y) < 0.01 and absf(tri[2].y) < 0.01      # the ground
		if level and cellars.is_empty():
			keep.append_array(tri)
			continue
		var todo := [tri]
		while not todo.is_empty():
			var t: Array = todo.pop_back()
			var box := AABB(t[0], Vector3.ZERO).expand(t[1]).expand(t[2]).grow(0.01)
			var touches := false
			for b in boxes:
				if b.intersects(box):
					touches = true
					break
			if not touches:
				keep.append_array(t)
				continue
			var l := [t[0].distance_to(t[1]), t[1].distance_to(t[2]), t[2].distance_to(t[0])]
			var m := l.find(l.max())
			if l[m] > PIECE:
				var a: Vector3 = t[m]
				var b2: Vector3 = t[(m + 1) % 3]
				var c: Vector3 = t[(m + 2) % 3]
				var mid := (a + b2) * 0.5
				todo.append([a, mid, c])
				todo.append([mid, b2, c])
				continue
			var who := ""
			if level:
				var q3: Vector3 = (t[0] + t[1] + t[2]) / 3.0
				for cel in cellars:
					if Geometry2D.is_point_in_polygon(Vector2(q3.x, q3.z), cel[1]):
						who = cel[0]
						break
			else:
				who = _claim(t, near)
			if who == "":
				keep.append_array(t)
			else:
				if not groups.has(who):
					groups[who] = PackedVector3Array()
				groups[who].append_array(t)
	if groups.is_empty():
		return 0
	if xf != Transform3D.IDENTITY:
		var inv := xf.affine_inverse()
		for i in keep.size():
			keep[i] = inv * keep[i]
		for who in groups:
			var g2: PackedVector3Array = groups[who]
			for i in g2.size():
				g2[i] = inv * g2[i]
			groups[who] = g2
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(keep)
	shape.backface_collision = true
	cs0.shape = shape
	var n := 0
	var gi := 0
	for who in groups:
		var cs := CollisionShape3D.new()
		cs.name = "Shell_%d" % gi
		cs.transform = cs0.transform
		var s := ConcavePolygonShape3D.new()
		s.set_faces(groups[who])
		s.backface_collision = true
		cs.shape = s
		cs.set_meta("interiors", PackedStringArray(String(who).split("+")))
		body.add_child(cs)
		cs.owner = chunk
		gi += 1
		n += groups[who].size() / 3
	return n
