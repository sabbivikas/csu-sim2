extends RefCounted
## polish: spatial batches for the Student Center. Use the generator's source transforms
## because the headless renderer does not retain MultiMesh instance buffers.
static func attach(scene: Node3D, furniture: Dictionary, kit_material: Material) -> void:
	var rooms := Node3D.new()
	rooms.name = "PolishRoomProps"
	rooms.hide()
	scene.add_child(rooms)
	rooms.owner = scene
	var batches := {}
	for prop_name in furniture:
		var mesh: Mesh = furniture[prop_name][0]
		if mesh.get_surface_count() != 1 or mesh.surface_get_material(0) != kit_material: continue
		var child := scene.get_node("Kit_" + str(prop_name)) as MultiMeshInstance3D
		child.set_meta("polish_batched", true)
		for source: Transform3D in furniture[prop_name][1]:
			var transform := child.transform * source
			var cell := Vector3i(floori(transform.origin.x / 18), floori(transform.origin.y / 4), floori(transform.origin.z / 18))
			if not batches.has(cell):
				var builder := SurfaceTool.new()
				builder.begin(Mesh.PRIMITIVE_TRIANGLES)
				builder.set_material(mesh.surface_get_material(0))
				batches[cell] = builder
			batches[cell].append_from(mesh, 0, transform)
	if batches.is_empty():
		push_error("No eligible hall furniture found.")
		return
	for cell in batches:
		var builder: SurfaceTool = batches[cell]
		builder.index()
		var node := MeshInstance3D.new()
		node.mesh = builder.commit()
		node.name = "Furniture_%d_%d_%d" % [cell.x, cell.y, cell.z]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 24.0
		rooms.add_child(node)
		node.owner = scene
