extends SceneTree
## Offline input to bake_routes.py. Read the same seat transforms that the indoor crowd renders.

const Indoor := preload("res://scripts/crowds/indoor.gd")


func _init() -> void:
	call_deferred("_extract")


func plain(value):
	if value is Vector3:
		return [snappedf(value.x, .01), snappedf(value.y, .01), snappedf(value.z, .01)]
	if value is Vector2:
		return [snappedf(value.x, .01), snappedf(value.y, .01)]
	if value is Array or value is PackedVector2Array or value is PackedVector3Array:
		var converted := []
		for v in value:
			converted.append(plain(v))
		return converted
	if value is Dictionary:
		var converted := {}
		for k in value:
			converted[k] = plain(value[k])
		return converted
	return value


func _extract() -> void:
	var geometry := {}
	var reader := Indoor.new()
	for code in [
		"BH", "CB_WH", "CB_FH", "CB_JH", "CB_PE", "CB_SR", "CB_RT", "CB_HS", "CB_LAW", "LB_MSL", "SC_hall", "RC"
	]:
		var scene = load("res://world/chunks/in_%s.scn" % code).instantiate()
		root.add_child(scene)
		var seats := reader._scan_seats(scene)
		await physics_frame
		await physics_frame
		var rooms: Array = scene.get_meta("rooms", [])
		for r in rooms:
			r.chairs = []
			for s in seats:
				if (
					absf(s.pos.y - float(r.y0)) < 0.85
					and Geometry2D.is_point_in_polygon(Vector2(s.pos.x, s.pos.z), r.poly)
				):
					r.chairs.append([plain(s.pos), snappedf(s.h, .01)])
		var part := {}
		for key in ["zones", "entrances", "dining", "doors", "lifts", "rooms"]:
			part[key] = plain(rooms if key == "rooms" else scene.get_meta(key, []))
		if code in ["BH", "CB_WH", "CB_JH", "CB_FH", "CB_PE", "SC_hall", "LB_MSL"]:
			part["walk"] = walk_grid(scene, rooms)
		geometry[code] = part
		scene.free()
	reader.free()
	var nav = load("res://scripts/crowds/nav.res").get_meta("nav")
	var traffic: Dictionary = load("res://scripts/traffic/network.res").get_meta("net")
	var crossings := []
	for c in traffic.crossings:
		crossings.append([plain(c.a), plain(c.b), traffic.signals[c.sig].offset, c.axis])
	geometry["crossings"] = crossings
	geometry["paths"] = plain(nav.paths)
	geometry["lawns"] = Array(nav.lawns)
	var output := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	output.store_string(JSON.stringify(geometry))
	quit()


## Sample the actual collision world at ankle and torso heights. The bake uses this for routes around
## furniture and walls. Each row is a run of adjacent clear cells (0.8 metres centre to centre).
func walk_grid(scene: Node3D, rooms: Array) -> Dictionary:
	var bounds := Rect2()
	var heights := {0.0: true}
	for r in rooms:
		for chair in r.chairs:
			heights[snappedf(chair[0][1], 0.1)] = true
	for zone in scene.get_meta("zones", []):
		for p in zone.poly:
			if not bounds.has_area():
				bounds = Rect2(p, Vector2(.001, .001))
			else:
				bounds = bounds.expand(p)
	var space := scene.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = 4
	q.hit_back_faces = true
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.45
	capsule.radius = .32
	var body := PhysicsShapeQueryParameters3D.new()
	body.shape = capsule
	body.collision_mask = 4
	var levels := {}
	for y: float in heights:
		if y < -4.8 or y > 14:
			continue
		var runs := []
		for z in range(floori(bounds.position.y / .8) - 1, ceili(bounds.end.y / .8) + 2):
			var first := -99999
			for x in range(floori(bounds.position.x / .8) - 1, ceili(bounds.end.x / .8) + 3):
				var p := Vector3(x * .8, y, z * .8)
				q.from = p + Vector3.UP * .6
				q.to = p - Vector3.UP * .35
				var hit := space.intersect_ray(q)
				var ok: bool = not hit.is_empty() and absf(hit.position.y - y) < .23 and hit.normal.y > .75
				if ok:
					body.transform.origin = p + Vector3.UP * .98
					ok = space.intersect_shape(body, 1).is_empty()
				if ok and first == -99999:
					first = x
				if not ok and first != -99999:
					runs.append([z, first, x - 1])
					first = -99999
		levels[str(y)] = runs
	return levels
