extends SceneTree
const Person := preload("res://scripts/people/person.gd")
const Look := preload("res://scripts/people/look.gd")
const Clips := preload("res://scripts/people/clips.gd")
const Library := preload("res://scripts/wardrobe2/library.gd")
const DIR := "res://shots/wardrobe2/looks"


func _init() -> void:
	run.call_deferred()


func run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(640, 880)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#4f585c")
	root.world_3d.environment = env
	var stage := Node3D.new()
	root.add_child(stage)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.15
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0, 1.04, 5), Vector3(0, .925, 0))
	var person := Person.new()
	person.indoor = true
	person.always_near = true
	person.foot_lock = false
	stage.add_child(person)
	person.rotation.y = PI + .27
	person.set_process(false)
	Clips.sync_load = true
	Clips.request()
	var collections := {
		"Lake signal":
		{
			"top": "graphic",
			"bottom": "baggy",
			"bag": "tote",
			"hair": "butterfly",
			"topColor": 0xd7a739,
			"pants": 0x6d88a8,
			"skin": 0xa9764f,
			"shoeColor": 0xe9e6de,
			"shoes": "runner"
		},
		"Studio layers":
		{
			"body": "slim",
			"top": "flannel",
			"textile": "plaid",
			"bottom": "wide",
			"audio": "headphones",
			"shoes": "hightops",
			"hair": "flow",
			"topColor": 0x9c2b2b,
			"pants": 0x1c1d21
		},
		"November walk":
		{
			"body": "f",
			"top": "blazer",
			"bottom": "skirt",
			"shoes": "boots",
			"hair": "long",
			"topColor": 0xf2efe7,
			"pants": 0x1c1d21,
			"shoeColor": 0x1c1d21,
			"skin": 0x93684d,
			"dyes2": {"topColor": 0xc6b899}
		},
		"At the library":
		{
			"body": "broad",
			"top": "varsity",
			"bottom": "cargo",
			"shoes": "sneakers",
			"hair": "taper",
			"bag": "sling",
			"topColor": 0x006747,
			"pants": 0x7a6a52,
			"skin": 0x54372a
		},
		"Winter commute":
		{
			"body": "slim",
			"top": "quarterzip",
			"outerwear": "longpuffer",
			"bottom": "track",
			"hat": "niqab",
			"shoes": "platform",
			"hatColor": 0x27406b,
			"outerColor": 0x4a6a8f,
			"skin": 0xc99a76
		},
		"After seminar":
		{
			"top": "sweater",
			"bottom": "wide",
			"shoes": "runner",
			"hair": "space",
			"topColor": 0x006747,
			"pants": 0x1c1d21,
			"bag": "crossbody"
		}
	}
	for label in collections:
		var look := Look.defaults()
		look.merge(collections[label], true)
		person.set_look(look)
		person.play("idle", 0)
		for i in 40:
			person._process(1.0 / 30)
		await process_frame
		RenderingServer.force_draw(false)
		if (
			root.get_texture().get_image().save_png(DIR.path_join(label.to_snake_case() + ".png"))
			!= OK
		):
			quit(1)
			return
	print("Captured six styled outfits from the game")
	quit()
