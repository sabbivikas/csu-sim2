extends Node
## Budget panel (overnight build, 4 Dec 2026, jobs agent): one readable page of money in and out. Button "Budget",
## default key L. Reads main.features.economy.me() only; changes go through economy.request() (food plan, one meal).
## Rent comes from the player's housing state (scripts/econ/housing_rules.gd helpers when that file exists); wages,
## food, books, phone and the RA credit from jobs (scripts/econ/jobs_rules.gd, data/jobs.json "costs").

const C := preload("res://scripts/ui/common.gd")
const Rules := preload("res://scripts/econ/jobs_rules.gd")
const College := preload("res://scripts/world/college.gd")
const HOUSING_RULES := "res://scripts/econ/housing_rules.gd"

var handheld := false
var main: Node
var econ: Node
var J := {}
var _panel: PanelContainer
var _box: VBoxContainer
var _btn: Button


func setup(m: Node) -> void:
	main = m
	J = _json("res://data/jobs.json")
	econ = main.features.get("economy")
	if econ and econ.has_signal("changed"):
		econ.changed.connect(_on_changed)
	var s: float = main._hud_scale
	_btn = Button.new()
	_btn.text = "Budget"
	_btn.focus_mode = Control.FOCUS_NONE
	_btn.pressed.connect(toggle)
	C.add_to_life_row(main, _btn, 6)
	_panel = PanelContainer.new()
	_panel.visible = false
	_panel.theme = C.theme(s)
	_panel.add_theme_stylebox_override("panel", C.panel_box(s, 18))
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.custom_minimum_size = Vector2(560, 0) * s
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(540, 460) * s
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(sc)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", int(5 * s))
	sc.add_child(_box)
	main._hud_layer.add_child(_panel)
	C.modal(main, _panel)


func _on_changed(_st: Dictionary) -> void:
	if _panel.visible or handheld:
		_render()


func _req(action: String, params: Dictionary) -> void:
	if econ and econ.has_method("request"):
		econ.request(action, params)


func me() -> Dictionary:
	return econ.me() if econ and econ.has_method("me") else {}


func toggle() -> void:
	if handheld:
		main.features.smartphone.open_app("Bank")
		return
	_panel.visible = not _panel.visible
	C.hold(main, "budget", _panel.visible)
	if _panel.visible or handheld:
		_render()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		var shortcut: bool = e.is_action_pressed(&"csu_budget") if InputMap.has_action(&"csu_budget") else e.physical_keycode == KEY_L
		if shortcut or (_panel.visible and e.physical_keycode == KEY_ESCAPE):
			toggle()
			get_viewport().set_input_as_handled()


