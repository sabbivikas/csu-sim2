extends Node
## Jobs (overnight build, 4 Dec 2026, jobs agent; docs/overnight/jobs.md). On top of main.features.economy: this
## module only calls economy.request() and reads economy.me(); the rules (pay, caps, missed shifts, firing, living
## costs) are scripts/econ/jobs_rules.gd offline and relay/src/rules/jobs.js online. Data: data/jobs.json.
##
##   - Walk to a job's place (data/jobs.json "at", within NEAR metres): the prompt says "Apply" (F); the apply card lists
##     the weekly shifts (college time) you may commit to (none is fine). Jobs unlock with a lease
##     (main.features.housing.has_lease()).
##   - At the place: in a committed shift's clock-in window (half a college hour before to an hour after the start)
##     "Start shift" (F) clocks in to it; at any other time "Drop in" (F) starts a drop-in shift (jobs.shift_start
##     {drop_in: true}, up to 4 hours, within the weekly hour limits). Either opens the shift task
##     (scripts/jobs/task.gd); when it ends, jobs.shift_end sends what was done and the server pays. Only committed
##     shifts can be missed (review 4 Dec 2026, money balance).
##   - Reminders: a banner when a shift is half a college hour away (~4 real minutes) and when its window opens.
##   - The Jobs panel (button "Jobs", key O): your jobs, shifts, warnings, last pay, and the job board.
## For other parts: open_panel(), held() -> Array of job ids, signal shift_done(job, pay).
## Test switches: --jobs-debug (print every result).

signal shift_done(job: String, pay: Dictionary)

const Availability := preload("res://scripts/food/availability.gd")
const C := preload("res://scripts/ui/common.gd")
const Rules := preload("res://scripts/econ/jobs_rules.gd")
const College := preload("res://scripts/world/college.gd")
const TASK := preload("res://scripts/jobs/task.gd")
const NEAR := 22.0
const NEAR_Y := 3.5
const TICK := 0.5

var handheld := false
var main: Node
var econ: Node
var data := {}                   # {college, jobs}
var J := {}                      # data/jobs.json
var task: Control                # the running shift task
var _st := {}
var _btn: Button
var _prompt: Button
var _panel: PanelContainer
var _box: VBoxContainer
var _apply_job := ""             # the apply card's job
var _picked := {}                # slot id -> true
var _near := {}                  # the job whose place the player is at
var _t := 0.0
var _reminded := {}              # "job:occ:kind" -> true
var _debug := false
var _msg := ""


func setup(m: Node) -> void:
	main = m
	_debug = main._args.has("jobs-debug")
	J = _json("res://data/jobs.json")
	data = {"college": _json("res://data/college.json"), "jobs": J}
	econ = main.features.get("economy")
	if econ and econ.has_signal("changed"):
		econ.changed.connect(_on_state)
		econ.result.connect(_on_result)
		if econ.has_method("me"):
			_st = econ.me()
	var s: float = main._hud_scale
	_btn = Button.new()
	_btn.text = "Jobs"
	_btn.focus_mode = Control.FOCUS_NONE
	_btn.pressed.connect(toggle_panel)
	C.add_to_life_row(main, _btn, 5)
	_prompt = Button.new()
	_prompt.visible = false
	_prompt.focus_mode = Control.FOCUS_NONE
	_prompt.theme = C.theme(s)
	_prompt.add_theme_font_size_override("font_size", int(17 * s))
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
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
	_panel.visible = false
	_panel.theme = C.theme(s)
	_panel.add_theme_stylebox_override("panel", C.panel_box(s, 18))
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.custom_minimum_size = Vector2(620, 0) * s
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(600, 470) * s
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(sc)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", int(6 * s))
	sc.add_child(_box)
	main._hud_layer.add_child(_panel)
	C.modal(main, _panel)


# ---- state ----------------------------------------------------------------------------------------------------

func me() -> Dictionary:
	return econ.me() if econ and econ.has_method("me") else _st


