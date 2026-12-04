extends Node
## Triangle census of what is loaded (--census): per node name, triangles x instances, within 700 m of the player.
## Prints once, 3 s after play starts. For finding what costs the frame (step 3 performance work).

var main: Node


func _ready() -> void:
	await get_tree().create_timer(14.0).timeout
	var tally := {}
	var cam := get_viewport().get_camera_3d()
	var p := cam.global_position
	_walk(main.streamer, tally, p)
	var rows := []
	for k in tally:
		rows.append([tally[k][0], tally[k][1], k])
	rows.sort_custom(func(a, b): return a[0] > b[0])
	var total := 0
	for r in rows:
		total += r[0]
	print("CENSUS total %d tris" % total)
	for r in rows.slice(0, 12):
		print("CENSUS %9d tris  %5d nodes  %s" % r)
	# What each group really costs per frame: hide it, wait, read the renderer's counters.
	var groups := {}
	main.streamer.set_process(false)     # its grass and tree culling would undo the hiding below
	_group(main, groups)
	var base := await _measure()
	print("FRAME all: %d draws, %d prims" % base)
	var cost := []
	for k in groups:
		for n in groups[k]:
			n.visible = false
		var m := await _measure()
		for n in groups[k]:
			n.visible = true
		cost.append([base[1] - m[1], base[0] - m[0], k])
	cost.sort_custom(func(a, b): return a[0] > b[0])
	for c in cost.slice(0, 20):
		print("FRAME %9d prims %5d draws  %s" % c)
	cost.sort_custom(func(a, b): return a[1] > b[1])
	for c in cost.slice(0, 25):
		print("DRAWS %9d prims %5d draws  %s" % c)
	# Shadow passes only: each group's casting turned off in turn.
	var sh := []
	for k in groups:
		var was := []
		for n in groups[k]:
			was.append(n.cast_shadow)
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := await _measure()
		for i in groups[k].size():
			groups[k][i].cast_shadow = was[i]
		sh.append([base[1] - m[1], base[0] - m[0], k])
	sh.sort_custom(func(a, b): return a[1] > b[1])
	for c in sh.slice(0, 30):
		print("SHADOW %9d prims %5d draws  %s" % c)
	get_tree().quit()


func _measure() -> Array:
	for i in 8:
		await get_tree().process_frame
	return [int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))]


func _group(n: Node, groups: Dictionary) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D:
			var key := String(c.name).rstrip("0123456789_")
			if key == "" or key.begins_with("@"):     # unnamed: group by the nearest named parent
				var a: Node = c.get_parent()
				while a and (String(a.name).begins_with("@") or String(a.name).rstrip("0123456789_") == ""):
					a = a.get_parent()
				key = "(in %s)" % (String(a.name) if a else "?")
			if not groups.has(key):
				groups[key] = []
			groups[key].append(c)
		elif c is Node3D:
			_group(c, groups)


func _walk(n: Node, tally: Dictionary, p: Vector3) -> void:
	if n is Node3D and not n.visible:
		return
	var tris := 0
	if n is MeshInstance3D and n.mesh:
		tris = _mesh_tris(n.mesh)
	elif n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh:
		var c: int = n.multimesh.visible_instance_count
		if c < 0:
			c = n.multimesh.instance_count
		tris = _mesh_tris(n.multimesh.mesh) * c
	if tris > 0:
		var key := String(n.name).rstrip("0123456789_")
		if n.get_parent() and String(n.get_parent().name).begins_with("in_"):
			key = "interior:" + key
		if not tally.has(key):
			tally[key] = [0, 0]
		tally[key][0] += tris
		tally[key][1] += 1
	for c in n.get_children():
		_walk(c, tally, p)


static func _mesh_tris(m: Mesh) -> int:
	var t := 0
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var idx = a[Mesh.ARRAY_INDEX]
		t += (idx.size() if idx else a[Mesh.ARRAY_VERTEX].size()) / 3
	return t
