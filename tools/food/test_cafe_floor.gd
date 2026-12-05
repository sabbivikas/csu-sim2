extends SceneTree
## Start the native game at Friday lunch, just inside the Euclid entrance.
## profile=$(mktemp -d "$PWD/.godot/cafe-floor.XXXXXX")
## env HOME="$profile" CFFIXED_USER_HOME="$profile" XDG_DATA_HOME="$profile/data" CSU_TEST_PROFILE="$profile" godot --headless -s tools/food/test_cafe_floor.gd -- --server=off --econ-offline --weather=off --time=2026-12-04T12:15 --inside-at=-13.27,0,64.05,0

const Catalog = preload("res://scripts/food/catalog.gd")
const HALL := "in_SC_hall"
const VENUES := ["starbucks", "chick_fil_a"]
const FORMER_TOPS := [Vector3(6.016813, 5.69, 34.891533), Vector3(5.074344, 5.69, 27.450987)]
var main: Node
var food: Node
var economy: Node
var player: CharacterBody3D


func _init() -> void:
	_run.call_deferred()


func fail(reason: String) -> bool:
	printerr("CAFE FLOOR FAIL: ", reason)
	quit(1)
	return false


func until(check: Callable, description: String, seconds := 10) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000
	while not check.call():
		if Time.get_ticks_msec() > end:
			return fail(description)
		await process_frame
	return true


func surface(point: Vector3, depth: float) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(point, point + Vector3.DOWN * depth, 4)
	return player.get_world_3d().direct_space_state.intersect_ray(ray)


func walk(target: Vector3) -> bool:
	var end := Time.get_ticks_msec() + 15000
	while true:
		var delta := (target - player.global_position).slide(Vector3.UP)
		if absf(player.global_position.y) > 0.25 or Time.get_ticks_msec() > end:
			return fail("Ground-floor approach blocked from %s to %s" % [player.global_position, target])
		if delta.length() < 0.18:
			break
		player.drive = delta.normalized() * minf(3.5, 4.0 * delta.length())
		await physics_frame
	player.drive = Vector3.ZERO
	return true


func check_fixtures(hall: Node3D, venue: String) -> bool:
	var matches: Array = hall.get_meta("dining").filter(func(d): return d.key == venue)
	if matches.size() != 1:
		return fail("%s has %d service entries" % [venue, matches.size()])
	var d: Dictionary = matches[0]
	var loc: Array = Catalog.Locations.ALL[venue]
	if d.floor != 0 or not is_zero_approx(d.at.y) or loc[2] != HALL or not d.countertop.is_equal_approx(loc[0]) or not d.guest_normal.is_equal_approx(loc[1]):
		return fail("Baked fixture and generated menu disagree for " + venue)
	var top: Vector3 = loc[0]
	var hit := surface(top + Vector3.UP * 0.15, 0.3)
	if absf(top.y - 1.09) > 0.01 or hit.is_empty() or absf(hit.position.y - top.y) > 0.05:
		return fail("Missing physical countertop below menu samples for " + venue)
	var floor_hit := surface(d.at + Vector3.UP, 1.3)
	if floor_hit.is_empty() or absf(floor_hit.position.y) > 0.05 or floor_hit.normal.y < 0.98:
		return fail("Missing flat guest floor for " + venue)
	if d.shutters.size() != 1 or d.boards.size() != 1:
		return fail("Missing board or shutter for " + venue)
	var shutter: MeshInstance3D = hall.get_node(d.shutters[0])
	var board: Label3D = hall.get_node(d.boards[0])
	var signs := hall.find_children("*", "Label3D", true, false).filter(func(label): return label.text == d.name)
	if signs.size() != 1 or signs[0].global_position.distance_to(top) > 2.1:
		return fail("Expected one counter sign in the ground-floor bay for " + venue)
	var shutter_center := shutter.to_global(shutter.get_aabb().get_center())
	if shutter_center.distance_to(top) > 1.1 or board.global_position.distance_to(top) > 2 or shutter.visible or not board.text.begins_with("Open"):
		return fail("Friday lunch shutter or live board at wrong state/position for " + venue)
	return true


func pickup(venue: String) -> bool:
	if not await until(func(): return food.nearby == venue and food.button.is_visible_in_tree() and not food.button.disabled, "Missing menu for " + venue):
		return false
	var row: Array = Catalog.items(venue)[0]
	var before: int = economy.money()
	var receipts: int = economy.me().ledger.size()
	food.button.pressed.emit()
	var buy: Button
	for control in food.choices.get_children():
		if control is Button and control.text.begins_with(str(row[0]) + "   "):
			buy = control
	if not food.panel.visible or buy == null or buy.disabled:
		return fail("Missing enabled menu choice for " + venue)
	buy.pressed.emit()
	var expected := {"venue": venue, "name": row[0], "shape": row[2]}
	if not await until(func(): return food.meal() == expected and food.carried_kind == row[2] and food.carried.is_visible_in_tree(), "Missing held purchase for " + venue):
		return false
	if food.carried.mesh == null or economy.money() != before - row[1] or economy.me().ledger.size() != receipts + 1 or economy.me().ledger.back()[1] != -row[1]:
		return fail("Checkout debit, receipt or pickup mesh incorrect for " + venue)
	print("CAFE PICKUP ", venue, " at ", player.global_position, " item=", row[0], " cents=", row[1])
	food.button.pressed.emit()
	return await until(func(): return food.meal().is_empty() and food.bite_time <= 0 and not food.button.disabled, "Could not finish meal from " + venue)


