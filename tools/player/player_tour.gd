extends Node
## Screenshots and live checks of the player in the real world (part "player"). Run windowed:
##   godot --path . --resolution 1280x720 -- --tour=main --tour-script=res://tools/player/player_tour.gd \
##         --tour-out=shots/player --time=2026-12-03T14:00
##   (portrait touch layout) godot --path . --resolution 390x844 -- --phone --tour=touch \
##         --tour-script=res://tools/player/player_tour.gd --tour-out=shots/player --time=2026-12-03T14:00
## which=main: the character outdoors, walking, left shoulder, first person, the bike, the glider, the rope swing.
## which=touch: the touch layout with the stick held (portrait or landscape by the window).

var main: Node
var which := "main"
var out_dir := "shots/player"
var p: CharacterBody3D
var _log: Array = []
var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	p = main.player
	while main._playable_ms < 0:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out_dir))
	await _wait(2.0)
	# Let the first streaming settle (chunks round the spawn, interiors, doorway cuts) before the walk, and start the
	# HUD's frame stats from here: the shots' fps line then shows play, not the load.
	var t0 := Time.get_ticks_msec()
	while (not main.streamer._queue.is_empty() or not main.streamer._pending.is_empty()) and Time.get_ticks_msec() - t0 < 20000:
		await get_tree().process_frame
	await _wait(1.0)
	main._frames.clear()
	if which == "swing":
		for e in p.EXTRAS:
			p.extras[e] = true
		for y in [0.0, PI / 2, PI, -PI / 2]:
			p.yaw = y
			p.heading = y
			p.held["swing"] = true
			p.start_swing()
			print("SWING yaw %.2f pos %s toy %s" % [y, str(p.global_position), p.toy])
			p.held.clear()
			await _wait(3.0)
		return
	if which == "touch":
		await _touch()
	else:
		await _main()
	print("PTOUR done, %d checks failed" % _fails)
	var f := FileAccess.open(ProjectSettings.globalize_path("res://%s/tour_%s_log.txt" % [out_dir, which]), FileAccess.WRITE)
	f.store_string("\n".join(_log) + "\n")
	get_tree().quit()


func _main() -> void:
	var home := p.global_position
	p.pitch = -0.18
	# 1. Walking outdoors, third person over the right shoulder.
	p.held["forward"] = true
	await _wait(1.6)
	p.yaw += PI                                        # look back at the character's face as it walks on
	await _wait(0.4)
	_note("walking at 2.3 m/s", absf(p.speed - 2.3) < 0.1, "speed %.2f" % p.speed)
	await _snap("01_character_walking")
	p.held.clear()
	await _wait(0.8)
	p.yaw += PI * 0.8
	await _wait(0.4)
	await _snap("02_character_standing_right_shoulder")
	p.shoulder = -1.0
	await _wait(0.4)
	await _snap("03_shoulder_swapped_left")
	p.shoulder = 1.0
	p.first_person = true
	await _wait(0.4)
	_note("first person hides the body", p.cam_hides_body)
	await _snap("04_first_person")
	p.first_person = false
	# 2. The bike: call it, get on, ride.
	p.call_bike()
	await _wait(0.3)
	await _snap("05_bike_parked")
	_note("E mounts the bike", p.use_bike() and p.riding)
	p.held["forward"] = true
	p.held["sprint"] = true
	await _wait(3.0)
	_note("riding fast", p.speed > 8.0, "speed %.2f" % p.speed)
	p.yaw = p.heading + PI * 0.75
	p.pitch = -0.2
	await _wait(0.3)
	await _snap("06_bike_riding")
	p.held.clear()
	await _wait(3.0)
	_note("E gets off", p.use_bike() and not p.riding)
	# 3. Extras: charge jump, then the glider.
	p.global_position = home + Vector3(0, 0.1, 0)
	for e in p.EXTRAS:
		p.extras[e] = true
	await _wait(0.5)
	p.held["charge"] = true
	await _wait(0.6)
	p.yaw = p.heading + PI * 0.7
	await _snap("07_charge_crouch")
	await _wait(0.6)
	p.held["charge"] = false
	await _wait(1.3)
	p.held["jump"] = true
	p.held["forward"] = true
	await _wait(1.2)
	_note("gliding", p.gliding, "vy %.2f y %.2f" % [p.velocity.y, p.global_position.y])
	p.yaw = p.heading + PI * 0.65
	p.pitch = 0.05
	await _wait(0.2)
	await _snap("08_glider")
	p.held.clear()
	await _until(func(): return p.is_on_floor(), 20.0)
	# 4. Rope swing towards the tall wall ahead.
	p.global_position = home + Vector3(0, 0.1, 0)
	p.yaw = PI / 2.0                                   # west: a wall 5.9 m away (north is only 2.6 m: too close, < 4 m)
	p.heading = PI / 2.0
	p.pitch = -0.1
	await _wait(0.6)
	p.held["swing"] = true
	p.start_swing()
	_note("rope swing hooked a wall", p.toy == "swing", "anchor %s" % str(p._anchor))
	p.yaw = PI / 2.0 - 0.9                            # from the side, looking up the rope
	p.pitch = 0.3
	await _wait(0.7)
	await _snap("09_rope_swing")
	p.held.clear()
	await _until(func(): return p.is_on_floor(), 20.0)
	for e in p.EXTRAS:
		p.extras[e] = false


