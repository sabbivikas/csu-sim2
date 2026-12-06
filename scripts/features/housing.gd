extends Node
## Housing (overnight build, 4 Dec 2026; docs/overnight/housing.md): the listings, signing a lease alone or as a
## group, rent, renewing and moving out, on top of main.features.economy (the rules are scripts/econ/housing_rules.gd
## offline and relay/src/rules/housing.js online; this module only calls economy.request() and reads economy.me()).
##
## For other parts (the unlock gate, docs/overnight/contract.md):
##   has_lease() -> bool                  classes and jobs show "Find housing first" until this is true
##   home() -> Dictionary                 {unit, name, building, type, at: Vector3 (inside the unit), door: Vector3
##                                         (the building's street door)} or {} without a lease
##   open_listings(building := "")        the listings panel ("" = every building; "campus" = CSU halls)
##   signal lease_changed(has_lease)
##
## Where you can sign: at the Residence Life office (Euclid Commons room 198) for the CSU halls, at a building's
## leasing desk / front door for the off-campus buildings (positions from world/manifest_parts/housing.json "offices",
## written by tools/interiors/housing_buildings.gd; without the bake, the street door pins in data/housing.json).
## Anywhere else the panel (button "Housing", key H) shows the listings read-only and says where to go.

signal lease_changed(has: bool)

const C := preload("res://scripts/ui/common.gd")
const Rules := preload("res://scripts/econ/housing_rules.gd")
const NEAR_OFFICE := 6.0
const NEAR_DOOR := 9.0

var handheld := false
var main: Node
var econ: Node
var data := {}                   # data/housing.json
var rd := {}                     # {housing, college}: the shape the rules' helpers read
var homes := {}                  # "building:type" -> {at: [x,y,z], door: [x,y,z], yaw}
var offices: Array = []          # [{name, kind: "campus"|<building id>, at: Vector3}]
var unit_doors: Array = []       # [{unit, out: Vector3, in: Vector3}]: doors you pass with your key (the Lofts' k02)
var _door := {}                  # the unit door the player stands at, and which way
var map_home := Vector3.INF # polish: cached by the housing tick for the minimap.
var _map_lease := "__unset__"
var _plate: Label3D
var _st := {}
var _had_lease := false
var _panel: PanelContainer
var _body: VBoxContainer
var _btn: Button
var _prompt: Button
var _here := ""                  # office kind the player stands at ("" none)
var _here_name := ""
var _filter := ""                # building filter of the open panel
var _msg := ""
var _check_t := 0.0
var _confirm_move := false
var _invite_edit: LineEdit
var _code_edit: LineEdit


func setup(m: Node) -> void:
	main = m
	data = _json("res://data/housing.json")
	rd = {"housing": data, "college": _json("res://data/college.json")}
	_load_places()
	econ = main.features.get("economy")
	if econ:
		if econ.has_signal("changed"):
			econ.changed.connect(_on_state)
		if econ.has_signal("result"):
			econ.result.connect(_on_result)
		if econ.has_method("me"):
			_st = econ.me()
			_had_lease = has_lease()
	var s: float = main._hud_scale
	_btn = Button.new()
	_btn.text = "Housing"
	_btn.tooltip_text = "Listings, your lease and rent (H)"
	_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	_btn.pressed.connect(func(): toggle(""))
	C.add_to_life_row(main, _btn, 4)
	_prompt = Button.new()
	_prompt.visible = false
	_prompt.focus_mode = Control.FOCUS_NONE
	_prompt.theme = C.theme(s)
	_prompt.add_theme_font_size_override("font_size", int(17 * s))
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.position.y -= 170 * s
	if C.is_phone(main):          # clear of the touch stick and buttons (overnight phone check)
		_prompt.anchor_top = 0.6
		_prompt.anchor_bottom = 0.6
		_prompt.offset_top = 0.0
		_prompt.offset_bottom = 0.0
		_prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt.pressed.connect(_use)
	main._hud_layer.add_child(_prompt)
	_panel = PanelContainer.new()
	_panel.theme = C.theme(s)
	_panel.visible = false
	var vp: Vector2 = main.get_viewport().get_visible_rect().size
	var w := minf(620.0 * s, vp.x - 24.0)
	var h := minf(640.0 * s, vp.y - 40.0)
	_panel.custom_minimum_size = Vector2(w, h)
	_panel.position = (vp - Vector2(w, h)) / 2.0
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(sc)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", int(8 * s))
	sc.add_child(_body)
	main._hud_layer.add_child(_panel)
	C.modal(main, _panel)


