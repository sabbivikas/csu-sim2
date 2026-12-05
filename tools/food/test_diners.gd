extends SceneTree
## Verify meal sources, visible props and distance-based animation without touching a save.
## godot --headless -s tools/food/test_diners.gd -- --diner-bench
const Diners := preload("res://scripts/food/diners.gd")
const TableGuest := preload("res://scripts/food/table_guest.gd")
const PickupGuest := preload("res://scripts/food/pickup_guest.gd")
const Crowd := preload("res://scripts/people/crowd_mm.gd")
const Clips := preload("res://scripts/people/clips.gd")

var crowd := Crowd.new()
var diners := Diners.new()
var room := {"kind": "dining", "num": "SC Viking Marketplace", "ids": {}, "eat": {}}
var sites := {"student_center": {"rooms": [room]}}
var failures := 0


func _init() -> void:
	_run.call_deferred()


func _expect_count(shape: String, expected: int) -> void:
	var batch: Dictionary = diners._batches.get(shape, {})
	var found: int = batch.mm.visible_instance_count if not batch.is_empty() else 0
	if found != expected:
		failures += 1
		printerr("%s: expected %d rendered copies, found %d" % [shape, expected, found])


func _check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr("DINER FAIL: ", why)


func _run() -> void:
	Clock.set_local("2026-12-04T12:15")
	room.places = [{"key": "viking_marketplace", "open": true}]
	Clips.sync_load = true
	Clips.request()
	crowd.indoor = true
	root.add_child(crowd)
	crowd.set_process(false)
	root.add_child(diners)

	# These two clock phases put one seated diner in a bite and the other in a sip.
	for seat in 2:
		var id := crowd.add(Crowd.wardrobe_look(seat), Transform3D.IDENTITY, "sit_eat", 0)
		crowd._people[id].t = 3.0
		room.ids[seat] = id
		room.eat[seat] = 90.0 + seat * 5.0
	var carrier := crowd.add(Crowd.wardrobe_look(2), Transform3D.IDENTITY, "carry_tray", 0)
	var dish := diners.dish_for_counter("chick_fil_a", carrier)
	crowd._people[carrier].food_dish = dish
	var walkers := [{"carry": true, "food_tray": true, "id": carrier}]
	diners.sync(crowd, sites, walkers, 0)
	_expect_count("tray_" + dish, 1)
	_expect_count("bite", 1)
	_expect_count("cup", 2)

	# The same person's tray disappears and their selected meal appears at the table.
	room.eat[2] = 80.0
	room.ids[2] = carrier
	crowd.set_anim(carrier, "sit_eat")
	diners.sync(crowd, sites, [], 0)
	_expect_count("tray_" + dish, 0)
	_expect_count("meal_" + dish, 1)
	var drink := diners.Props.drink_for(dish)
	_expect_count(drink, 3 if drink == "cup" else 1)

	room.eat[2] = 4.0
	diners.sync(crowd, sites, [], 0)
	_expect_count("meal_" + dish, 0)
	_expect_count("empty_plate", 1)
	room.eat.erase(2)
	room.ids.erase(2)
	diners.sync(crowd, sites, [], 0)
	_expect_count("empty_plate", 0)
	diners.sync(crowd, {}, [], 0)
	for shape in diners._batches:
		_expect_count(shape, 0)
	_lod_and_service()
	_guests()
	if OS.get_cmdline_user_args().has("--diner-bench"):
		_benchmark()
	print("DINER TEST: %d failures" % failures)
	quit(int(failures > 0))


func _lod_and_service() -> void:
	# Start a fresh table with a closed room counter, a historical counter that the
	# room mistakenly marks open, and an open counter in a different dining room.
	var person_id := crowd.add(Crowd.wardrobe_look(5), Transform3D.IDENTITY, "sit_eat")
	var p: Dictionary = crowd._people[person_id]
	var places := [{"key": "chick_fil_a", "open": false}, {"key": "Barrio", "open": true}]
	var table := {"kind": "dining", "num": "SC Cafe Atrium", "ids": {0: person_id}, "eat": {0: 100.0}, "places": places}
	var local_sites := {"hall": {"rooms": [table, {"kind": "dining", "eat": {}, "places": room.places}]}}
	diners.sync(crowd, local_sites, [], 0)
	_check(not p.has("food_dish"), "Unserved diner acquired a dish from a closed or different counter")
	places[0].open = true
	Clock.set_local("2026-12-04T03:00")
	diners.sync(crowd, local_sites, [], 0)
	_check(not p.has("food_dish"), "Stale room flag served an after-hours order")
	Clock.set_local("2026-12-04T12:15")
	diners.sync(crowd, local_sites, [], 0)
	var dish: String = p.get("food_dish", "")
	_check(Diners.Props.Signatures.info(dish).get("venue") == "chick_fil_a", "Initial meal must come from the open counter in this room")
	if dish.is_empty(): return
	places[0].open = false
	p.t = 0.0
	diners.sync(crowd, local_sites, [], 0)
	var rest: Transform3D = p.grip_xf
	p.t = 3.0
	diners.sync(crowd, local_sites, [], 0)
	_check(not rest.is_equal_approx(p.grip_xf), "Nearby food must follow the baked hand poses")
	_expect_count("meal_" + dish, 1)
	diners.sync(crowd, local_sites, [], 0, Vector3(20,0,0))
	_check(diners._hands.is_empty(), "Middle distance should retain just the table setting")
	_expect_count("meal_" + dish, 1)
	_expect_count(p.food_drink, 1)
	diners.sync(crowd, local_sites, [], 0, Vector3(50,0,0))
	_expect_count("meal_" + dish, 0)
	diners.sync(crowd, local_sites, [], 0)
	_expect_count("meal_" + dish, 1)
	_check(p.food_dish == dish and diners._hands.size() == 1, "Walking back must restore the same meal and gesture")
	for id in 12:
		var food := Diners.dish_for_counter("viking_marketplace", id)
		var venue: String = Diners.Props.Signatures.info(food).get("venue", "")
		var rows := Diners.Props.Signatures.items(venue).filter(func(row): return row[2] == food)
		_check(rows.size() == 1 and Diners.Availability.serves(venue, rows[0][0]), "Marketplace assigned a dish outside lunch service")


