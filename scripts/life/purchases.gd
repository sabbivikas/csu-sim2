extends Node
## Venue counter UI. Both modes submit purchase intents to the game's economy.
const UI = preload("res://scripts/ui/common.gd")
const Econ = preload("res://scripts/econ/econ.gd")
const Rules = preload("res://scripts/life/commerce/rules.gd")
const Shelf = preload("res://scripts/life/commerce/catalog.gd")
const Journal = preload("res://scripts/life/commerce/journal.gd")
const TRANSIENT := ["timeout", "offline", "server busy", "busy, try again", "slow down", "no account"]

var main: Node
var life: Node
var economy: Node
var panel := PopupPanel.new()
var choices := VBoxContainer.new()
var games := OptionButton.new()
var balance := Label.new()
var notice := Label.new()
var venue := ""
var ticket := true
var selected_event := ""
var journal := Journal.new()
var pending := {}
var completed := 0
var previous_mouse := Input.MOUSE_MODE_VISIBLE
var retry_delay := 1000
var last_render_minute := -1
var last_compatible := false
var next_try := 0
var timer := 0.0

func setup(game: Node, service: Node) -> void:
	main = game
	life = service
	economy = main.features.economy
	Econ._rules["life"] = Rules
	Rules.position = Callable(main.player, "get_global_position")
	economy.result.connect(_result)
	economy.changed.connect(_state_changed)
	main._hud_layer.add_child(panel)
	panel.title = "Venue purchases"
	panel.popup_hide.connect(_closed)
	var scroll := ScrollContainer.new()
	panel.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	balance.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(balance)
	column.add_child(games)
	games.fit_to_longest_item = false
	games.item_selected.connect(_select_game)
	column.add_child(choices)
	column.add_child(notice)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var close := Button.new()
	close.text = "Close"
	close.pressed.connect(panel.hide)
	column.add_child(close)

func has_ticket(id: String, event_id: String) -> bool:
	return ticket_section(id, event_id) != ""

func ticket_section(id: String, event_id: String) -> String:
	if not economy:
		return ""
	# Keep an issued ticket through an ordinary zone handoff; reject state belonging to a different account.
	if economy.mode == "online" and (economy.net.acct_id == "" or economy.me().get("id") != economy.net.acct_id):
		return ""
	var stored: Dictionary = economy.me().get("life_tickets", {}).get(event_id, {})
	return str(stored.get("section", "")) if stored.get("venue") == id else ""

func open_kiosk(id: String) -> void:
	_open(id, true)

func open_concessions(id: String) -> void:
	_open(id, false)

func _open(id: String, selling_tickets: bool) -> void:
	if not economy or panel.visible or not Shelf.near(id, selling_tickets, main.player.global_position):
		return
	venue = id
	ticket = selling_tickets
	selected_event = ""
	games.clear()
	var now := int(Clock.unix())
	if id == "rockhall":
		selected_event = "rockhall-" + Shelf.date_at(now)
	elif ticket:
		for game in life.upcoming(id, now):
			var date_label: String
			if Shelf.catalog.presales.has(game.id):
				date_label = "%s · Time TBD" % game.date
			elif Shelf.catalog.events.has(game.id):
				var start := int(game.start)
				date_label = Time.get_datetime_string_from_unix_time(start + Clock.utc_offset_h(start) * 3600, true).left(16) + " ET"
			else:
				continue
			games.add_item("%s · %s vs %s" % [date_label, str(game.team).capitalize(), game.opponent])
			games.set_item_metadata(games.item_count - 1, game.id)
		if games.item_count > 0:
			selected_event = games.get_item_metadata(0)
	else:
		selected_event = str(life.game_at(id, now).get("id", ""))
	games.visible = ticket and id != "rockhall" and games.item_count > 0
	notice.text = ""
	_render()
	previous_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	UI.hold(main, "life_checkout", true)
	var size := get_viewport().get_visible_rect().size
	panel.popup_centered(Vector2i(minf(size.x-20, 480), minf(size.y-24, 420)))

func _closed() -> void:
	UI.hold(main, "life_checkout", false)
	Input.mouse_mode = previous_mouse

func _select_game(index: int) -> void:
	selected_event = games.get_item_metadata(index)
	notice.text = ""
	_render()

static func _usd(cents: int) -> String:
	return "$%d.%02d" % [cents / 100, cents % 100]

func _state_changed(_state: Dictionary) -> void:
	if panel.visible:
		_render()

func _compatible() -> bool:
	return economy.mode == "offline" or (economy.online() and economy.me().get("life_catalog", "") == Shelf.version())

