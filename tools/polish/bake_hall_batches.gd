extends SceneTree
## polish: offline draw batches for the large open hall. Re-run after baking its kit furniture.
## Keeps the original MultiMeshes for desktop. Each mobile batch shares the kit material.
const FILE := "res://world/chunks/in_SC_hall.scn"

func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Bake with a graphics renderer to read MultiMesh transforms.")
		quit(1)
		return
	var scene: Node3D = load(FILE).instantiate()
	var old := scene.get_node_or_null("PolishRoomProps")
	if old: old.free()
	var rooms := Node3D.new()
	rooms.name = "PolishRoomProps"
	rooms.hide()
	scene.add_child(rooms)
	rooms.owner = scene
	var batches := {}
	for child in scene.get_children():
		if not child is MultiMeshInstance3D or not child.name.begins_with("Kit_"): continue
		if child.has_meta("polish_batched"): child.remove_meta("polish_batched")
		var mm: MultiMesh = child.multimesh
		if mm.mesh.get_surface_count() != 1 or mm.use_colors or mm.use_custom_data: continue
		if mm.mesh.surface_get_material(0) != preload("res://world/materials/interior_kit.tres"): continue
		child.set_meta("polish_batched", true)
		for i in mm.instance_count:
			var transform: Transform3D = child.transform * mm.get_instance_transform(i)
			var cell := Vector3i(floori(transform.origin.x / 18), floori(transform.origin.y / 4), floori(transform.origin.z / 18))
			if not batches.has(cell):
				var builder := SurfaceTool.new()
				builder.begin(Mesh.PRIMITIVE_TRIANGLES)
				builder.set_material(mm.mesh.surface_get_material(0))
				batches[cell] = builder
			batches[cell].append_from(mm.mesh, 0, transform)
	if batches.is_empty():
		push_error("No eligible hall furniture found.")
		scene.free()
		quit(1)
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
	var output := PackedScene.new()
	var error := output.pack(scene)
	if error == OK:
		error = ResourceSaver.save(output, FILE, ResourceSaver.FLAG_COMPRESS)
	print("Polish hall furniture batches: ", batches.size(), " save: ", error)
	scene.free()
	quit(error)
