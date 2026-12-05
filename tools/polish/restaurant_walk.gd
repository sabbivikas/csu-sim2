extends Node
## Walk the new storefronts through the production player and collision world.
## Run tools/polish/test_restaurant_walk.sh for the full tour with an isolated offline wallet.
const Clock := preload("res://scripts/world/clock.gd")
const Menu := preload("res://scripts/food/catalog.gd")
var main: Node
var which: String
var out_dir: String
var failed := 0
var orders := 0
var player: CharacterBody3D

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	player = main.player
	while main._playable_ms < 0:
		await get_tree().physics_frame
	var file := FileAccess.get_file_as_string("res://world/manifest_parts/polish_restaurants.json")
	var manifest: Dictionary = JSON.parse_string(file)
	for row in manifest.chunks:
		Clock.set_local("2026-12-02T18:00")
		var scene: PackedScene = load(row.path)
		var room := scene.instantiate()
		var venue := str(room.get_meta("food_venue"))
		var door: Dictionary = room.get_meta("entrances")[0]
		_expect(venue, "baked street gate", room.get_meta("collision_pass", false) and room.find_child("Gate_E0", true, false) != null)
		room.free()
		var outward := Vector3(door.portal.z, 0, door.portal.w).normalized()
		var threshold := Vector3(door.portal.x, 0, door.portal.y)
		var outside := threshold + outward * 2.6
		var inside := threshold - outward * 1.80
		player.global_position = outside + Vector3.UP * 0.12
		player.velocity = Vector3.ZERO
		player.drive = Vector3.ZERO
		for frame in 1200:
			if frame > 45 and main.streamer.loaded.has(row.id): break
			await get_tree().physics_frame
		if not main.streamer.loaded.has(row.id):
			_expect(venue, "streaming", false)
			continue
		# The kitchen may close earlier than the building. Food-code hours gate the new model rooms.
		_expect(venue, "open dinner", main.interiors._open(door))
		var hours = main.features.hours
		_expect(venue, "named posted hours", hours.hours_text(door.hours).begins_with(venue))
		_expect(venue, "lit during dinner", hours.light(door.hours) > 0.9)
		var ok := await _walk(inside)
		_expect(venue, "walk inside", ok and _inside(row.id))
		await _settle(40)
		var display: Node3D = main.features.food.displays.get(venue)
		var shift := display.get_node_or_null("Shift") if display else null
		_expect(venue, "staff reached restaurant stations", shift != null and shift.has_room_stations)
		await _check_till(venue, manifest.counters[venue], main.streamer.loaded[row.id])
		_expect(venue, "return to entry aisle", await _walk(inside))
		Clock.set_local("2026-12-02T03:00")
		await _settle(35)
		_expect(venue, "closed after hours", not main.interiors._open(door))
		_expect(venue, "lights dim after closing", hours.light(door.hours) < 0.8)
		_expect(venue, "can leave when closed", await _walk(outside))
		await _settle(35)
		_expect(venue, "closed door blocks return", not await _walk(inside))
		var anchor: Array = Menu.Locations.ALL[venue]
		var near: Vector3 = anchor[0] + anchor[1] * 1.3
		near.y = 0
		Clock.set_local("2026-12-02T18:00")
		# The original outdoor ordering location must still be reachable on foot from the new entrance.
		await _walk(outside)
		_expect(venue, "walk to pickup", await _walk(near))
		await _settle(40)
		_expect(venue, "old checkout", main.features.food.nearby == venue)
	print("POLISH DINING WALK: ", manifest.chunks.size(), " rooms, ", orders, " purchases, ", failed, " failures")
	get_tree().quit(1 if failed else 0)

func _check_till(venue: String, entry: Dictionary, room: Node3D) -> void:
	var counter := Vector3(entry.counter[0], entry.counter[1], entry.counter[2])
	var normal := Vector3(entry.normal[0], 0, entry.normal[2])
	var customer := counter + normal * 1.15
	customer.y = player.global_position.y
	_expect(venue, "walk to indoor till", await _walk(customer))
	await _settle(35)
	var street: Vector3 = Menu.Locations.ALL[venue][0]
	var food = main.features.food
	_expect(venue, "checkout beyond outdoor pickup range", Vector2(customer.x - street.x, customer.z - street.z).length() > 3.4 and food.nearby == venue)
	var stock: Node3D = room.get_meta("polish_stock", null)
	_expect(venue, "food models on indoor counter", stock != null and stock.global_position.distance_to(counter) < 0.01 and not stock.get_meta("stock", {}).is_empty() and stock.has_node("StockedCounter"))
	# The isolated runner permits real purchases without spending a developer's offline balance.
	if ProjectSettings.get_setting("application/config/name") != "CSU Dining Walk QA": return
	food._interact()
	var selected: Button
	for control in food.choices.get_children():
		if control is Button and not control.disabled and control.text != "Close":
			selected = control
			break
	_expect(venue, "indoor till offers open menu", food.browsing == venue and food.panel.visible and selected != null)
	if not selected or food.browsing != venue or not food.panel.visible:
		food.panel.hide()
		return
	var previous_balance: int = food.economy.money()
	selected.pressed.emit()
	# The offline wallet commits immediately and emits its checkout result on the next frame.
	await get_tree().process_frame
	await get_tree().process_frame
	var meal: Dictionary = food.meal()
	var item := Menu.lookup(venue, meal.get("name", ""))
	_expect(venue, "confirmed indoor order and price", meal.get("venue") == venue and not item.is_empty() and previous_balance - food.economy.money() == item[1])
	if not meal.is_empty():
		orders += 1
		_expect(venue, "kitchen accepts confirmed order", food.preparing_until > Time.get_ticks_msec())
		while Time.get_ticks_msec() < food.preparing_until:
			await get_tree().process_frame
		food._interact()
		await get_tree().process_frame
		_expect(venue, "customer receives and eats order", food.meal().is_empty())

func _inside(id: String) -> bool:
	var pos := player.global_position
	var chunk: Node = main.streamer.loaded[id]
	var poly: PackedVector2Array = chunk.get_meta("zones")[0].poly
	return Geometry2D.is_point_in_polygon(Vector2(pos.x, pos.z), poly)

func _settle(frames: int) -> void:
	for _i in frames:
		await get_tree().physics_frame

func _walk(target: Vector3) -> bool:
	for frame in 230:
		var delta := target - player.global_position
		delta.y = 0
		if delta.length() < 0.15:
			player.drive = Vector3.ZERO
			player.velocity = Vector3.ZERO
			return true
		player.drive = delta.normalized() * minf(2.2, delta.length() * 4)
		player.yaw = atan2(-delta.x, -delta.z)
		await get_tree().physics_frame
	player.drive = Vector3.ZERO
	return false

func _expect(venue: String, check: String, ok: bool) -> void:
	if not ok:
		failed += 1
		var c := player.get_last_slide_collision()
		print("FAIL ", venue, " / ", check, " at ", player.global_position, " contact ", c.get_collider().get_path() if c else "")
