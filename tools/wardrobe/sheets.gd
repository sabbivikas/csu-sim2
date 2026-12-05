extends SceneTree
## godot --path . --resolution 1280x760 --script res://tools/wardrobe/sheets.gd
const Look := preload("res://scripts/people/look.gd")
const Person := preload("res://scripts/people/person.gd")
const Rig := preload("res://scripts/people/rig.gd")
const Pieces := preload("res://scripts/wardrobe/pieces.gd")
const Clips := preload("res://scripts/people/clips.gd")
var stage := Node3D.new()
var title := Label.new()
var cells: Array = []
var folder := "res://shots/styles/sheets"


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1280, 760)
	var output := OS.get_environment("STYLES_QA_OUTPUT")
	if not output.is_empty():
		folder = output.path_join("sheets")
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder)) != OK:
		push_error("Cannot create sheet directory: " + folder)
		quit(1)
		return
	Clips.sync_load = true
	Clips.request()
	Pieces.prepare()
	if not Clips.ready() or Pieces.pieces.is_empty():
		push_error("The wardrobe recipes and motion clips must both load before capturing sheets")
		quit(1)
		return
	root.add_child(stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#424957")
	root.world_3d.environment = env
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 4.95
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0, 2.15, 12), Vector3(0, 2.15, 0))
	title.position = Vector2(18, 10)
	title.add_theme_font_size_override("font_size", 24)
	root.add_child(title)
	for i in 12:
		var p := Person.new()
		p.indoor = true
		p.always_near = true
		p.foot_lock = false
		var column := i % 6
		var row := i / 6
		p.position = Vector3((column - 2.5) * 1.22, 2.06 if row == 0 else 0.05, 0)
		p.rotation.y = PI if column % 2 == 0 else PI / 2
		stage.add_child(p)
		p.set_process(false)
		if p.skeleton.get_bone_count() != Rig.N or Rig.N != 22:
			push_error("Expected the full 22-bone person rig")
			quit(1)
			return
		for bone in Rig.N:
			if p.skeleton.get_bone_name(bone) != Rig.BONES[bone]:
				push_error("Unexpected skeleton bone at index %d" % bone)
				quit(1)
				return
		p.play("sit" if row == 1 else "idle", 0)
		# Let the production stand-to-sit transition finish before freezing either pose.
		for frame in ceili((Clips.info("stand_to_sit").get("length", 0.0) + 1.0) * 30.0):
			p._process(1.0 / 30.0)
		cells.append(p)
		var caption := Label.new()
		caption.text = (
			"%s · %s" % [["Classic", "Narrow", "Broad"][column / 2], "Front" if column % 2 == 0 else "Side"]
		)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.size.x = 172
		caption.position = Vector2(640 + (column - 2.5) * 187 - 86, 394 if row == 0 else 699)
		root.add_child(caption)
	var rendered := []
	for key in ["hair", "hat", "outfit"]:
		var choices := Look.Styles.choices(key, Look.OPTIONS) if key != "outfit" else []
		if key == "outfit":
			for label in Look.Styles.PRESETS:
				choices.append([label, label])
		for choice in choices:
			title.text = "%s  /  %s     ·     Standing above, seated below" % [key.capitalize(), choice[1]]
			for i in cells.size():
				var look := Look.defaults()
				var pair := (i % 6) / 2
				look.body = ["m", "f", "broad"][pair]
				look.height = ["short", "medium", "tall"][pair]
				look.skin = [0x54372a, 0xd9ab88, 0x93684d][pair]
				look.topColor = 0x4a6a8f
				look.hatColor = 0x9c2b2b
				if key == "outfit":
					look = Look.Styles.preset(choice[0], look)
				else:
					look[key] = choice[0]
				var p = cells[i]
				p.set_look(look)
				p._apply(0)
			await process_frame
			RenderingServer.force_draw(false)
			var filename: String = key + "-" + String(choice[0]).to_lower().replace(" ", "-") + ".png"
			var path := folder.path_join(filename)
			if root.get_texture().get_image().save_png(path) != OK:
				quit(1)
				return
			rendered.append({"category": key, "choice": choice[0], "label": choice[1], "file": filename})
	var manifest := FileAccess.open(folder.path_join("manifest.json"), FileAccess.WRITE)
	if manifest == null:
		quit(1)
		return
	manifest.store_string(JSON.stringify({"bones": Rig.BONES, "views_per_sheet": cells.size(), "sheets": rendered}, "\t"))
	manifest.close()
	print("Wardrobe sheets rendered: ", rendered.size(), " × ", cells.size(), " views")
	quit()
