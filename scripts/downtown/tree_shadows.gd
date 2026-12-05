extends Node
## Downtown's street trees cast their shadows from lighter models (stage 5 speed work).
##
## Why: a tree within 150 m is drawn as its full model (scripts/world/streamer.gd), and the sun's shadow is drawn in
## four splits, so every such tree was drawn up to five times a frame. Round Public Square (95 trees on the Square
## alone) that was two thirds of everything drawn, and the one thing holding the Square just under 60 fps in Chrome.
##
## What: in the downtown tiles (dt_*), the full models no longer cast shadows themselves. Each tile gets two
## shadow-only copies per kind of tree, drawn with the trees' own shader (shaders/flora_tree.gdshader, unchanged):
##   close   the full model, for the trees within CLOSE m: under a tree its shadow is still its own branches
##   proxy   the far model (a tenth of the triangles), for the trees from CLOSE m to the full models' 150 m
## Both hold only the trees in their range (picked here as the camera moves, the way the streamer picks the trees it
## draws). The far models (150 to 320 m) cast their own shadows as before. Nothing changes on campus.

const CLOSE := 35.0
const NEAR := 150.0          # scripts/world/streamer.gd and tools/outdoor/flora.gd: the full model's range
const MARGIN := 6.0          # the shader hides exactly at the range; this much more is handed to it
const PER_FRAME := 10

var main: Node
var _sets: Array = []        # per shadow copy: [mmi, full buffer, lo, hi, Rect2 of its trees, camera at the last pick]
var _mats := {}
var _next := 0


func setup(m: Node) -> void:
	main = m
	main.streamer.chunk_loaded.connect(_loaded)


func _loaded(id) -> void:
	if not String(id).begins_with("dt_"):
		return
	var root: Node3D = main.streamer.loaded.get(id)
	if root == null:
		return
	for near in root.get_children():
		var nm := String(near.name)
		if not (near is MultiMeshInstance3D and nm.begins_with("flora_trees_") and nm.ends_with("_near")):
			continue
		var far := root.get_node_or_null(nm.trim_suffix("_near") + "_far") as MultiMeshInstance3D
		if far == null or near.multimesh == null or far.multimesh == null or near.material_override == null or far.material_override == null:
			continue
		if near.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var full: PackedFloat32Array = near.get("buffer")
		if full.is_empty():
			continue
		near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var box: AABB = near.custom_aabb
		var o: Vector3 = near.global_position + box.position
		var rect := Rect2(o.x, o.z, box.size.x, box.size.z)
		var kind := nm.trim_prefix("flora_trees_").trim_suffix("_near")
		_copy(root, near, "dt_tree_shadow_%s_close" % kind, near.multimesh.mesh, near.material_override, full, 0.0, CLOSE, rect)
		_copy(root, near, "dt_tree_shadow_%s_proxy" % kind, far.multimesh.mesh, far.material_override, full, CLOSE, NEAR, rect)


func _copy(root: Node3D, like: MultiMeshInstance3D, nm: String, mesh: Mesh, mat: ShaderMaterial, full: PackedFloat32Array,
		lo: float, hi: float, rect: Rect2) -> void:
	var key := "%d %s" % [mat.get_instance_id(), hi]
	if not _mats.has(key):
		var m2: ShaderMaterial = mat.duplicate()
		m2.set_shader_parameter("lod_range", Vector2(lo, hi))        # (on phones the shader moves 150 to 80 itself)
		_mats[key] = m2
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = full.size() / 12
	mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nm
	mmi.multimesh = mm
	mmi.material_override = _mats[key]
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	mmi.custom_aabb = like.custom_aabb
	mmi.transform = like.transform
	mmi.visible = false
	root.add_child(mmi)
	_sets.append([mmi, full, lo, hi, rect, Vector2(INF, INF)])


func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or _sets.is_empty():
		return
	var f := Vector2(cam.global_position.x, cam.global_position.z)
	for _k in mini(PER_FRAME, _sets.size()):
		_next = (_next + 1) % _sets.size()
		var e: Array = _sets[_next]
		if not is_instance_valid(e[0]):          # its tile was unloaded
			_sets.remove_at(_next)
			if _sets.is_empty():
				return
			continue
		if e[5].distance_squared_to(f) < 4.0:
			continue
		e[5] = f
		var mm: MultiMesh = e[0].multimesh
		var lo: float = maxf(0.0, e[2] - MARGIN)
		var hi: float = e[3] + MARGIN
		var rect: Rect2 = e[4]
		var c := Vector2(clampf(f.x, rect.position.x, rect.end.x), clampf(f.y, rect.position.y, rect.end.y))
		if c.distance_to(f) > hi:
			e[0].visible = false
			continue
		var full: PackedFloat32Array = e[1]
		var o: Vector3 = e[0].global_position
		var fx := f.x - o.x
		var fz := f.y - o.z
		var out := PackedFloat32Array()
		out.resize(full.size())
		var n := 0
		for i in full.size() / 12:
			var dx := full[i * 12 + 3] - fx
			var dz := full[i * 12 + 11] - fz
			var d2 := dx * dx + dz * dz
			if d2 < lo * lo or d2 >= hi * hi:
				continue
			for j in 12:
				out[n * 12 + j] = full[i * 12 + j]
			n += 1
		e[0].visible = n > 0                     # (a copy with no tree in range is hidden: an empty MultiMesh is still submitted)
		if n > 0:
			mm.buffer = out
			mm.visible_instance_count = n