func _run() -> void:
	var profile := OS.get_environment("CSU_TEST_PROFILE").simplify_path()
	if not profile.is_absolute_path() or not ProjectSettings.globalize_path("user://").begins_with(profile + "/") or FileAccess.file_exists("user://csu.econ.v1.json"):
		fail("Use a fresh isolated profile as shown in the header.")
		return
	for flag in ["--server=off", "--econ-offline", "--weather=off", "--time=2026-12-04T12:15", "--inside-at=-13.27,0,64.05,0"]:
		if not OS.get_cmdline_user_args().has(flag):
			fail("Missing " + flag)
			return
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	main = current_scene
	food = main.features.food
	economy = main.features.economy
	player = main.player
	if not await until(func(): return main._playable_ms >= 0 and main.streamer.loaded.has(HALL) and economy.mode == "offline", "Native SC chunk did not stream at startup", 60):
		return
	await physics_frame
	var hall: Node3D = main.streamer.loaded[HALL]
	var site: Dictionary = main.features.crowds.indoor._site(HALL, hall)
	var cafe := []
	for room in site.rooms:
		if room.num == "SC Cafe Atrium":
			cafe = room.places.map(func(p): return p.key)
			if room.seats.size() != 24 or absf(room.fy) > 0.05:
				fail("Expected 24 floor-one dining seats, got %d at %.2f" % [room.seats.size(), room.fy])
				return
	if cafe.size() != 2 or not ("starbucks" in cafe and "chick_fil_a" in cafe):
		fail("Cafe crowd missing a serving counter: " + str(cafe))
		return
	for venue in VENUES:
		if not check_fixtures(hall, venue): return
	# Walk from the Euclid entrance along the main aisle and across both queue fronts.
	var normal: Vector3 = Catalog.Locations.ALL.chick_fil_a[1]
	var along := Vector3.UP.cross(normal)
	var first: Vector3 = Catalog.Locations.ALL.chick_fil_a[0]
	if not await walk(first + normal * 1.36 + along * 6): return
	for venue in ["chick_fil_a", "starbucks"]:
		var loc: Array = Catalog.Locations.ALL[venue]
		if not await walk(loc[0] + loc[1] * 1.36): return
		if venue == "chick_fil_a":
			var jobs: Node = main.features.jobs
			if not await until(func(): return jobs._near.get("id") == "cfa" and jobs._prompt.is_visible_in_tree() and jobs._prompt.text.contains("Chick-fil-A"), "Missing Chick-fil-A job prompt at the counter"):
				return
			var at: Array = jobs._near.at
			var check_in := Vector3(at[0], at[1], at[2])
			if player.global_position.distance_to(check_in) > 0.25:
				fail("Walk-up ended away from the job check-in at " + str(check_in))
				return
			print("CAFE JOB CHECK-IN ", check_in, " prompt=", jobs._prompt.text)
		if not await pickup(venue): return
	# Probe the former physical counters and visit their old customer positions on floor two.
	for top in FORMER_TOPS:
		var hit := surface(top + Vector3.UP * 0.3, 1.65)
		if hit.is_empty() or absf(hit.position.y - 4.6) > 0.05:
			fail("Old upstairs counter geometry remains at " + str(top))
			return
		player.global_position = Vector3(top.x - 1.4, 4.65, top.z + 0.18)
		player.velocity = Vector3.ZERO
		await create_timer(0.65).timeout
		if main.features.jobs._near.get("id") == "cfa":
			fail("Chick-fil-A job check-in still available upstairs")
			return
		if absf(player.global_position.y - 4.6) > 0.1 or food.nearby != "" or food.button.is_visible_in_tree():
			fail("Unexpected upstairs purchase point or missing floor at " + str(player.global_position))
			return
	Clock.set_local("2026-12-04T03:00")
	await create_timer(1.2).timeout
	for d in hall.get_meta("dining"):
		if d.key in VENUES:
			if not hall.get_node(d.shutters[0]).visible or not hall.get_node(d.boards[0]).text.begins_with("Closed"):
				fail("Ground-floor shutter or board did not close overnight for " + str(d.key))
				return
	print("CAFE FLOOR PASS: both physical counters, crowd seats, shutters, menu boards, walk-up purchases and former upstairs sites")
	quit(0)
