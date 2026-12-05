extends SceneTree
## Verify the props rendered during a meal without starting a campus or using a player save.
const Diners := preload("res://scripts/food/diners.gd")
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


func _run() -> void:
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
	print("DINER TEST: %d failures" % failures)
	quit(int(failures > 0))
