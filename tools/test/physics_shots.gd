extends Node
## Before/after screenshots for the owner's physics bugs (3 Dec 2026). The same script runs on the build before the
## fix (a copy of the project) and after it, so the shots match. Run windowed:
##   godot --path . --resolution 1280x720 -- --tour=all --tour-script=res://tools/test/physics_shots.gd \
##         --tour-out=shots/physics_fix/after --time=2026-12-03T12:15
##   --tour=now (no --time): one shot at the real current Cleveland time and weather.
## Shots: glass (run into a glass wall in the Student Center), window (run out through an upper-floor window),
## npc (run into a seated diner). Prints SHOT lines with where the player ended.

var main: Node
var which := "all"
var out_dir := "shots/physics_fix"
var player: CharacterBody3D
const RUN := 6.5


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	player = main.player
	while main._playable_ms < 0:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(_abs(out_dir))
	if which == "now":
		await _now()
	else:
		await _load("in_SC_hall")
		await _glass()
		await _window()
		await _npc()
	get_tree().quit()


func _abs(p: String) -> String:
	return p if p.begins_with("/") else ProjectSettings.globalize_path("res://" + p)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_abs(out_dir) + "/" + name + ".png")


func _load(id: String) -> void:
	var c := {}
	for e in main.streamer.manifest.chunks:
		if e.id == id:
			c = e
	player.frozen = true
	player.global_position = Vector3(float(c.cx), 60, float(c.cz))
	var n := 0
	while n < 3000 and not (main.streamer.loaded.has(id) and main.streamer._queue.is_empty() and main.streamer._pending.is_empty() and n > 60):
		await get_tree().physics_frame
		n += 1
	await _frames(20)


func _floor(x: float, z: float, top: float, depth := 3.0) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, top, z), Vector3(x, top - depth, z), 1 | 4)
	q.hit_back_faces = true
	var h: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(q)
	return NAN if h.is_empty() else float(h.position.y)


## Glass panes of an interior chunk: [{c, n, u, hw, y0, y1}] (quads from pairs of triangles sharing an edge).
func _panes(root: Node3D) -> Array:
	var out := []
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or String(mi.name).begins_with("Door") or String(mi.get_parent().name).begins_with("Door"):
			continue
		for si in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(si)
			if mat == null or not (mat.resource_path.contains("glass") or (mat is ShaderMaterial and mat.shader and mat.shader.resource_path.contains("glass"))):
				continue
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if ix.is_empty():
				for k in v.size():
					ix.append(k)
			var xf := mi.global_transform
			for t in range(0, ix.size() - 5, 6):
				var pts := []
				for k in 6:
					var w: Vector3 = xf * v[ix[t + k]]
					if pts.all(func(q): return q.distance_to(w) > 0.01):
						pts.append(w)
				if pts.size() != 4:
					continue
				var nrm: Vector3 = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
				if absf(nrm.y) > 0.5:
					continue
				nrm = Vector3(nrm.x, 0, nrm.z).normalized()
				var u := Vector3(-nrm.z, 0, nrm.x)
				var c: Vector3 = (pts[0] + pts[1] + pts[2] + pts[3]) / 4.0
				var lo := INF; var hi := -INF; var y0 := INF; var y1 := -INF
				for q: Vector3 in pts:
					lo = minf(lo, (q - c).dot(u)); hi = maxf(hi, (q - c).dot(u)); y0 = minf(y0, q.y); y1 = maxf(y1, q.y)
				if hi - lo >= 1.0 and y1 - y0 >= 2.0:
					out.append({"c": c + u * ((lo + hi) * 0.5), "n": nrm, "u": u, "y0": y0, "y1": y1})
	return out


## Walk at the pane from 2.5 m, look from behind and to one side, run for secs, then a screenshot.
func _run_at(start: Vector3, dir: Vector3, secs: float, name: String, side := 0.6, settle := 20) -> void:
	player.frozen = false
	player.global_position = start
	player.velocity = Vector3.ZERO
	var look := dir.rotated(Vector3.UP, side)
	player.yaw = atan2(-look.x, -look.z)
	player.pitch = -0.2
	player.heading = atan2(-dir.x, -dir.z)
	await _frames(20)
	player.drive = dir * RUN
	await _frames(int(secs * 60.0))
	player.drive = Vector3.ZERO
	await _frames(settle)
	var p := player.global_position
	print("SHOT %s: started at %s, ended at %s, %.2f m along the run" % [name, str(start.snapped(Vector3.ONE * 0.01)), str(p.snapped(Vector3.ONE * 0.01)), (p - start).dot(dir)])
	await _shot(name)


