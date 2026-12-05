extends Node
## Guest accounts (overnight build, 4 Dec 2026; docs/overnight/contract.md "Relay protocol additions",
## docs/overnight/net.md). No login: the first time the game connects to a relay, the relay makes a guest account
## and answers with its id, a secret key (kept on this device) and a recovery code, shown once here:
## "Write this down to play on another device" with the code, Copy and "I wrote it down". On another device,
## "Play on another device" (title screen, top right, and the settings Online tab) takes the code and the relay
## answers with the same account. Name and look are saved on the server by net.gd's {t:'profile'} message.
##
## Stored on the device (common.gd save_json, key "csu.acct.v1"; localStorage on the web):
##   {id, key, code?}   code only until the player presses "I wrote it down" (so a closed tab does not lose it).
## Without a relay address nothing here shows (single-player has no account).
##
## Google sign-in, later: GOOGLE_SIGN_IN is false and the button is built hidden. To turn it on: get an ID token
## from Google Identity Services on the web page, call sign_in_google(token) (sends {t:'acct', google_token}; the
## relay currently answers {t:'err', e:'not yet'}), and set GOOGLE_SIGN_IN = true.
##
## API: id(), key(), has_account(), open_recover(), sign_in_google(token), signal account_changed(id).
## Test switches: --acct-reset (forget the stored account first), --acct-recover=CODE (recover at once),
##   --acct-show (show the code panel even in test runs; it is otherwise skipped in benches/tours),
##   --acct-settings (open the settings Online tab after 3 s: screenshots),
##   --acct-store=NAME (keep the account under csu.acct.NAME instead: two test clients on one machine).

signal account_changed(id: String)

const C := preload("res://scripts/ui/common.gd")
const Look := preload("res://scripts/people/look.gd")
const STORE := "csu.acct.v1"
const GOOGLE_SIGN_IN := false

var main: Node
var net: Node
var _acct := {}                  # {id, key, code?}
var _layer: CanvasLayer
var _code_panel: Control
var _code_label: Label
var _copy_btn: Button
var _rec_panel: Control
var _rec_edit: LineEdit
var _rec_status: Label
var _rec_waiting := false
var _mouse_was := Input.MOUSE_MODE_VISIBLE
var _title_btn: Button
var _google_btn: Button
var _settings_note: Label
var _store := STORE
var _shown_skip := false


func setup(m: Node) -> void:
	main = m
	net = m.features.get("net")
	if m._args.has("acct-store"):           # tests: two clients on one machine keep separate accounts
		_store = "csu.acct." + String(m._args["acct-store"]).validate_filename()
	if m._args.has("acct-reset"):
		C.save_json(_store, {})
	var a = C.load_json(_store)
	_acct = a if a is Dictionary else {}
	if net == null or not net.has_signal("account_msg"):
		return
	net.account_msg.connect(_on_msg)
	_hooks.call_deferred()


func id() -> String:
	return str(_acct.get("id", ""))


func key() -> String:
	return str(_acct.get("key", ""))


func has_account() -> bool:
	return id() != "" and key() != ""


## Google sign-in, later (see the header). Not reachable from the UI while GOOGLE_SIGN_IN is false.
func sign_in_google(token: String) -> bool:
	if not GOOGLE_SIGN_IN or net == null:
		return false
	return net.send_text(preload("res://scripts/net/protocol.gd").acct_google(token))


func _save() -> void:
	C.save_json(_store, _acct)


# ---- relay answers ----------------------------------------------------------------------------------------------

func _on_msg(m: Dictionary) -> void:
	if m.t == "acct":
		var new_id := str(m.get("id", ""))
		if new_id == "":
			return
		var changed := new_id != id()
		_acct.id = new_id
		if m.has("key") and str(m.key) != "":
			_acct.key = str(m.key)
		if m.has("code") and str(m.code) != "":
			_acct.code = str(m.code)        # kept until "I wrote it down"
		_save()
		if _rec_waiting and not m.has("code"):      # a new guest's answer is not the recovery's
			_rec_waiting = false
			_recovered(m)
		if changed:
			account_changed.emit(new_id)
		_update_settings_note()
	elif m.t == "err" and _rec_waiting:
		_rec_waiting = false
		if _rec_status:
			_rec_status.text = "That code did not work. Check it and try again."


