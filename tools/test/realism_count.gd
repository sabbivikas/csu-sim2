extends Node
## Debug (step 3c realism): counts geometry instances whose material uses shaders/interior.gdshader (it declares an
## instance uniform, hours_light), grouped by top-level chunk. Run: --tour=count --tour-script=res://tools/test/realism_count.gd
var main: Node
var which := ""
var out_dir := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	while main._playable_ms < 0:
		await get_tree().process_frame
	for i in 120:
		await get_tree().process_frame
	var by := {}
	var total := [0, 0]
	_walk(get_tree().root, "", by, total)
	print("COUNT interior-shader instances: ", total[0], " (all geometry: ", total[1], ")")
	var keys := by.keys()
	keys.sort_custom(func(a, b): return by[a] > by[b])
	for k in keys.slice(0, 15):
		print("COUNT  ", k, " ", by[k])
	get_tree().quit()


func _walk(n: Node, top: String, by: Dictionary, total: Array) -> void:
	if n is GeometryInstance3D:
		total[1] += 1
		var uses := false
		var mats := []
		if n.material_override:
			mats.append(n.material_override)
		if n is MeshInstance3D and n.mesh:
			for i in n.mesh.get_surface_count():
				mats.append(n.get_active_material(i))
		if n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh:
			for i in n.multimesh.mesh.get_surface_count():
				mats.append(n.multimesh.mesh.surface_get_material(i))
		for m in mats:
			if m is ShaderMaterial and m.shader and m.shader.resource_path.ends_with("interior.gdshader"):
				uses = true
		if uses:
			total[0] += 1
			by[top] = by.get(top, 0) + 1
	for c in n.get_children():
		_walk(c, top if top != "" and top != "root" and top != "Main" else n.name, by, total)
