extends Node
const Catalog = preload("res://scripts/food/catalog.gd")
const Version = preload("res://data/food/version.gd")
const Journal = preload("res://scripts/food/order_journal.gd")
const Availability = preload("res://scripts/food/availability.gd")
const Display = preload("res://scripts/food/displays.gd")
const Barrio = preload("res://scripts/food/barrio.gd")
const Props = preload("res://scripts/food/props.gd")
const Shift := preload("res://scripts/polish/counter_shift.gd") # polish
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
var journal := Journal.new()
var retry_at := 0
var retry_delay := 1000
var legacy_owner := ""
var order_account := ""
var swipe_meal := {}
var timer := 0.0
var bite_time := 0.0
var bite_pose := ""
var bite_shape := ""
var swipe_cents := 1100
var previous_mouse := Input.MOUSE_MODE_VISIBLE
var carried: MeshInstance3D
var carried_kind := ""
var visible_order_id := "" # polish: restored receipts already belong to the player.
var preparing_until := 0 # polish: visual handoff after the authoritative purchase.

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
	_recover_order()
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
		var exists := is_instance_valid(displays.get(venue))
		# polish: from upper floors the distant counter models sit behind opaque slabs.
		var range_limit := 24.0 if main.streamer.phone and main.interiors.inside else 42.0
		if parent == null or distance > range_limit:
			if exists:
				displays[venue].queue_free()
			if displays.has(venue):
				Props.release_venue(venue)
				Display._fixtures.erase(venue)
			displays.erase(venue)
			if is_instance_valid(guests.get(venue)): guests[venue].queue_free()
			guests.erase(venue)
			continue
		if venue == Barrio.VENUE and not Availability.operating(venue): continue
		var serving := _open(venue)
		if serving and not Catalog.Signatures.ready_for(venue, main): continue
		var station_period := period if venue.begins_with("market_") else ""
		if not serving: station_period = "closed"
		if exists and displays[venue].get_meta("serving_period", "") != station_period:
			displays[venue].queue_free()
			if is_instance_valid(guests.get(venue)): guests[venue].queue_free()
			guests.erase(venue)
			exists = false
		if not exists and not Catalog.items(venue).is_empty():
			displays[venue] = Display.make(parent,venue,a,station_period)
			if serving and (a[3] or venue == "Pizza Hut"):
				guests[venue] = preload("res://scripts/food/pickup_guest.gd").make(displays[venue], venue, Catalog.items(venue))
			elif serving and chunk.begins_with("in_R_"):
				guests[venue] = preload("res://scripts/food/table_guest.gd").at_counter(parent,venue,Catalog.items(venue))
		if is_instance_valid(displays.get(venue)):
			# polish: counter heights vary (Subway's guard stands above its worktop).
			var floor_y := 4.6 if chunk == "in_SC_hall" and a[0].y > 4 else 0.0
			var room: Node3D
			if a[3] and distance <= 14:
				for loaded in main.streamer.loaded.values():
					if loaded.get_meta("food_venue", "") == venue:
						room = loaded
						break
			Shift.nearby(displays[venue], venue, distance, floor_y - a[0].y, room)
			if room:
				var indoor_till := preload("res://scripts/polish/dining_counter.gd").update(room, venue, station_period)
				var inside_delta: Vector3 = pos - indoor_till[0]
				var inside_distance := Vector2(inside_delta.x,inside_delta.z).length()
				if inside_distance < 3.4 and inside_delta.dot(indoor_till[1]) >= -0.45:
					a = indoor_till
					delta = inside_delta
					distance = inside_distance
		if is_instance_valid(guests.get(venue)):
			var active := distance <= 14.0 and parent.is_visible_in_tree() and serving
			guests[venue].visible = active
			guests[venue].process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
		if not serving or absf(delta.y + 1.0) > 1.6 or distance >= best or not parent.is_visible_in_tree():
			continue
		if delta.dot(Vector3(a[1])) < -0.45 or Catalog.items(venue).is_empty(): continue
		nearby = venue
		best = distance
	var held := meal()
	button.visible = not nearby.is_empty() or not held.is_empty()
	var preparing := Time.get_ticks_msec() < preparing_until and not held.is_empty() # polish
	button.disabled = _busy() or bite_time > 0 or preparing
	button.text = ("Drink" if Catalog.Signatures.category(held.get("shape","")) in ["drink","coffee","cup"] else "Eat") if not held.is_empty() else "Menu"
	if preparing: button.text = "Preparing…"
	_update_prop({} if preparing else held)
	if panel.visible and browsing != nearby:
		panel.hide()

