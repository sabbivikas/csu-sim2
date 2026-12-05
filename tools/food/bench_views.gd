extends SceneTree
## Export runtime food anchors and capture-time stock in JSON for Chrome.
## Defaults to Wednesday lunch. Override with -- --at-unix=<UTC epoch seconds>.
const Availability := preload("res://scripts/food/availability.gd")
const Locations := preload("res://data/food/locations.gd")
const Signatures := preload("res://scripts/food/signatures.gd")
const Displays := preload("res://scripts/food/displays.gd")
const Props := preload("res://scripts/food/props.gd")


func _init() -> void:
	_export_views.call_deferred()


func _export_views() -> void:
	var rows := []
	# Wednesday 12:15 in Cleveland (EST) is 17:15 UTC.
	var lunch := Time.get_unix_time_from_datetime_string("2026-12-02T17:15:00")
	var capture := lunch
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--at-unix="):
			var value := arg.trim_prefix("--at-unix=")
			if not value.is_valid_int() or value.to_int() < 0:
				printerr("--at-unix requires nonnegative UTC epoch seconds")
				quit(1)
				return
			capture = value.to_int()
	var period := Availability.period_at(capture)
	var preview := Node3D.new()
	root.add_child(preview)
	for venue in Locations.ALL:
		var anchor: Array = Locations.ALL[venue]
		var serving := Availability.open_at(venue, capture)
		var counter: Vector3 = anchor[0]
		var outward: Vector3 = anchor[1]
		# Both food-court floors share the hall chunk. Counters are about a metre above their slab.
		var floor_y := snappedf(counter.y - 1.0, 4.6) + 0.1 if anchor[2] == "in_SC_hall" else 0.1
		var eye := counter + outward * 2.15
		eye.y = floor_y + 1.64
		# Look down over counter fixtures, clear of the dessert case and sneeze guard.
		if venue in ["Subway", "Rascal House Pizza"]:
			eye = counter + outward * 1.45
			eye.y = floor_y + 2.22
		# The deli's customer-side rail crosses the board at standing eye height.
		if venue == "market_3":
			eye.y = floor_y + 1.08
		var target := counter + Vector3.UP * 0.17
		var player := counter + outward * 2.95
		rows.append({
			"venue": venue, "open_at_lunch": Availability.open_at(venue, lunch),
			"open_at_capture": serving, "capture_unix": capture,
			"detail": _dish_view(venue, anchor, preview, period) if serving else {},
			"menu_pack": Signatures.pack_name(venue) if not Signatures.items(venue).is_empty() else "",
			"chunk": anchor[2], "streetfront": anchor[3], "floor": floor_y,
			"spawn": [player.x, player.z],
			"camera": [eye.x, eye.y, eye.z, target.x, target.y, target.z],
		})
	preview.free()
	print("BENCH_VIEWS ", JSON.stringify(rows))
	quit()

## Use a real serving from the game's fixture so the close-up follows the chosen menu and mesh.
func _dish_view(venue: String, anchor: Array, preview: Node3D, period: String) -> Dictionary:
	var items := Signatures.items(venue)
	if items.is_empty():
		return {}
	var display := Displays.make(preview, venue, anchor, period if venue.begins_with("market_") else "")
	var detail := {}
	# Local positions include every serving baked into the counter's near mesh.
	var stock: Dictionary = display.get_meta("stock")
	for row in items:
		var id: String = row[2]
		if not stock.has(id) or stock[id].is_empty():
			continue
		var bounds: AABB = Props.mesh(id).get_aabb()
		var focus: Vector3 = display.to_global(stock[id][0] + bounds.get_center())
		var distance := clampf(bounds.size.length() * 1.8, 0.47, 1.1)
		var eye: Vector3 = focus + distance * (Vector3(anchor[1]) + Vector3.UP * 0.62).normalized()
		if venue.begins_with("market_"):
			# Frame the serving through the gap beneath the cafeteria sneeze guard.
			eye.y = minf(eye.y, Vector3(anchor[0]).y + 0.26)
		detail = {"item": row[0], "model": id, "fov": 29,
			"camera": [eye.x, eye.y, eye.z, focus.x, focus.y, focus.z]}
		break
	display.free()
	return detail
