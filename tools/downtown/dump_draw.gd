extends Node
## Downtown debugging: after the world has loaded, prints what is being drawn around the camera, by group, with
## the triangles that cast shadows counted apart (each of those is drawn again in every shadow split it reaches).
##   godot --path . -- --bench --bench-seconds=12 --server=off --nohud --at=x,z --extra=res://tools/downtown/dump_draw.tscn
## Lines start "DT_DRAW".

var _t := 0.0
var _done := false


func _process(dt: float) -> void:
	_t += dt
	if _done or _t < 9.0:
		return
	_done = true
	var cam := get_viewport().get_camera_3d()
	var groups := {}
	_walk(get_tree().root, cam.global_position, groups)
	var rows := []
	var all := 0
	var cast := 0
	for k in groups:
		rows.append([groups[k][0], groups[k][1], groups[k][2], k])
		all += groups[k][0]
		cast += groups[k][1]
	rows.sort_custom(func(a, b): return a[1] > b[1] if a[1] != b[1] else a[0] > b[0])
	print("DT_DRAW at %s: %d triangles drawn, %d of them cast shadows" % [cam.global_position, all, cast])
	for i in mini(rows.size(), 45):
		print("DT_DRAW %8d drawn %8d casting %4d nodes  %s" % [rows[i][0], rows[i][1], rows[i][2], rows[i][3]])


func _walk(n: Node, eye: Vector3, groups: Dictionary) -> void:
	if n is GeometryInstance3D and n.is_visible_in_tree():
		var t := 0
		if n is MeshInstance3D and n.mesh != null:
			t = _mesh(n.mesh)
		elif n is MultiMeshInstance3D and n.multimesh != null and n.multimesh.mesh != null:
			var c: int = n.multimesh.visible_instance_count
			t = _mesh(n.multimesh.mesh) * (c if c >= 0 else n.multimesh.instance_count)
		var d: float = (n.global_transform * n.get_aabb().get_center()).distance_to(eye)
		if n.visibility_range_end > 0.0 and d > n.visibility_range_end:
			t = 0
		if n.visibility_range_begin > 0.0 and d < n.visibility_range_begin:
			t = 0
		if t > 0:
			var p := String(n.get_path()).split("/")
			var key := String(n.name)
			for i in p.size():
				if p[i].begins_with("dt_") or p[i].begins_with("in_"):
					key = ("dt_lm" if p[i].begins_with("dt_lm_") else "dt_tile") + "/" + ("flora" if String(n.name).begins_with("flora") else String(n.name))
					if p[i].begins_with("dt_lm_"):
						key = p[i] + "/" + String(n.name)
					break
				if i == p.size() - 1:
					key = "/".join(p.slice(2, mini(p.size() - 1, 5))) + "/*"
			if not groups.has(key):
				groups[key] = [0, 0, 0]
			groups[key][0] += t
			groups[key][2] += 1
			if n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and d < 600.0:
				groups[key][1] += t
	for c in n.get_children():
		_walk(c, eye, groups)


var _seen := {}

func _mesh(m: Mesh) -> int:
	var id := m.get_instance_id()
	if not _seen.has(id):
		var t := 0
		for s in m.get_surface_count():
			var l: int = m.surface_get_array_index_len(s) if m is ArrayMesh else 0
			if l <= 0:
				l = m.surface_get_array_len(s) if m is ArrayMesh else m.get_faces().size()
			t += l / 3
		_seen[id] = t
	return _seen[id]
