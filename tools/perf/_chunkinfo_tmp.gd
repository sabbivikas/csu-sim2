extends SceneTree
# Summarise shadow casters of chunk scenes: per node name prefix, count of nodes, surfaces, multimesh, materials
func _init() -> void:
	var tally := {}
	var ids: PackedStringArray = OS.get_cmdline_user_args()
	for id in ids:
		var ps: PackedScene = load("res://world/chunks/%s.scn" % id)
		var n := ps.instantiate()
		_walk(n, tally, id)
		n.free()
	var rows := []
	for k in tally:
		rows.append([tally[k].surf, k, tally[k]])
	rows.sort_custom(func(a, b): return a[0] > b[0])
	for r in rows.slice(0, 40):
		print("%5d surf  %s  %s" % [r[0], r[1], JSON.stringify(r[2])])
	quit()

func _walk(n: Node, tally: Dictionary, id: String) -> void:
	if n is GeometryInstance3D and n.cast_shadow != 0:
		var mesh: Mesh = null
		var kind := "mi"
		if n is MeshInstance3D: mesh = n.mesh
		elif n is MultiMeshInstance3D and n.multimesh: mesh = n.multimesh.mesh; kind = "mm"
		if mesh:
			var key := "%s:%s" % [kind, String(n.name).rstrip("0123456789_")]
			if not tally.has(key): tally[key] = {"nodes": 0, "surf": 0, "mats": {}, "vr": 0.0, "cs": n.cast_shadow}
			tally[key].nodes += 1
			tally[key].surf += mesh.get_surface_count()
			tally[key].vr = n.visibility_range_end
			for s in mesh.get_surface_count():
				var m = n.material_override if n.material_override else (n.get_active_material(s) if n is MeshInstance3D else mesh.surface_get_material(s))
				var sh = (m.shader.resource_path.get_file() if m is ShaderMaterial and m.shader else str(m))
				tally[key].mats[sh] = tally[key].mats.get(sh, 0) + 1
	for c in n.get_children():
		_walk(c, tally, id)
