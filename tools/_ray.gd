extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var ids := ["in_BH", "in_LB_MSL", "in_CB_RT", "in_SC_hall", "in_SC", "t_0_-1", "t_0_0", "t_-1_-1", "t_-1_0"]
	for id in ids:
		var n: Node = (load("res://world/chunks/%s.scn" % id) as PackedScene).instantiate()
		n.name = id
		root.add_child(n)
	for id in ids:
		if id.begins_with("t_"):
			for cs in root.get_node(id + "/Collision").get_children():
				if cs.has_meta("interiors"):
					for w in cs.get_meta("interiors"):
						if w in ids: cs.disabled = true
	for i in 3: await physics_frame
	var sp := root.get_world_3d().direct_space_state
	for y in [0.3, 1.0, 1.6]:
		var q := PhysicsRayQueryParameters3D.create(Vector3(27, y, -86), Vector3(40, y, -86), 0xffff)
		var ex := []
		for k in 6:
			var h := sp.intersect_ray(q)
			if h.is_empty(): break
			var c: Node = h.collider
			print("y=%.1f hit %s shape %d at %s" % [y, c.get_path(), h.shape, str(h.position)])
			ex.append(h.rid); q.exclude = ex
	quit()
