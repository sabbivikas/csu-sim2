extends SceneTree
## Against a disposable local Wrangler/D1 relay with migrations applied. Use a fresh profile.
## d=$(mktemp -d "$PWD/.godot/counter-flow.XXXXXX")
## env HOME="$d" CFFIXED_USER_HOME="$d" XDG_DATA_HOME="$d/data" CSU_TEST_PROFILE="$d" godot --headless --log-file "$d/game.log" --script tools/food/test_relay_counter.gd -- --server=ws://127.0.0.1:18583 --notitle --weather=off --time=2026-12-04T12:15 --inside-at=-27.85,0,52.43,0

const Catalog = preload("res://scripts/food/catalog.gd")
const Version = preload("res://data/food/version.gd")
const VENUE := "starbucks"

var receipts: Array[Dictionary] = []
var errors := []
var game: Node
var food: Node
var net: Node
var economy: Node


func _init() -> void:
	_run.call_deferred()


func fail(detail: String) -> void:
	printerr("RELAY COUNTER FAIL: ", detail, " ", errors)
	quit(1)


func until(test: Callable, detail: String, seconds := 20) -> bool:
	var limit := Time.get_ticks_msec() + seconds * 1000
	while not test.call():
		if Time.get_ticks_msec() > limit:
			fail(detail)
			return false
		await process_frame
	return true


func bind_scene() -> void:
	game = current_scene
	food = game.features.food
	net = game.features.net
	economy = game.features.economy
	net.econ_msg.connect(func(m):
		if m.get("receipt") is Dictionary: receipts.append(m.receipt)
		if m.get("ok") == false: errors.append(m.get("err")))


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var profile := OS.get_environment("CSU_TEST_PROFILE").simplify_path()
	if not profile.is_absolute_path() or not profile.get_file().begins_with("counter-flow.") \
			or not ProjectSettings.globalize_path("user://").begins_with(profile + "/") \
			or FileAccess.file_exists("user://csu.acct.v1.json"):
		fail("Use an isolated fresh profile.")
		return
	var servers := []
	for arg in args:
		if arg.begins_with("--server="): servers.append(arg)
	if servers.size() != 1 or not str(servers[0]).begins_with("--server=ws://127.0.0.1:") \
			or not str(servers[0]).trim_prefix("--server=ws://127.0.0.1:").is_valid_int():
		fail("Supply a loopback test relay.")
		return
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	bind_scene()
	if not await until(func(): return net.online() and economy.online(), "joining the local test relay", 60):
		return
	if economy.me().get("food_catalog") != Version.VERSION:
		fail("Relay and client catalogs differ.")
		return
	var item_name: String = Catalog.items(VENUE)[0][0]
	if not await until(func(): return food.nearby == VENUE and food.button.visible, "approaching the counter"):
		return
	food.button.pressed.emit()
	var buy: Button
	for c in food.choices.get_children():
		if c is Button and c.text.begins_with(item_name + " "): buy = c
	if not buy or buy.disabled:
		fail("The retail item must be available in the menu.")
		return
	# Prove an accepted purchase with an expired pre-browse sample using real wall time.
	if not await until(func(): return Time.get_ticks_msec() - net._last_position_ms > 11000, "standing still for 11 seconds"):
		return
	var age: int = Time.get_ticks_msec() - net._last_position_ms
	var balance: int = economy.money()
	var ledger_size: int = economy.me().ledger.size()
	var price: int = Catalog.lookup(VENUE, item_name)[1]
	# Discard the client's completion callback, as if the tab closed after D1 committed.
	economy.result.disconnect(food._result)
	buy.pressed.emit()
	if not await until(func(): return receipts.size() == 1, "accepting the idle purchase"):
		return
	var committed := receipts[0]
	if committed.order_id != food.journal.order.params.order_id or committed.cents != price \
			or economy.money() != balance - price or economy.me().ledger.size() != ledger_size + 1:
		fail("Incorrect first debit or receipt.")
		return
	print("RELAY COUNTER: %.1f seconds since last position, new sample age %d ms, purchase %d cents" % [
		age / 1000.0, Time.get_ticks_msec() - net._last_position_ms, price])
	reload_current_scene()
	await scene_changed
	bind_scene()
	if not await until(func(): return receipts.size() == 2 and food.pending == "" and net.online(),
			"restoring the account and replaying the journal", 60):
		return
	if receipts[1] != committed or economy.money() != balance - price or economy.me().ledger.size() != ledger_size + 1 \
			or food.meal().get("name") != item_name or not food.journal.order.is_empty():
		fail("Replay must return the original receipt, one debit and the saved serving.")
		return
	food.button.pressed.emit()
	if not await until(func(): return receipts.size() == 3 and food.pending == "", "eating the restored serving"):
		return
	if receipts[2].order_id == committed.order_id or receipts[2].action != "food.eat" or not food.meal().is_empty() \
			or economy.money() != balance - price or economy.me().ledger.size() != ledger_size + 1:
		fail("Consume must empty the hand without another charge.")
		return
	print("RELAY COUNTER PASS: identical receipt after reconnect, one debit, restored serving eaten")
	quit(0)