# --- the API for other parts ---------------------------------------------------------------------------------------

func has_lease() -> bool:
	return str(_st.get("lease", "")) != ""


func lease() -> Dictionary:
	return _st.get("housing", {}) if _st.get("housing") is Dictionary else {}


func home() -> Dictionary:
	if not has_lease():
		return {}
	var uid: String = _st.lease
	var t = Rules.type_of_unit(rd, uid)
	if t == null:
		return {}
	var key := "%s:%s" % [t.building, t.id]
	var hm: Dictionary = homes.get(key, {})
	var b = Rules.find_building(rd, str(t.building))
	var door := _v3(hm.get("door", [b.at[0], 0.0, b.at[1]] if b != null else [0, 0, 0]))
	var inside := _v3(hm.get("at", hm.get("door", [door.x, door.y, door.z])))
	var pf = hm.get("per_floor", {})
	if pf is Dictionary and pf.has(uid.split(":")[2]):
		inside = _v3(pf[uid.split(":")[2]])
	return {"unit": uid, "name": Rules.unit_label(rd, uid), "building": t.building, "type": t.id, "at": inside, "door": door}


func open_listings(building := "") -> void:
	_filter = building
	_panel.visible = true
	_confirm_move = false
	if econ and econ.has_method("request"):
		econ.request("housing.listings", {"building": building} if building != "" and building != "campus" else {})
	_render()


func close() -> void:
	if handheld:
		main.features.smartphone.open_app("Housing")
		return
	_panel.visible = false


func toggle(building := "") -> void:
	if _panel.visible:
		close()
	else:
		open_listings(building)


# --- state -----------------------------------------------------------------------------------------------------------

func _on_state(st: Dictionary) -> void:
	_st = st
	var hl := has_lease()
	if hl != _had_lease:
		_had_lease = hl
		lease_changed.emit(hl)
	if _panel.visible or handheld:
		_render()


func _on_result(action: String, ok: bool, error: String, st: Dictionary) -> void:
	if not action.begins_with("housing."):
		return
	_st = st if not st.is_empty() else _st
	if action == "housing.listings":
		if _panel.visible or handheld:
			_render()
		return
	_msg = ("Done." if action != "housing.sign" else "Signed. The keys are yours.") if ok else "Could not do that: " + error
	if ok and action == "housing.sign":
		var hm := home()
		var ui = main.features.get("ui")
		if ui and ui.has_method("show_banner") and not hm.is_empty():
			ui.show_banner("Keys collected: %s is home now." % hm.name, 5.0)
	_render()


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	if _panel.visible and (e.keycode == KEY_ESCAPE):
		close()
		get_viewport().set_input_as_handled()
	elif e.keycode == KEY_H and not (get_viewport().gui_get_focus_owner() is LineEdit):
		toggle(_here)
		get_viewport().set_input_as_handled()
	elif e.keycode == KEY_E and _prompt.visible and not _panel.visible and (not _door.is_empty() or not (main.interiors and main.interiors.prompt.visible)):
		_use()
		get_viewport().set_input_as_handled()


func _use() -> void:
	if not _door.is_empty():
		main.player.global_position = _door.to
		main.player.velocity = Vector3.ZERO
		_door = {}
		_check_t = 0.0
		return
	open_listings(_here)


