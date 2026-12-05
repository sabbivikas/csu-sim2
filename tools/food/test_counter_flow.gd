extends SceneTree
## Run from the project root. Use a new disposable profile on every run (macOS or Linux).
## profile=$(mktemp -d "$PWD/.godot/counter-flow.XXXXXX")
## env HOME="$profile" CFFIXED_USER_HOME="$profile" XDG_DATA_HOME="$profile/data" CSU_TEST_PROFILE="$profile" godot --single-window --resolution 1280x720 --log-file "$profile/godot.log" --script tools/food/test_counter_flow.gd -- --server=off --econ-offline --weather=off --time=2026-12-04T12:15 --inside-at=-35.72,4.6,29.59,-1.70 --counter-shots
## Omit --counter-shots to skip PNG output. The popup hit-test uses a rendered window.

const VENUE := "market_0"
var breakfast_name := ""
var lunch_name := ""
const Catalog = preload("res://scripts/food/catalog.gd")
const SHOTS := "res://shots/codex"
var main: Node
var food: Node
var economy: Node


func _init() -> void:
	_run.call_deferred()


func _fail(reason: String) -> void:
	printerr("COUNTER FLOW FAIL: ", reason)
	if is_instance_valid(food):
		printerr("  counter=", food.nearby, " menu=", food.panel.visible,
			" button=", food.button.text, " pending=", food.pending,
			" held=", food.meal(), " feedback=", food.message.text)
	quit(1)


func _wait_for(test: Callable, description: String, seconds: int = 8) -> bool:
	var deadline := Time.get_ticks_msec() + seconds * 1000
	while not test.call():
		if Time.get_ticks_msec() >= deadline:
			_fail("Timed out waiting for " + description)
			return false
		await process_frame
	return true


# Dispatch clicks through the actual window hit-test, including popup clipping and disabled controls.
func _click(button: Button) -> void:
	# Containers and embedded windows apply their final layout at draw time.
	await RenderingServer.frame_post_draw
	var viewport := button.get_viewport()
	var pos := button.get_global_transform_with_canvas() * (button.size * 0.5)
	if viewport is Window and viewport != root:
		pos += Vector2(viewport.position)
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	root.push_input(motion, true)
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = pos
		click.global_position = pos
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(click, true)


func _capture(label_text: String) -> bool:
	if not OS.get_cmdline_user_args().has("--counter-shots"):
		return true
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var err := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
	if err != OK or image == null or image.save_png(SHOTS + "/counter_" + label_text + ".png") != OK:
		_fail("Could not capture " + label_text)
		return false
	return true