## The server's saved name and look replace this device's (the player came from another device).
func _recovered(m: Dictionary) -> void:
	_acct.erase("code")
	_save()
	# relay/src/shard.js answers {t:'acct', id, key, st, name, look}; the test mock nests them in profile.
	var prof = m.get("profile", {})
	if not (prof is Dictionary):
		prof = {}
	var look = m.get("look", prof.get("look", null))
	var nm := str(m.get("name", prof.get("name", "")))
	var av = main.features.get("avatar")
	if look is Dictionary and not look.is_empty():
		var l := Look.clean(look)
		if nm != "":
			l["name"] = nm
		Look.save(l)
		if av and "look" in av:
			av.look = l
		if av and av.has_method("_on_look"):
			av._on_look(l)
	if net and net.has_method("refresh_look"):
		net.refresh_look()
	if _rec_status:
		_rec_status.text = "Welcome back%s. This device now plays as you." % ((", " + nm) if nm != "" else "")
	print("account: recovered on this device")
	get_tree().create_timer(8.0 if main._args.has("acct-recover") else 2.5).timeout.connect(_close_recover)


# ---- UI ---------------------------------------------------------------------------------------------------------

func _ensure_layer() -> void:
	if _layer:
		return
	_layer = CanvasLayer.new()
	_layer.layer = 30                  # over the title screen (10) and the HUD
	add_child(_layer)


func _panel(title: String) -> Array:
	_ensure_layer()
	var s: float = main._hud_scale
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var pc := PanelContainer.new()
	pc.theme = C.theme(s)
	pc.add_theme_stylebox_override("panel", C.panel_box(s, 20))
	var vp: Vector2 = main.get_viewport().get_visible_rect().size
	pc.custom_minimum_size.x = minf(440.0 * s, vp.x - 32.0)
	center.add_child(pc)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", int(10 * s))
	pc.add_child(box)
	var heading := C.label(title, 20 * s)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART # polish
	box.add_child(heading)
	return [shade, box]


func _hold(on: bool) -> void:
	if on:
		_mouse_was = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	C.hold(main, "account", on)
	if not on and _mouse_was == Input.MOUSE_MODE_CAPTURED and not C.held(main):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _show_code() -> void:
	if _code_panel or not _acct.has("code"):
		return
	if C.test_run(main) and not main._args.has("acct-show"):
		print("account: recovery code panel skipped in a test run")
		_shown_skip = true
		return
	var s: float = main._hud_scale
	var parts := _panel("Write this down to play on another device")
	_code_panel = parts[0]
	var box: VBoxContainer = parts[1]
	var p := C.label("This is your recovery code. It is shown only once. Enter it under \"Play on another device\" to carry on with your money, housing, job and classes there.", 14 * s, C.DIM)
	p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(p)
	_code_label = C.label(_pretty(str(_acct.code)), 30 * s)
	_code_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART # polish: wrap at hyphens.
	_code_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_label.add_theme_font_override("font", _mono())
	box.add_child(_code_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(10 * s))
	box.add_child(row)
	_copy_btn = Button.new()
	_copy_btn.text = "Copy"
	_copy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_copy_btn.pressed.connect(func():
		DisplayServer.clipboard_set(_pretty(str(_acct.get("code", ""))))
		_copy_btn.text = "Copied")
	row.add_child(_copy_btn)
	var ok := Button.new()
	ok.text = "I wrote it down"
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok.pressed.connect(_code_done)
	row.add_child(ok)
	_hold(true)
	print("account: recovery code shown")


func _code_done() -> void:
	_acct.erase("code")
	_save()
	if _code_panel:
		_code_panel.queue_free()
		_code_panel = null
	_hold(false)


## Groups of four for reading aloud and writing down: ABCD-EFGH-...
static func _pretty(code: String) -> String:
	var out := ""
	for i in code.length():
		if i > 0 and i % 4 == 0:
			out += "-"
		out += code[i]
	return out


func _mono() -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Menlo", "Consolas", "DejaVu Sans Mono", "monospace"])
	return f