func meal() -> Dictionary:
	var held = economy.me().get("meal")
	if held is Dictionary and not held.is_empty():
		return held
	if economy.mode == "online" and legacy_owner != "" and legacy_owner == economy.net.acct_id:
		return swipe_meal
	return {}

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
	var jobs = main.features.get("jobs")
	if jobs:
		swipe_cents = int(jobs.J.get("costs", {}).get("swipe_cents", swipe_cents))

func _open(venue: String) -> bool:
	return Availability.open_at(venue)

func _meal_period() -> String:
	return Availability.period_at()

func _serving(venue: String, item_name: String) -> bool:
	return Availability.serves(venue, item_name)

# Only a relay without a catalog field gets the old session-only swipe path.
func _legacy() -> bool:
	return economy.mode == "online" and not economy.me().has("food_catalog")

func _compatible() -> bool:
	return economy.me().get("food_catalog") == Version.VERSION

func _busy() -> bool:
	return pending != "" or (economy.mode == "online" and not _legacy() and not journal.order.is_empty())

func _can_buy(venue: String, item: String) -> bool:
	if economy.mode == "offline":
		return true
	if not economy.online():
		return false
	return _compatible() or (_legacy() and venue.begins_with("market_") and item.ends_with("entry"))

func _bind_order_account() -> void:
	var previous := journal.key
	journal.bind_account(economy.net.url, economy.net.acct_id)
	if journal.key != previous:
		retry_at = 0
		retry_delay = 1000

func _start_online(action: String, params: Dictionary) -> void:
	if not economy.online() or not _compatible() or economy.net.acct_id == "":
		_notice("Reconnect to a relay with the matching food menu.")
		return
	_bind_order_account()
	params.catalog = Version.VERSION
	if action == "food.eat" and meal().has("serving_id"):
		params.serving_id = meal().serving_id
	if not journal.begin(action, params, meal() if action == "food.eat" else {}):
		_notice("Could not save a new order. Checking for an earlier order.")
		return
	visible_order_id = str(journal.order.params.order_id)
	_send_order()

func _send_order() -> void:
	if journal.order.action == "food.buy" and not economy.net.refresh_position():
		return # Not joined yet, or the player moved within the last send interval.
	order_account = economy.net.acct_id
	pending = journal.order.action
	economy.request(pending, journal.order.params.duplicate())

func _recover_order() -> void:
	if pending != "" or not economy.online() or economy.net.acct_id == "":
		return
	_bind_order_account()
	if journal.order.is_empty() or Time.get_ticks_msec() < retry_at:
		return
	if _legacy():
		return # Keep the payload for the capable relay. A legacy swipe cannot deduplicate it.
	var entry := journal.order
	# Never apply an interrupted eat to a different serving after reconnect or device switch.
	if entry.action == "food.eat" and not entry.params.has("serving_id") and entry.get("held") != meal():
		journal.complete()
		return
	_send_order() # Replay with the original catalog and order_id, even after a client update.

func _notice(text: String) -> void:
	message.text = text
	message.show()
	get_tree().create_timer(2.5).timeout.connect(message.hide)

