extends Node
## Phone wallet and named seller conversations share the same account and purchase intents.
signal seller_handoff(venue_id: String, event_id: String, item_id: String, order_id: String)
signal gate_presented(venue_id: String, event_id: String)

const UI = preload("res://scripts/ui/common.gd")
const Econ = preload("res://scripts/econ/econ.gd")
const Rules = preload("res://scripts/life/commerce/rules.gd")
const Shelf = preload("res://scripts/life/commerce/catalog.gd")
const Journal = preload("res://scripts/life/commerce/journal.gd")
const TRANSIENT := ["timeout", "offline", "server busy", "busy, try again", "slow down", "no account"]

var main: Node
var life: Node
var economy: Node
var phone := Button.new()
var heading := Label.new()
var greeting := Label.new()
var nav := Button.new()
var scroll := ScrollContainer.new()
var screen := ""
var channel := "counter"
var seller := {}
var receipt_shown := false
var active_order := ""
var scale_ui := 1.0
var layout := VBoxContainer.new()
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
	panel.title = "Tickets"
	panel.popup_hide.connect(_closed)
	scale_ui = float(main._hud_scale)
	phone.text = "Phone"
	phone.tooltip_text = "Open ticket wallet (P)"
	phone.custom_minimum_size = Vector2(75, 54) * scale_ui
	phone.size_flags_horizontal = Control.SIZE_SHRINK_END
	UI.add_to_column(main, phone, 6)
	phone.pressed.connect(open_phone)
	panel.theme = UI.theme(scale_ui)
	panel.theme.default_font_size = roundi(17 * scale_ui)
	var surface := UI.panel_box(scale_ui, 18)
	surface.bg_color = Color("#102a24")
	panel.add_theme_stylebox_override("panel", surface)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	panel.add_child(layout)
	layout.add_theme_constant_override("separation", roundi(8 * scale_ui))
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", roundi(8 * scale_ui))
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	for label in [heading, greeting, balance, notice]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.add_theme_font_size_override("font_size", roundi(23 * scale_ui))
	heading.add_theme_color_override("font_color", UI.ACCENT)
	column.add_child(heading)
	column.add_child(greeting)
	column.add_child(balance)
	column.add_child(games)
	games.fit_to_longest_item = false
	games.custom_minimum_size.y = 54 * scale_ui
	games.item_selected.connect(_select_game)
	column.add_child(notice)
	column.add_child(choices)
	nav.text = "Back to phone"
	nav.custom_minimum_size.y = 54 * scale_ui
	var footer := HBoxContainer.new()
	layout.add_child(footer)
	nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(nav)
	nav.pressed.connect(_phone_home)
	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size.y = 54 * scale_ui
	close.pressed.connect(panel.hide)
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(close)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_P:
		if not panel.visible and not main.player.frozen:
			get_viewport().set_input_as_handled()
			open_phone()

func open_phone() -> void:
	if panel.visible or main.player.frozen:
		return
	_phone_home()
	_show()

func _phone_home() -> void:
	screen = "wallet"
	venue = ""
	selected_event = ""
	seller = {}
	channel = "phone"
	active_order = ""
	receipt_shown = false
	notice.text = ""
	_render()
	scroll.scroll_vertical = 0

func open_gate_wallet(id: String, event: String, seller_name := "") -> void:
	if panel.visible or id == "rockhall":
		return
	screen = "gate"
	venue = id
	selected_event = event
	seller = {"seller": seller_name}
	notice.text = ""
	_render()
	_show()

func _present_ticket() -> void:
	if screen == "gate" and has_ticket(venue, selected_event):
		var id := venue
		var event := selected_event
		panel.hide()
		gate_presented.emit(id, event)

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

func open_kiosk(id: String, seller_name := "") -> void:
	open_seller(id, {"seller": seller_name})

func open_seller(id: String, context: Dictionary) -> void:
	_open(id, true, context)

func open_concessions(id: String, seller_name := "") -> void:
	if seller_name == "":
		seller_name = {"rocket": "Alex Reyes", "guardians": "Sam Miller", "browns": "Jo Turner"}.get(id, "Concessions attendant")
	_open(id, false, {"seller": seller_name})

func _browse(id: String) -> void:
	_open(id, true, {}, true)