func _run() -> void:
	var profile := OS.get_environment("CSU_TEST_PROFILE").simplify_path()
	if not profile.is_absolute_path() or not profile.get_file().begins_with("counter-flow.") \
			or not ProjectSettings.globalize_path("user://").begins_with(profile + "/") \
			or FileAccess.file_exists("user://csu.econ.v1.json"):
		_fail("Start with a fresh isolated profile as shown in the script header.")
		return
	var switches := {}
	for arg in OS.get_cmdline_user_args():
		switches[arg.get_slice("=", 0)] = arg
	for setting in ["--server=off", "--econ-offline", "--weather=off"]:
		if switches.get(setting.get_slice("=", 0)) != setting:
			_fail("Missing offline switch " + setting)
			return
	if switches.get("--time") != "--time=2026-12-04T12:15":
		_fail("Run at Friday lunch with --time=2026-12-04T12:15 (Cleveland local time).")
		return
	if DisplayServer.get_name() == "headless":
		_fail("This UI test requires a rendered window for popup layout and hit-testing.")
		return
	if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene")) != OK:
		_fail("Could not start the game.")
		return
	await scene_changed
	main = current_scene
	if not main.features.has("food") or not main.features.has("economy"):
		_fail("The normal game did not load food and economy.")
		return
	food = main.features.food
	economy = main.features.economy
	if not await _wait_for(func(): return main._playable_ms >= 0, "the playable game", 90):
		return
	if economy.mode != "offline" or main.features.net.has_relay():
		_fail("Expected an offline economy and no relay.")
		return
	if not await _wait_for(func(): return food.nearby == VENUE and food.button.is_visible_in_tree() \
			and food.button.text == "Menu" and not food.button.disabled, "Marketplace counter Menu"):
		return
	var balance: int = economy.money()
	var receipts: int = economy.me().ledger.size()
	for option in Catalog.items(VENUE):
		var name_text := str(option[0])
		if not name_text.ends_with("entry"): continue
		if name_text.to_lower().contains("breakfast") and breakfast_name.is_empty():
			breakfast_name = name_text
		if name_text.to_lower().contains("lunch") and lunch_name.is_empty():
			lunch_name = name_text
	var row := Catalog.lookup(VENUE, lunch_name)
	if row.is_empty() or not food.meal().is_empty():
		_fail("Expected the lunch selection in the catalog and empty hands at spawn.")
		return
	await _click(food.button)
	if not await _wait_for(func(): return food.panel.visible, "the food menu to open"):
		return
	var breakfast: Button
	var buy: Button
	for choice in food.choices.get_children():
		if not choice is Button:
			continue
		if choice.text.begins_with(breakfast_name + " "):
			breakfast = choice
		elif choice.text.begins_with(lunch_name + " "):
			buy = choice
	if not breakfast or not breakfast.is_visible_in_tree() or not breakfast.disabled:
		_fail("Expected the breakfast button to be visible and disabled at lunch.")
		return
	if not buy or not buy.is_visible_in_tree() or buy.disabled or not buy.text.ends_with(Catalog.dollars(row[1])):
		_fail("Expected the lunch selection lunch button to be visible and enabled at its catalog price.")
		return
	if not await _wait_for(func(): return food.panel.get_visible_rect().encloses(buy.get_global_rect()),
			"the purchase button to fit inside the laid-out popup"):
		return
	print("COUNTER PERIOD PASS: %s disabled, %s enabled at 12:15 Cleveland" % [breakfast_name, lunch_name])
	if not await _capture("menu"):
		return
	await _click(buy)
	if not await _wait_for(func(): return not food.panel.visible and food.button.text == "Eat" \
			and not food.button.disabled, "purchase and Eat control"):
		return
	var expected := {"venue": VENUE, "name": lunch_name, "shape": row[2]}
	var paid: int = balance - int(row[1])
	if economy.me().get("meal") != expected or economy.money() != paid \
			or economy.me().ledger.size() != receipts + 1 or economy.me().ledger.back()[1] != -row[1]:
		_fail("Purchase did not create the selected meal, exact debit and one receipt.")
		return
	if not is_instance_valid(food.carried) or not food.carried.is_visible_in_tree() or food.carried.mesh == null:
		_fail("Meal is held in the economy but its mesh is missing or hidden.")
		return
	if not await _capture("meal"):
		return
	await _click(food.button)
	if not await _wait_for(func(): return food.meal().is_empty() and food.button.text == "Menu" \
			and not food.button.disabled and not food.carried.visible, "consumption and return to Menu"):
		return
	var save = JSON.parse_string(FileAccess.get_file_as_string("user://csu.econ.v1.json"))
	if not save is Dictionary or not save.get("world", {}).get("players", {}).has("local"):
		_fail("Missing player in the isolated offline save.")
		return
	var player: Dictionary = save.world.players.local
	if player.has("meal") or int(player.money) != paid or player.ledger.size() != receipts + 1:
		_fail("Saved state after eating must have empty hands, one debit and one receipt.")
		return
	print("COUNTER FLOW PASS: %s, %s -> %s, one receipt, ate meal, empty hands saved" % [
		lunch_name, Catalog.dollars(balance), Catalog.dollars(paid)])
	quit(0)
