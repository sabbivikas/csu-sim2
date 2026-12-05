extends RefCounted
## polish: put the existing menu models and order interaction on the room's worktop.
## The offline player and the relay use the same world-space register positions.
const Display := preload("res://scripts/food/displays.gd")
static var counters: Dictionary

static func update(room: Node3D, venue: String, period: String) -> Array:
	if counters.is_empty():
		var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/manifest_parts/polish_restaurants.json"))
		counters = manifest.counters
	var row: Dictionary = counters[venue]
	var at: Array = row.counter
	var face: Array = row.normal
	var anchor := [Vector3(at[0],at[1],at[2]),Vector3(face[0],face[1],face[2]),room.name,false]
	var stock: Node3D = room.get_meta("polish_stock") if room.has_meta("polish_stock") else null
	if stock == null or stock.get_meta("serving_period") != period:
		if stock: stock.queue_free()
		stock = Display.make(room,venue,anchor,period)
		room.set_meta("polish_stock",stock)
	return anchor
