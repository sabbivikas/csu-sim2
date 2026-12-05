extends SceneTree
## godot --path . --rendering-method gl_compatibility --resolution 128x128 -s tools/food/signature_gallery.gd
## Optional arguments after -- are --out=/absolute/directory and --only=model_id.
const Catalog = preload("res://scripts/food/catalog.gd")
const Props = preload("res://scripts/food/props.gd")
const PIXELS := 768
const VIEW := Vector3(0.62, 0.86, 1.0)

var viewport := SubViewport.new()
var camera := Camera3D.new()
var subject := MeshInstance3D.new()

func _init() -> void:
	_run.call_deferred()

func _stage() -> void:
	viewport.size = Vector2i(PIXELS, PIXELS)
	viewport.world_3d = World3D.new()
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(viewport)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#dce3df")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 1.0
	viewport.world_3d.environment = env
	viewport.add_child(subject)
	viewport.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.001
	camera.current = true

func _capture(mesh: Mesh, path: String) -> bool:
	subject.mesh = mesh
	# Frame actual projected vertices. A long sandwich and a tall drink both fill the image.
	var basis := Basis.looking_at(-VIEW.normalized(), Vector3.UP)
	var extent := Rect2()
	var first := true
	for v in mesh.get_faces():
		var uv := Vector2(v.dot(basis.x), v.dot(basis.y))
		extent = Rect2(uv, Vector2.ZERO) if first else extent.expand(uv)
		first = false
	if first or extent.size.x <= 0 or extent.size.y <= 0:
		return false
	var center := extent.get_center()
	var target := basis.x * center.x + basis.y * center.y + basis.z * mesh.get_aabb().get_center().dot(basis.z)
	camera.size = maxf(extent.size.x, extent.size.y) * 1.23
	camera.transform = Transform3D(basis, target + basis.z * (mesh.get_aabb().size.length() + 0.5))
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await process_frame
	RenderingServer.force_draw()
	var image := viewport.get_texture().get_image()
	if image == null or image.get_size() != viewport.size: return false
	var sample := image.duplicate() as Image
	sample.resize(32, 32, Image.INTERPOLATE_NEAREST)
	var background := sample.get_pixel(0, 0)
	for y in sample.get_height():
		for x in sample.get_width():
			if not sample.get_pixel(x, y).is_equal_approx(background):
				return image.save_png(path) == OK
	return false

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Gallery capture needs a native rendering device.")
		quit(1)
		return
	var out := ProjectSettings.globalize_path("res://shots/codex/food/models")
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
		if arg.begins_with("--only="): only = arg.trim_prefix("--only=")
	if DirAccess.make_dir_recursive_absolute(out) != OK:
		printerr("Cannot create ", out)
		quit(1)
		return
	_stage()
	var index := {}
	var failures := 0
	# An exhibit can have signature recipes before its counter anchor is installed.
	var venues := []
	for group in Catalog.Signatures.GROUPS.values():
		venues.append_array(group)
	for venue in venues:
		var rows := Catalog.Signatures.items(venue)
		if not rows.is_empty() and Catalog.Locations.ALL.has(venue):
			rows = Catalog.items(venue)
		if rows.is_empty() and only.is_empty():
			printerr("Missing menu: ", venue)
			failures += 1
		for row in rows:
			var id := str(row[2])
			if not only.is_empty() and id != only: continue
			if not Catalog.Signatures.signature(id) or id != id.validate_filename() or index.has(id):
				printerr("Invalid or duplicate model ID: ", venue, " / ", id)
				failures += 1
				continue
			index[id] = {"venue":Catalog.title(venue), "name":row[0], "rendered":false}
			var mesh := Props.mesh(id)
			if mesh == null or not await _capture(mesh, out.path_join(id + ".png")):
				printerr("Missing capture: ", venue, " / ", id)
				failures += 1
				continue
			index[id].rendered = true
	# A targeted retake leaves the full-run inventory intact.
	if only.is_empty():
		var file := FileAccess.open(out.path_join("index.json"), FileAccess.WRITE)
		if file:
			file.store_string(JSON.stringify(index, "  ") + "\n")
			file.close()
		else:
			failures += 1
	var captured := index.values().filter(func(row): return row.rendered).size()
	print("Gallery: %d PNGs, %d failures in %s" % [captured, failures, out])
	quit(int(index.is_empty() or failures > 0))
