extends RefCounted
## The baked flora shader receives tint, wind and species in the transform. Keep the
## twelve floats verbatim. Use one authored shape per species for the gate's near trees.
const STATE := &"gate_trees"
const FAMILIES := [0,0,0,3,3,3,6,7]

static func install(chunk: Node3D, eye: Vector3) -> void:
	var groups := {}
	var sources := {}
	for node in chunk.get_children():
		if not node is MultiMeshInstance3D or not str(node.name).begins_with("flora_trees_"):
			continue
		var distant := str(node.name)=="flora_trees_distant"
		if not distant and not str(node.name).ends_with("_near"):
			continue
		if not node.multimesh or not node.get("buffer") is PackedFloat32Array:
			continue
		sources[node] = node.visible
		node.hide()
		if not sources[node]:
			continue
		var buffer: PackedFloat32Array = node.buffer
		for i in range(0,buffer.size(),12):
			var species := roundi(buffer[i+6]*100.0)
			if species < 0 or species >= FAMILIES.size():
				continue # The authored shader already excludes these instances on phones.
			var family := int(FAMILIES[species])
			var key := family + (8 if distant else 0)
			if not groups.has(key):
				var lod := "distant" if distant and family < 6 else "far"
				var mesh: Mesh = load("res://world/meshes/flora_tree_%d_%s.res" % [family,lod])
				var batch := MultiMeshInstance3D.new()
				batch.name = "GateTrees%d" % key
				batch.transform = node.transform
				batch.cast_shadow = node.cast_shadow
				batch.layers = node.layers
				batch.material_override = node.material_override
				batch.multimesh = MultiMesh.new()
				batch.multimesh.transform_format = MultiMesh.TRANSFORM_3D
				batch.multimesh.mesh = mesh
				chunk.add_child(batch)
				groups[key] = {"node":batch,"all":PackedFloat32Array(),"distant":distant}
			var all: PackedFloat32Array = groups[key].all
			all.append_array(buffer.slice(i,i+12))
	if sources.is_empty():
		return
	chunk.set_meta(STATE,{"sources":sources,"groups":groups})
	refresh(chunk,eye)

static func refresh(chunk: Node3D, eye: Vector3) -> void:
	if not chunk.has_meta(STATE):
		return
	var groups: Dictionary = chunk.get_meta(STATE).groups
	for group in groups.values():
		var batch: MultiMeshInstance3D = group.node
		var local_eye := batch.to_local(eye)
		var all: PackedFloat32Array = group.all
		var selected := PackedFloat32Array()
		# The shader performs the exact 80/320 m switches. Keep a margin until
		# the next 16 m refresh and the next streamer planning tick.
		for i in range(0,all.size(),12):
			var delta := Vector2(all[i+3]-local_eye.x,all[i+11]-local_eye.z)
			var distance_sq := delta.length_squared()
			if group.distant and distance_sq < 296.0*296.0:
				continue
			if not group.distant and distance_sq > 104.0*104.0:
				continue
			selected.append_array(all.slice(i,i+12))
		var mm := batch.multimesh
		mm.instance_count = selected.size()/12
		if not selected.is_empty():
			mm.buffer = selected

static func release(chunk: Node3D) -> void:
	if not chunk.has_meta(STATE):
		return
	var state: Dictionary = chunk.get_meta(STATE)
	for node: Node3D in state.sources:
		node.visible = state.sources[node]
	for group in state.groups.values():
		group.node.free()
	chunk.remove_meta(STATE)