func _render() -> void:
	for child in choices.get_children():
		choices.remove_child(child)
		child.queue_free()
	balance.text = "%s\n%s  ·  Balance %s" % [Shelf.title(venue), "Tickets" if ticket else "Concessions", _usd(economy.money())]
	if ticket and Shelf.catalog.presales.has(selected_event):
		balance.text += "\nSimulated advance ticket · Game-day entry requires a published start time."
	var now := int(Clock.unix())
	last_render_minute = now / 60
	last_compatible = _compatible()
	var rows := Shelf.rows(venue, selected_event, ticket, now)
	var status := ""
	if not _compatible():
		status = "Online venue checkout is unavailable on this relay." if economy.mode == "online" else "Waiting for your account."
	elif rows.is_empty():
		status = "No admission available now." if ticket else "Concessions closed."
	elif ticket and has_ticket(venue, selected_event):
		status = "Ticket held · " + str(economy.me().life_tickets[selected_event].label)
	elif not ticket and not has_ticket(venue, selected_event):
		status = "A ticket for this event is required."
	elif not ticket and not economy.me().get("meal", {}).is_empty():
		status = "Finish your meal first."
	elif not pending.is_empty() or (economy.mode == "online" and not journal.entry.is_empty()):
		status = "Checking your order…"
	if status != "":
		var label := Label.new()
		label.text = status
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		choices.add_child(label)
	for row in rows:
		var btn := Button.new()
		var cents = row.get("price_cents")
		var text := str(row.label) + "   "
		if cents == null:
			text += "Price unavailable"
		else:
			text += ("≈ " if row.get("approximate", false) else "") + _usd(int(cents))
			if ticket and row.get("min_cents") != null and row.get("max_cents") != null and row.min_cents != row.max_cents:
				text += "  (range %s–%s)" % [_usd(int(row.min_cents)), _usd(int(row.max_cents))]
		btn.text = text
		btn.tooltip_text = str(row.get("basis", ""))
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.disabled = status != "" or cents == null or int(cents) > economy.money()
		btn.pressed.connect(_buy.bind(str(row.id)))
		choices.add_child(btn)
	if venue == "rockhall" and ticket:
		var rates: Dictionary = Shelf.catalog.museum.admission
		var info := Label.new()
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.text = ("Museum rates for visitors\n$%d with ID · Eligible Northeast Ohio residents or active college students\n" % int(rates.local_or_student_with_id_usd)
			+ "$%d with ID · Active or retired military, police or first responders\n" % int(rates.military_or_first_responder_with_id_usd)
			+ "$%d · Ages 6–12\n" % int(rates.ages_6_to_12_usd)
			+ "Free · Ages 5 and under, members, or Cleveland city residents through CLE VIP with proof of residency")
		choices.add_child(info)

func _buy(item: String) -> void:
	if not _compatible() or not pending.is_empty():
		return
	var now := int(Clock.unix())
	var row := Shelf.offer(venue, selected_event, item, ticket, now)
	if row.is_empty() or not Shelf.near(venue, ticket, main.player.global_position):
		notice.text = "This sale is no longer available here."
		_render()
		return
	var bytes := Crypto.new().generate_random_bytes(16)
	if bytes.size() != 16:
		return
	var p := {"catalog": Shelf.version(), "order_id": bytes.hex_encode(), "venue": venue, "event_id": selected_event, "item": item}
	var a := "life.ticket" if ticket else "life.concession"
	if economy.mode == "offline":
		pending = {"action": a, "params": p}
		economy.request(a, p)
	else:
		_bind_account()
		if not journal.begin(a, p):
			notice.text = "Could not record a new order. Checking for an earlier purchase."
			return
		_send()
	_render()

func _bind_account() -> void:
	var old := journal.key
	journal.bind_account(economy.net.url, economy.net.acct_id)
	if journal.key != old:
		retry_delay = 1000
		next_try = 0
		if panel.visible:
			_render()

func _process(dt: float) -> void:
	timer -= dt
	if timer > 0.0:
		return
	timer = 0.25
	if panel.visible and (int(Clock.unix()) / 60 != last_render_minute or _compatible() != last_compatible):
		_render()
	if not economy or not economy.online() or economy.net.acct_id == "" or not pending.is_empty():
		return
	_bind_account()
	if not journal.entry.is_empty() and Time.get_ticks_msec() >= next_try and economy.me().has("life_catalog"):
		_send()

func _send() -> void:
	if journal.entry.is_empty() or not economy.net.refresh_position():
		return
	pending = journal.entry.duplicate(true)
	pending.account = economy.net.acct_id
	economy.request(pending.action, pending.params)

func _result(action: String, ok: bool, err: String, _state: Dictionary) -> void:
	if pending.is_empty() or pending.action != action:
		return
	var order := pending
	pending = {}
	if order.has("account"):
		if order.account != economy.net.acct_id:
			return
		if not ok and err in TRANSIENT:
			next_try = Time.get_ticks_msec() + retry_delay
			retry_delay = mini(30000, retry_delay * 2)
			notice.text = "Checking your order…"
			return
		journal.complete(order.params.order_id)
		retry_delay = 1000
		next_try = 0
	if ok:
		completed += 1
	notice.text = ("Ticket issued." if action == "life.ticket" else "Concession picked up.") if ok else err
	if panel.visible:
		_render()

func stats() -> Dictionary:
	return {"venue": venue if panel.visible else "", "room": ("kiosk" if ticket else "concessions") if panel.visible else "",
		"open": panel.visible, "event_id": selected_event, "section": ticket_section(venue, selected_event),
		"balance_cents": economy.money() if economy else 0, "pending": not pending.is_empty() or not journal.entry.is_empty(),
		"completed": completed, "message": notice.text, "mode": economy.mode if economy else ""}
