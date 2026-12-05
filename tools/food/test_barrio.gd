extends SceneTree
## profile=$(mktemp -d "$PWD/.godot/barrio.XXXXXX")
## env HOME="$profile" CFFIXED_USER_HOME="$profile" XDG_DATA_HOME="$profile/data" CSU_TEST_PROFILE="$profile" godot --headless --log-file "$profile/test.log" -s tools/food/test_barrio.gd -- --server=off --econ-offline --weather=off --time=2026-12-04T12:15 --inside-at=41.5,0,-82.55,1.57

const Barrio = preload("res://scripts/food/barrio.gd")
const Availability = preload("res://scripts/food/availability.gd")


func _init() -> void:
	_run.call_deferred()


func _fail(reason: String) -> void:
	printerr("BARRIO FAIL ", reason)
	quit(1)


func _run() -> void:
	var profile := OS.get_environment("CSU_TEST_PROFILE").simplify_path()
	if not profile.is_absolute_path() or not ProjectSettings.globalize_path("user://").begins_with(profile + "/") or FileAccess.file_exists("user://csu.econ.v1.json"):
		_fail("Use a fresh isolated save directory.")
		return
	var args := OS.get_cmdline_user_args()
	for flag in ["--server=off", "--econ-offline", "--weather=off", "--time=2026-12-04T12:15", "--inside-at=41.5,0,-82.55,1.57"]:
		if not args.has(flag):
			_fail("Missing " + flag)
			return
	if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene")) != OK:
		_fail("Could not start the game.")
		return
	await scene_changed
	var main := current_scene
	var deadline := Time.get_ticks_msec() + 60000
	while main._playable_ms < 0 or not main.streamer.loaded.has("in_BH"):
		if Time.get_ticks_msec() > deadline:
			_fail("Timed out loading Berkman Hall.")
			return
		await process_frame
	# Walk the simulated lobby from outside menu range to the old visitor point.
	var target := Vector3(35.95, 0, -82.55)
	var player: CharacterBody3D = main.player
	var start := player.global_position
	if start.distance_to(Barrio.ANCHOR[0]) <= 3.4:
		_fail("Route must start outside food interaction range.")
		return
	deadline = Time.get_ticks_msec() + 10000
	while player.global_position.slide(Vector3.UP).distance_to(target) > 0.15:
		if Time.get_ticks_msec() > deadline or absf(player.global_position.y) > 0.4:
			_fail("Walk-up blocked at " + str(player.global_position))
			return
		var delta := (target - player.global_position).slide(Vector3.UP)
		player.drive = delta.normalized() * minf(3.5, delta.length() * 4.0)
		await physics_frame
	player.drive = Vector3.ZERO
	print("BARRIO ROUTE ", start, " to ", player.global_position)
	# Let the service update its proximity, fixture and UI state at least twice.
	await create_timer(0.6).timeout
	var floor_node: Node3D = main.streamer.loaded["in_BH"].get_node_or_null("F1")
	if floor_node == null or not floor_node.is_visible_in_tree() or main.player.global_position.distance_to(Barrio.ANCHOR[0]) > 3.4:
		_fail("Visitor did not reach the former floor-one viewpoint.")
		return
	var meshes := floor_node.find_children("*", "MeshInstance3D", true, false)
	if meshes.is_empty() or floor_node.find_child("HistoricalBarrio", true, false) != null:
		_fail("Expected the existing Berkman architecture with no food installation.")
		return
	var food: Node = main.features.food
	var econ: Node = main.features.economy
	if econ.mode != "offline" or main.features.net.has_relay() or not food.meal().is_empty():
		_fail("Expected a fresh offline economy and empty hands.")
		return
	if Availability.operating(Barrio.VENUE) or Availability.open_at(Barrio.VENUE) or not Availability.open_at("market_0"):
		_fail("Expected Barrio unavailable and Marketplace serving Friday lunch.")
		return
	if food.displays.has(Barrio.VENUE) or food.guests.has(Barrio.VENUE) or not food.nearby.is_empty() or food.button.is_visible_in_tree():
		_fail("A food display, guest or checkout prompt appeared at this viewpoint.")
		return
	for down in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_Y
		key.pressed = down
		root.push_input(key, true)
	await process_frame
	if food.panel.visible or not food.browsing.is_empty():
		_fail("Food interaction opened a menu at the former counter.")
		return
	var before: Dictionary = econ.me().duplicate(true)
	var response := []
	econ.result.connect(func(action, ok, message, _state):
		if action == "food.buy": response.assign([ok, message])
	, CONNECT_ONE_SHOT)
	econ.request("food.buy", {"venue": Barrio.VENUE, "item": "Barbacoa beef taco"})
	deadline = Time.get_ticks_msec() + 5000
	while response.is_empty() and Time.get_ticks_msec() < deadline:
		await process_frame
	if response.is_empty() or response[0] or econ.me() != before:
		_fail("Expected a rejected purchase and unchanged player state.")
		return
	print("BARRIO PASS: Berkman F1 has %d mesh instances, zero Barrio displays or guests, no menu, rejected checkout preserved player state." % meshes.size())
	quit()
