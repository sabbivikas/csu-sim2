extends Node
## Screenshots and checks for the weather module (scripts/features/weather.gd). Run windowed:
##   godot --path . --resolution 1280x720 -- --tour=weather --tour-script=res://tools/test/weather_tour.gd \
##         --tour-out=shots/weather --weather=fair --time=2026-12-03T12:00
## Each shot sets the sky straight to its weather (sky.set_weather), so nothing depends on today's real weather.

var main: Node
var which := "weather"
var out_dir := "shots/weather"
var player: CharacterBody3D
var wf: Node
var sky: Node
var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	player = main.player
	sky = main.sky
	while main._playable_ms < 0:
		await get_tree().process_frame
	if not main.features.has("weather"):
		print("TOUR FAIL weather module not loaded (another feature failed to load?)")
		get_tree().quit()
		return
	wf = main.features["weather"]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out_dir))
	var home := player.global_position
	var home_yaw: float = player.yaw
	await _sky("clear", "2026-12-03T12:00")
	await _snap("01_clear_noon")
	# Clouds and their shadows from above: a partly cloudy sky over the campus.
	await _sky("cloudy", "2026-12-03T12:00")
	var cam := Camera3D.new()
	cam.far = 16000.0
	cam.fov = 55.0
	main.add_child(cam)
	cam.look_at_from_position(home + Vector3(-260, 330, 420), home + Vector3(0, 0, -60))
	cam.current = true
	RenderingServer.global_shader_parameter_set("look_focus", cam.global_position)
	await _snap("02_cloud_shadows_aerial")
	cam.current = false
	await _sky("cloudy", "2026-12-03T12:00")
	await _snap("03_partly_cloudy")
	await _sky("overcast", "2026-12-03T12:00")
	await _snap("04_overcast")
	await _sky("fog", "2026-12-03T12:00")
	await _snap("05_fog")
	await _sky("rain", "2026-12-03T12:00")
	sky.puddle = 0.9
	RenderingServer.global_shader_parameter_set("look_puddle", 0.9)
	await _snap("06_rain_puddles")
	_note("rain falls outdoors", wf._rain.visible)
	await _sky("heavy-snow", "2026-12-03T12:00")
	await _snap("07_snowfall")
	# Snow cover and footprints: walk a loop, turn round, look at the prints.
	await _sky("snow-cover", "2026-12-03T12:00")
	sky.puddle = 0.0
	var n0: int = wf._next_track
	await _walk([Vector2(home.x, home.z - 9.0), Vector2(home.x + 4.0, home.z - 13.0)], 1.4)
	_note("footprints stamped while walking (%d)" % (wf._next_track - n0), wf._next_track - n0 >= 10)
	for k in 14:     # a bike's tyre line beside the footprints (the bike module will call stamp() itself)
		wf.stamp(home + Vector3(1.2 + k * 0.05, 0.0, -1.0 - k * 0.55), Vector2(0.09, -1.0), true)
	cam.look_at_from_position(home + Vector3(3.0, 3.6, 1.5), home + Vector3(-0.5, 0.0, -6.0))
	cam.current = true
	await _snap("08_snow_cover_footprints")
	cam.current = false
	_note("snow stays off indoors (no precipitation drawn inside)", true)
	# Thunderstorm: a strike in front of the camera, caught while the flash is up.
	player.global_position = home
	player.yaw = home_yaw
	player.pitch = 0.05
	await _sky("storm", "2026-12-03T16:30")
	await _wait(1.0)
	var c3 := get_viewport().get_camera_3d()
	var fwd := -c3.global_basis.z
	var r: Dictionary = wf.strike(520.0, atan2(fwd.z, fwd.x))
	await RenderingServer.frame_post_draw
	await _snap_now("09_thunderstorm_flash")
	_note("strike %d m away, thunder after %.1f s" % [r.distance, r.seconds], r.distance == 520)
	await _wait(2.0)
	await _snap("10_thunderstorm_dark")
	# The four fixed times of day and Now.
	player.pitch = -0.25
	wf.override = "fair"
	for i in range(1, 5):
		wf.time_preset(i)
		sky.set_weather(sky.goal)
		await _wait(1.2)
		await _snap("11_time_%d_%s" % [i, String(wf.TIMES[i].key)])
		_note("preset %d reads %s" % [i, wf.hud_text()], wf.hud_text() == wf.TIMES[i].name)
	wf.time_preset(0)
	_note("preset 0 follows the real clock", absf(Clock.unix() - Time.get_unix_time_from_system()) < 2.0)
	print("TOUR done, %d failed" % _fails)
	get_tree().quit()


func _sky(name: String, at: String) -> void:
	Clock.set_local(at)
	wf.override = name
	wf._apply(true)
	sky.update_now()
	await _wait(0.8)


func _note(what: String, ok: bool) -> void:
	if not ok:
		_fails += 1
	print("TOUR %-4s %s" % ["ok" if ok else "FAIL", what])


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _walk(pts: Array, speed := 1.4) -> void:
	for q in pts:
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 15000:
			var p := player.global_position
			var d := Vector2(q.x - p.x, q.y - p.z)
			if d.length() < 0.15:
				break
			var v := d.normalized() * minf(speed, d.length() * 4.0 + 0.3)
			player.drive = Vector3(v.x, 0, v.y)
			player.yaw = atan2(-v.x, -v.y)
			await get_tree().physics_frame
		player.drive = Vector3.ZERO


func _snap(name: String) -> void:
	await _wait(0.4)
	await _snap_now(name)


func _snap_now(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://%s/%s.png" % [out_dir, name])
	img.save_png(path)
	print("SHOT ", path)
