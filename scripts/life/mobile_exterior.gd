extends RefCounted
## Phone-only, called by MobileQuality.update_shells. Keep the original scene nodes so
## normal chunk visibility, lights, collisions and dated seasons continue to own them.
const INDEX := preload("res://assets/life/mobile_exterior/index.tres")
const DIR := "res://assets/life/mobile_exterior/"
const STATE := &"mobile_exterior_state"
const ORIGINALS := &"mobile_exterior_originals"
const PAVEMENT := preload("res://assets/life/mobile_exterior/pavement.tres")
const Trees := preload("res://scripts/life/mobile_exterior_trees.gd")

static func update(streamer: Node, _eye: Vector3) -> void:
	var cam := streamer.get_viewport().get_camera_3d()
	var id := _district(cam)
	if streamer.get_parent().sky.sun.shadow_enabled:
		id = ""
	var state: Dictionary = streamer.get_meta(STATE,{})
	if id != state.get("id",""):
		restore(streamer)
		if id.is_empty():
			return
		var pack: Resource = load(DIR+id+".res")
		if not pack:
			return
		state = {"id":id,"parts":pack.get_meta("meshes"),"pavement":pack.get_meta("pavement"),"trees_at":Vector3.INF}
		streamer.set_meta(STATE,state)
	if id.is_empty():
		return
	var eye := cam.global_position
	var moved := eye.distance_squared_to(state.trees_at) > 16.0*16.0
	if moved:
		state.trees_at = eye
	for key in streamer.loaded:
		var chunk: Node3D = streamer.loaded[key]
		if not chunk.has_meta(ORIGINALS):
			var originals := {}
			for path in state.parts.get(key,{}):
				var node := chunk.get_node_or_null(NodePath(path)) as MeshInstance3D
				if not node or not node.mesh or node.mesh.get_surface_count()!=1:
					continue
				var source := node.mesh
				var override := node.get_surface_override_material(0)
				originals[path] = [source,override]
				node.mesh = state.parts[key][path]
				if node.mesh:
					node.set_surface_override_material(0,override if override else source.surface_get_material(0))
			if state.pavement.has(key):
				_add_pavement(chunk,state.pavement[key],originals)
			chunk.set_meta(ORIGINALS,originals)
			Trees.install(chunk,eye)
		elif moved:
			Trees.refresh(chunk,eye)

static func _add_pavement(chunk: Node3D, group: Dictionary, originals: Dictionary) -> void:
	for path in group.sources:
		var surface := chunk.get_node_or_null(NodePath(path)) as MeshInstance3D
		if not surface or not surface.visible or not surface.mesh or surface.layers!=1:
			return
	for path in group.sources:
		var surface: MeshInstance3D = chunk.get_node(NodePath(path))
		originals[path] = [surface.mesh,surface.get_surface_override_material(0)]
		surface.mesh = null
	var batch := MeshInstance3D.new()
	batch.name = "GatePavement"
	batch.mesh = group.mesh
	batch.material_override = PAVEMENT
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(batch)

static func _district(cam: Camera3D) -> String:
	if not cam:
		return ""
	var eye := cam.global_position
	if eye.y < -3.0 or eye.y > 12.0:
		return ""
	# The far plane is flat. Its corner can be much farther away on a wide phone.
	if cam.project_position(Vector2.ZERO,cam.far).distance_to(eye) > 1490.0:
		return ""
	for key in INDEX.get_meta_list():
		var region: Vector3 = INDEX.get_meta(key)
		if Vector2(eye.x-region.x,eye.z-region.z).length() <= region.y-8.0:
			return str(key)
	return ""

static func restore(streamer: Node) -> void:
	if not streamer.has_meta(STATE):
		return
	for chunk: Node3D in streamer.loaded.values():
		if not chunk.has_meta(ORIGINALS):
			continue
		var originals: Dictionary = chunk.get_meta(ORIGINALS)
		for path in originals:
			var node: MeshInstance3D = chunk.get_node(NodePath(path))
			node.mesh = originals[path][0]
			node.set_surface_override_material(0,originals[path][1])
		var pavement := chunk.get_node_or_null("GatePavement")
		if pavement:
			pavement.free()
		chunk.remove_meta(ORIGINALS)
		Trees.release(chunk)
	streamer.remove_meta(STATE)
