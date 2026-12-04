extends SceneTree
## Screenshot tour of the animation part (a small scene of its own, not the campus): walk, run, stairs, sit,
## sleep, emotes. Needs a window (not headless):
##   gtimeout 300 godot --path . --resolution 1280x720 --script res://tools/anim/tour.gd
## Writes shots/anim/tour_*.png.

const Person := preload("res://scripts/people/person.gd")
const Look := preload("res://scripts/people/look.gd")
const Clips := preload("res://scripts/people/clips.gd")

var cam: Camera3D
var world: Node3D


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	Clips.sync_load = true
	world = Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.74, 0.86)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.75, 0.8)
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	world.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.78, 0.74, 0.66)
	ground.material_override = gm
	world.add_child(ground)
	# Stairs: 12 steps of 17 x 28 cm going up toward -Z from z = -20.
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.6, 0.6, 0.62)
	for i in 12:
		var st := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.0, 0.17 * (i + 1), 0.28)
		st.mesh = bm
		st.material_override = sm
		st.position = Vector3(10, 0.17 * (i + 1) * 0.5, -20.0 - 0.28 * i - 0.14)
		world.add_child(st)
	cam = Camera3D.new()
	cam.fov = 50
	world.add_child(cam)
	cam.current = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots/anim"))

	# 1. Walk and run, side by side, filmed from the side as they pass.
	var w := _person(3, "walk", 1.4)
	var r := _person(25, "run", 6.5)
	r.global_position.x = 1.2
	var el := 0.0
	while el < 2.5:
		await process_frame
		el += world.get_process_delta_time()
		_move(w, Vector3(0, 0, -1.4))
		_move(r, Vector3(0, 0, -6.5))
	cam.look_at_from_position(w.global_position + Vector3(4.5, 1.2, 0.2), w.global_position + Vector3(0, 0.9, 0))
	await _shot("tour_walk")
	cam.look_at_from_position(r.global_position + Vector3(4.5, 1.2, 0.2), r.global_position + Vector3(0, 0.9, 0))
	await _shot("tour_run")
	w.queue_free()
	r.queue_free()

	# 2. Stairs up.
	var s := _person(40, "walk", 1.0)
	s.global_position = Vector3(10, 0, -17)
	var t0 := 0.0
	var shot_at := false
	while t0 < 3.6:
		await process_frame
		t0 += world.get_process_delta_time()
		var p := s.global_position
		p.z -= 1.0 * world.get_process_delta_time()
		var k := clampi(int(floor((-20.0 - p.z) / 0.28)) + 1, 0, 12)
		p.y = lerpf(p.y, 0.17 * k, 0.3)
		s.global_position = p
		if t0 > 3.3 and not shot_at:
			shot_at = true
			cam.look_at_from_position(s.global_position + Vector3(4.0, 1.0, 0.5), s.global_position + Vector3(0, 0.9, 0))
	await _shot("tour_stairs")
	s.queue_free()

	# 3. Sitting (listening, typing, talking), sleeping, and the emotes.
	var row := []
	var anims := ["sit", "sit_type", "sit_talk", "sleep", "idle", "idle", "idle", "idle"]
	var emotes := ["", "", "", "", "wave", "dance1", "dance2", "dance3"]
	for i in anims.size():
		var p := _person(60 + i * 7, anims[i], 0.0)
		p.global_position = Vector3(30 + i * 1.45, 0.0 if anims[i] != "sleep" else 0.45, 0)
		if anims[i] == "sleep":
			p.rotation.y = PI * 0.5
		row.append(p)
	cam.look_at_from_position(Vector3(35.1, 1.6, -7.6), Vector3(35.1, 0.7, 0))
	await _wait(1.0)
	for i in anims.size():
		if emotes[i] != "":
			row[i].play_emote(emotes[i])
	await _wait(1.3)
	cam.look_at_from_position(Vector3(35.1, 1.6, -7.6), Vector3(35.1, 0.7, 0))
	await _shot("tour_sit_sleep_emotes")
	for p in row:
		p.queue_free()
	await process_frame
	Person.release()
	quit()


func _person(seed: int, anim: String, speed: float) -> Node3D:
	var p: Node3D = Person.new()
	p.set_look(Look.random_look(seed))
	world.add_child(p)
	p.play(anim, 0.01)
	p.set_speed(speed)
	p.foot_lock = not OS.get_cmdline_user_args().has("nolock")
	return p


func _move(p: Node3D, v: Vector3) -> void:
	p.global_position += v * world.get_process_delta_time()


func _shot(name: String) -> void:
	await process_frame
	RenderingServer.force_draw(false)      # the window may be hidden or the display asleep: draw anyway
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://shots/anim/%s.png" % name))
	print("shot ", name)


func _wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await process_frame
		t += world.get_process_delta_time()