func _open(id: String, selling_tickets: bool, context: Dictionary, from_phone := false) -> void:
	if not economy or (panel.visible and not (from_phone and screen == "wallet")):
		return
	var origin := "phone" if from_phone else str(context.get("channel", "counter"))
	if not from_phone and not Rules.at_counter(id, selling_tickets, str(context.get("office_id", "")), main.player.global_position):
		return
	venue = id
	ticket = selling_tickets
	screen = "sale"
	seller = context.duplicate(true)
	channel = origin
	active_order = ""
	receipt_shown = false
	selected_event = ""
	games.clear()
	var now := int(Clock.unix())
	if id == "rockhall":
		selected_event = "rockhall-" + Shelf.date_at(now)
	elif ticket:
		for game in life.upcoming(id, now):
			if seller.has("event_ids") and game.id not in seller.event_ids:
				continue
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
	scroll.scroll_vertical = 0
	if not panel.visible:
		_show()

func _show() -> void:
	previous_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	UI.hold(main, "life_checkout", true)
	var size := get_viewport().get_visible_rect().size
	panel.popup_centered(Vector2i(minf(size.x-20, 490 * scale_ui), minf(size.y-24, (355 if screen == "gate" else 540) * scale_ui)))

func _closed() -> void:
	active_order = ""
	receipt_shown = false
	UI.hold(main, "life_checkout", false)
	# On web the next world click recaptures the pointer with a fresh user gesture.
	if not (OS.has_feature("web") and previous_mouse == Input.MOUSE_MODE_CAPTURED):
		Input.mouse_mode = previous_mouse

func _select_game(index: int) -> void:
	active_order = ""
	receipt_shown = false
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