func held() -> Array:
	return me().get("jobs", {}).get("list", {}).keys() if me().get("jobs") is Dictionary else []


func has_lease() -> bool:
	var h = main.features.get("housing")
	if h and h.has_method("has_lease"):
		return h.has_lease()
	return str(me().get("lease", "")) != ""


func _now() -> int:
	return int(Time.get_unix_time_from_system())


func _req(action: String, params := {}) -> void:
	if econ == null or not econ.has_method("request"):
		_toast("Jobs need the economy module (not loaded).")
		return
	econ.request(action, params)


func _on_state(st: Dictionary) -> void:
	_st = st
	if _panel.visible or handheld:
		_render()


func _on_result(action: String, ok: bool, error: String, st: Dictionary) -> void:
	if not action.begins_with("jobs."):
		return
	_st = st
	if _debug:
		print("JOBS %s ok=%s %s" % [action, ok, error])
	if not ok:
		if action != "jobs.tick":
			_toast(error)
		if action == "jobs.shift_end" and error == "too soon: finish the task first":
			get_tree().create_timer(5.0).timeout.connect(func(): _end_shift(_last_done[0], _last_done[1]))
		return
	match action:
		"jobs.apply":
			_apply_job = ""
			_render()
		"jobs.shift_start":
			_open_task()
		"jobs.shift_end":
			var last: Dictionary = st.get("jobs", {}).get("last", {})
			shift_done.emit(str(last.get("job", "")), last)
			_toast("Paid $%s for the shift%s." % [Rules.usd(int(last.get("total", 0))),
				(" (tips $%s)" % Rules.usd(int(last.tips))) if int(last.get("tips", 0)) > 0 else ""])
	if _panel.visible or handheld:
		_render()


func _toast(t: String) -> void:
	_msg = t
	if main.features.has("smartphone") and "shift" in t.to_lower():
		main.features.smartphone.notify("Jobs",t)
		return
	var ui = main.features.get("ui")
	if ui and ui.has_method("show_banner"):
		ui.show_banner(t, 4.0)
	else:
		print("JOBS: ", t)


# ---- the place prompt ---------------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	_t += dt
	if _t < TICK:
		return
	_t = 0.0
	_near = _job_here()
	_update_prompt()
	_reminders()


## The job whose place the player stands at: within its "r" (default NEAR) metres, same floor.
func _job_here() -> Dictionary:
	var pl = main.player
	if pl == null:
		return {}
	var p: Vector3 = pl.global_position
	var best := {}
	var bd := INF
	for j in J.get("jobs", []):
		var a: Array = j.at
		var d := Vector2(p.x - float(a[0]), p.z - float(a[2])).length()
		if d < float(j.get("r", NEAR)) and absf(p.y - float(a[1])) < NEAR_Y and d < bd:
			bd = d
			best = j
	# codex/food: a retired counter still owns its footprint beside the next storefront.
	return {} if _retired_counter(best) and not held().has(best.id) else best


## codex/food: preserve recorded assignments and the existing clock-in/pay/quit contract.
## The relay still owns online shifts. Suppress new hiring at the mapped closed address.
static func _retired_counter(job: Dictionary) -> bool:
	return job.get("id") == "yum" and not Availability.operating("YumVillage")


func _update_prompt() -> void:
	if task != null or _near.is_empty() or C.held(main) or main.player.phone_raised:
		_prompt.visible = false
		return
	var id := str(_near.id)
	var text := ""
	if held().has(id):
		var up := _next_of(id)
		var wh := Rules.week_hours(me(), data, _now(), id)
		if not up.is_empty() and bool(up.open):
			text = "Start your shift at %s  [F]" % _near.place
		elif not me().get("jobs", {}).get("shift", {}).is_empty():
			text = "%s: you are on a shift" % _near.place
		elif int(wh.drop) > 0:
			text = "Drop in for a %d-hour shift at %s  [F]" % [int(wh.drop), _near.place]
		else:
			text = "%s: you worked all the hours allowed this week (%d h)" % [_near.place, int(wh.worked)]
	elif not has_lease():
		var school: Dictionary = me().get("school", {})
		if C.is_phone(main) or school.get("walked",0)>0 or not school.get("degrees",[]).is_empty():
			_prompt.hide()
			return
		text = "%s is hiring · find housing first" % _near.place
	else:
		text = "Apply: %s at %s  [F]" % [_near.role, _near.place]
	_prompt.text = text
	_prompt.visible = true