func _glass() -> void:
	var root: Node3D = main.streamer.loaded["in_SC_hall"]
	var panes := _panes(root)
	panes.sort_custom(func(x, y): return (x.y1 - x.y0) > (y.y1 - y.y0))      # the tallest glass first
	for pn in panes:
		if pn.y0 > 1.0:
			continue
		var a: Vector3 = pn.c + pn.n * 2.5
		var b: Vector3 = pn.c - pn.n * 2.5
		var fa := _floor(a.x, a.z, pn.y0 + 0.8, 2.0)
		var fb := _floor(b.x, b.z, pn.y0 + 0.8, 2.0)
		if is_nan(fa) or is_nan(fb) or absf(fa - fb) > 0.3:
			continue
		await _run_at(Vector3(a.x, fa + 0.05, a.z), -pn.n, 1.6, "01_glass_wall")
		return
	print("SHOT 01_glass_wall: no glass wall with floor both sides found")


func _window() -> void:
	var root: Node3D = main.streamer.loaded["in_SC_hall"]
	for pn in _panes(root):
		if pn.y0 < 3.0:
			continue
		for side in [1.0, -1.0]:
			var a: Vector3 = pn.c + pn.n * side * 2.5
			var o: Vector3 = pn.c - pn.n * side * 1.0
			var fa := _floor(a.x, a.z, pn.y0 + 0.8, 2.0)
			if is_nan(fa) or not is_nan(_floor(o.x, o.z, pn.y0 + 0.8, 4.0)):
				continue
			await _run_at(Vector3(a.x, fa + 0.05, a.z), -pn.n * side, 2.5, "02_upper_window", 0.9)
			return
	print("SHOT 02_upper_window: no upper-floor window found")


func _npc() -> void:
	var cr = main.features.get("crowds")
	var hall: Node3D = main.streamer.loaded["in_SC_hall"]
	# The Marketplace floor: stand at each zone in turn until seated diners are near.
	for z in hall.get_meta("zones", []):
		var c := Vector2.ZERO
		for q in z.poly:
			c += q
		c /= float(z.poly.size())
		var fy := _floor(c.x, c.y, float(z.y0) + 1.5, 2.0)
		if is_nan(fy):
			continue
		player.frozen = false
		player.global_position = Vector3(c.x, fy + 0.1, c.y)
		await _frames(200)
		var best := []
		for id in cr.in_crowd._people:
			var p: Dictionary = cr.in_crowd._people[id]
			var o: Vector3 = (p.xf as Transform3D).origin
			if String(p.anim).begins_with("sit") and absf(o.y - player.global_position.y) < 1.5:
				best.append(o)
		if best.size() < 4:
			continue
		for o: Vector3 in best:
			for k in 8:
				var a := TAU * k / 8.0
				var st := o + Vector3(cos(a), 0, sin(a)) * 2.2
				var sf := _floor(st.x, st.z, o.y + 1.2, 2.0)
				if is_nan(sf):
					continue
				var dir := (Vector3(o.x, 0, o.z) - Vector3(st.x, 0, st.z)).normalized()
				# 0.3 s at a run: to the diner's centre, unless something stops the player.
				await _run_at(Vector3(st.x, sf + 0.05, st.z), dir, 0.3, "03_seated_diner", 1.2, 2)
				var d := Vector2(o.x - player.global_position.x, o.z - player.global_position.z).length()
				print("SHOT 03_seated_diner: %.2f m from the diner's centre at the end" % d)
				return
	print("SHOT 03_seated_diner: no seated diners found")


## The real current Cleveland time and weather: run into the Student Center's glass front from Euclid Avenue.
func _now() -> void:
	await _load("in_SC_hall")
	var root: Node3D = main.streamer.loaded["in_SC_hall"]
	for pn in _panes(root):
		if pn.y0 > 1.0:
			continue
		for side in [1.0, -1.0]:
			var a: Vector3 = pn.c + pn.n * side * 3.0
			var fa := _floor(a.x, a.z, 1.5, 3.0)
			if is_nan(fa) or fa > 0.5 or _floor(a.x, a.z, 30.0, 29.0) > 0.5:
				continue                     # outdoors only: open sky above, ground at street level
			await _run_at(Vector3(a.x, fa + 0.05, a.z), -pn.n * side, 1.8, "04_now_sc_front", 0.7)
			print("SHOT 04_now_sc_front at %s" % Time.get_datetime_string_from_system())
			return
	print("SHOT 04_now_sc_front: no outdoor glass front found")