func _guests() -> void:
	var venue := "Subway"
	var rows := Diners.Props.Signatures.items(venue)
	var parent := Node3D.new()
	root.add_child(parent)
	var frame := Node3D.new()
	frame.name = "Frame"
	parent.add_child(frame)
	parent.set_meta("zones", [{"poly": PackedVector2Array([Vector2(-3,0), Vector2(3,0)])}])
	var guest: Node3D = TableGuest.at_counter(parent, venue, rows)
	var camera := Camera3D.new()
	parent.add_child(camera)
	camera.make_current()
	camera.global_position = guest.global_position + Vector3.UP
	guest.elapsed = 5.2
	guest._process(1.0 / 30)
	_check(guest.held.visible and guest.held.mesh != null and guest.person.anim == "sit_eat", "Close guest should lift the order")
	var before: float = guest.person._t
	guest._process(0.005)
	_check(is_equal_approx(guest.person._t, before) and not guest.person.is_processing(), "Guest skeleton ran between pose samples")
	camera.position = Vector3(20, 2, 0)
	guest._process(0.05)
	before = guest.person._t
	guest._process(0.04)
	_check(is_equal_approx(guest.person._t, before), "Distant guest stayed at close-up cadence")
	guest.elapsed = 70.0
	guest._process(0.2)
	_check(not guest.person.visible and not guest.held.visible, "Departed table guest still visible")
	before = guest.person._t
	guest._process(0.5)
	_check(is_equal_approx(before, guest.person._t), "Empty restaurant seat evaluated a rig")
	var pickup: Node3D = PickupGuest.make(frame, venue, rows)
	pickup.elapsed = 4.0
	pickup._process(0.2)
	_check(pickup.held.visible and pickup.held.mesh != null and pickup.person.anim == "carry_tray", "Takeaway guest did not collect an order")
	pickup.elapsed = 17.0
	pickup._process(0.2)
	_check(not pickup.person.visible and not pickup.held.visible and not pickup.person.is_processing(), "Absent takeaway guest entered the animation loop")
	parent.free()


## Same 60 Hz path as the indoor tick, timing only food synchronization after warmup.
## Include all frames, including cheap skipped ones. Timing is informational across machines.
func _benchmark() -> void:
	var table := {"kind": "dining", "num": "bench", "ids": {}, "eat": {}, "places": [{"key": "chick_fil_a", "open": true}]}
	var scene := {"hall": {"rooms": [table]}}
	var walkers := []
	var diners_in_scene := []
	for i in 124:
		var seated := i < 120
		var origin := Vector3((i % 12 - 4) * 2.1, 0, 2.1 + int(i / 12) * 2.1)
		var anim := "sit_eat" if i % 3 != 0 else "sit_talk"
		var id := crowd.add(Crowd.wardrobe_look(i), Transform3D(Basis.IDENTITY, origin), anim if seated else "carry_tray", 0.0 if seated else 1.0)
		var person: Dictionary = crowd._people[id]
		person.food_dish = "b_original"
		diners_in_scene.append(person)
		if seated:
			table.eat[i] = 120.0 + i
			table.ids[i] = id
		else:
			walkers.append({"id": id, "food_tray": true, "carry": true})
	var times := []
	var dt := 1.0 / 60.0
	diners.sync(crowd, scene, walkers, 0)
	for frame in 1260:
		for person in diners_in_scene:
			person.t = fmod(person.t + dt, Diners.Anim.LOOP)
		for walker in walkers:
			var person: Dictionary = crowd._people[walker.id]
			person.xf.origin.x += dt
			person.phase = fmod(person.phase + dt, TAU)
		for i in table.eat:
			table.eat[i] -= dt
		var start := Time.get_ticks_usec()
		diners.sync(crowd, scene, walkers, dt)
		if frame >= 60: times.append(Time.get_ticks_usec() - start)
	times.sort()
	print("DINER BENCH 120 seats + 4 carriers, microseconds/frame: mean %.1f, p95 %d, p99 %d" % [
		times.reduce(func(a, b): return a + b, 0) / float(times.size()),
		times[int(0.95 * times.size())], times[int(0.99 * times.size())]])