func _touch() -> void:
	var touch: Control = main.features["player_extras"].touch if main.features.has("player_extras") else null
	_note("touch controls shown", touch != null and touch.is_visible_in_tree())
	if touch == null:
		return
	var sz := get_viewport().get_visible_rect().size
	await _snap("10_touch_%s" % ("portrait" if sz.y > sz.x else "landscape"))
	# Hold the stick: press in the left half, drag up past the rim (runs), and hold Jump.
	var start := Vector2(sz.x * 0.2, sz.y * 0.8)
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.position = start
	t.pressed = true
	get_viewport().push_input(t, true)
	var d := InputEventScreenDrag.new()
	d.index = 0
	d.position = start + Vector2(0, -sz.x * 0.2)
	d.relative = d.position - start
	get_viewport().push_input(d, true)
	await _wait(1.5)
	_note("stick pushed past the rim runs", p.speed > 5.0, "stick %s speed %.2f" % [str(p.stick), p.speed])
	await _snap("11_touch_stick_%s" % ("portrait" if sz.y > sz.x else "landscape"))
	var r: Rect2 = touch.button_rect("jump")
	var j := InputEventScreenTouch.new()
	j.index = 1
	j.position = r.get_center()
	j.pressed = true
	var y0 := p.global_position.y
	get_viewport().push_input(j, true)
	await _wait(0.25)
	_note("Jump button jumps", p.global_position.y > y0 + 0.3, "dy %.2f" % (p.global_position.y - y0))
	j = j.duplicate()
	j.pressed = false
	get_viewport().push_input(j, true)
	t = t.duplicate()
	t.pressed = false
	get_viewport().push_input(t, true)
	await _wait(0.5)
	_note("stick released stops", p.stick == Vector2.ZERO)


func _note(what: String, ok: bool, detail := "") -> void:
	var line := "PTOUR %-4s %s  %s" % ["ok" if ok else "FAIL", what, detail]
	if not ok:
		_fails += 1
	_log.append(line)
	print(line)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _until(f: Callable, timeout: float) -> void:
	var t0 := Time.get_ticks_msec()
	while not f.call() and Time.get_ticks_msec() - t0 < timeout * 1000.0:
		await get_tree().physics_frame


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://%s/%s.png" % [out_dir, name])
	img.save_png(path)
	_log.append("SHOT %s" % path)
	print("SHOT ", path)
	main._frames.clear()        # the capture (read-back and PNG encode, ~0.25 s) is the tour's, not the game's
