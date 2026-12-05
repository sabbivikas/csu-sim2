extends SceneTree
## Fixed portrait grid. Run against both the parent release and the branch.
const Person := preload("res://scripts/people/person.gd")
const Crowd := preload("res://scripts/people/crowd_mm.gd")
const Clips := preload("res://scripts/people/clips.gd")


func _init() -> void:
	capture.call_deferred()


func capture() -> void:
	var out := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1440, 330)
	var stage := Node3D.new()
	root.add_child(stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#354351")
	root.world_3d.environment = env
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = .42
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0, -.01, 5), Vector3(0, -.01, 0))
	var roster: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/npc/cast.json"))
	Clips.sync_load = true
	Clips.request()
	var people := []
	var labels := []
	for i in 6:
		var p := Person.new()
		p.always_near = true
		p.indoor = true
		p.foot_lock = false
		p.position.x = (float(i % 6) - 2.5) * .305
		p.rotation.y = PI
		stage.add_child(p)
		p.set_process(false)
		people.append(p)
	for col in 6:
		var label := Label.new()
		label.position = Vector2(720 + (col - 2.5) * 230 - 112, 301)
		label.size.x = 224
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 17)
		label.add_theme_constant_override("outline_size", 5)
		label.add_theme_color_override("font_outline_color", Color("#25343e"))
		root.add_child(label)
		labels.append(label)
	var studies := OS.get_cmdline_user_args().has("--grooming")
	var cuts := ["curly","coily","afro","taper","crop","tips","long","bob","wolf","butterfly","flow","curtain"]
	var beards := ["stubble","beard","fullbeard","pencil","moustache","goatee"]
	for page in (3 if studies else 5):
		for i in people.size():
			var profile: Dictionary = roster[((page * 6 + i % 6) * 19 + 3) % roster.size()]
			var look := Crowd.resident_look(profile)
			var p: Node3D = people[i]
			if studies:
				look.hat = "none"
				look.ceremony = "none"
				look.glasses = "none"
				look.audio = "none"
				look.hatclip = "none"
				look.hairColor = [0x241c18,0x4a3324,0x0e0d0f,0x7d5a3a,0xb58a4e,0x8e3f26][i]
				look.hair = cuts[page*6+i] if page < 2 else "buzz"
				look.facialHair = "none" if page < 2 else beards[i]
			p.set_look(look)
			p.play("idle", 0.0)
			p._apply(0.0)
			var scale_y: float = p._visual.scale.y
			p.position.y = .020 - 1.658 * scale_y
			labels[i % 6].text = (look.hair if page < 2 else look.facialHair) if studies else profile.name
		for side in ["front", "three-quarter", "side"]:
			for p in people:
				p.rotation.y = PI + (.57 if side == "three-quarter" else PI/2.0 if side == "side" else 0.0)
			await process_frame
			await process_frame
			RenderingServer.force_draw()
			var image := root.get_texture().get_image()
			if not image or image.save_png(out.path_join("portraits-%d-%s.png" % [page + 1, side])) != OK:
				quit(1)
				return
	print("30 NPC portraits, front, three-quarter and side")
	quit()
