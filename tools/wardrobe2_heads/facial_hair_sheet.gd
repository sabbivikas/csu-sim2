extends SceneTree
## Render the game character at a fixed 1.5 m. The final row uses a 65° field of view.
## godot --resolution 1280x720 --script tools/wardrobe2_heads/facial_hair_sheet.gd -- /tmp/facial-hair
const Person := preload("res://scripts/people/person.gd")
const Look := preload("res://scripts/people/look.gd")
const Clips := preload("res://scripts/people/clips.gd")
const SHAPES := ["pencil", "moustache", "chevron", "goatee"]
const FACES := ["oval", "round", "angular", "heart"]
const SKINS := [0xe0b48f, 0x7d5236, 0xc99a76, 0x54372a]
const HAIR := [0x241c18, 0x0e0d0f, 0x7d5a3a, 0x8e3f26]


func _init() -> void:
	capture.call_deferred()


func capture() -> void:
	var out := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1280, 720)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#34424e")
	root.world_3d.environment = env
	var camera := Camera3D.new()
	root.add_child(camera)
	Clips.sync_load = true
	Clips.request()
	var person := Person.new()
	person.indoor = true
	person.always_near = true
	person.foot_lock = false
	root.add_child(person)
	person.set_process(false)

	for row in 4:
		for col in 4:
			var look := Look.defaults()
			look.top = "tee"
			look.topColor = 0x27406b
			look.hair = "flow"
			look.face = FACES[col]
			look.skin = SKINS[col]
			look.hairColor = HAIR[col]
			look.facialHair = SHAPES[col]
			if row == 0:
				look.face = "oval" if col < 2 else "square"
				look.skin = 0xf1d3b8 if col < 2 else 0x54372a
				look.hairColor = 0x241c18 if col < 2 else 0xd8bb78
				look.facialHair = "none" if col % 2 == 0 else "stubble"
			elif row == 3:
				look.face = "oval" if col < 2 else "angular"
				look.skin = SKINS[0] if col < 2 else SKINS[2]
				look.hairColor = HAIR[0] if col < 2 else HAIR[2]
				look.facialHair = "none" if col % 2 == 0 else "pencil"
			person.set_look(look)
			person.play("idle", 0.0)
			person._apply(0.0)
			person.rotation.y = PI + (.70 if row == 2 else 0.0)
			var center := Vector3(.078 if row == 2 else .018, 1.63 * person._visual.scale.y, .07)
			camera.fov = 65.0 if row == 3 else 30.0
			camera.look_at_from_position(center + Vector3.BACK * 1.5, center)
			await process_frame
			await process_frame
			RenderingServer.force_draw()
			var frame := root.get_texture().get_image()
			var tile_size := Vector2i(268, 202 if row == 3 else 302)
			var tile := frame.get_region(Rect2i((frame.get_size() - tile_size) / 2, tile_size))
			if tile.save_png(out.path_join("%d-%d.png" % [row, col])) != OK:
				quit(1)
				return
	quit()
