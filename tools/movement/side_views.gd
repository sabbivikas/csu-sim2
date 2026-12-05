extends SceneTree
## godot --fixed-fps 120 --resolution 600x400 --script tools/movement/side_views.gd -- --out=/tmp/movement
const Player := preload("res://scripts/player.gd")
const Person := preload("res://scripts/people/person.gd")
const Look := preload("res://scripts/people/look.gd")
const Clips := preload("res://scripts/people/clips.gd")

class World extends Node3D:
	var features := {}
	var interiors: Node

class Driver extends "res://scripts/features/player_extras.gd":
	func _update_prompt() -> void:
		pass

var world := World.new()
var camera := Camera3D.new()
var out := "/tmp/movement"
var player: Player
var person: Person

func _initialize() -> void:
	film.call_deferred()

func box(size: Vector3, at: Vector3, layer := 1) -> StaticBody3D:
	var ground := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	ground.add_child(collision)
	var surface := MeshInstance3D.new()
	surface.mesh = BoxMesh.new()
	surface.mesh.size = size
	ground.add_child(surface)
	ground.collision_layer = layer
	ground.position = at
	world.add_child(ground)
	return ground

func film() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	setup_world()
	for profile in [["slim", "short", 0], ["m", "medium", 3], ["broad", "tall", 7]]:
		for action in ["walk", "run", "sprint", "stairs", "sit", "bike"]:
			await take(profile, action)
	Person.release()
	quit()

func setup_world() -> void:
	Clips.sync_load = true
	root.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#b7c9d3")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	var lighting := WorldEnvironment.new()
	lighting.environment = env
	world.add_child(lighting)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 40, 0)
	world.add_child(sun)
	world.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.35
	box(Vector3(120, 0.2, 120), Vector3(0, -0.1, 0))
	for step in 12:
		var height := 0.17 * (step + 1)
		box(Vector3(2, height, 0.28), Vector3(10, height / 2, -2.14 - step * 0.28), 128)
	var run := 12 * 0.28
	var rise := 12 * 0.17
	var ramp := box(Vector3(2, 0.04, Vector2(run, rise).length()), Vector3(10, rise / 2 - 0.02, -2 - run / 2), 64)
	ramp.rotation.x = atan2(rise, run)
	ramp.visible = false

func setup_player(profile: Array, action: String) -> Driver:
	player = Player.new()
	player.position = Vector3(10 if action == "stairs" else 0, 0.01, 0)
	world.add_child(player)
	player.bike_pos = Vector3(20, 0, 20)
	camera.current = true
	player.frozen = false
	player.yaw = 0
	player.heading = 0
	person = Person.new()
	var look := Look.defaults()
	look.body = profile[0]
	look.height = profile[1]
	look.features = profile[2]
	person.set_look(look)
	person.always_near = true
	player.add_child(person)
	person._toff = 0.0
	var driver := Driver.new()
	driver.player = player
	driver.person = person
	driver.main = world
	world.add_child(driver)
	if driver.has_method("bind_body"):
		driver.call("bind_body") # The baseline predates the post-animation signal.
	return driver

func take(profile: Array, action: String) -> void:
	var driver := setup_player(profile, action)
	var speed := float({"walk":1.4, "run":3.5, "sprint":6.5, "stairs":1.4, "sit":0, "bike":3.5}[action])
	var frames := [240, 250, 260, 270, 280, 290]
	var bench: StaticBody3D
	if action == "stairs":
		frames = [150, 170, 190, 210, 230, 250]
	if action == "sit":
		frames = [20, 110, 260, 490, 565, 750]
		bench = box(Vector3(0.64, 0.05, 0.38), Vector3(0, 0.45, 0.15), 0)
	for frame in range(frames.back() + 1):
		if frame == 18:
			player.drive = Vector3.FORWARD * speed
			player.riding = action == "bike"
			if action == "sit":
				player.sit_anim = "sit"
		if action == "sit" and frame == 500:
			player.sit_anim = ""
		var target := player.position + Vector3.UP
		if action == "stairs":
			target.y -= 0.2
		camera.look_at_from_position(target + Vector3(4, 0.05, 0), target)
		await process_frame
		if frame in frames:
			RenderingServer.force_draw(false)
			var img := root.get_texture().get_image()
			var center := Vector2i(img.get_width(), img.get_height()) / 2
			var size := Vector2i(img.get_height() * 0.8, img.get_height())
			var crop := img.get_region(Rect2i(center - size / 2, size))
			crop.resize(176, 220, Image.INTERPOLATE_LANCZOS)
			crop.save_png("%s/%s-%s-%03d.png" % [out, profile[0], action, frame])
			print(profile[0], " ", action, " ", frame, " speed ", person.speed, " hips ", person.skeleton.get_bone_pose_position(0))
	if bench:
		bench.queue_free()
	driver.queue_free()
	player.queue_free()
	await process_frame
