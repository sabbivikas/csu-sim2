extends SceneTree
func _init() -> void:
	var n: Node = (load("res://world/chunks/%s.scn" % OS.get_cmdline_user_args()[0]) as PackedScene).instantiate()
	_d(n, 0)
	quit()
func _d(n: Node, depth: int) -> void:
	var extra := ""
	if n is MultiMeshInstance3D:
		var mm: MultiMesh = n.multimesh
		extra = "mm count=%d mesh_surf=%d cs=%d vr=%.0f-%.0f" % [mm.instance_count if mm else -1, mm.mesh.get_surface_count() if mm and mm.mesh else -1, n.cast_shadow, n.visibility_range_begin, n.visibility_range_end]
	elif n is MeshInstance3D:
		extra = "mi surf=%d cs=%d" % [n.mesh.get_surface_count() if n.mesh else -1, n.cast_shadow]
	print("  ".repeat(depth), n.name, " [", n.get_class(), "] ", extra)
	for c in n.get_children():
		_d(c, depth + 1)
