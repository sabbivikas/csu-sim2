extends SceneTree
## Checks for scripts/player.gd against the old game's numbers (src/main.js), on a small test course:
## flat floor, 0.4 m and 0.6 m blocks, 30° and 50° ramps, a wall, a 2 m ledge, a 25 m tower, an indoor room.
## Run:  godot --headless --path . --fixed-fps 60 --script res://tools/player/test_player.gd
## Prints CHECK ok/FAIL lines and a summary; exits 1 on a failure.

const Player := preload("res://scripts/player.gd")

var p: CharacterBody3D
var fails := 0
var lines: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _box(pos: Vector3, size: Vector3, layer := 1, rot := Vector3.ZERO) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = layer
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	b.position = pos
	b.rotation = rot
	root.add_child(b)


func _course() -> void:
	_box(Vector3(0, -0.5, 0), Vector3(400, 1, 400))                     # floor, top at y = 0
	_box(Vector3(0, -0.5, 300), Vector3(60, 1, 60), 4)                  # indoor floor (layer 4) far away
	_box(Vector3(10, 0.2, 0), Vector3(2, 0.4, 4))                       # 0.4 m step at x 9..11
	_box(Vector3(10, 0.3, 20), Vector3(2, 0.6, 4))                      # 0.6 m block
	for r in [[30.0, 40.0], [50.0, 60.0]]:                              # ramps rising towards -z
		var a := deg_to_rad(r[0])
		var l := 8.0
		_box(Vector3(0, sin(a) * l * 0.5 - 0.05, r[1]), Vector3(4, 0.1, l), 1, Vector3(a, 0, 0))
	_box(Vector3(30, 2, 0), Vector3(1, 4, 20))                          # a wall at x 29.5..30.5
	_box(Vector3(-30, 1, 0), Vector3(4, 2, 4))                          # a 2 m ledge at x -32..-28
	_box(Vector3(0, 12.5, -80), Vector3(10, 25, 10))                    # a 25 m tower at z -85..-75
	_box(Vector3(-60, 3, 0), Vector3(1, 6, 40))                         # a long wall for the wall run (x -60.5..-59.5)
	_box(Vector3(0, 1.5, 290), Vector3(10, 3, 0.3), 4)                  # an indoor wall


func _check(what: String, ok: bool, detail := "") -> void:
	var l := "CHECK %-4s %s  %s" % ["ok" if ok else "FAIL", what, detail]
	print(l)
	lines.append(l)
	if not ok:
		fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _reset(at: Vector3, yaw := 0.0) -> void:
	p.held.clear()
	p.drive = Vector3.ZERO
	p.riding = false
	p.toy = ""
	p.first_person = false
	p.shoulder = 1.0
	p.collision_mask = 1
	p.arm.collision_mask = 1
	p.indoor = false
	p.global_position = at
	p.velocity = Vector3.ZERO
	p.speed = 0.0
	p.yaw = yaw
	p.heading = yaw
	p.pitch = -0.25
	for e in p.EXTRAS:
		p.extras[e] = false
	await _frames(20)


## Measured ground speed over `secs` after holding the keys for `warm` seconds.
func _speed(warm: float, secs: float) -> float:
	await _frames(int(warm * 60))
	var a := p.global_position
	await _frames(int(secs * 60))
	var b := p.global_position
	return Vector2(b.x - a.x, b.z - a.z).length() / secs


## The apex above the start of a jump that begins now (call after starting it).
func _apex(y0 := NAN) -> float:
	if is_nan(y0):
		y0 = p.global_position.y
	var top := y0
	for i in 400:
		await physics_frame
		top = maxf(top, p.global_position.y)
		if i > 5 and p.is_on_floor():
			break
	return top - y0


## The old game's own integration at 60 fps (vy -= 14 dt; y += vy dt): the apex it reaches.
static func _old_apex(v: float) -> float:
	var y := 0.0
	var top := 0.0
	var dt := 1.0 / 60.0
	for i in 600:
		v -= 14.0 * dt
		y += v * dt
		top = maxf(top, y)
		if y < 0.0:
			break
	return top