## Your unit number on the model unit's door plate (every unit of a listing is built as one model unit).
func _update_plate() -> void:
	var hm := {}
	var mine := str(_st.get("lease", ""))
	if mine != "":
		var t = Rules.type_of_unit(rd, mine)
		if t != null:
			hm = homes.get("%s:%s" % [t.building, t.id], {})
	if _map_lease != mine:
		_map_lease = mine
		map_home = home().get("at", Vector3.INF)
	if hm.has("per_floor") and map_home.is_finite():
		for door in unit_doors:
			if door.unit == mine:
				var face: Vector3 = (door.out - door["in"]).normalized()
				hm = {"plate": door.out - face * 0.65 + Vector3.UP * 1.8, "face": face}
				break
	if hm.is_empty() or not hm.has("plate"):
		if _plate:
			_plate.visible = false
		return
	if _plate == null:
		_plate = Label3D.new()
		_plate.pixel_size = 0.0012
		_plate.font_size = 48
		_plate.outline_size = 9 # polish: high-contrast player-owned door highlight
		_plate.modulate = Color("#ffe69b")
		main.add_child(_plate)
	var pos := _v3(hm.plate)
	var face := _v3(hm.get("face", [0, 0, 1]))
	_plate.text = "Your home · " + mine.split(":")[2]
	_plate.global_transform = Transform3D(Basis.looking_at(-face, Vector3.UP), pos + Vector3.UP * 0.22)
	_plate.visible = main.player.global_position.distance_to(pos) < 25.0


func _process(dt: float) -> void:
	_check_t -= dt
	if _check_t > 0.0 or main.player == null:
		return
	_check_t = 0.25
	var p: Vector3 = main.player.global_position
	var best := ""
	var best_name := ""
	var bd := INF
	for o in offices:
		var d: float = (o.at as Vector3).distance_to(p)
		var r := NEAR_OFFICE if o.get("inside", false) else NEAR_DOOR
		if d < r and d < bd and absf(o.at.y - p.y) < 3.0:
			bd = d
			best = o.kind
			best_name = o.name
	_here = best
	_here_name = best_name
	_door = {}
	var mine := str(_st.get("lease", ""))
	for d in unit_doors:
		if d.unit != mine:
			continue
		if (d.out as Vector3).distance_to(p) < 1.3:
			_door = {"to": d["in"], "text": "  Unlock %s with your key (E)  " % mine.split(":")[2]}
		elif (d["in"] as Vector3).distance_to(p) < 1.0:
			_door = {"to": d.out, "text": "  Leave the apartment (E)  "}
	_prompt.visible = (best != "" or not _door.is_empty()) and not _panel.visible and main._playable_ms >= 0
	if _prompt.visible:
		_prompt.text = _door.text if not _door.is_empty() else "  %s: listings (E)  " % best_name
	_update_plate()


## The office kind the player stands at: "campus" (Residence Life) or an off-campus building id; "" elsewhere.
func at_office() -> String:
	return _here


func _can_sign(t: Dictionary) -> bool:
	if main._args.has("housing-anywhere"):
		return true
	var b = Rules.find_building(rd, str(t.building))
	if b == null:
		return false
	return _here == (str(t.building) if not b.get("campus", false) else "campus") or (_here == str(t.building))


# --- the panel ---------------------------------------------------------------------------------------------------------

func _clear() -> void:
	for c in _body.get_children():
		c.queue_free()


