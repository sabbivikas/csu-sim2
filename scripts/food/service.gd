extends Node
const Catalog = preload("res://scripts/food/catalog.gd")
const Display = preload("res://scripts/food/displays.gd")
const Barrio = preload("res://scripts/food/barrio.gd")
const Props = preload("res://scripts/food/props.gd")
const UI = preload("res://scripts/ui/common.gd")
var main: Node
var economy: Node
var nearby := ""
var browsing := ""
var displays := {}
var guests := {}
var button := Button.new()
var panel := PopupPanel.new()
var choices := VBoxContainer.new()
var message := Label.new()
var pending := ""
var ordered := {}
var swipe_meal := {}
var timer := 0.0
var bite_time := 0.0
var bite_pose := ""
var bite_shape := ""
var swipe_cents := 1100
var previous_mouse := Input.MOUSE_MODE_VISIBLE
var carried: MeshInstance3D
var carried_kind := ""
var restaurant_hours := {}
var marketplace_periods := {}

func setup(m: Node) -> void:
	main = m
	economy = m.features.get("economy")
	if not economy:
		set_process(false)
		return
	UI.add_to_life_row(main,button,7)
	button.tooltip_text = "Food menu or held meal (Y)"
	button.hide()
	button.pressed.connect(_interact)
	panel.title = "Food"
	main._hud_layer.add_child(panel)
	var scroller := ScrollContainer.new()
	panel.add_child(scroller)
	scroller.add_child(choices)
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.popup_hide.connect(_closed)
	main._hud_layer.add_child(message)
	message.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	message.position.y += 92 * main._hud_scale
	message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	message.hide()
	economy.result.connect(_result)
	_read_hours.call_deferred()

func _process(dt: float) -> void:
	bite_time = maxf(0.0,bite_time-dt)
	if carried_kind != "" and is_instance_valid(carried):
		_follow_hand()
	timer -= dt
	if timer > 0: return
	timer = 0.2
	if main._playable_ms < 0: return
	var pos: Vector3 = main.player.global_position
	var best := 3.4
	var period := _meal_period()
	nearby = ""
	for venue in Catalog.Locations.ALL:
		var a: Array = Catalog.Locations.ALL[venue]
		var delta: Vector3 = pos - a[0]
		var distance := Vector2(delta.x,delta.z).length()
		var chunk: String = a[2]
		var parent: Node3D = main if chunk == "" else main.streamer.loaded.get(chunk)
		if venue == Barrio.VENUE and parent != null:
			parent = parent.get_node_or_null("F1")
			if parent != null and distance <= 42.0: Barrio.install(parent)
		var exists := is_instance_valid(displays.get(venue))
		if parent == null or distance > 42.0:
			if exists:
				displays[venue].queue_free()
			if displays.has(venue):
				Props.release_venue(venue)
				Display._fixtures.erase(venue)
			displays.erase(venue)
			if is_instance_valid(guests.get(venue)): guests[venue].queue_free()
			guests.erase(venue)
			continue
		if not Catalog.Signatures.ready_for(venue, main): continue
		var station_period := period if venue.begins_with("market_") else ""
		if exists and displays[venue].get_meta("serving_period", "") != station_period:
			displays[venue].queue_free()
			exists = false
		if not exists and not Catalog.items(venue).is_empty():
			displays[venue] = Display.make(parent,venue,a,station_period)
			if a[3] or venue == "Pizza Hut":
				guests[venue] = preload("res://scripts/food/pickup_guest.gd").make(displays[venue], venue, Catalog.items(venue))
			elif chunk.begins_with("in_R_"):
				guests[venue] = preload("res://scripts/food/table_guest.gd").at_counter(parent,venue,Catalog.items(venue))
		if is_instance_valid(guests.get(venue)):
			var active := distance <= 14.0 and parent.is_visible_in_tree() and _open(venue)
			guests[venue].visible = active
			guests[venue].process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
		if absf(delta.y + 1.0) > 1.6 or distance >= best or not parent.is_visible_in_tree():
			continue
		if delta.dot(Vector3(a[1])) < -0.45 or Catalog.items(venue).is_empty(): continue
		nearby = venue
		best = distance
	var held := meal()
	button.visible = not nearby.is_empty() or not held.is_empty()
	button.disabled = pending != "" or bite_time > 0
	button.text = ("Drink" if Catalog.Signatures.category(held.get("shape","")) in ["drink","coffee","cup"] else "Eat") if not held.is_empty() else "Menu"
	_update_prop(held)
	if panel.visible and browsing != nearby:
		panel.hide()

