extends SceneTree
func _init() -> void:
	var n: Node = (load("res://world/chunks/t_-1_0.scn") as PackedScene).instantiate()
	for c in n.get_children():
		if c is GeometryInstance3D and c.cast_shadow != 0:
			var m = c.material_override
			var mesh = c.mesh if c is MeshInstance3D else (c.multimesh.mesh if c.multimesh else null)
			if m == null and mesh: m = mesh.surface_get_material(0)
			var info := ""
			if c is MultiMeshInstance3D and c.multimesh:
				info = "fmt=%d colors=%s custom=%s" % [c.multimesh.transform_format, c.multimesh.use_colors, c.multimesh.use_custom_data]
			print(c.name, " ", (m.shader.resource_path if m is ShaderMaterial else str(m)), " ", info, " meshsurf=", mesh.get_surface_count() if mesh else -1)
	quit()
