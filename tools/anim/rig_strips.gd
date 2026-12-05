extends SceneTree
## Frame strips (contact sheets) of the near-person animation, 12 frames a second, for the rig rebuild
## (DESIGN.md "Mixamo rig"). Uses only person.gd's public API, so the same script films the old and new rigs.
## Needs a window and a fixed frame time:
##   gtimeout 600 godot --path . --resolution 1280x720 --fixed-fps 60 --script res://tools/anim/rig_strips.gd -- --out=shots/rig_2026-12-04/after
## Sheets: walk (1.4 m/s), run (3.5 m/s), sprint (6.5 m/s), start_stop, turn, sit_stand, props, stairs; each row 12 frames
## = 1 s, side view following the person (turn: from above and behind).
##   -- --only=walk,run      some of them

const Person := preload("res://scripts/people/person.gd")
const Look := preload("res://scripts/people/look.gd")
const Clips := preload("res://scripts/people/clips.gd")

const FPS := 12               # frames per second in the sheets
const STEP := 5               # 60 / 12
const CW := 420               # crop of each frame (pixels) before scaling
const CH := 640

var cam: Camera3D
var world: Node3D
var out_dir := "res://shots/rig_2026-12-04/after"
var p: Node3D
var cam_off := Vector3(4.2, 0.35, 0.0)
var cam_look := Vector3(0, 0.9, 0)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	Clips.sync_load = true
	var only := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = "res://" + a.substr(6).trim_prefix("res://")
		elif a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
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
	gm.albedo_texture = _grid()
	gm.uv1_scale = Vector3(200, 200, 1)
	ground.material_override = gm
	world.add_child(ground)
	var col := StaticBody3D.new()           # floor and stairs for the foot IK rays
	var cs := CollisionShape3D.new()
	var wb := WorldBoundaryShape3D.new()
	cs.shape = wb
	col.add_child(cs)
	world.add_child(col)
	# Stairs: 10 treads of 17 x 28 cm going up toward -Z from z = -40 (x = 20).
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.62, 0.62, 0.64)
	for i in 10:
		var st := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.0, 0.17 * (i + 1), 0.28)
		st.mesh = bm
		st.material_override = sm
		st.position = Vector3(20, 0.17 * (i + 1) * 0.5, -40.0 - 0.28 * i - 0.14)
		world.add_child(st)
		var sb := StaticBody3D.new()
		var sc := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = bm.size
		sc.shape = bs
		sb.add_child(sc)
		sb.position = st.position
		world.add_child(sb)
	cam = Camera3D.new()
	cam.fov = 34
	world.add_child(cam)
	cam.current = true
	await process_frame

	var all := ["walk", "run", "sprint", "start_stop", "turn", "sit_stand", "props", "stairs"]
	for name in all:
		if only.size() > 0 and not (name in only):
			continue
		match name:
			"walk": await walk()
			"run": await run()
			"sprint": await sprint()
			"start_stop": await start_stop()
			"turn": await turn()
			"sit_stand": await sit_stand()
			"props": await props()
			"stairs": await stairs()
	if p:
		p.queue_free()
	await process_frame
	Person.release()
	quit()


func _grid() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	img.fill(Color(0.78, 0.74, 0.66))
	for i in 64:
		img.set_pixel(i, 0, Color(0.55, 0.52, 0.47))
		img.set_pixel(0, i, Color(0.55, 0.52, 0.47))
	return ImageTexture.create_from_image(img)


func _new(seed_value: int, at: Vector3) -> void:
	if p:
		p.queue_free()
	p = Person.new()
	p.set_look(Look.random_look(seed_value))
	p.always_near = true
	world.add_child(p)
	p.global_position = at
	p.play("idle", 0.01)
	p.set_speed(0.0)


func _frame() -> void:
	cam.look_at_from_position(p.global_position + cam_off, p.global_position + cam_look)
	await process_frame


## Runs `secs` of simulation calling step(t, dt) each frame; grabs a frame every STEP frames once t >= rec.
func _film(name: String, secs: float, rec: float, step: Callable) -> void:
	var frames := []
	var t := 0.0
	var dt := 1.0 / 60.0
	var n := 0
	while t < secs:
		step.call(t, dt)
		await _frame()
		if t >= rec and n % STEP == 0:
			RenderingServer.force_draw(false)
			var img := root.get_viewport().get_texture().get_image()
			var w := img.get_width()
			var h := img.get_height()
			var c := img.get_region(Rect2i(w / 2 - CW / 2, h / 2 - CH / 2, CW, CH))
			c.resize(CW / 2, CH / 2, Image.INTERPOLATE_BILINEAR)
			frames.append(c)
		n += 1
		t += dt
	_sheet(frames, name)