func meal() -> Dictionary:
	return economy.me().get("meal",swipe_meal)

func _update_prop(held: Dictionary) -> void:
	var avatar = main.features.get("player_extras")
	if not avatar or not is_instance_valid(avatar.person): return
	if not is_instance_valid(carried) or carried.get_parent() != avatar.person:
		if is_instance_valid(carried): carried.queue_free()
		carried = MeshInstance3D.new()
		avatar.person.add_child(carried)
		carried_kind = ""
	var kind := str(held.get("shape",""))
	if bite_time > 0 and kind == "": kind = bite_shape
	carried.visible = kind != ""
	if Catalog.Signatures.signature(kind):
		var details := Catalog.Signatures.info(kind)
		if details.is_empty():
			kind = "plate" # A saved meal can outlive its seasonal menu.
		elif not Catalog.Signatures.ready_for(details.venue, main):
			carried.hide()
			return
	if kind != carried_kind and kind != "":
		carried.mesh = Props.mesh(kind)
	carried_kind = kind
	if carried.visible:
		avatar.person.set_meta("food_in_hand",true)
		_follow_hand()
	elif avatar.person.has_meta("food_in_hand"):
		avatar.person.remove_meta("food_in_hand")

func _follow_hand() -> void:
	carried.get_parent().follow_food(carried, Catalog.Signatures.category(carried_kind), bite_time)

func pose(base: String) -> String:
	if base not in ["idle","sit","walk"]: return base
	if bite_time > 0:
		if base == "sit": return "sit_drink" if bite_pose == "drink" else "sit_eat"
		return bite_pose
	if not meal().is_empty() and base != "sit": return "carry_tray"
	return base

func _read_hours() -> void:
	var hours = main.features.get("hours")
	var jobs = main.features.get("jobs")
	if not hours or not jobs: return
	swipe_cents = int(jobs.J.get("costs", {}).get("swipe_cents", swipe_cents))
	var periods: Dictionary = hours.place("viking_marketplace").get("meals", {})
	for days in periods:
		for day in hours._day_range(days):
			marketplace_periods[day] = {}
			for period in periods[days]:
				marketplace_periods[day][period] = hours._parse_spec(periods[days][period]).r
	for job in jobs.J.get("jobs", []):
		if not job.campus and job.has("open"):
			restaurant_hours[job.place] = hours._parse_week(job.open)

func _open(venue: String) -> bool:
	var h = main.features.get("hours")
	if venue == Barrio.VENUE:
		return h != null and h.has(Barrio.HOURS_KEY) and h.is_open(Barrio.HOURS_KEY)
	if h == null: return true
	var key := venue
	if key.begins_with("market_"): key = "viking_marketplace"
	if key == "Viking Public House": key = "viking_public_house"
	if not restaurant_hours.has(key):
		return h.place(key).is_empty() or h.is_open(key)
	var clock := Clock.local_dict()
	var minutes := int(clock.hour) * 60 + int(clock.minute)
	for back in 2:
		var day := posmod(int(clock.weekday) - back, 7)
		for span in restaurant_hours[key][day].r:
			if minutes >= span.x and minutes < span.y: return true
		minutes += 1440
	return false

# Pickup orders follow the counter's hours. Door-rate meals follow the Cleveland meal schedule.
func _meal_period() -> String:
	var clock := Clock.local_dict()
	var minutes := int(clock.hour) * 60 + int(clock.minute)
	var schedule: Dictionary = marketplace_periods.get(int(clock.weekday), {})
	for period in schedule:
		for span in schedule[period]:
			if minutes >= span.x and minutes < span.y: return period
	return ""