func _run() -> void:
	_course()
	p = Player.new()
	p.position = Vector3(0, 0.1, 0)
	root.add_child(p)
	p.frozen = false
	await _frames(10)

	# --- walk and run (keyboard) ----------------------------------------------------------------
	await _reset(Vector3(0, 0.1, 0))
	p.held["forward"] = true
	var v := await _speed(1.0, 1.0)
	_check("walk speed 1.4 m/s", absf(v - 1.4) < 0.05, "%.3f m/s" % v)
	_check("walking forward faces the camera's way (heading ~ yaw)", absf(wrapf(p.heading - p.yaw, -PI, PI)) < 0.05, "heading %.3f" % p.heading)
	p.held["sprint"] = true
	v = await _speed(1.0, 1.0)
	_check("run speed 4.5 m/s", absf(v - 4.5) < 0.1, "%.3f m/s" % v)
	p.held.clear()
	await _frames(30)
	_check("stops when the keys are let go (grip 9 /s)", p.speed < 0.05, "%.3f m/s" % p.speed)

	# --- jump (old: 5.2 m/s up, gravity 14) -----------------------------------------------------------------
	await _reset(Vector3(0, 0.1, 0))
	p.jump()
	var h := await _apex()
	var want := _old_apex(5.2)
	_check("jump height as the old game (%.3f m at 60 fps; 0.966 m exact)" % want, absf(h - want) < 0.03, "%.3f m" % h)
	p.jump()
	await _frames(12)
	var y_up := p.global_position.y
	p.jump()                                                            # double jump: off by default
	await _frames(6)
	_check("no double jump with Extras off", p.velocity.y < 4.0 * 0.95 and p.global_position.y > 0.0, "vy %.2f at y %.2f" % [p.velocity.y, y_up])
	await _frames(60)

	# --- steps and slopes -----------------------------------------------------------------------------------
	await _reset(Vector3(6, 0.1, 0), -PI / 2.0)                         # facing +x
	p.held["forward"] = true
	await _frames(ceili(4.6 / Player.WALK * 60))
	_check("steps up a 0.4 m step", p.global_position.y > 0.35 and p.global_position.x > 9.0, "at x %.2f y %.2f" % [p.global_position.x, p.global_position.y])
	await _reset(Vector3(6, 0.1, 20), -PI / 2.0)
	p.held["forward"] = true
	await _frames(ceili(4.6 / Player.WALK * 60))
	_check("does not step up a 0.6 m block", p.global_position.y < 0.1 and p.global_position.x < 9.0, "at x %.2f y %.2f" % [p.global_position.x, p.global_position.y])
	await _reset(Vector3(0, 0.1, 46), 0.0)                              # facing -z, up the 30° ramp (top 4 m)
	p.held["forward"] = true
	var top_y := 0.0
	for i in ceili(15.0 / Player.WALK * 60):
		await physics_frame
		top_y = maxf(top_y, p.global_position.y)
	_check("walks up a 30° slope", top_y > 3.9, "top %.2f m of 4.0" % top_y)
	await _reset(Vector3(0, 0.1, 66), 0.0)
	p.held["forward"] = true
	await _frames(ceili(9.2 / Player.WALK * 60))
	_check("does not walk up a 50° slope", p.global_position.y < 1.0, "y %.2f" % p.global_position.y)

	# --- walls ------------------------------------------------------------------------------------------------
	await _reset(Vector3(26, 0.1, 0), -PI / 2.0)
	p.held["forward"] = true
	p.held["sprint"] = true
	await _frames(120)
	_check("a wall stops the body (capsule 0.3 m)", p.global_position.x < 29.5 - 0.25 and p.global_position.x > 28.9, "x %.3f" % p.global_position.x)

	# --- camera -----------------------------------------------------------------------------------------------
	await _reset(Vector3(0, 0.1, 10), 0.0)
	await _frames(90)
	_check("third person: 4.6 m behind", absf(p.arm.spring_length - 4.6) < 0.05 and absf(p.arm.get_hit_length() - 4.6) < 0.1, "%.2f m" % p.arm.get_hit_length())
	_check("over the right shoulder (0.42 m)", absf(p.arm.position.x - 0.42) < 0.01, "%.2f" % p.arm.position.x)
	p.shoulder = -1.0
	await _frames(5)
	_check("Q swaps to the left shoulder", absf(p.arm.position.x + 0.42) < 0.01, "%.2f" % p.arm.position.x)
	p.first_person = true
	await _frames(5)
	var eye: Vector3 = p.cam.global_position - p.global_position
	_check("first person: eye at 1.66 m, body hidden", absf(eye.y - 1.66) < 0.02 and Vector2(eye.x, eye.z).length() < 0.02 and p.cam_hides_body, "eye %s" % str(eye))
	p.first_person = false
	await _reset(Vector3(29.5 - 1.2, 0.1, 0), PI / 2.0)               # back to the wall, looking away from it
	p.pitch = 0.0
	await _frames(60)
	_check("camera stops before a wall behind (no clipping)", p.cam.global_position.x < 29.5 - 0.15, "cam x %.2f (wall at 29.5)" % p.cam.global_position.x)
	await _reset(Vector3(29.5 - 0.35, 0.1, 0), 0.0)                    # right shoulder against the wall (+x)
	await _frames(30)
	_check("shoulder offset shortens against a wall at the side", p.cam.global_position.x < 29.5 - 0.1, "cam x %.2f arm x %.2f" % [p.cam.global_position.x, p.arm.position.x])
	await _reset(Vector3(0, 0.1, 296), 0.0)
	p.collision_mask = 4
	p.arm.collision_mask = 4
	p.indoor = true                                                       # interiors.gd sets this in the game
	await _frames(90)
	_check("indoors the camera pulls in to 2.6 m", absf(p.arm.spring_length - 2.6) < 0.1, "%.2f m" % p.arm.spring_length)
	p.jump()
	await _frames(10)
	_check("no jumping indoors (old insidePlay)", p.global_position.y < 0.05, "y %.2f" % p.global_position.y)
	_check("no bike indoors", not p.use_bike())
	await _reset(Vector3(0, 0.1, 291.2), PI)                            # facing +z, the indoor wall 1 m behind the camera's way
	p.collision_mask = 4
	p.arm.collision_mask = 4
	p.indoor = true                                                       # interiors.gd sets this in the game
	p.pitch = 0.0
	await _frames(60)
	_check("indoor wall behind: camera on the player's side", p.cam.global_position.z > 290.15, "cam z %.2f" % p.cam.global_position.z)

	# polish: slide laterally past an indoor jamb at a walk. Measure actual 3D
	# camera jerk at 60 Hz and check head-to-lens visibility every tick.
	p.drive = Vector3.RIGHT * 2.3
	var eyes: Array[Vector3] = []
	var worst := 0.0
	var blocked := 0
	for i in 245:
		await physics_frame
		var eye_at: Vector3 = p.cam.global_position
		eyes.append(eye_at)
		if i >= 3:
			worst = maxf(worst, (eyes[i] - 3.0 * eyes[i-1] + 3.0 * eyes[i-2] - eyes[i-3]).length())
		var sight := PhysicsRayQueryParameters3D.create(p._pivot.global_position, eye_at, 4)
		if not p.get_world_3d().direct_space_state.intersect_ray(sight).is_empty():
			blocked += 1
	_check("indoor jamb: rendered eye jerk below 0.12 m/frame³ with clear sight", worst < 0.12 and blocked == 0, "%.4f m/frame³, %d blocked" % [worst,blocked])

	# --- bike -------------------------------------------------------------------------------------------------
	await _reset(Vector3(100, 0.1, 180), 0.0)
	p.bike_pos = Vector3(102, 0, 180)
	p.bike_heading = 0.0
	_check("E near the bike mounts it", p.use_bike() and p.riding)
	p.held["forward"] = true
	v = await _speed(5.0, 1.0)
	_check("bike cruises at 7 m/s (grip 2.2 /s)", absf(v - 7.0) < 0.15, "%.2f m/s" % v)
	p.held["sprint"] = true
	v = await _speed(5.0, 1.0)
	_check("bike sprints at 11 m/s", absf(v - 11.0) < 0.25, "%.2f m/s" % v)
	p.held.clear()
	p.jump()
	await _frames(5)
	_check("no jumping on the bike", p.global_position.y < 0.05)
	await _frames(240)
	var at := p.global_position
	_check("E gets off; the bike stays where you were", p.use_bike() and not p.riding and p.bike_pos.distance_to(at) < 0.01)
	await _frames(5)
	_check("you step off to the side (0.7 m)", absf(p.global_position.distance_to(at) - 0.7) < 0.05, "%.2f m" % p.global_position.distance_to(at))
	p.global_position += Vector3(0, 0, 20)
	await _frames(5)
	_check("far from the bike, E does nothing", not p.use_bike())
	p.call_bike()
	_check("B calls the bike to your side (1.3 m)", absf(p.bike_pos.distance_to(p.global_position) - 1.3) < 0.05)
	_check("prompt says Ride next to it", p.prompt()[1] == "Ride")

	# --- Extras ---------------------------------------------------------------------------------------------
	await _reset(Vector3(0, 0.1, 0))
	p.extras.doubleJump = true
	p.jump()
	await _frames(20)
	var y1 := p.global_position.y
	p.jump()
	h = await _apex()
	_check("double jump (4.8 m/s, Extras on)", h > 0.6, "%.2f m higher from %.2f m" % [h, y1])
	await _reset(Vector3(0, 0.1, 0))
	p.extras.chargeJump = true
	p.held["charge"] = true
	await _frames(80)
	_check("charge fills in 1.1 s", p.charge > 0.99, "%.2f" % p.charge)
	var y_c := p.global_position.y
	p.held["charge"] = false
	h = await _apex(y_c)
	want = _old_apex(5.2 + 13.0)
	_check("full charge jump as the old game (%.2f m)" % want, absf(h - want) < 0.15, "%.2f m" % h)
	await _reset(Vector3(0, 0.1, 0))
	p.extras.chargeJump = true
	p.extras.glider = true
	p.held["charge"] = true
	await _frames(80)
	p.held["charge"] = false
	await _frames(70)                                                   # near the top
	p.held["jump"] = true
	await _frames(60)
	var fall := p.velocity.y
	_check("glider: hold jump, fall at 1.4 m/s", absf(fall + 1.4) < 0.01 and p.gliding, "vy %.2f" % fall)
	p.held.clear()
	await _frames(400)
	await _reset(Vector3(-25.0, 0.1, 0), PI / 2.0)                    # facing -x towards the 2 m ledge (x -28)
	p.extras.ledgeGrab = true
	p.held["forward"] = true
	# Take off within reach of the lip at the current walking speed.
	await _frames(ceili(1.7 / Player.WALK * 60))
	p.jump()
	var grabbed := false
	for i in 90:
		await physics_frame
		if p.toy == "hang":
			grabbed = true
			break
	p.held.clear()
	_check("ledge grab: catches the 2 m edge", grabbed, "y %.2f toy %s" % [p.global_position.y, p.toy])
	p.jump()
	await _frames(70)
	_check("climb up onto the ledge", absf(p.global_position.y - 2.0) < 0.1 and p.global_position.x < -28.2, "at x %.2f y %.2f" % [p.global_position.x, p.global_position.y])
	await _reset(Vector3(-59.0, 0.1, 15), 0.0)                         # along the long wall (on the -x side)
	p.extras.wallRun = true
	p.held["forward"] = true
	p.held["sprint"] = true
	await _frames(60)
	p.jump()
	var ran := false
	var t_air := 0
	for i in 200:
		await physics_frame
		if p.toy == "wallrun":
			ran = true
		if OS.has_environment("PLAYER_DEBUG"):
			print("WR ", i, " ", p.toy, " y=%.2f vy=%.2f x=%.2f z=%.2f sp=%.2f floor=%s" % [p.global_position.y, p.velocity.y, p.global_position.x, p.global_position.z, p.speed, p.is_on_floor()])
		if i > 3 and p.is_on_floor():
			break
		t_air += 1
	_check("wall run: sprinting along a wall in the air", ran, "air %.2f s (a plain jump: 0.74 s)" % (t_air / 60.0))
	_check("wall run keeps you up longer than a jump", t_air > 60)
	p.held.clear()
	await _reset(Vector3(0, 0.1, -55), 0.0)                             # the 25 m tower 20 m ahead
	p.extras.swing = true
	p.held["swing"] = true
	p.start_swing()
	_check("rope swing: a line to the tower", p.toy == "swing", "anchor %s" % str(p._anchor))
	await _frames(60)
	_check("swinging: off the ground", p.global_position.y > 1.0, "y %.2f" % p.global_position.y)
	p.held["swing"] = false
	await _frames(2)
	_check("letting go ends the swing", p.toy == "")
	await _frames(300)

	# --- sit and drive -----------------------------------------------------------------------------------------
	await _reset(Vector3(0, 0.1, 0))
	p.seat(Transform3D(Basis(), Vector3(0, 0.05, 0)), "sit")
	await _frames(20)
	_check("seated: stays put", p.sit_anim == "sit" and p.velocity.length() < 0.01)
	p.held["forward"] = true
	await _frames(5)
	_check("a move key stands you up", p.sit_anim == "")
	await _reset(Vector3(0, 0.1, 0))
	p.drive = Vector3(1.4, 0, 0)
	v = await _speed(0.2, 1.0)
	p.drive = Vector3.ZERO
	await _frames(2)
	_check("drive (tests) walks at the given speed and stops dead", absf(v - 1.4) < 0.03 and p.speed == 0.0, "%.3f m/s" % v)

	print("PLAYER TEST: %d checks, %d failed" % [lines.size(), fails])
	var f := FileAccess.open(ProjectSettings.globalize_path("res://shots/player/test_log.txt"), FileAccess.WRITE)
	if f:
		f.store_string("\n".join(lines) + "\nPLAYER TEST: %d checks, %d failed\n" % [lines.size(), fails])
	quit(1 if fails > 0 else 0)
