extends SceneTree
## Hair and facial hair proof captures under outdoor game lighting.
## godot --resolution 1280x720 --script tools/hair3d/capture.gd -- <out> <portrait|distance|beard|wear> [ids...]
## portrait: one 640x640 close-up per style and angle (front, three-quarter, side).
## distance: the game boom (4.6 m, 70° FOV, 1280x720) crop of one person per style, native pixels.
## beard: every facial hair style on light, medium and dark skin, close and at game distance.
const Person := preload("res://scripts/people/person.gd")
const Look := preload("res://scripts/people/look.gd")
const Clips := preload("res://scripts/people/clips.gd")
const Inventory := preload("res://scripts/wardrobe2/inventory.gd")
const SKINS := [0xf1d3b8, 0xc99a76, 0x7d5236, 0x38261f]
const HAIRS := [0x241c18, 0x0e0d0f, 0x4a3324, 0x7d5a3a, 0xb58a4e, 0x8e3f26]
const ANGLES := {"front": 0.0, "three-quarter": .62, "side": PI / 2.0}

var person: Node3D
var camera: Camera3D


func _init() -> void:
	capture.call_deferred()


func stage() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1280, 720)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#8d9aa3")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b9c4cc")
	env.ambient_light_energy = .55
	root.world_3d.environment = env
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-.75, .55, 0)
	sun.light_energy = 1.1
	root.add_child(sun)
	camera = Camera3D.new()
	root.add_child(camera)
	Clips.sync_load = true
	Clips.request()
	person = Person.new()
	person.always_near = true
	person.foot_lock = false
	root.add_child(person)
	person.set_process(false)


func dress(hair: String, skin: int, hair_color: int, beard := "none") -> void:
	var look := Look.defaults()
	look.top = "tee"
	look.topColor = 0x27406b
	look.hat = "none"
	look.glasses = "none"
	look.hair = hair
	look.skin = skin
	look.hairColor = hair_color
	look.facialHair = beard
	look.face = "oval"
	if hair_color not in Look.OPTIONS.hairColor:
		look.dyes2 = {"hairColor": hair_color}
	person.set_look(look)
	person.play("idle", 0.0)
	person._apply(0.0)


func shoot(path: String, rect: Rect2i) -> bool:
	await process_frame
	await process_frame
	RenderingServer.force_draw()
	var frame := root.get_texture().get_image()
	return frame.get_region(rect).save_png(path) == OK


func capture() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var mode: String = args[1]
	var ids: Array = args.slice(2)
	if ids.is_empty():
		ids = Inventory.ITEMS.hair.keys()
	DirAccess.make_dir_recursive_absolute(out)
	stage()
	var head_y := 1.66
	if mode == "portrait":
		for n in ids.size():
			var id: String = ids[n]
			dress(id, SKINS[n % 4], HAIRS[n % 3])
			var h: float = head_y * person._visual.scale.y
			for side in ANGLES:
				person.rotation.y = PI + ANGLES[side]
				camera.fov = 24.0
				var center := Vector3(0, h - .02, 0)
				camera.look_at_from_position(center + Vector3.BACK * 1.15 + Vector3.UP * .05, center)
				if not await shoot(out.path_join("%s-%s.png" % [id, side]), Rect2i(320, 40, 640, 640)):
					quit(1)
					return
	elif mode == "distance":
		for n in ids.size():
			var id: String = ids[n]
			dress(id, SKINS[n % 4], HAIRS[n % 3])
			for side in ["front", "three-quarter"]:
				person.rotation.y = PI + ANGLES[side]
				camera.fov = 70.0
				var center := Vector3(0, 1.45, 0)
				# Player boom: 4.6 m behind and slightly above the shoulders.
				camera.look_at_from_position(center + Vector3(0, .9, 4.5), Vector3(0, 1.2, 0))
				if not await shoot(out.path_join("%s-%s.png" % [id, side]), Rect2i(590, 262, 100, 130)):
					quit(1)
					return
	elif mode == "wear":
		# wear: group:id pieces, close on three body profiles, standing and mid-run.
		var views := {"top": [1.15, 2.3, 36.0], "bottom": [.62, 2.3, 38.0], "shoes": [.12, 1.1, 30.0], "hat": [1.68, 1.2, 26.0]}
		for entry in ids:
			var group: String = entry.split(":")[0]
			var id: String = entry.split(":")[1]
			for body in ["m", "f", "broad"]:
				var look := Look.defaults()
				look.top = "tee"; look.topColor = 0x27406b; look.bottom = "trousers"; look.hat = "none"
				look.glasses = "none"; look.hair = "short"; look.skin = 0xa9764f; look.body = body
				look.shoes = "sneakers"; look.bag = "none"
				look[group] = id
				if group == "hat":
					look.hair = "long"
				person.set_look(look)
				person.speed = 0.0
				person.play("idle", 0.0)
				person._apply(0.0)
				var v: Array = views[group]
				var h: float = v[0] * person._visual.scale.y
				for side in ["front", "three-quarter"]:
					person.rotation.y = PI + ANGLES[side]
					camera.fov = v[2]
					camera.look_at_from_position(Vector3(0, h + .05, v[1]), Vector3(0, h, 0))
					if not await shoot(out.path_join("%s-%s-%s-%s.png" % [group, id, body, side]), Rect2i(280, 0, 720, 720)):
						quit(1)
						return
				person.rotation.y = PI + ANGLES["three-quarter"]
				person.speed = 4.5
				person.play("run", 0.0)
				for k in 7:
					person._apply(.09)
				if not await shoot(out.path_join("%s-%s-%s-run.png" % [group, id, body]), Rect2i(280, 0, 720, 720)):
					quit(1)
					return
	elif mode == "beard":
		var beards := ["stubble", "beard", "fullbeard", "goatee", "moustache", "pencil", "chevron"]
		var dyes := [0x241c18, 0x0e0d0f, 0x7d5a3a, 0xb58a4e, 0x8e3f26, 0xc8c8c8, 0x2d6cdf]
		for k in beards.size():
			var b: String = beards[k]
			for s in 3:
				var skin: int = [0xf1d3b8, 0xa9764f, 0x38261f][s]
				var dye: int = HAIRS[1] if s == 2 else HAIRS[0]
				if ids.has("dyes"):
					dye = dyes[(k + s) % dyes.size()]
				dress("buzz", skin, dye, b)
				person.rotation.y = PI + .35
				var h: float = head_y * person._visual.scale.y
				camera.fov = 24.0
				var center := Vector3(0, h - .04, 0)
				camera.look_at_from_position(center + Vector3.BACK * 1.0, center)
				if not await shoot(out.path_join("%s-%d-close.png" % [b, s]), Rect2i(370, 90, 540, 540)):
					quit(1)
					return
				camera.fov = 70.0
				camera.look_at_from_position(Vector3(0, 2.35, 4.5), Vector3(0, 1.2, 0))
				if not await shoot(out.path_join("%s-%d-far.png" % [b, s]), Rect2i(590, 262, 100, 130)):
					quit(1)
					return
	quit()