func _next_of(id: String) -> Dictionary:
	for u in Rules.upcoming(me(), data, _now()):
		if u.job == id:
			return u
	return {}


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	if e.physical_keycode == KEY_F and _prompt.visible:
		_use()
		get_viewport().set_input_as_handled()
	elif e.physical_keycode == KEY_O:
		toggle_panel()
		get_viewport().set_input_as_handled()
	elif e.physical_keycode == KEY_ESCAPE and _panel.visible:
		close_panel()
		get_viewport().set_input_as_handled()


func _use() -> void:
	if _near.is_empty():
		return
	var id := str(_near.id)
	if held().has(id):
		var up := _next_of(id)
		if not up.is_empty() and bool(up.open):
			_req("jobs.shift_start", {"job": id})
		elif int(Rules.week_hours(me(), data, _now(), id).drop) > 0:
			_req("jobs.shift_start", {"job": id, "drop_in": true})
		return
	if not has_lease():
		_toast("Find housing first: jobs open after you sign a lease.")
		return
	_apply_job = id
	_picked = {}
	_msg = ""
	open_panel()


# ---- reminders ----------------------------------------------------------------------------------------------------

func _reminders() -> void:
	var now := _now()
	var hour_s := College.hour_s()
	for u in Rules.upcoming(me(), data, now):
		var job := Rules.find_job(J, str(u.job))
		var key := "%s:%d" % [u.job, int(u.occ)]
		var dt := int(u.occ) - now
		if bool(u.open) and not _reminded.has(key + ":open") and task == null:
			_reminded[key + ":open"] = true
			_reminded[key + ":soon"] = true
			_toast("Your shift at %s is now (%s, college time). Go to %s and press F to clock in." % [job.place, Rules.slot_text(u.slot), job.get("where", job.place)])
		elif dt > 0 and dt <= int(hour_s * 1.0) and not _reminded.has(key + ":soon"):
			_reminded[key + ":soon"] = true
			_toast("Shift reminder: %s at %s starts in %s." % [job.role, job.place, _span(dt)])


# ---- the shift task -----------------------------------------------------------------------------------------------

var _last_done := [0, 0]


func _open_task() -> void:
	var sh: Dictionary = me().get("jobs", {}).get("shift", {})
	if sh.is_empty() or task != null:
		return
	var job := Rules.find_job(J, str(sh.job))
	var def: Dictionary = J.get("tasks", {}).get(str(job.get("task", "")), {})
	task = TASK.new()
	main._hud_layer.add_child(task)
	task.begin(main, job, def, hash("%s:%d" % [sh.job, int(sh.occ)]))
	task.finished.connect(_end_shift)
	if not task.walking:
		C.hold(main, "jobs", true)
	_prompt.visible = false


func _end_shift(done: int, errors: int) -> void:
	_last_done = [done, errors]
	C.hold(main, "jobs", false)
	if task:
		task.queue_free()
		task = null
	_req("jobs.shift_end", {"done": done, "errors": errors})


# ---- the panel ----------------------------------------------------------------------------------------------------

func open_panel() -> void:
	_panel.visible = true
	C.hold(main, "jobs_panel", true)
	_render()


func close_panel() -> void:
	if handheld:
		main.features.smartphone.open_app("Jobs")
		return
	_panel.visible = false
	_apply_job = ""
	C.hold(main, "jobs_panel", false)


func toggle_panel() -> void:
	if _panel.visible:
		close_panel()
	else:
		open_panel()


