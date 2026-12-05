extends SceneTree
## godot --path . --resolution 1280x760 --script res://tools/wardrobe/sheets.gd
const Look := preload("res://scripts/people/look.gd")
const Person := preload("res://scripts/people/person.gd")
const Clips := preload("res://scripts/people/clips.gd")
var stage := Node3D.new()
var title := Label.new()
var cells: Array = []
var folder := "res://shots/styles/sheets/"


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1280, 760)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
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
		stage.add_child(p)
		p.set_process(false)
		var column := i % 6
		var row := i / 6
		p.position = Vector3((column - 2.5) * 1.22, 2.06 if row == 0 else 0.05, 0)
		p.rotation.y = PI if column % 2 == 0 else PI / 2
		cells.append(p)
		var caption := Label.new()
		caption.text = (
			"%s · %s" % [["Classic", "Narrow", "Broad"][column / 2], "Front" if column % 2 == 0 else "Side"]
		)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.size.x = 172
		caption.position = Vector2(640 + (column - 2.5) * 187 - 86, 394 if row == 0 else 699)
		root.add_child(caption)
	Clips.sync_load = true
	Clips.request()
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
				p.play("sit" if i >= 6 else "idle", 0)
				p._blend = 1.0
				p._apply(0)
			await process_frame
			RenderingServer.force_draw(false)
			var path: String = folder + key + "-" + String(choice[0]).to_lower().replace(" ", "-") + ".png"
			if root.get_texture().get_image().save_png(path) != OK:
				quit(1)
				return
	print("Wardrobe sheets rendered")
	quit()