func _interact() -> void:
	if _busy() or bite_time > 0 or Time.get_ticks_msec() < preparing_until: return
	if not meal().is_empty():
		var food := meal()
		bite_shape = food.shape
		if Catalog.Signatures.category(bite_shape) in ["bag", "box", "bowl", "chaat", "plate", "salad"]:
			bite_shape = "pizza" if str(food.name).to_lower().contains("pizza") else "bite"
		bite_pose = "drink" if Catalog.Signatures.category(food.shape) in ["drink","coffee","cup"] else "eat"
		if economy.mode == "online" and economy.me().get("meal") is Dictionary and not economy.me().meal.is_empty():
			_start_online("food.eat", {})
		elif economy.mode == "offline":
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
		pick.disabled = not _open(browsing) or not _serving(browsing, row[0]) or not _can_buy(browsing, row[0])
		pick.pressed.connect(_buy.bind(browsing,row,included))
		choices.add_child(pick)
	var note := Label.new()
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not _open(browsing): note.text = "Closed"
	elif economy.mode == "": note.text = "Connecting to your account"
	elif economy.mode == "online" and not economy.online(): note.text = "Reconnecting to your account."
	elif _legacy(): note.text = "This relay accepts Marketplace meal swipes only."
	elif economy.mode == "online" and not _compatible(): note.text = "Food menu versions differ. Refresh the game to order."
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
	if _busy() or not _can_buy(venue, row[0]) or venue != nearby or not _open(venue) or not _serving(venue, row[0]) or not meal().is_empty(): return
	panel.hide()
	if economy.mode == "online" and _compatible():
		_start_online("food.buy", {"venue": venue, "item": row[0]})
		return
	ordered = {"venue":venue,"name":row[0],"shape":row[2]}
	if swipe: legacy_owner = economy.net.acct_id
	pending = "jobs.buy_food" if swipe else "food.buy"
	economy.request(pending,{"kind":"swipe"} if swipe else {"venue":venue,"item":row[0]})

func _result(action: String, ok: bool, err: String, _state: Dictionary) -> void:
	if pending == "" or action != pending: return
	pending = ""
	if not journal.order.is_empty() and journal.order.action == action and economy.mode == "online":
		if order_account != economy.net.acct_id:
			return # Keep its journal with its account. Reconcile after that player returns.
		# Transport timeouts leave the commit outcome unknown. Keep the durable ID until answered.
		if not ok and err in ["timeout", "offline", "server busy", "busy, try again", "slow down", "no account"]:
			retry_at = Time.get_ticks_msec() + retry_delay
			retry_delay = mini(retry_delay * 2, 30000)
			_notice("Checking your food order…")
			return
		var item_name := str(journal.order.params.get("item", "meal"))
		if ok and action == "food.buy" and visible_order_id == str(journal.order.params.order_id):
			_prepare_meal(journal.order.params.get("venue", ""), meal()) # polish
		visible_order_id = ""
		journal.complete()
		retry_at = 0
		retry_delay = 1000
		if ok and action == "food.eat": bite_time = 1.8
		_notice(("Enjoy your meal" if action == "food.eat" else "Preparing " + item_name if Time.get_ticks_msec() < preparing_until else "Picked up " + item_name) if ok else err)
		return
	if ok and action == "jobs.buy_food" and economy.net.acct_id == legacy_owner: swipe_meal = ordered.duplicate()
	if ok and action in ["food.buy", "jobs.buy_food"]: _prepare_meal(ordered.get("venue",""), ordered) # polish
	if ok and action == "food.eat": bite_time = 1.8
	_notice(("Enjoy your meal" if action == "food.eat" else ("Preparing " if Time.get_ticks_msec() < preparing_until else "Picked up ") + str(ordered.get("name","meal"))) if ok else err)
	ordered.clear()

# polish: animate only a confirmed order and keep a replay away from a different venue.
func _prepare_meal(venue: String, item: Dictionary) -> void:
	if not is_instance_valid(displays.get(venue)): return
	var shift = displays[venue].get_node_or_null("Shift")
	if shift and venue == nearby:
		shift.prepare(item.get("shape","plate"))
		preparing_until = Time.get_ticks_msec() + 3300

func _closed() -> void:
	UI.hold(main,"food",false)
	Input.mouse_mode = previous_mouse

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_Y:
		if button.is_visible_in_tree() and not button.disabled and not main.player.frozen:
			get_viewport().set_input_as_handled()
			_interact()
