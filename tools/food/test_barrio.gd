extends SceneTree
## Run with a fresh CSU_TEST_PROFILE as HOME, CFFIXED_USER_HOME and XDG_DATA_HOME.
## godot --headless -s tools/food/test_barrio.gd -- --server=off --econ-offline --weather=off --time=2026-12-04T12:15 --inside-at=35.95,0,-82.55,1.57
const Catalog = preload("res://scripts/food/catalog.gd")
const Barrio = preload("res://scripts/food/barrio.gd")

func _init() -> void:
	_run.call_deferred()

func _fail(reason: String) -> void:
	printerr("BARRIO FAIL ",reason)
	quit(1)

func _run() -> void:
	var profile := OS.get_environment("CSU_TEST_PROFILE").simplify_path()
	if not profile.is_absolute_path() or not ProjectSettings.globalize_path("user://").begins_with(profile+"/") or FileAccess.file_exists("user://csu.econ.v1.json"):
		_fail("Use a fresh isolated save directory.")
		return
	var args := OS.get_cmdline_user_args()
	for flag in ["--server=off","--econ-offline","--weather=off","--time=2026-12-04T12:15","--inside-at=35.95,0,-82.55,1.57"]:
		if not args.has(flag):
			_fail("Missing "+flag)
			return
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	var main := current_scene
	var food: Node = main.features.food
	var econ: Node = main.features.economy
	var deadline := Time.get_ticks_msec()+60000
	while food.nearby!=Barrio.VENUE or not food.button.is_visible_in_tree():
		if Time.get_ticks_msec()>deadline:
			_fail("Berkman counter unavailable at the visitor position.")
			return
		await process_frame
	var floor_node: Node = main.streamer.loaded["in_BH"].get_node("F1")
	if not floor_node.has_node("HistoricalBarrio") or econ.mode!="offline" or main.features.net.has_relay():
		_fail("Historical interior or isolated economy missing.")
		return
	food.button.pressed.emit()
	var labels := []
	var closed_note := false
	for control in food.choices.get_children():
		if control is Button and control.text!="Close":
			if not control.disabled:
				_fail("Buy enabled at a closed counter: "+control.text)
				return
			labels.append(control.text)
		if control is Label and control.text.contains("no current service"):
			closed_note=true
	var rows := Catalog.items(Barrio.VENUE)
	if not food.panel.visible or not closed_note or labels.size()!=rows.size() or labels.size()<6:
		_fail("Historical menu missing its dishes or closed notice.")
		return
	var before: Dictionary = econ.me().duplicate(true)
	econ.request("food.buy",{"venue":Barrio.VENUE,"item":rows[0][0]})
	var reply: Array = await econ.result
	if reply[0]!="food.buy" or reply[1] or not str(reply[2]).contains("no current service"):
		_fail("Offline economy allowed or misreported the closed order.")
		return
	var after: Dictionary = econ.me()
	for field in ["money","ledger","meal"]:
		if after.get(field)!=before.get(field):
			_fail("Rejected purchase changed "+field)
			return
	print("BARRIO PASS: streamed F1 exhibit, ",labels.size()," disabled menu choices, direct food.buy rejected, balance/ledger/held state preserved")
	quit(0)