func _serving(venue: String, item_name: String) -> bool:
	if not venue.begins_with("market_") or not item_name.ends_with("entry"):
		return true
	var period := _meal_period()
	return period != "" and item_name.to_lower().contains(period)

func _interact() -> void:
	if pending != "" or bite_time > 0: return
	if not meal().is_empty():
		var food := meal()
		bite_shape = food.shape
		if Catalog.Signatures.category(bite_shape) in ["bag", "box", "bowl", "chaat", "plate", "salad"]:
			bite_shape = "pizza" if str(food.name).to_lower().contains("pizza") else "bite"
		bite_pose = "drink" if Catalog.Signatures.category(food.shape) in ["drink","coffee","cup"] else "eat"
		if swipe_meal.is_empty():
			pending = "food.eat"
			economy.request(pending,{})
		else:
			swipe_meal.clear()
			bite_time = 1.8
		return
	if nearby == "": return
	browsing = nearby
	for child in choices.get_children():
		choices.remove_child(child)
		child.queue_free()
	var heading := Label.new()
	heading.text = Catalog.title(browsing)
	choices.add_child(heading)
	var swipe: bool = economy.mode == "online" and browsing.begins_with("market_")
	for row in Catalog.items(browsing):
		var pick := Button.new()
		var included: bool = swipe and str(row[0]).ends_with("entry")
		var price := "Meal swipe · " + Catalog.dollars(swipe_cents) if included else ("≈ " if row[3] else "") + Catalog.dollars(row[1])
		pick.text = "%s   %s" % [row[0],price]
		pick.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pick.disabled = not _open(browsing) or not _serving(browsing, row[0]) or economy.mode == "" or (economy.mode == "online" and not included)
		pick.pressed.connect(_buy.bind(browsing,row,included))
		choices.add_child(pick)
	var note := Label.new()
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if browsing == Barrio.VENUE and not _open(browsing): note.text = "Historical menu · no current service listed."
	elif not _open(browsing): note.text = "Closed"
	elif economy.mode == "": note.text = "Connecting to your account"
	elif economy.mode == "online" and not swipe: note.text = "Retail checkout is available in offline play."
	else: note.text = "≈ indicates an estimated price."
	choices.add_child(note)
	var close := Button.new()
	close.text = "Close"
	close.pressed.connect(panel.hide)
	choices.add_child(close)
	var size := get_viewport().get_visible_rect().size
	previous_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	UI.hold(main,"food",true)
	panel.popup_centered(Vector2i(minf(420,size.x-24),minf(320,size.y-32)))

func _buy(venue: String, row: Array, swipe: bool) -> void:
	if pending != "" or venue != nearby or not _open(venue) or not _serving(venue, row[0]) or not meal().is_empty(): return
	panel.hide()
	ordered = {"venue":venue,"name":row[0],"shape":row[2]}
	pending = "jobs.buy_food" if swipe else "food.buy"
	economy.request(pending,{"kind":"swipe"} if swipe else {"venue":venue,"item":row[0]})

func _result(action: String, ok: bool, err: String, _state: Dictionary) -> void:
	if pending == "" or action != pending: return
	pending = ""
	if ok and action == "jobs.buy_food": swipe_meal = ordered.duplicate()
	if ok and action == "food.eat": bite_time = 1.8
	message.text = ("Enjoy your meal" if action == "food.eat" else "Picked up %s" % ordered.get("name","meal")) if ok else err
	message.show()
	get_tree().create_timer(2.5).timeout.connect(message.hide)
	ordered.clear()

func _closed() -> void:
	UI.hold(main,"food",false)
	Input.mouse_mode = previous_mouse

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_Y:
		if button.is_visible_in_tree() and not button.disabled and not main.player.frozen:
			get_viewport().set_input_as_handled()
			_interact()
