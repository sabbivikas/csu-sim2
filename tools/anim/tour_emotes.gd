extends SceneTree
## Screenshot tour of the emote, sleep and idle-variety clips (a small scene of its own). Needs a window:
##   gtimeout 300 godot --path . --resolution 1280x720 --script res://tools/anim/tour_emotes.gd
## Writes shots/anim/emote_*.png: each clip at a few moments, front three-quarter view, and sleepers on a bed.
##   -- --out=shots/anim_2026-12-04       another folder
##   -- --only=wave_near|far|jump          the hand-made wave close up; far crowd people dancing (crowd_mm.gd emote
##                                         rows, 45 m away through a long lens); a jump arc as a strobe

const Person := preload("res://scripts/people/person.gd")
const Look := preload("res://scripts/people/look.gd")
const Clips := preload("res://scripts/people/clips.gd")

var cam: Camera3D
var world: Node3D
var out_dir := "res://shots/anim"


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
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = "res://" + a.substr(6).trim_prefix("res://")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))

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
	if only in ["wave_near", "far", "jump"]:
		match only:
			"wave_near": await wave_near()
			"far": await far()
			"jump": await jump()
		await process_frame
		Person.release()
		quit()
		return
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


func _shot(name: String) -> Image:
	await process_frame
	RenderingServer.force_draw(false)
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("%s/%s.png" % [out_dir, name]))
	print("shot ", name)
	return img


## Shots side by side (the middle `w` pixels of each), saved as one contact sheet.
func _sheet(imgs: Array, w: int, name: String) -> void:
	var h: int = imgs[0].get_height()
	var sheet := Image.create(w * imgs.size(), h, false, imgs[0].get_format())
	for i in imgs.size():
		var im: Image = imgs[i]
		sheet.blit_rect(im, Rect2i((im.get_width() - w) / 2, 0, w, h), Vector2i(i * w, 0))
	sheet.save_png(ProjectSettings.globalize_path("%s/%s.png" % [out_dir, name]))
	print("sheet ", name)


func _wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await process_frame
		t += world.get_process_delta_time()


## The hand-made wave close up, front three-quarters, at moments through the 2.6 s.
func wave_near() -> void:
	var p := _person(31, "idle")
	p.global_position = Vector3(0, 0, 0)
	await _wait(0.6)
	p.play_emote("wave")
	var el := 0.0
	var imgs := []
	for t in [0.15, 0.45, 0.75, 0.95, 1.2, 1.45, 1.7, 2.0, 2.5]:
		await _wait(t - el)
		el = t
		cam.fov = 40
		cam.look_at_from_position(Vector3(1.2, 1.35, -3.6), Vector3(0.0, 1.0, 0))
		imgs.append(await _shot("wave_near_%.2f" % t))
	_sheet(imgs, 420, "wave_near_sheet")
	p.queue_free()
	await process_frame


## Far people (beyond person.gd lod_distance: drawn by the shared crowd) dancing and waving, 45 m away through a
## long lens, beside crowd_mm.gd people of a crowd of its own: two dancing, one stretching (Warming Up).
func far() -> void:
	var CrowdMM := preload("res://scripts/people/crowd_mm.gd")
	var es := ["dance1", "dance2", "dance3", "wave", ""]
	var row := []
	for i in es.size():
		var p := _person(60 + i, "idle")
		p.global_position = Vector3(-3.5 + i * 0.95, 0, -45)
		p.rotation.y = PI                    # facing the camera
		row.append(p)
	var crowd: Node3D = CrowdMM.new()
	crowd.variety = false
	world.add_child(crowd)
	var ids := []
	for i in 3:
		ids.append(crowd.add(CrowdMM.wardrobe_look(500 + i), Transform3D(Basis(Vector3.UP, PI), Vector3(1.4 + i * 0.95, 0, -45)), "idle", 0.0))
	cam.fov = 5.5
	cam.look_at_from_position(Vector3(0, 1.6, 0), Vector3(-0.1, 0.95, -45))
	await _wait(0.8)
	for i in es.size():
		if es[i] != "":
			row[i].play_emote(es[i])
	crowd.set_emote(ids[0], "dance2")
	crowd.set_emote(ids[1], "warm_up")
	crowd.set_emote(ids[2], "dance1", 2.0)
	var el := 0.0
	var imgs := []
	for t in [0.5, 1.1, 1.7, 2.3, 3.2]:
		await _wait(t - el)
		el = t
		var far_ok := 0
		for p in row:
			far_ok += int(p._far_id != 0)
		print("far: %d of %d people drawn by the crowd; emotes %s" % [far_ok, row.size(),
			[row[0]._far_crowd().emote(row[0]._far_id), row[1]._far_crowd().emote(row[1]._far_id), crowd.emote(ids[0])]])
		imgs.append(await _shot("far_dance_%.1f" % t))
	_sheet(imgs.slice(0, 3), 1280, "far_dance_sheet")
	for p in row:
		p.queue_free()
	crowd.queue_free()
	cam.fov = 40
	await process_frame


## A jump arc as a strobe: one person per moment, each simulated at 60 Hz from standing through its own time
## (takeoff 5.2 m/s up, gravity 14 m/s2, as the player), laid out 0.85 m apart along x; side view.
func jump() -> void:
	cam.fov = 38
	cam.look_at_from_position(Vector3(0.0, 1.2, 9.6), Vector3(0.0, 1.0, 0))
	var moments := [-0.2, 0.04, 0.1, 0.2, 0.36, 0.5, 0.6, 0.7, 0.77, 0.84, 1.1]
	var dt := 1.0 / 60.0
	var ps := []
	for i in moments.size():
		var p := _person(200 + (i % 3), "idle")
		p.always_near = true                 # a skeleton each, whatever person.gd max_near says
		p.set_process(false)
		var x0 := -4.2 + i * 0.85
		p.global_position = Vector3(x0, 0, 0)
		p.rotation.y = -PI * 0.5             # facing +X (the way the strobe runs)
		ps.append(p)
		var flight := 2.0 * 5.2 / 14.0
		var t := -0.6
		var stage := 0
		while t < moments[i] - 1e-4:
			t += dt
			var y := 0.0
			if t >= 0.0 and t < flight:
				if stage == 0:
					p.play("jump", 0.1)
					stage = 1
				y = 5.2 * t - 7.0 * t * t
			elif t >= flight and stage == 1:
				p.play("idle", 0.15)
				stage = 2
			p.global_position = Vector3(x0, y, 0)
			p._process(dt)
		print("jump %.2f s: y %.2f, vy %.2f, air %.2f, land %.2f" % [moments[i], p.global_position.y, p._vy, p._air_t, p._land])
	cam.fov = 38
	cam.look_at_from_position(Vector3(0.0, 1.2, 9.6), Vector3(0.0, 1.0, 0))
	await process_frame
	await _shot("jump_arc_side")
	cam.look_at_from_position(Vector3(5.5, 1.5, 6.5), Vector3(0.0, 0.9, 0))
	await _shot("jump_arc_34")
	for p in ps:
		p.queue_free()
	await process_frame
