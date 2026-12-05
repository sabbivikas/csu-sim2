extends SceneTree
## Client/relay boundary tests. No sockets. Journal keys are unique to this run.
## godot --headless --path . --script tools/food/test_online_checkout.gd

const Service = preload("res://scripts/food/service.gd")
const Version = preload("res://data/food/version.gd")
const Catalog = preload("res://scripts/food/catalog.gd")
const UI = preload("res://scripts/ui/common.gd")

class Net:
	var acct_id: String
	var url := "test://food-client"
	var position_ready := true
	func refresh_position() -> bool:
		return position_ready

class Economy extends Node:
	signal result(action: String, ok: bool, error: String, state: Dictionary)
	var mode := "online"
	var connected := true
	var net := Net.new()
	var state := {}
	var requests := []
	func online() -> bool:
		return mode == "online" and connected
	func me() -> Dictionary:
		return state
	func request(action: String, params: Dictionary) -> void:
		requests.append([action, params.duplicate(true)])
	func answer(ok: bool, err := "") -> void:
		result.emit(requests.back()[0], ok, err, state)

class Game extends Node:
	var features := {}
	var _hud_layer := CanvasLayer.new()
	var _hud_scale := 1.0
	var _playable_ms := -1
	var player: Node

var game := Game.new()
var economy := Economy.new()
var service: Service
var checks := 0
var failed := 0
var keys := {}


func _init() -> void:
	_run.call_deferred()


func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL ", description)


func attach_service() -> void:
	if service:
		# Reload the feature without retaining any in-memory pending or meal state.
		service.button.free()
		service.message.free()
		service.panel.free()
		service.free()
	service = Service.new()
	game.add_child(service)
	service.setup(game)
	service.set_process(false)


func menu_item(venue: String, name_: String) -> Button:
	service.nearby = venue
	service._interact()
	for child in service.choices.get_children():
		if child is Button and child.text.begins_with(name_ + " "):
			return child
	return null


func _run() -> void:
	root.add_child(game)
	game.add_child(game._hud_layer)
	game.add_child(economy)
	game.features.economy = economy
	Clock.set_local("2026-12-04T12:15")
	var account := Crypto.new().generate_random_bytes(12).hex_encode()
	economy.net.acct_id = account
	economy.state = {"food_catalog": Version.VERSION}
	attach_service()
	var cases: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tools/food/checkout_cases.json"))
	for c in cases:
		var when := Time.get_unix_time_from_datetime_string(c.utc)
		var row := Catalog.lookup(c.venue, c.item)
		check(not row.is_empty(), "shared fixture has a client catalog record: " + c.item)
		var cents := 0
		if not row.is_empty() and service.Availability.serves(c.venue, c.item, when):
			cents = service.swipe_cents if c.venue.begins_with("market_") and c.item.ends_with("entry") else row[1]
		check(cents == c.online_cents, "client price or closure for %s at %s" % [c.venue, c.utc])
	var latte: Array = Catalog.items("starbucks")[0]
	var buy := menu_item("starbucks", latte[0])
	check(buy != null and not buy.disabled, "retail enabled with matching capability")
	economy.net.position_ready = false
	buy.pressed.emit()
	check(economy.requests.is_empty(), "buy waits for a fresh position slot before sending")
	economy.net.position_ready = true
	service._recover_order()
	var first: Array = economy.requests.back()
	var params: Dictionary = first[1]
	keys[service.journal.key] = true
	check(first[0] == "food.buy" and params.catalog == Version.VERSION and params.order_id.length() >= 16,
			"versioned buy with an order ID")
	check(params.size() == 4 and params.venue == "starbucks" and params.item == latte[0],
			"client sends venue/item without setting the charge")
	check(UI.load_json(service.journal.key).params == params, "request saved before transport")
	service._interact()
	check(economy.requests.size() == 1 and service.meal().is_empty(), "pending buy blocks double click and optimistic serving")
	economy.answer(false, "timeout")
	economy.connected = false
	service._recover_order()
	check(economy.requests.size() == 1, "disconnected client keeps the unacknowledged order")

	attach_service()
	economy.connected = true
	economy.net.acct_id = account + "-other"
	service._recover_order()
	check(economy.requests.size() == 1, "different account cannot replay the checkout")
	economy.net.acct_id = account
	service._recover_order()
	check(economy.requests.size() == 2 and economy.requests.back() == first, "reload resends the identical payload to the original account")
	var held := {"name": latte[0], "shape": latte[2], "venue": "starbucks", "serving_id": params.order_id}
	economy.state.meal = held.duplicate()
	economy.answer(true)
	check(service.meal() == held and service.journal.order.is_empty(), "server owns held meal and acknowledgement clears the order")
	attach_service()
	check(service.meal() == held, "held meal restored from account state")
	service._interact()
	var eat: Array = economy.requests.back()
	check(eat[0] == "food.eat" and eat[1].catalog == Version.VERSION and eat[1].order_id != params.order_id and eat[1].serving_id == params.order_id,
			"eat has its own idempotency key")
	economy.answer(false, "offline")
	attach_service()
	service._recover_order()
	check(economy.requests.back() == eat, "eat retry keeps its ID")
	economy.state.erase("meal")
	economy.answer(true)
	check(service.meal().is_empty() and service.bite_time > 0 and service.journal.order.is_empty(), "server accepted consumption")
	service.bite_time = 0

	var lunch := "Hamburger lunch + entry"
	buy = menu_item("market_0", lunch)
	check(not buy.disabled and buy.text.ends_with("$11.00"), "online Marketplace door meal shows swipe price")
	buy.pressed.emit()
	check(economy.requests.back()[0] == "food.buy", "capable relay handles the Marketplace swipe as a persisted food order")
	economy.answer(false, "counter closed")
	check(service.meal().is_empty() and service.journal.order.is_empty(), "server rejection grants no serving and ends retry")

	economy.state.food_catalog = "different-version"
	check(menu_item("market_0", lunch).disabled, "stale catalog cannot silently fall back to legacy swipe")
	service.panel.hide()
	economy.state.erase("food_catalog")
	check(menu_item("starbucks", latte[0]).disabled, "older relay retail stays browse-only")
	service.panel.hide()
	buy = menu_item("market_0", lunch)
	check(not buy.disabled and buy.text.ends_with("$11.00"), "older relay allows Marketplace entry only")
	buy.pressed.emit()
	check(economy.requests.back() == ["jobs.buy_food", {"kind": "swipe"}], "legacy swipe wire format unchanged")
	economy.answer(true)
	var sent := economy.requests.size()
	check(service.meal().name == lunch, "legacy swipe grants the session serving")
	service._interact()
	check(service.meal().is_empty() and economy.requests.size() == sent, "legacy serving eaten locally")

	for key in keys:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + key + ".json"))
	print("ONLINE FOOD CLIENT: %d checks, %d failed" % [checks, failed])
	quit(int(failed > 0))
