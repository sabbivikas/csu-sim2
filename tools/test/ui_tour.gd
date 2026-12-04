extends Node
## Screenshots and checks for the UI part (title, settings, minimap, full map, Viking Run, ambient). Run windowed:
##   godot --path . --resolution 1280x720 -- --title --tour=ui --tour-script=res://tools/test/ui_tour.gd \
##         --tour-out=shots/ui --time=2026-12-03T14:00 --weather=fair
## Phone layout (portrait): --resolution 405x720 ... --phone --tour=phone --tour-out=shots/ui/phone
## Prints "TOUR ok ..." / "TOUR FAIL ..." lines and "TOUR DONE n failures". Saves made by the checks are removed.

const C := preload("res://scripts/ui/common.gd")

var main: Node
var which := "ui"
var out_dir := "shots/ui"
var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out_dir))
	var ui = main.features.get("ui")
	var st = main.features.get("settings")
	var mm = main.features.get("minimap")
	var run = main.features.get("vikingrun")
	var amb = main.features.get("ambient")
	_note("modules loaded", ui != null and st != null and mm != null and run != null and amb != null)
	if ui == null or st == null or mm == null or run == null or amb == null:
		return _done()
	_note("title shown", ui.on_title())
	_note("player held on the title", main.player.frozen)
	await _wait(4.0)
	await _snap("01_title_flyover")
	while main._playable_ms < 0:
		await get_tree().process_frame
	await _wait(9.0)
	await _snap("02_title_ready_fenn")
	_note("Play enabled once playable", not ui._play.disabled)
	ui.play()
	_note("play frees the player", not main.player.frozen)
	while mm.texture == null:
		await get_tree().process_frame
	await _wait(1.5)
	await _snap("03_hud_minimap")
	# Settings
	st.open()
	_note("settings hold the player", main.player.frozen)
	await _snap("04_settings_controls")
	st._show_tab("Display")
	await _snap("05_settings_display")
	st._show_tab("Extras")
	await _snap("06_settings_extras")
	st._show_tab("Controls")
	st._listening = "forward"
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_I
	ev.keycode = KEY_I
	ev.pressed = true
	Input.parse_input_event(ev)
	await _wait(0.2)
	_note("rebind forward to I", st.keys.forward == "KeyI")
	_note("InputMap follows the rebind", InputMap.action_get_events(&"csu_forward").any(func(e): return e.physical_keycode == KEY_I))
	_note("old-style save has the key", (C.load_json("csu.settings") as Dictionary).get("keys", {}).get("forward") == "KeyI")
	_note("get() reads a setting", st.get("quality") == "auto")
	st.close()
	_note("closing frees the player", not main.player.frozen)
	for a in st.ACTIONS:
		st.keys[a[0]] = a[3]
	st._save()
	st._apply("keys")
	st.changed.emit("keys")
	# Quality
	st.set_value("quality", "low")
	await _wait(1.0)
	var q: Dictionary = st.quality_state()
	_note("low quality: scale 0.7, no shadows (%s)" % str(q), is_equal_approx(q.scale, 0.7) and not q.shadows)
	await _snap("07_quality_low")
	st.set_value("quality", "auto")
	await _wait(0.5)
	# Full map
	mm.open_full(true)
	await _wait(0.5)
	await _snap("08_full_map")
	mm.open_full(false)
	# Viking Run
	run.begin()
	_note("run started with 5 beacons", run.active and run.markers().size() == 5)
	var home: Vector3 = main.player.global_position
	main.player.drive = Vector3(0, 0, -3.0)    # walk north a little: footsteps
	await _wait(3.0)
	main.player.drive = Vector3.ZERO
	var lv: Dictionary = amb.levels()
	_note("ambient running, footsteps heard (%s)" % str(lv), lv.running and lv.steps > 0)
	await _snap("09_run_running")
	# Look at a beacon from a little way off
	var s0: Dictionary = run.stops[1]
	main.player.global_position = Vector3(s0.at.x + 30, 0.2, s0.at.y + 20)
	main.player.yaw = atan2(-(s0.at.x - main.player.global_position.x), -(s0.at.y - main.player.global_position.z))
	await _wait(2.0)
	await _snap("10_run_beacon")
	for s in run.stops:
		main.player.global_position = Vector3(s.at.x, 0.2, s.at.y)
		main.player.velocity = Vector3.ZERO
		await _wait(0.4)
	_note("run finished, best time saved (%s)" % str(run.best), not run.active and run.best.has("foot"))
	await _wait(0.6)
	await _snap("11_run_finished_banner")
	main.player.global_position = home
	# Clean up the saves this tour made
	for f in ["user://csu.run.json"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	_done()


func _note(what: String, ok: bool) -> void:
	print("TOUR %s %s" % ["ok" if ok else "FAIL", what])
	if not ok:
		_fails += 1


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _snap(name: String) -> void:
	await get_tree().process_frame       # not frame_post_draw: macOS stops drawing a hidden window and it never comes
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(ProjectSettings.globalize_path("res://%s/%s.png" % [out_dir, name]))
	print("TOUR shot %s" % name)


func _done() -> void:
	print("TOUR DONE %d failures" % _fails)
	get_tree().quit()