func _l(text: String, size := 14.0, col := C.INK) -> Label:
	var l := C.label(text, size * main._hud_scale, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 100
	_body.add_child(l)
	return l


func _row() -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", int(8 * main._hud_scale))
	_body.add_child(r)
	return r


func _b(parent: Control, text: String, f: Callable, enabled := true) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not enabled
	b.pressed.connect(f)
	parent.add_child(b)
	return b


func _req(action: String, params := {}) -> void:
	_msg = "..."
	if econ and econ.has_method("request"):
		econ.request(action, params)
	else:
		_msg = "The economy is not running."
	_render()


func _render() -> void:
	if not _panel.visible and not handheld:
		return
	_clear()
	var top := _row()
	var title := C.label("Housing", 22 * main._hud_scale)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_b(top, "Close", close)
	if _msg != "":
		_l(_msg, 13, C.ACCENT)
	if econ == null:
		_l("The economy part is not running in this build: listings only.", 13, C.DIM)
	_render_lease()
	if not has_lease():
		_render_group()
	_render_listings()


func _money(c) -> String:
	return Rules.money(int(c))


func _render_lease() -> void:
	var h := lease()
	if not has_lease():
		var st := str(h.get("status", "none"))
		var why: String = {"evicted": "You were evicted for unpaid rent. ", "ended": "Your lease ended with the semester. ", "moved_out": "You moved out. "}.get(st, "")
		_l(why + "You need a place to live before classes and jobs open up. Money: %s." % _money(_st.get("money", 0)), 14)
		return
	var hm := home()
	var t = Rules.type_of_unit(rd, _st.lease)
	var units: Dictionary = _st.get("units", {})
	var occ: Array = units.get(_st.lease, {}).get("occupants", []) if units.get(_st.lease) is Dictionary else []
	_l("Your home: %s" % hm.get("name", _st.lease), 18)
	if t != null:
		var taken := Rules.live_occupants({"units": units}, str(_st.lease), int(Time.get_unix_time_from_system())).size()
		_l("%s. %d of %d beds taken. %s" % [t.name, maxi(1, taken), int(t.beds), "Rent per bed." if str(t.pricing) == "bed" else "Rent by the bed: the unit's rent / %d beds, however many have moved in." % int(t.beds)], 13, C.DIM)
		_l("Your rent this month: %s. Money: %s." % [_money(Rules.share_of(t, occ if not occ.is_empty() else [_st.get("id", "")], str(_st.get("id", "")))), _money(_st.get("money", 0))], 14)
	var now := int(Time.get_unix_time_from_system())
	var owed := int(h.get("owed", 0))
	if owed > 0:
		var late := int(h.get("late_fee", 0)) > 0
		_l(("LATE: you owe %s (late fee included). Pay now or you will be evicted." if late else "Rent due: you owe %s. There was not enough money to pay it automatically. Pay within the 2-day grace period, or a late fee is added.") % _money(owed), 15, Color(1, 0.75, 0.4))
		var r := _row()
		_b(r, "Pay %s" % _money(owed), func(): _req("housing.pay"), int(_st.get("money", 0)) >= owed)
	elif int(h.get("next_due", 0)) < int(h.get("lease_end", 0)):
		_l("Next rent due in %s (every 4 real days = one college month). It is paid automatically on the day if you have the money; if not, pay it here within 2 days." % _span(int(h.next_due) - now), 13, C.DIM)
	var end := int(h.get("lease_end", 0))
	_l("Lease ends with the semester, in %s. You can renew in its last month (4 real days)." % _span(end - now), 13, C.DIM)
	var r2 := _row()
	var k := Rules.clock(rd)
	_b(r2, "Renew for next semester", func(): _req("housing.renew"), now >= end - int(k.month) and owed == 0)
	if _confirm_move:
		var early := now < end - int(k.month)
		_b(r2, "Confirm move out" + (" (deposit kept)" if early else ""), func(): _confirm_move = false; _req("housing.move_out"))
	else:
		_b(r2, "Move out...", func(): _confirm_move = true; _render())


func data_all() -> Dictionary:
	var c := _json("res://data/college.json")
	return {"college": c, "housing": data}


func _span(s: int) -> String:
	if s <= 0:
		return "now"
	var d := s / 86400
	var hh := (s % 86400) / 3600
	var mm := (s % 3600) / 60
	if d > 0:
		return "%d d %d h" % [d, hh]
	return "%d h %d min" % [hh, mm] if hh > 0 else "%d min" % maxi(1, mm)


func _render_group() -> void:
	var h := lease()
	var groups: Dictionary = _st.get("groups", {})
	var g = groups.get(str(h.get("group", "")))
	_l("Live with friends (up to 4): make a group, invite by name or share the code; the leader signs for everyone. Or sign alone and be matched with other players into a unit with a free bed.", 13, C.DIM)
	if g is Dictionary and str(g.get("status", "")) == "open":
		_l("Your group: code %s, %d member(s)%s." % [g.code, g.members.size(), ", you lead it" if str(g.leader) == str(_st.get("id", "")) else ""], 14)
		var r := _row()
		_invite_edit = LineEdit.new()
		_invite_edit.placeholder_text = "player name"
		_invite_edit.custom_minimum_size.x = 160 * main._hud_scale
		r.add_child(_invite_edit)
		_b(r, "Invite", func(): _req("housing.group_invite", {"name": _invite_edit.text}))
		_b(r, "Leave group", func(): _req("housing.group_leave"))
	else:
		var r := _row()
		_b(r, "Make a group", func(): _req("housing.group_create"))
		_code_edit = LineEdit.new()
		_code_edit.placeholder_text = "group code"
		_code_edit.custom_minimum_size.x = 120 * main._hud_scale
		r.add_child(_code_edit)
		_b(r, "Join", func(): _req("housing.group_join", {"code": _code_edit.text}))
		for inv in h.get("invites", []):
			if inv is Dictionary:
				var r2 := _row()
				r2.add_child(C.label("%s invited you (code %s)" % [inv.get("from", "?"), inv.get("code", "")], 13 * main._hud_scale))
				var gid := str(inv.get("group", ""))
				_b(r2, "Join", func(): _req("housing.group_join", {"group": gid}))


func _render_listings() -> void:
	var vac: Dictionary = lease().get("vacancy", {}) if lease().get("vacancy") is Dictionary else {}
	var head := "Listings"
	if _here != "":
		head += " at " + _here_name
	_l(head, 18)
	if _here == "":
		_l("To sign, go to Residence Life (Euclid Commons, room 198, 2450 Euclid Ave) for the CSU halls, or to the building's front desk for off-campus apartments.", 13, C.DIM)
	var in_group := false
	var g = _st.get("groups", {}).get(str(lease().get("group", "")))
	if g is Dictionary and str(g.get("status", "")) == "open" and str(g.leader) == str(_st.get("id", "")):
		in_group = true
	for b in data.get("buildings", []):
		if _filter == "campus" and not b.get("campus", false):
			continue
		if _filter != "" and _filter != "campus" and str(b.id) != _filter:
			continue
		_l("%s  ·  %s  ·  %s" % [b.name, b.address, "CSU housing (Residence Life)" if b.get("campus", false) else "off campus"], 15, C.ACCENT)
		for t in data.get("types", []):
			if str(t.building) != str(b.id):
				continue
			var key := "%s:%s" % [t.building, t.id]
			var v: Dictionary = vac.get(key, {})
			var per := "a bed" if str(t.pricing) == "bed" else "the unit, %s a bed (%d beds)" % [_money(floori(float(t.rent_cents) / maxi(1, int(t.beds)))), int(t.beds)]
			_l("%s: %s" % [t.name, t.plan], 13)
			_l("%s a month for %s (%s). Deposit %s a bed (%s)." % [_money(t.rent_cents), per, t.rent_label, _money(t.deposit_cents), t.deposit_label], 12, C.DIM)
			if not v.is_empty():
				_l("%d free beds in %d units (%d partly taken)." % [v.get("free_beds", 0), v.get("units", 0), v.get("partial", 0)], 12, C.DIM)
			var r := _row()
			var ok := _can_sign(t) and not has_lease()
			var bid := str(t.building)
			var tid := str(t.id)
			_b(r, "Sign alone", func(): _req("housing.sign", {"building": bid, "type": tid}), ok)
			if in_group:
				_b(r, "Sign for my group", func(): _req("housing.sign", {"building": bid, "type": tid, "group": true}), ok)
		_l("Source: %s (viewed %s)" % [b.src[0] if b.get("src") is Array and not b.src.is_empty() else "", b.get("viewed", "")], 11, C.DIM)


# --- places ----------------------------------------------------------------------------------------------------------

func _load_places() -> void:
	var part := _json("res://world/manifest_parts/housing.json")
	homes = part.get("homes", {}) if part.get("homes") is Dictionary else {}
	for d in part.get("doors", []):
		if d is Dictionary and d.has("unit"):
			unit_doors.append({"unit": str(d.unit), "out": _v3(d.out), "in": _v3(d["in"])})
	var have := {}
	for o in part.get("offices", []):
		offices.append({"name": str(o.name), "kind": str(o.kind), "at": _v3(o.at), "inside": true})
		have[str(o.kind)] = true
	# The street doors (data pins) always count too: you can sign on the doorstep if the interior is not there.
	for b in data.get("buildings", []):
		var kind := "campus" if b.get("campus", false) else str(b.id)
		if b.get("campus", false) and str(b.id) != "ec":
			continue                 # CSU halls are signed for at Residence Life only
		offices.append({"name": ("Residence Life (Euclid Commons 198)" if kind == "campus" else str(b.name) + " leasing"),
			"kind": kind, "at": Vector3(float(b.at[0]), 0.0, float(b.at[1])), "inside": false})


static func _v3(a) -> Vector3:
	if a is Vector3:
		return a
	if a is Array and a.size() >= 3:
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return Vector3.ZERO


static func _json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var j := JSON.new()
	return j.data if j.parse(FileAccess.get_file_as_string(path)) == OK and j.data is Dictionary else {}
