extends Node
## New player flow (overnight build, 4 Dec 2026; docs/overnight/housing.md): once play starts and the economy knows
## the player, a first-time player picks domestic or international (F-1) (action housing.set_origin, once), then is
## told to find housing first: the listings open, with the way to Residence Life (Euclid Commons room 198) for the CSU
## halls or a building's front desk off campus. Until a lease is signed a small "Find housing first" chip stays on the
## HUD (it opens the listings). Classes and jobs check main.features.housing.has_lease().
## Skipped in test runs (C.test_run) unless --onboarding is given.

const C := preload("res://scripts/ui/common.gd")

var main: Node
var econ: Node
var housing: Node
var _panel: PanelContainer
var _chip: Button
var _step := ""                  # "", "origin", "find", "done"
var _shown_find := false
var _t := 0.0


func setup(m: Node) -> void:
	main = m
	econ = main.features.get("economy")
	housing = main.features.get("housing")
	var s: float = main._hud_scale
	_chip = Button.new()
	_chip.text = "Find housing first"
	_chip.tooltip_text = "Classes and jobs open once you sign a lease"
	_chip.visible = false
	_chip.size_flags_horizontal = Control.SIZE_SHRINK_END
	_chip.pressed.connect(_open_listings)
	C.add_to_column(main, _chip, 3)
	_panel = PanelContainer.new()
	_panel.theme = C.theme(s)
	_panel.visible = false
	var vp: Vector2 = main.get_viewport().get_visible_rect().size
	var w := minf(520.0 * s, vp.x - 24.0)
	_panel.custom_minimum_size = Vector2(w, 0)
	_panel.position = Vector2((vp.x - w) / 2.0, vp.y * 0.22)
	main._hud_layer.add_child(_panel)
	C.modal(main, _panel)


func _active() -> bool:
	if econ == null or not econ.has_method("me") or main._playable_ms < 0:
		return false
	if C.test_run(main) and not main._args.has("onboarding"):
		return false
	var ui = main.features.get("ui")
	return ui == null or str(ui.get("mode")) == "play"


func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.3
	if not _active():
		_chip.visible = false
		return
	var me: Dictionary = econ.me()
	if me.is_empty():
		return
	var leased := str(me.get("lease", "")) != ""
	_chip.visible = not leased and str(me.get("origin", "")) != ""
	if str(me.get("origin", "")) == "":
		if _step != "origin":
			_step = "origin"
			_show_origin()
	elif not leased:
		if _step != "find" and not _shown_find:
			_step = "find"
			_shown_find = true
			_show_find()
	elif _step != "done":
		_step = "done"
		_panel.visible = false


func _fill(title: String, text: String, buttons: Array) -> void:
	for c in _panel.get_children():
		c.queue_free()
	var s: float = main._hud_scale
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(10 * s))
	_panel.add_child(v)
	v.add_child(C.label(title, 22 * s))
	var l := C.label(text, 15 * s)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = _panel.custom_minimum_size.x - 30 * s
	v.add_child(l)
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", int(10 * s))
	v.add_child(r)
	for b in buttons:
		var btn := Button.new()
		btn.text = b[0]
		btn.pressed.connect(b[1])
		r.add_child(btn)
	_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _show_origin() -> void:
	_fill("Welcome to Cleveland State",
		"You start with $2,000. Are you a domestic student, or an international student on an F-1 visa? (F-1 students may only work on campus, at most 20 hours a week during the semester.) You choose once.",
		[["Domestic", func(): _origin("domestic")], ["International (F-1)", func(): _origin("international")]])


func _origin(o: String) -> void:
	_panel.visible = false
	econ.request("housing.set_origin", {"origin": o})


func _show_find() -> void:
	_fill("Find housing first",
		"Classes and jobs open once you have signed a lease. CSU halls (Fenn Tower, Euclid Commons, The Edge, The Langston): Residence Life, Euclid Commons room 198, 2450 Euclid Ave. Off-campus apartments: the building's front desk. You pay a deposit and the first month when you sign; rent is due every 4 real days (one college month).",
		[["See the listings", _open_listings], ["Later", func(): _panel.visible = false]])


func _open_listings() -> void:
	_panel.visible = false
	if housing and housing.has_method("open_listings"):
		housing.open_listings(housing.at_office() if housing.has_method("at_office") else "")
