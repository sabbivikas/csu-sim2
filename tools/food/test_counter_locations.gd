extends SceneTree
## In a fresh CSU_TEST_PROFILE, run --headless --max-fps 30 --script tools/food/test_counter_locations.gd
## with -- --server=off --econ-offline --weather=off --time=2026-12-04T12:15 --notitle.
## Approach each counter from its customer side in the normal streamed campus; no change to the save.
const Availability = preload("res://scripts/food/availability.gd")
const Catalog = preload("res://scripts/food/catalog.gd")
var main: Node
var food: Node
var failures := 0

func _init() -> void:
	_run.call_deferred()

func _wait(test: Callable, seconds: int) -> bool:
	var deadline := Time.get_ticks_msec() + seconds * 1000
	while not test.call():
		if Time.get_ticks_msec() >= deadline: return false
		await process_frame
	return true

func _run() -> void:
	var profile := OS.get_environment("CSU_TEST_PROFILE").simplify_path()
	if not profile.is_absolute_path() or not ProjectSettings.globalize_path("user://").begins_with(profile + "/"):
		printerr("Use a disposable profile for this tour.")
		quit(1)
		return
	for flag in ["--server=off", "--econ-offline", "--weather=off", "--notitle", "--time=2026-12-04T12:15"]:
		if flag not in OS.get_cmdline_user_args():
			printerr("Missing tour switch ", flag)
			quit(1)
			return
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	main = current_scene
	food = main.features.food
	if not await _wait(func(): return main._playable_ms >= 0, 90):
		printerr("World did not start")
		quit(1)
		return
	var starting_balance: int = main.features.economy.money()
	for venue in Catalog.Locations.ALL:
		var anchor: Array = Catalog.Locations.ALL[venue]
		var point: Vector3 = anchor[0] + anchor[1] * 1.40
		point.y = maxf(0.1, point.y - 1.02)
		_place(point)
		if anchor[2] != "":
			if not await _wait(func(): return main.streamer.loaded.has(anchor[2]), 25):
				_error(venue, "interior chunk failed to stream")
				continue
			_place(point)
		if venue == "Barrio":
			# Let the service process the visitor's position before checking its absence.
			await create_timer(0.4).timeout
			if food.displays.has(venue) or food.nearby == venue:
				_error(venue, "former counter still offers food service")
			continue
		# A streamed interior can construct its counter one tick before showing the floor.
		if not await _wait(func():
			var node: Node3D = food.displays.get(venue)
			return is_instance_valid(node) and node.is_visible_in_tree(), 6):
			_error(venue, "counter fixture missing at the customer position")
			continue
		var display: Node3D = food.displays[venue]
		var frame := display.get_node_or_null("Frame") as MeshInstance3D
		var full := display.get_node_or_null("StockedCounter") as MeshInstance3D
		var stock: Dictionary = display.get_meta("stock", {})
		if frame == null or frame.mesh.get_surface_count() != 1:
			_error(venue, "counter fixture is missing")
		if not Availability.open_at(venue):
			if display.get_meta("serving_period") != "closed" or full != null or not stock.is_empty() \
					or not display.find_children("*", "Label3D", false, false).is_empty():
				_error(venue, "closed counter still has food or a price label")
			print("Visited closed counter ", venue)
			continue
		if full == null or full.mesh.get_surface_count() != 1 or stock.is_empty():
			_error(venue, "open counter has no merged food stock")
		if not await _wait(func(): return food.nearby == venue and food.button.is_visible_in_tree(), 6):
			_error(venue, "counter out of reach at %s (nearest %s)" % [main.player.global_position, food.nearby])
			continue
		food.button.pressed.emit()
		var choices: Array = food.choices.get_children().filter(func(node): return node is Button and node.text != "Close")
		if not food.panel.visible or choices.size() != Catalog.items(venue).size():
			_error(venue, "menu has the wrong number of choices")
		food.panel.hide()
		print("Visited ", venue, " with ", choices.size(), " menu choices")
	var balance: int = main.features.economy.money()
	if balance != starting_balance: _error("tour", "reading menus changed the starting balance")
	print("COUNTER LOCATIONS: %d venues, %d failures" % [Catalog.Locations.ALL.size(),failures])
	quit(int(failures > 0))

func _place(point: Vector3) -> void:
	main.player.global_position = point
	main.player.velocity = Vector3.ZERO

func _error(venue: String, detail: String) -> void:
	failures += 1
	printerr("FAIL ", venue, " — ", detail)
