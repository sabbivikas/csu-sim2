extends RefCounted
## One unresolved checkout on this device per relay/account. Persist the wire payload before sending.
const UI = preload("res://scripts/ui/common.gd")
var _relay := ""
var _account := ""
var key := ""
var order := {}


func bind_account(relay: String, account: String) -> void:
	if relay == _relay and account == _account:
		return
	_relay = relay
	_account = account
	key = "csu.food.pending." + JSON.stringify([relay, account]).sha256_text()
	reload()


func reload() -> void:
	var saved = UI.load_json(key)
	order = saved if saved is Dictionary and saved.get("action") in ["food.buy", "food.eat"] \
			and saved.get("params") is Dictionary and saved.params.get("order_id") is String \
			and saved.params.get("catalog") is String else {}


func begin(action: String, params: Dictionary, held: Dictionary) -> bool:
	reload()
	if not order.is_empty():
		return false
	var bytes := Crypto.new().generate_random_bytes(16)
	if bytes.size() != 16:
		return false
	params.order_id = bytes.hex_encode()
	var entry := {"action": action, "params": params, "held": held}
	UI.save_json(key, entry)
	reload()
	return order == entry


func complete() -> void:
	var finished := order
	reload()
	if order == finished and not order.is_empty():
		UI.save_json(key, {})
		reload()
