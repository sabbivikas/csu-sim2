extends SceneTree
## Run the real startup sequence in phone mode. The far-city shell and its detailed
## stadium must exchange places without changing the stadium's collision shapes.
const Quality := preload("res://scripts/life/mobile_quality.gd")
var failures := 0

func _initialize() -> void:
	launch.call_deferred()

func check(label: String, ok: bool) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func launch() -> void:
	if not "--phone" in OS.get_cmdline_user_args():
		quit(2)
		return
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	var game := current_scene
	for i in 5000:
		if game._playable_ms >= 0 and game.streamer.loaded.has("dt_far_city"):
			break
		await process_frame
	check("normal spawn reaches playable", game._playable_ms >= 0)
	var settings: Dictionary = game.features.settings.quality_state()
	check("automatic mobile preset", is_equal_approx(settings.cap, Quality.render_scale(game.get_window().size)))
	check("sun shadows off", not settings.shadows)
	check("MSAA off", game.get_viewport().msaa_3d == Viewport.MSAA_DISABLED)
	check("short camera far plane", game.player.cam.far == Quality.CAMERA_METRES)
	check("streamer detail budget", game.streamer.load_radius == Quality.STREAM_METRES)
	var id := "dt_lm_stadium"
	if game.streamer.loaded.has(id):
		var chunk: Node3D = game.streamer.loaded[id]
		var meta: Dictionary = game.streamer._chunk(id)
		var center := Vector3(meta.cx, 0, meta.cz)
		var distance := Quality.STREAM_METRES + Quality.LANDMARK_BONUS - 50.0
		Quality.update_shells(game.streamer, center + Vector3.RIGHT * (meta.r + distance + 1), distance)
		check("far view uses skyline proxy", not chunk.visible)
		Quality.update_shells(game.streamer, center + Vector3.RIGHT * (meta.r + distance - 1), distance)
		check("approach restores full stadium", chunk.visible)
	else:
		check("loaded actual stadium", false)
	print("PHONE QUALITY: %d failures" % failures)
	quit(1 if failures else 0)
