extends SceneTree
## Screenshot tour of the emote, sleep and idle-variety clips (a small scene of its own). Needs a window:
##   gtimeout 300 godot --path . --resolution 1280x720 --script res://tools/anim/tour_emotes.gd
## Writes shots/anim/emote_*.png: each clip at a few moments, front three-quarter view, and sleepers on a bed.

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
	sun.rotation_degrees = Vector3(-50, 150, 0)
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
	cam = Camera3D.new()
	cam.fov = 40
	world.add_child(cam)
	cam.current = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots/anim"))

	# 1. The emotes, three at a time, from the front three-quarters (people face -Z).
	var only := ""
	var groups := [["wave", "dance1", "dance2"], ["dance3", "yawn", "sad"], ["warm_up", "idle", "idle"]]
	var times := [0.15, 0.6, 1.2, 2.2, 3.4, 5.0]
	for a in OS.get_cmdline_user_args():           # -- --only=0|1|2|side|sleep  --group=wave,yawn  --times=0.2,0.4
		if a.begins_with("--only="):
			only = a.substr(7)
		elif a.begins_with("--group="):
			groups = [Array(a.substr(8).split(","))]
			only = "0"
		elif a.begins_with("--times="):
			times = Array(a.substr(8).split(",")).map(func(x): return float(x))
	for gi in groups.size():
		if only != "" and only != str(gi):
			continue
		var g: Array = groups[gi]
		var row := []
		for i in g.size():
			var p := _person(80 + gi * 10 + i, "idle")
			p.global_position = Vector3(i * 1.5, 0, 0)
			row.append(p)
		await _wait(0.6)
		for i in g.size():
			match g[i]:
				"sad", "warm_up":
					row[i]._variant = g[i]
					row[i]._variant_t = 0.0
					row[i]._variant_len = 30.0
				"idle":
					pass
				_:
					row[i].play_emote(g[i])
		var el := 0.0
		for t in times:
			await _wait(t - el)
			el = t
			var cx := (g.size() - 1) * 0.75
			cam.look_at_from_position(Vector3(cx + 1.4 + 0.6 * g.size(), 1.5, -2.2 - 1.2 * g.size()), Vector3(cx, 0.85, 0))
			await _shot("emote_%d_%s_%.2f" % [gi, "-".join(g), t])
		for p in row:
			p.queue_free()
		await process_frame

	# 2. Side views of the dances (depth: hands through the body, lean).
	if only == "" or only == "side":
		var row := []
		var es := ["dance1", "dance2", "dance3", "wave"]
		for i in es.size():
			var p := _person(120 + i, "idle")
			p.global_position = Vector3(0, 0, i * 1.6)
			row.append(p)
		await _wait(0.4)
		for i in es.size():
			row[i].play_emote(es[i])
		for t in [0.9, 2.6]:
			await _wait(t if t < 1.0 else 1.7)
			cam.look_at_from_position(Vector3(7.0, 1.3, 2.4), Vector3(0, 0.85, 2.4))
			await _shot("emote_side_%.1f" % t)
		for p in row:
			p.queue_free()
		await process_frame

	# 3. Sleepers on a bed (mattress top 0.45 m; head toward the person's +Z, as home beds expect).
	if only == "" or only == "sleep":
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color(0.85, 0.87, 0.92)
		for i in 2:
			var bed := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(1.0, 0.45, 2.0) if i == 0 else Vector3(2.0, 0.45, 1.0)
			bed.mesh = box
			bed.material_override = bm
			bed.position = Vector3(20 + i * 1.9, 0.225, 0.1)
			world.add_child(bed)
			var p := _person(140 + i, "sleep")
			p.global_position = Vector3(20 + i * 1.9, 0.45, 0)
			if i == 1:
				p.rotation.y = PI * 0.5
				p.global_position = Vector3(20 + i * 1.9 - 0.1, 0.45, 0.1)
		await _wait(1.0)
		cam.look_at_from_position(Vector3(24.5, 1.4, 1.2), Vector3(20.8, 0.5, 0.1))
		await _shot("emote_sleep_side")
		cam.look_at_from_position(Vector3(20.8, 3.6, 0.11), Vector3(20.8, 0.4, 0.1))
		await _shot("emote_sleep_top")
	await process_frame
	Person.release()
	quit()


func _person(seed: int, anim: String) -> Node3D:
	var p: Node3D = Person.new()
	p.set_look(Look.random_look(seed))
	world.add_child(p)
	p.play(anim, 0.01)
	p.set_speed(0.0)
	p._next_variant = 1e9           # no idle variety of its own during the shots
	return p


func _shot(name: String) -> void:
	await process_frame
	RenderingServer.force_draw(false)
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://shots/anim/%s.png" % name))
	print("shot ", name)


func _wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await process_frame
		t += world.get_process_delta_time()