func _sheet(frames: Array, name: String) -> void:
	var fw: int = frames[0].get_width()
	var fh: int = frames[0].get_height()
	var cols := FPS
	var rows := int(ceil(frames.size() / float(cols)))
	var sheet := Image.create(fw * cols, fh * rows, false, frames[0].get_format())
	sheet.fill(Color.WHITE)
	for i in frames.size():
		sheet.blit_rect(frames[i], Rect2i(0, 0, fw, fh), Vector2i((i % cols) * fw, (i / cols) * fh))
	sheet.save_png(ProjectSettings.globalize_path("%s/%s.png" % [out_dir, name]))
	print("sheet %s: %d frames at %d fps" % [name, frames.size(), FPS])


func _go(v: float, dt: float) -> void:
	p.set_speed(v)
	p.play("idle" if v < 0.05 else ("run" if v > 2.5 else "walk"), 0.2)
	p.global_position += -p.global_transform.basis.z * v * dt


func walk() -> void:
	_new(3, Vector3.ZERO)
	cam_off = Vector3(4.2, 0.35, 0.0)
	await _film("walk", 3.5, 2.0, func(_t, dt): _go(1.4, dt))


func run() -> void:
	_new(25, Vector3(5, 0, 0))
	await _film("run", 3.0, 2.0, func(_t, dt): _go(3.5, dt))


func sprint() -> void:
	_new(41, Vector3(10, 0, 0))
	await _film("sprint", 3.0, 2.0, func(_t, dt): _go(6.5, dt))


## Stand, start walking (the player's acceleration, about 0.4 s to 1.4 m/s), walk, stop, stand.
func start_stop() -> void:
	_new(7, Vector3(-5, 0, 0))
	await _film("start_stop", 4.5, 0.5, func(t, dt):
		var v := 0.0
		if t > 1.0 and t < 2.8:
			v = minf(1.4, (t - 1.0) * 3.5)
		elif t >= 2.8:
			v = maxf(0.0, 1.4 - (t - 2.8) * 4.0)
		_go(v, dt))


## Walking, a 90 degree turn to the left over 0.6 s, walking on; from above and behind.
func turn() -> void:
	_new(11, Vector3(-10, 0, 0))
	cam_off = Vector3(2.6, 2.6, 3.2)
	await _film("turn", 3.5, 1.0, func(t, dt):
		if t > 1.6 and t < 2.2:
			p.rotation.y += (PI * 0.5) / 0.6 * dt
		_go(1.4, dt))
	cam_off = Vector3(4.2, 0.35, 0.0)


## Standing, sits on a seat (play "sit"), sits, stands up (play "idle").
func sit_stand() -> void:
	_new(17, Vector3(-15, 0, 0))
	await _film("sit_stand", 4.5, 0.5, func(t, _dt):
		if t > 0.9 and t < 1.0:
			p.play("sit", 0.5)
		elif t > 2.8 and t < 2.9:
			p.play("idle", 0.5))


## Props held in clip poses: walking with a tray (Box Idle arms), then seated typing at a laptop.
func props() -> void:
	_new(23, Vector3(-20, 0, 0))
	cam_off = Vector3(3.0, 0.6, 1.6)
	await _film("props_tray", 1.5, 0.5, func(_t, dt):
		p.set_speed(1.0)
		p.play("carry_tray", 0.2)
		p.global_position += -p.global_transform.basis.z * 1.0 * dt)
	_new(29, Vector3(-25, 0, 0))
	await _film("props_typing", 1.5, 0.5, func(_t, _dt): p.play("sit_type", 0.3))
	cam_off = Vector3(4.2, 0.35, 0.0)


## Up ten 17 cm steps at 1.0 m/s (height set by the stairs, as the player's controller would).
func stairs() -> void:
	_new(40, Vector3(20, 0, -38.0))
	await _film("stairs", 4.0, 1.2, func(_t, dt):
		_go(1.0, dt)
		var q := p.global_position
		var k := clampi(int(floor((-40.0 - q.z) / 0.28)) + 1, 0, 10)
		q.y = lerpf(q.y, 0.17 * k, 0.3)
		p.global_position = q)