func _l(text: String, size := 14.0, col := C.INK) -> Label:
	var l := C.label(text, size * main._hud_scale, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(l)
	return l


func _row() -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", int(8 * main._hud_scale))
	_box.add_child(r)
	return r


func _b(parent: Control, text: String, f: Callable, enabled := true) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not enabled
	b.pressed.connect(f)
	parent.add_child(b)
	return b


func _render() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var top := _row()
	var title := C.label("Jobs" if _apply_job == "" else "Apply", 20 * main._hud_scale)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_b(top, "Close", close_panel)
	if _apply_job != "":
		_render_apply()
		return
	var st := me()
	if not has_lease():
		_l("Find housing first: jobs open after you sign a lease.", 15, Color(1, 0.8, 0.45))
	_l("Time: %s (college time; 1 real day = 1 college week, 1 college hour = %d real minutes)." % [College.label(_now()), int(round(College.hour_s() / 60.0))], 12, C.DIM)
	var js: Dictionary = st.get("jobs", {}) if st.get("jobs") is Dictionary else {}
	var list: Dictionary = js.get("list", {})
	var sh: Dictionary = js.get("shift", {})
	if not sh.is_empty():
		_l("On shift now at %s." % Rules.find_job(J, str(sh.job)).get("place", ""), 15, C.ACCENT)
	_l("Your jobs", 17)
	if not list.is_empty():
		var wh := Rules.week_hours(st, data, _now(), "")
		_l("Worked this college week (this real day): %d h. Drop in at your job's place at any time for a shift of up to %d hours, as long as you stay within the weekly limit (%d h a week in all your jobs). Only the shifts you committed to count as missed if you do not come." % [int(wh.worked), int(J.rules.get("drop_in_hours", 4)),
			int(wh.limit)], 12, C.DIM)
	if list.is_empty():
		_l("None yet. Walk to a place on the board below and apply there.", 13, C.DIM)
	for id in list:
		var job := Rules.find_job(J, str(id))
		var rec: Dictionary = list[id]
		var shifts := []
		for s in Rules._held_slots(job, rec.get("slots", [])):
			shifts.append(Rules.slot_text(s))
		_l("%s · %s · %s" % [job.place, job.role, _wage(job)], 15)
		var nx := _next_of(str(id))
		_l("Shifts you committed to: %s. Next: %s. Shifts worked %d, earned $%s.%s" % [", ".join(shifts) if not shifts.is_empty() else "none (drop in when you like)",
			("now, clock in at " + str(job.get("where", job.place))) if (not nx.is_empty() and bool(nx.open)) else (("in " + _span(int(nx.occ) - _now())) if not nx.is_empty() else "none"),
			int(rec.get("shifts", 0)), Rules.usd(int(rec.get("earned", 0))),
			("  Missed shifts: %d (you are let go at %d)." % [int(rec.misses), int(J.rules.fire_after_misses)]) if int(rec.get("misses", 0)) > 0 else ""], 12, C.DIM)
		var r := _row()
		_b(r, "Quit " + str(job.place), func(): _req("jobs.quit", {"job": str(id)}))
	var last: Dictionary = js.get("last", {})
	if not last.is_empty():
		_l("Last shift: %s, %d h, task score %d%%: wage $%s%s = $%s." % [Rules.find_job(J, str(last.job)).get("place", ""), int(last.hours), int(last.score),
			Rules.usd(int(last.wage)), (" + tips $%s" % Rules.usd(int(last.tips))) + ((" + make-up to the minimum wage $%s" % Rules.usd(int(last.makeup))) if int(last.makeup) > 0 else "") if bool(Rules.find_job(J, str(last.job)).get("tipped", false)) else "",
			Rules.usd(int(last.total))], 12, C.DIM)
	_l("Job board", 17)
	_l("Ohio minimum wage 2026: $11.00/h; tipped $5.50/h plus tips, the employer makes up the difference (Ohio Department of Commerce). Any job is open to every student, at most %d hours a week in all (a game rule)." % int(J.rules.get("max_week_hours", 40)), 12, C.DIM)
	for camp in [true, false]:
		_l("On campus" if camp else "Off campus", 15, C.ACCENT)
		for j in J.get("jobs", []):
			if bool(j.campus) != camp or _retired_counter(j):
				continue
			var why := _blocked(j)
			_l("%s · %s · %s · apply at %s%s" % [j.place, j.role, _wage(j), j.get("where", j.place), (" · " + why) if why != "" else ""], 12, C.DIM if why != "" else C.INK)


func _wage(j: Dictionary) -> String:
	if str(j.id) == "ra":
		return "housing credit and free meals (approximate)"
	if bool(j.get("tipped", false)):
		return "$%s/h + tips" % Rules.usd(int(j.wage_cents))
	return "$%s/h" % Rules.usd(int(j.wage_cents))


## Why this player cannot apply (client-side preview of the rules), or "".
func _blocked(j: Dictionary) -> String:
	if _retired_counter(j):
		return "former location closed"
	var st := me()
	var req: Dictionary = j.get("req", {})
	var sch: Dictionary = st.get("school", {}) if st.get("school") is Dictionary else {}
	if req.has("semesters") and Rules._sems_done(sch) < int(req.semesters):
		return "after %d semester(s)" % int(req.semesters)
	if req.has("gpa") and not Rules._gpa_at_least(sch, float(req.gpa)):
		return "needs a %.1f GPA" % float(req.gpa)
	if held().has(str(j.id)):
		return "you work here"
	return ""


func _render_apply() -> void:
	var j := Rules.find_job(J, _apply_job)
	_l("%s · %s" % [j.place, j.role], 17)
	_l("%s. Status: %s." % [_wage(j), j.get("status", "")], 13, C.DIM)
	if j.has("req"):
		_l("Requirements: %s." % ", ".join(j.req.keys().map(func(k): return ("%d completed semester(s)" % int(j.req[k])) if k == "semesters" else ("GPA %.1f or higher" % float(j.req[k])))), 13)
	var why := _blocked(j)
	if why != "":
		_l("You cannot apply: " + why, 14, Color(1, 0.75, 0.4))
	_l("You can drop in for a shift at any time (up to %d hours, within the weekly hour limit). If you also want fixed shifts, tick them below (college time; each comes back every college week, that is every real day). A fixed shift is a promise: miss %d and you are let go. Ticking none is fine." % [int(J.rules.get("drop_in_hours", 4)), int(J.rules.fire_after_misses)], 13)
	var usual: Array = Rules.slots_of(j)
	if not usual.is_empty():
		_l("Usual shift here: %s." % Rules.slot_text(usual[0]), 13, C.DIM)
	var grid := GridContainer.new()
	grid.columns = 3
	_box.add_child(grid)
	for s in Rules.slots_of(j):
		var cb := CheckBox.new()
		cb.text = Rules.slot_text(s)
		cb.button_pressed = _picked.has(s.id)
		cb.focus_mode = Control.FOCUS_NONE
		cb.toggled.connect(_toggle_slot.bind(str(s.id)))
		grid.add_child(cb)
	var r := _row()
	_b(r, "Apply", func(): _req("jobs.apply", {"job": _apply_job, "slots": _picked.keys()}), why == "")
	_b(r, "Back", func(): _apply_job = ""; _render())
	if _msg != "":
		_l(_msg, 13, Color(1, 0.75, 0.4))


func _toggle_slot(on: bool, id: String) -> void:
	if on:
		_picked[id] = true
	else:
		_picked.erase(id)


func _span(s: int) -> String:
	if s <= 0:
		return "now"
	if s < 3600:
		return "%d min" % maxi(1, s / 60)
	return "%d h %d min" % [s / 3600, (s % 3600) / 60]


static func _json(path: String) -> Dictionary:
	var f := FileAccess.get_file_as_string(path)
	var d = JSON.parse_string(f) if f != "" else null
	return d if d is Dictionary else {}
