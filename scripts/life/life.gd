extends Node3D
## Game-day systems share the campus clock, venue IDs and a single ticket wallet.
const Calendar := preload("res://scripts/life/calendar.gd")
var calendar := Calendar.new()
var venues: Dictionary
var purchases: Node
var main: Node

func setup(game: Node) -> void:
	main = game
	venues = _read("venues")
	calendar.load_schedule(_read("schedules").get("games", []))
	# Downtown, the wallet, the food system and the HUD must all finish setup first.
	_start.call_deferred()

func _start() -> void:
	for component in ["purchases", "arenas", "museum", "shops", "event_streets"]:
		var script: Script = load("res://scripts/life/%s.gd" % component)
		if script == null or not script.can_instantiate():
			push_error("Could not start downtown life component: " + component)
			continue
		var node: Node = script.new()
		node.name = component
		add_child(node)
		if component == "purchases":
			purchases = node
		node.setup(main, self)
	if OS.has_feature("web") and main._args.has("life-inspect") and main._args.get("server") == "off":
		var inspector := preload("res://scripts/life/inspection.gd").new()
		inspector.life = self
		add_child(inspector)

static func _read(id: String) -> Dictionary:
	var file := FileAccess.open("res://data/life/%s.json" % id, FileAccess.READ)
	if file:
		var json = JSON.parse_string(file.get_as_text())
		if json is Dictionary:
			return json
	push_error("Missing or malformed downtown life catalog: " + id)
	return {}

func venue(id: String) -> Dictionary:
	return venues.get(id, {})

func games() -> Array:
	return calendar.games

func upcoming(id: String, now: int) -> Array:
	return calendar.upcoming(id, now)

func game_at(id: String, now: int) -> Dictionary:
	return calendar.current(id, now)

func has_ticket(id: String, event_id: String) -> bool:
	return purchases != null and purchases.has_ticket(id, event_id)

func open_kiosk(id: String) -> void:
	purchases.open_kiosk(id)

func open_concessions(id: String) -> void:
	purchases.open_concessions(id)