func _l(text: String, size := 14.0, col := C.INK) -> Label:
	var l := C.label(text, size * main._hud_scale, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(l)
	return l


func _line(what: String, amount: String, note := "") -> void:
	var r := HBoxContainer.new()
	var a := C.label(what, 14 * main._hud_scale)
	a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART # polish: retain the amount column on phone.
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(a)
	var b := C.label(amount, 14 * main._hud_scale)
	if C.is_phone(main): # polish
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_child(b)
	_box.add_child(r)
	if note != "":
		_l(note, 11, C.DIM)


func _render() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var st := me()
	var now := int(Time.get_unix_time_from_system())
	var top := HBoxContainer.new()
	var t := C.label("Budget", 20 * main._hud_scale)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	var close := Button.new()
	close.text = "Close"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(toggle)
	top.add_child(close)
	_box.add_child(top)
	if st.is_empty():
		_l("No account yet (the economy is starting).", 14, C.DIM)
		return
	var js: Dictionary = st.get("jobs", {}) if st.get("jobs") is Dictionary else {}
	var costs: Dictionary = J.get("costs", {})
	var co: Dictionary = js.get("costs", {})
	_line("Money", "$" + Rules.usd(int(st.get("money", 0))))
	if int(js.get("owed", 0)) > 0:
		_line("Bills owed (taken from your next wages)", "$" + Rules.usd(int(js.owed)))
	_l("College time: %s. 1 real day = 1 college week; a college month (rent, phone) = 4 real days." % College.label(now), 11, C.DIM)
	_l("Coming up", 16, C.ACCENT)
	# Rent (housing state).
	var h: Dictionary = st.get("housing", {}) if st.get("housing") is Dictionary else {}
	if str(st.get("lease", "")) == "":
		_line("Rent", "no lease", "Sign a lease first (button Housing).")
	else:
		var rent := _rent(st)
		var due := int(h.get("next_due", 0))
		_line("Rent (your share, each college month)", ("$" + Rules.usd(rent)) if rent >= 0 else "see Housing",
			("next due in %s" % _span(due - now)) if due > now else ("owed now: $%s" % Rules.usd(int(h.get("owed", 0))) if int(h.get("owed", 0)) > 0 else ""))
		if h.get("prepaid",0)>0:
			_line("Prepaid toward the 1st", "$" + Rules.usd(int(h.prepaid)))
		if int(h.get("owed",0))>0:
			_line("Unpaid rent", "$" + Rules.usd(int(h.owed)))
	var plan := str(js.get("food_plan", "groceries"))
	var pd: Dictionary = costs.get("food_plans", {}).get(plan, {})
	var ra: bool = js.get("list", {}).has("ra")
	_line("Food: %s" % pd.get("label", plan), "free (RA meal plan)" if ra else "$%s / college week" % Rules.usd(int(pd.get("cents_week", 0))),
		("next charge in %s" % _span(int(co.food_next) - now)) if co.has("food_next") else "starts with your lease")
	_line("Phone (prepaid plan)", "$%s / college month" % Rules.usd(int(costs.get("phone_cents_month", 2500))),
		("next bill in %s" % _span(int(co.phone_next) - now)) if co.has("phone_next") else "starts with your lease")
	var sem_end := int(College.at(now).semester_end)
	_line("Textbooks and supplies", "$%s / semester" % Rules.usd(int(costs.get("books_cents_semester", 50000))),
		"next semester's books in %s" % _span(sem_end - now) if co.has("books_sem") else "charged with your first bills")
	if ra:
		_line("RA housing credit", "+$%s / college month" % Rules.usd(int(Rules.find_job(J, "ra").get("reward", {}).get("rent_credit_cents_month", 0))),
			("next in %s (approximate reward, see Jobs)" % _span(int(co.ra_next) - now)) if co.has("ra_next") else "")
	_l("Income", 16, C.ACCENT)
	var wk_in := 0
	var wk0 := float(College.to_unix(College.at(now).semester, College.at(now).week, 0, 0.0))
	for row in st.get("ledger", []):
		if row is Array and row.size() > 2 and float(row[0]) >= wk0 and int(row[1]) > 0 and str(row[2]).begins_with("shift"):
			wk_in += int(row[1])
	_line("Wages this college week", "$" + Rules.usd(wk_in))
	_line("Wages since you started", "$" + Rules.usd(int(js.get("earned", 0))))
	var ups := Rules.upcoming(st, {"college": _json("res://data/college.json"), "jobs": J}, now)
	if not ups.is_empty():
		var u: Dictionary = ups[0]
		var job := Rules.find_job(J, str(u.job))
		_line("Next shift: %s %s" % [job.place, Rules.slot_text(u.slot)], "$%s" % Rules.usd(int(u.slot.hours) * int(job.wage_cents)) + (" + tips" if bool(job.get("tipped", false)) else ""),
			"now" if bool(u.open) else "in " + _span(int(u.occ) - now))
	_l("Food plan", 16, C.ACCENT)
	var r: Container = VBoxContainer.new() if C.is_phone(main) else HBoxContainer.new() # polish
	r.add_theme_constant_override("separation", int(8 * main._hud_scale))
	for k in costs.get("food_plans", {}):
		var b := Button.new()
		b.text = "%s ($%s/wk)" % [costs.food_plans[k].label, Rules.usd(int(costs.food_plans[k].cents_week))]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if C.is_phone(main) else TextServer.AUTOWRAP_OFF # polish
		b.toggle_mode = true
		b.button_pressed = k == plan
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_req.bind("jobs.set_food", {"plan": k}))
		r.add_child(b)
	_box.add_child(r)
	var meal := Button.new()
	meal.text = "Buy one meal at the Viking Marketplace door ($%s)" % Rules.usd(int(costs.get("swipe_cents", 1100)))
	meal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART # polish
	meal.focus_mode = Control.FOCUS_NONE
	meal.pressed.connect(_req.bind("jobs.buy_food", {"kind": "swipe"}))
	_box.add_child(meal)
	_l("Recent", 16, C.ACCENT)
	var led: Array = st.get("ledger", [])
	for i in range(led.size() - 1, maxi(-1, led.size() - 11), -1):
		var row = led[i]
		if row is Array and row.size() > 2:
			_line(str(row[2]), ("+$" if int(row[1]) >= 0 else "-$") + Rules.usd(absi(int(row[1]))), "")
	_l("Sources: Ohio minimum wage (Ohio Department of Commerce, CSU student employment), CSU meal plans and cost of attendance, USDA food plans, prepaid phone plans; research/jobs-2026-12-04.md. Food and phone are approximate.", 10, C.DIM)


## This player's rent share in cents, or -1 if the housing rules are not there to say.
func _rent(st: Dictionary) -> int:
	if not ResourceLoader.exists(HOUSING_RULES):
		return -1
	var HR = load(HOUSING_RULES)
	var hf = main.features.get("housing")
	if HR == null or hf == null or not hf.has_method("data_all") or not HR.has_method("type_of_unit") or not HR.has_method("share_of"):
		return -1
	var t = HR.type_of_unit(hf.data_all(), str(st.lease))
	if t == null:
		return -1
	var units: Dictionary = st.get("units", {})
	var occ: Array = units.get(st.lease, {}).get("occupants", []) if units.get(st.lease) is Dictionary else []
	return int(HR.share_of(t, occ if not occ.is_empty() else [str(st.get("id", ""))], str(st.get("id", ""))))


func _span(s: int) -> String:
	if s <= 0:
		return "now"
	if s < 3600:
		return "%d min" % maxi(1, s / 60)
	if s < 86400 * 2:
		return "%d h %d min" % [s / 3600, (s % 3600) / 60]
	return "%d days" % (s / 86400)


static func _json(path: String) -> Dictionary:
	var f := FileAccess.get_file_as_string(path)
	var d = JSON.parse_string(f) if f != "" else null
	return d if d is Dictionary else {}
