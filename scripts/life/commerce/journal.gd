extends RefCounted
const UI = preload("res://scripts/ui/common.gd")
var key := ""
var entry := {}

func bind_account(relay: String, account: String) -> void:
	var next := "csu.life.pending." + JSON.stringify([relay, account]).sha256_text()
	if next != key:
		key = next
		reload()

func reload() -> void:
	var saved = UI.load_json(key)
	entry = saved if saved is Dictionary and saved.get("action") in ["life.ticket", "life.concession"] and saved.get("params") is Dictionary and saved.params.get("order_id") is String else {}

func begin(action: String, params: Dictionary) -> bool:
	reload()
	if not entry.is_empty():
		return false
	var intent := {"action": action, "params": params}
	UI.save_json(key, intent)
	reload()
	return entry == intent

func complete(order_id: String) -> void:
	reload()
	if entry.get("params", {}).get("order_id") == order_id:
		UI.save_json(key, {})
		reload()