func _choice(caption: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 54 * scale_ui
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(callback)
	choices.add_child(button)

func _line(caption: String) -> void:
	var label := Label.new()
	label.text = caption
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	choices.add_child(label)

func _ticket_card(id: String, event_id: String) -> void:
	var info := event_id
	if id == "rockhall":
		info = event_id.trim_prefix("rockhall-")
	else:
		for game in life.calendar.games:
			if game.id == event_id:
				info = "%s vs %s · %s" % [str(game.team).capitalize(), game.opponent, game.date]
				break
	var held: Dictionary = economy.me().get("life_tickets", {}).get(event_id, {})
	var card := PanelContainer.new()
	var paper := UI.panel_box(scale_ui, 14)
	paper.bg_color = Color("#eaf5e9")
	paper.border_color = Color("#9bcfb1")
	card.add_theme_stylebox_override("panel", paper)
	var details := VBoxContainer.new()
	card.add_child(details)
	for caption in [Shelf.title(id), info, held.get("label", "")]:
		var label := Label.new()
		label.text = str(caption)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_color_override("font_color", Color("#163c30"))
		label.add_theme_constant_override("outline_size", 0)
		details.add_child(label)
	choices.add_child(card)

func _wallet() -> void:
	balance.visible = screen != "gate"
	heading.text = "Ticket wallet"
	balance.text = "Balance " + _usd(economy.money())
	greeting.text = "Your tickets"
	if screen == "gate":
		heading.text = str(seller.get("seller", "Gate attendant"))
		if heading.text == "":
			heading.text = "Gate attendant"
		greeting.text = "Please show your mobile ticket."
		if has_ticket(venue, selected_event):
			_ticket_card(venue, selected_event)
			_choice("Show ticket", _present_ticket)
		else:
			_line("You need a ticket for this home game.")
		return
	var count := 0
	var held: Dictionary = economy.me().get("life_tickets", {})
	for event_id in held:
		var id := str(held[event_id].get("venue", ""))
		if has_ticket(id, event_id):
			_ticket_card(id, event_id)
			count += 1
	if count == 0:
		_line("Your wallet is empty.")
	_line("Buy game tickets")
	for id in ["browns", "guardians", "rocket"]:
		_choice(Shelf.title(id), _browse.bind(id))

func _render() -> void:
	for child in choices.get_children():
		choices.remove_child(child)
		child.queue_free()
	var now := int(Clock.unix())
	last_render_minute = now / 60
	last_compatible = _compatible()
	games.visible = screen == "sale" and ticket and venue != "rockhall" and games.item_count > 0
	nav.visible = screen == "sale" and channel == "phone"
	notice.visible = notice.text != ""
	greeting.visible = true
	if screen != "sale":
		_wallet()
		return
	balance.visible = true
	if channel == "phone":
		heading.text = "Mobile tickets"
		greeting.text = "Choose a home game and section."
	else:
		heading.text = str(seller.get("seller", ""))
		if heading.text == "":
			heading.text = "Ticket agent" if ticket else "Concessions attendant"
		greeting.text = str(seller.get("greeting", "Your CSU student ID qualifies for student admission." if venue == "rockhall" else ("Which game would you like to see?" if ticket else "What can I get you?")))
		if seller.get("location", "") != "":
			greeting.text = str(seller.location) + "\n" + greeting.text
	balance.text = "%s\n%s  ·  Balance %s" % [Shelf.title(venue), "Tickets" if ticket else "Concessions", _usd(economy.money())]
	if ticket and Shelf.catalog.presales.has(selected_event):
		balance.text += "\nSimulated advance ticket · Game-day entry requires a published start time."
	if receipt_shown:
		greeting.visible = false
		if ticket and has_ticket(venue, selected_event):
			_ticket_card(venue, selected_event)
		return
	var rows := Shelf.rows(venue, selected_event, ticket, now)
	var status := ""
	if not _compatible():
		status = "Online venue checkout is unavailable on this relay." if economy.mode == "online" else "Waiting for your account."
	elif not rows.is_empty() and not Rules.channel_allows(venue, ticket, channel, str(seller.get("office_id", "")), selected_event, now):
		status = "This seller cannot offer that event now."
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
		btn.custom_minimum_size.y = 54 * scale_ui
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
	var office_id := str(seller.get("office_id", ""))
	if row.is_empty() or not Rules.channel_allows(venue, ticket, channel, office_id, selected_event, now) or (channel != "phone" and not Rules.at_counter(venue, ticket, office_id, main.player.global_position)):
		notice.text = "This sale is no longer available here."
		_render()
		return
	var bytes := Crypto.new().generate_random_bytes(16)
	if bytes.size() != 16:
		return
	var p := {"catalog": Shelf.version(), "order_id": bytes.hex_encode(), "venue": venue, "event_id": selected_event, "item": item}
	p.channel = channel
	if office_id != "":
		p.office_id = office_id
	active_order = p.order_id
	var a := "life.ticket" if ticket else "life.concession"
	if economy.mode == "offline":
		pending = {"action": a, "params": p}
		economy.request(a, p)
	else:
		_bind_account()
		if not journal.begin(a, p):
			notice.text = "Could not record a new order. Checking for an earlier purchase."
			_render()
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
	if journal.entry.is_empty():
		return
	if journal.entry.params.get("channel") != "phone" and not economy.net.refresh_position():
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
	if active_order == order.params.order_id and panel.visible:
		if ok:
			receipt_shown = true
			var item: Dictionary = _state.get("life_tickets", {}).get(order.params.event_id, {}) if action == "life.ticket" else _state.get("meal", {})
			var label := str(item.get("label", item.get("name", order.params.item)))
			var paid := ""
			if item.has("paid_cents"):
				paid = " · Paid " + _usd(int(item.paid_cents))
			var handoff := "Here’s your meal."
			if action == "life.ticket":
				handoff = "Here’s your admission ticket." if venue == "rockhall" else "Your mobile ticket is in your wallet."
			notice.text = "%s\n%s%s" % [handoff, label, paid]
			if channel != "phone":
				seller_handoff.emit(venue, order.params.event_id, order.params.item, order.params.order_id)
		else:
			notice.text = err
	if panel.visible:
		_render()

func stats() -> Dictionary:
	return {"screen": screen if panel.visible else "", "channel": channel, "venue": venue if panel.visible else "", "room": ("kiosk" if ticket else "concessions") if panel.visible else "",
		"open": panel.visible, "event_id": selected_event, "section": ticket_section(venue, selected_event),
		"balance_cents": economy.money() if economy else 0, "pending": not pending.is_empty() or not journal.entry.is_empty(),
		"completed": completed, "message": notice.text, "mode": economy.mode if economy else ""}