## "Play on another device": type the code from the first device.
func open_recover() -> void:
	if _rec_panel:
		return
	var s: float = main._hud_scale
	var parts := _panel("Play on another device")
	_rec_panel = parts[0]
	var box: VBoxContainer = parts[1]
	var p := C.label("Enter the recovery code you wrote down on your first device. This device will then play as that student (money, housing, job, classes, name and look).", 14 * s, C.DIM)
	p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(p)
	_rec_edit = LineEdit.new()
	_rec_edit.placeholder_text = "Recovery code"
	_rec_edit.max_length = 40
	_rec_edit.add_theme_font_size_override("font_size", int(20 * s))
	_rec_edit.text_submitted.connect(func(_t): _send_recover())
	box.add_child(_rec_edit)
	_rec_status = C.label("", 13 * s, C.DIM)
	_rec_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_rec_status)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(10 * s))
	box.add_child(row)
	var go := Button.new()
	go.text = "Play as that student"
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.pressed.connect(_send_recover)
	row.add_child(go)
	var cancel := Button.new()
	cancel.text = "Cancel"
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(_close_recover)
	row.add_child(cancel)
	_google_btn = Button.new()           # the Google sign-in hook (header): built, hidden, disabled
	_google_btn.text = "Sign in with Google"
	_google_btn.visible = GOOGLE_SIGN_IN
	_google_btn.disabled = not GOOGLE_SIGN_IN
	box.add_child(_google_btn)
	_hold(true)
	_rec_edit.grab_focus.call_deferred()


func _send_recover() -> void:
	var Protocol := preload("res://scripts/net/protocol.gd")
	var code := Protocol.clean_code(_rec_edit.text if _rec_edit else "")
	if code.length() < 6:
		_rec_status.text = "That code is too short."
		return
	if net == null or not net.recover(code):
		_rec_status.text = "Not connected to the campus right now. Try again in a moment."
		return
	_rec_waiting = true
	_rec_status.text = "Checking…"


func _close_recover() -> void:
	if _rec_panel:
		_rec_panel.queue_free()
		_rec_panel = null
		_rec_edit = null
		_rec_status = null
		_hold(false)


## The code is shown once the player is playing (not over the title screen, where someone who came to enter a code
## from another device would first be shown a new guest's code).
func _process(_dt: float) -> void:
	if _code_panel or _rec_panel or not _acct.has("code") or _shown_skip:
		return
	var ui = main.features.get("ui")
	if ui == null or not ("mode" in ui) or ui.mode == "play":
		_show_code()


func _unhandled_input(e: InputEvent) -> void:
	if _rec_panel and e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		_close_recover()
		get_viewport().set_input_as_handled()


# ---- hooks into the title screen and the settings Online tab (without editing ui.gd / settings.gd) -------------

func _hooks() -> void:
	if net == null or not net.has_relay():
		return
	var s: float = main._hud_scale
	var ui = main.features.get("ui")
	if ui and ui.has_method("register_title_button"):          # requested hook (docs/overnight/net.md)
		ui.register_title_button("Play on another device", open_recover)
	elif ui and "_title" in ui and ui._title is Control:
		_title_btn = Button.new()
		_title_btn.text = "Play on another device"
		_title_btn.theme = C.theme(s)
		_title_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		_title_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_title_btn.offset_right = -16 * s
		_title_btn.offset_top = 16 * s
		_title_btn.pressed.connect(open_recover)
		ui._title.add_child(_title_btn)
	var st = main.features.get("settings")
	if st and st.has_method("register_online_row"):           # requested hook (docs/overnight/net.md)
		st.register_online_row("Play on another device", open_recover)
	elif st and "_pages" in st and st._pages is Dictionary and st._pages.has("Online"):
		var page: Control = st._pages.Online[1]
		_settings_note = C.label("", 13 * s, C.DIM)
		_settings_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		page.add_child(_settings_note)
		var b := Button.new()
		b.text = "Play on another device"
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.pressed.connect(func():
			if st.has_method("close"):
				st.close()
			open_recover())
		page.add_child(b)
		_update_settings_note()
	print("account: hooks title=%s settings=%s" % [_title_btn != null or (ui != null and ui.has_method("register_title_button")),
		_settings_note != null or (st != null and st.has_method("register_online_row"))])
	if main._args.has("acct-recover"):
		_test_recover.call_deferred(String(main._args["acct-recover"]))
	if main._args.has("acct-settings") and st and st.has_method("open"):   # screenshots of the Online tab
		await get_tree().create_timer(3.0).timeout
		st.open()
		if st.has_method("_show_tab"):
			st._show_tab("Online")


func _update_settings_note() -> void:
	if _settings_note:
		_settings_note.text = ("Guest account %s, saved on the campus server." % id().substr(0, 8)) if has_account() else "A guest account is made when you first connect."


func _test_recover(code: String) -> void:
	for i in 300:
		if net.acct_ok:
			break
		await get_tree().create_timer(0.1).timeout
	open_recover()
	_rec_edit.text = code
	_send_recover()
