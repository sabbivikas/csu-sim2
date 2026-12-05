extends SceneTree
const Person := preload("res://scripts/people/person.gd")
const Look := preload("res://scripts/people/look.gd")
const Catalog := preload("res://scripts/wardrobe2/inventory.gd")
const Clips := preload("res://scripts/people/clips.gd")
const DEST := "res://shots/wardrobe2/sheets"
var cells := []
var stage := Node3D.new()
var title := Label.new()


func _init() -> void:
	run.call_deferred()


func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DEST))
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1440, 840)
	root.add_child(stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#454c55")
	root.world_3d.environment = env
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 4.65
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0, 2.08, 13), Vector3(0, 2.08, 0))
	title.position = Vector2(22, 10)
	title.add_theme_font_size_override("font_size", 25)
	root.add_child(title)
	Clips.sync_load = true
	Clips.request()
	for i in 18:
		var p := Person.new()
		p.indoor = true
		p.always_near = true
		p.foot_lock = false
		var col := i % 9
		var row := floori(i / 9.0)
		p.position = Vector3((col - 4) * .82, 2.11 if row == 0 else .04, 0)
		p.rotation.y = [PI, PI * .5, 0][col % 3]
		stage.add_child(p)
		p.set_process(false)
		p.play("idle" if row == 0 else "walk", 0)
		p.speed = 0 if row == 0 else 1.5
		for frame in 63:
			p.position.z -= p.speed / 30
			p._process(1.0 / 30)
		p.position.z = 0
		cells.append(p)
		var cap := Label.new()
		cap.text = ["Front", "Side", "Back"][col % 3]
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.position = Vector2(720 + (col - 4) * 148 - 60, 403 if row == 0 else 808)
		cap.size.x = 120
		root.add_child(cap)
	var groups := Catalog.ITEMS.duplicate()
	groups["outfit"] = {}
	for label in [
		"Library layers",
		"Studio critique",
		"Cold walk to class",
		"Matching sweats",
		"Gallery opening"
	]:
		groups.outfit[label] = label
	for group in groups:
		for id in groups[group]:
			title.text = (
				"%s     /     %s     ·     Standing and walking"
				% [group.capitalize(), groups[group][id]]
			)
			for i in cells.size():
				var l := Look.defaults()
				var j := floori((i % 9) / 3.0)
				l.body = ["m", "f", "broad"][j]
				l.height = ["medium", "short", "tall"][j]
				l.skin = [0x54372a, 0xd9ab88, 0x93684d][j]
				l.topColor = [0x4a6a8f, 0x006747, 0x6b1f2e][j]
				l.hatColor = [0xb08a5e, 0x006747, 0x9c2b2b][j]
				l.pants = [0x6d88a8, 0x3d4f3a, 0x7a6a52][j]
				if group == "outfit":
					l = Look.Styles.preset(id, l)
				else:
					l[group] = id
				cells[i].set_look(l)
			await process_frame
			RenderingServer.force_draw(false)
			var name := str(group) + "-" + str(id).to_snake_case().replace(" ", "-") + ".png"
			if root.get_texture().get_image().save_png(DEST.path_join(name)) != OK:
				quit(1)
				return
	print("Captured 18 views per sheet, ", Catalog.INDEX.size(), " pieces and 5 outfits")
	quit()
