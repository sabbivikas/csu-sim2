extends Node
## School (parity step 8): the Fall 2026 timetable, choosing classes, today's schedule and the next class,
## attendance (12 s in the room), homework in the library, grades and GPA, the SGA senate, old saves.
## Rules: scripts/school/model.gd (ported from the three.js game's src/school.js). Panel: scripts/school/ui.gd.
## Sources: research/school-2026-12-03.md. Notes and status: docs/parts/school.md.
##
## Keys: J hides or shows the panel, K switches Next class / Week & grades. Esc frees the mouse to click it.
## Once a timetable is chosen (or loaded) the panel folds to a one-line "Classes" button (tap it or press J to open,
## "Hide · J" or J to fold it again), so it does not cover the view during play.
## Saves: the old game's localStorage key csu.school.v2 on the web (same JSON), user://csu.school.v2.json on desktop.
##
## For crowds and teachers (main.features["school"]):
##   sessions_now(room: String) -> Array   meetings in that room now: [{start, end, codes, title, instr, cap, room}]
##   rooms_in_session() -> Array           every room with a class now: [{room, building, codes, title, instr, cap, start, end, built}]
##   in_session(room: String) -> bool
##   room_here -> String                   the room code the player stands in ("" if none)
## A library module can mark study places: give it a method is_study_spot(p: Vector3) -> bool.
##
## Test switches (desktop --x=y, web ?x=y):
##   school-pick=undergrad,PSY   choose a timetable at start (not saved)
##   school-state=res://...json  start from a saved state file (old csu.school.v2 JSON; not saved)
##   school-week                 open on Week & grades
##   school-save=off             never save

const Model := preload("res://scripts/school/model.gd")
const UI := preload("res://scripts/school/ui.gd")
const DESKTOP_SAVE := "user://csu.school.v2.json"
const STEP := 0.25               # the model runs four times a second

var main: Node
var model: Model
var ui: Control
var room_here := ""
var ready_ := false              # the course list is in
var _hidden := false
var _week := false
var _pending := ""               # level chosen, subject not yet
var _save_on := true
var _skipping := false
var _real_offset := 0.0
var _acc := 0.0
var _render_t := 0.0
var _save_t := 0.0
var _where := {}
var _where_t := 0.0
var _last_p := Vector3.INF
var _ris_key := ""
var _ris: Array = []


func setup(m: Node) -> void:
	main = m
	model = Model.new()
	ui = UI.new()
	ui.build(main._hud_layer, self, main._hud_scale)
	_style_mini()
	var args: Dictionary = main._args
	_save_on = String(args.get("school-save", "")) != "off" and not args.has("school-pick") and not args.has("school-state")
	_week = args.has("school-week")
	if main.streamer.has_signal("chunk_loaded"):
		main.streamer.chunk_loaded.connect(_on_chunk)
	_seed_built()
	if FileAccess.file_exists("res://data/courses.json"):
		_courses_in(FileAccess.get_file_as_string("res://data/courses.json"))
	elif OS.has_feature("web"):
		_fetch_courses.call_deferred()
	else:
		push_warning("school: data/courses.json is not in this build")
	_load_state()
	_render()


func _courses_in(text: String) -> void:
	var j := JSON.new()
	if j.parse(text) != OK or typeof(j.data) != TYPE_DICTIONARY:
		push_warning("school: course list unreadable")
		return
	model.load_courses(j.data)
	ready_ = true
	var args: Dictionary = main._args
	if args.has("school-pick"):
		var p := String(args["school-pick"]).split(",")
		if p.size() == 2 and Model.LEVELS.has(p[0]):
			model.choose(p[0], p[1])
			_hidden = true
	_render()


## Web: the course list (168 KB, about 25 KB brotli) comes after play starts, not in the first download.
func _fetch_courses() -> void:
	while main.player.frozen:
		await get_tree().process_frame
	var base := str(JavaScriptBridge.eval("window.CSU_BASE || location.href.split('?')[0].replace(/[^/]*$/, '')", true))
	var req := HTTPRequest.new()
	req.accept_gzip = false
	req.timeout = 30.0
	add_child(req)
	req.request_completed.connect(func(result, code, _h, b: PackedByteArray):
		req.queue_free()
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			_courses_in(b.get_string_from_utf8())
		else:
			push_warning("school: course list fetch failed (%d, %d)" % [result, code]))
	req.request(base + "data/courses.json")


## Berkman's 60 rooms are built (step 3b); in a desktop run they are known before its chunk loads.
func _seed_built() -> void:
	if not FileAccess.file_exists("res://data/berkman_layout.json"):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/berkman_layout.json"))
	if typeof(d) == TYPE_DICTIONARY:
		for r in d.get("rooms", []):
			model.mark_built("BH " + String(r.num), int(r.get("floor", -1)))


## Rooms baked into an interior chunk: meta "rooms" (the contract), else room codes in its zone texts.
func _on_chunk(id: String) -> void:
	if not id.begins_with("in_"):
		return
	var n: Node = main.streamer.loaded.get(id)
	if n == null:
		return
	for r in n.get_meta("rooms", []):
		var num := String(r.get("num", ""))
		if num != "":
			model.mark_built(num, int(r.get("floor", -1)))
	for z in n.get_meta("zones", []):
		var room := Model.parse_room(String(z.get("text", "")))
		if room != "":
			model.mark_built(room)


# ---- State ----

func _load_state() -> void:
	var args: Dictionary = main._args
	var raw := ""
	if args.has("school-state"):
		raw = FileAccess.get_file_as_string(String(args["school-state"]))
	elif args.has("school-pick"):
		return
	elif OS.has_feature("web"):
		raw = str(JavaScriptBridge.eval("(function(){try{return localStorage.getItem('csu.school.v2')||''}catch(e){return ''}})()", true))
	elif FileAccess.file_exists(DESKTOP_SAVE):
		raw = FileAccess.get_file_as_string(DESKTOP_SAVE)
	if raw != "" and model.from_json(raw):
		print("school: progress loaded (%s, %s, attended %d)" % [model.st.type, model.st.subject, model.st.attended])
		if model.has_timetable():
			_hidden = true          # already chosen: start folded to the Classes button


func _save() -> void:
	model.dirty = false
	if not _save_on:
		return
	var s := model.to_json()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try{localStorage.setItem('csu.school.v2', %s)}catch(e){}" % JSON.stringify(s), true)
	else:
		var f := FileAccess.open(DESKTOP_SAVE, FileAccess.WRITE)
		if f:
			f.store_string(s)


# ---- Clock ----

func _now() -> Dictionary:
	var d := Clock.local_dict()
	return {"h": d.hour + d.minute / 60.0 + d.second / 3600.0, "dow": int(d.weekday),
		"date": "%04d-%02d-%02d" % [d.year, d.month, d.day]}


func _shift_clock(hours: float) -> void:
	if not _skipping:
		_real_offset = Clock._offset_s
	_skipping = true
	Clock._offset_s += hours * 3600.0


# ---- API for crowds and teachers ----

func in_session(room: String) -> bool:
	var n := _now()
	return model.in_session(room, n.h, n.dow)


func sessions_now(room: String) -> Array:
	var n := _now()
	return model.sessions_now(room, n.h, n.dow)


## Cached per game minute.
func rooms_in_session() -> Array:
	var n := _now()
	var k := "%s|%d" % [n.date, int(n.h * 60.0)]
	if k != _ris_key:
		_ris_key = k
		_ris = model.rooms_in_session(n.h, n.dow)
	return _ris


# ---- Every frame ----

func _process(delta: float) -> void:
	if ui == null:
		return
	var t0 := Time.get_ticks_usec()
	_tick(delta)
	Prof.add("school", Time.get_ticks_usec() - t0)


func _tick(delta: float) -> void:
	ui.tick(delta)
	if _skipping:                  # one game minute a second
		Clock._offset_s += delta * 59.0
	if main.player.frozen or not ready_:
		return
	_acc += delta
	_render_t -= delta
	if _acc >= STEP:
		_where_t -= _acc
		var p: Vector3 = main.player.global_position
		if _where_t <= 0.0 or p.distance_to(_last_p) > 0.3:
			_where = _locate(p)
			_last_p = p
			_where_t = 1.0
		room_here = _where.room
		var n := _now()
		var ctx := {"h": n.h, "dow": n.dow, "date": n.date, "room": _where.room, "building": _where.building,
			"library": _where.library, "x": _where.x, "z": _where.z, "playing": true}
		for msg in model.update(_acc, ctx):
			ui.toast(msg)
			_render_t = 0.0
		_acc = 0.0
		_save_t -= STEP
		if model.dirty and _save_t <= 0.0:
			_save()
			_save_t = 1.0
	if _render_t <= 0.0:
		_render_t = 0.5
		_render()


## Where the player is for the school: room code, school building, library or not, x/z outdoors.
func _locate(p: Vector3) -> Dictionary:
	var w := {"room": "", "building": "", "library": false, "x": null, "z": null}
	var q := Vector2(p.x, p.z)
	var lib_hook = main.features.get("library")
	if lib_hook != null and lib_hook.has_method("is_study_spot") and lib_hook.is_study_spot(p):
		w.library = true
	if not main.interiors.inside:
		w.x = p.x
		w.z = p.z
		w.building = Model.school_building(main._nearest_name())
		w.library = w.library or w.building == "Michael Schwartz Library"
		return w
	var kind := ""
	var bcode := ""
	var text := ""
	var key := ""
	for id in main.streamer.loaded:
		if not String(id).begins_with("in_"):
			continue
		var n: Node = main.streamer.loaded[id]
		for r in n.get_meta("rooms", []):
			if p.y >= r.y0 and p.y <= r.y1 and Geometry2D.is_point_in_polygon(q, r.poly):
				w.room = String(r.num)
				kind = String(r.get("kind", ""))
				bcode = String(r.get("building", ""))
				key = String(id).substr(3)
				break
		var zs: Array = n.get_meta("zones", [])
		for i in range(zs.size() - 1, -1, -1):
			var z: Dictionary = zs[i]
			if p.y >= z.y0 and p.y <= z.y1 and Geometry2D.is_point_in_polygon(q, z.poly):
				text = String(z.get("text", ""))
				if key == "":
					key = String(id).substr(3)
				break
		if key != "":
			break
	if w.room == "" and text != "":
		w.room = Model.parse_room(text)
	if w.room != "":
		w.building = model.building_of(w.room)
	if w.building == "" and Model.BUILDINGS.has(bcode):
		w.building = Model.BUILDINGS[bcode]
	if w.building == "":
		w.building = Model.CHUNK_BUILDING.get(key, Model.school_building(text))
	var low := text.to_lower()
	w.library = w.library or kind in ["library", "study", "stacks", "reading"] or bcode in ["RT", "LIB", "MSL"] \
		or w.building == "Michael Schwartz Library" or (low.contains("library") and not low.contains("law"))
	return w


# ---- Buttons and keys ----

func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	if e.keycode == KEY_J:
		act("toggle")
	elif e.keycode == KEY_K and model.has_timetable():
		act("week")


func act(a: String) -> void:
	var n := _now()
	if a.begins_with("type:"):
		_pending = a.substr(5)
	elif a.begins_with("subject:"):
		if _pending != "":
			model.choose(_pending, a.substr(8))
			_pending = ""
			ui.toast("Timetable ready: %d blocks a week. Tap Classes or press J to open it." % model.st.items.size())
			_hidden = true          # folds to the one-line Classes button so it does not cover the view
			_save()
	elif a == "back":
		_pending = ""
	elif a == "reset":
		model.reset_choice()
		_pending = ""
		_hidden = false
		_save()
	elif a == "toggle":
		_hidden = not _hidden
		if not _hidden:
			_refit.call_deferred()
	elif a == "week":
		_week = not _week
	elif a == "skip":
		var c = model.next_up(n.h, n.dow, n.date)
		if c != null:
			_shift_clock(c.start - 10.0 / 60.0 - n.h)
	elif a == "real":
		_skipping = false
		Clock._offset_s = _real_offset
	elif a == "nextday":
		var days := 0
		var d: int = n.dow
		while true:
			days += 1
			d = (d + 1) % 7
			if d != 0 and d != 6:
				break
		_shift_clock(days * 24.0 + 7.5 - n.h)
	_render()


## The folded panel: a small dark tab with white text, readable over a bright sky, one tap (or J) to open.
func _style_mini() -> void:
	var b: Button = ui.mini
	var sc: float = main._hud_scale
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.04, 0.06, 0.08, 0.78) if st == "normal" else Color(0.0, 0.40, 0.28, 0.9)
		sb.border_color = Color(1, 1, 1, 0.3)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(int(8 * sc))
		sb.content_margin_left = 10 * sc
		sb.content_margin_right = 10 * sc
		sb.content_margin_top = 4 * sc
		sb.content_margin_bottom = 4 * sc
		b.add_theme_stylebox_override(st, sb)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Color(1, 1, 1))
	b.custom_minimum_size.y = 30 * sc


## Reopened after the view changed while folded: shrink the panel to its new contents once they are laid out.
func _refit() -> void:
	for i in 3:
		await get_tree().process_frame
	if ui and ui.panel.visible:
		ui.panel.reset_size()


# ---- What the panel shows ----

func _floor_text(room: String) -> String:
	var k := Model.norm(room)
	var f: int = model.room_floor.get(k, -1)
	if f < 0:
		var num := room.get_slice(" ", 1)
		var digits := num.rstrip("ABCDEFGH")
		if digits.length() == 3:
			f = digits.substr(0, 1).to_int()
		elif digits.length() == 4:
			f = digits.substr(0, 2).to_int()
	if f < 0:
		return ""
	return "lower level" if f == 0 else ("first floor" if f == 1 else "floor %d" % f)


func _where_text(c: Dictionary) -> String:
	var room: String = c.room
	var b: String = c.building
	if model.built.has(Model.norm(room)):
		var fl := _floor_text(room)
		return "%s · %s%s" % [room, b, (" · " + fl) if fl != "" else ""]
	if Model.PLACES.has(b):
		return "%s · %s, %s (stand outside)" % [room, b, Model.PLACES[b][2]]
	return "%s · %s (being in the building counts)" % [room, b]


func _render() -> void:
	if ui == null:
		return
	var n := _now()
	var v := {"mode": "main", "hidden": _hidden, "head": "", "body": "", "buttons": [], "room": "", "foot": "", "mini": "Classes · J"}
	if not ready_:
		v.head = "Classes"
		v.body = "Loading the Fall 2026 timetable…"
	elif not model.has_timetable() and _pending == "":
		v.mode = "type"
		v.head = "Who are you at CSU?"
		var lv := []
		for k in Model.LEVEL_ORDER:
			lv.append([k, Model.LEVELS[k].label, Model.LEVELS[k].sub])
		v.levels = lv
		if not DisplayServer.is_touchscreen_available():
			v.body = "[color=#ffffffaa]Esc frees the mouse to click.[/color]"
	elif not model.has_timetable():
		v.mode = "subject"
		v.head = "%s: your subject" % Model.LEVELS[_pending].label
		var subs := []
		for s in model.subjects_for(_pending):
			subs.append([s, "%s · %s" % [s, model.subjects.get(s, "")]])
		v.subjects = subs
		v.buttons = [["Back", "back"]]
	else:
		var L: Dictionary = Model.LEVELS[model.st.type]
		v.mini = "Classes · %s · J" % L.label
		v.head = "%s · %s · %s %s" % [L.label, model.st.subject, Model.DAYS[n.dow], Model.clock(n.h)]
		var c = model.next_up(n.h, n.dow, n.date)
		var lines := []
		if _week:
			for x in model.st.items:
				if x.has("kind"):
					continue
				var g = model.grade_of(x.code)
				var r = model.st.rec.get(x.code)
				var t := "[b]%s[/b] %s" % [x.code, ("%s (%d%%)" % [g.letter, g.pct]) if g != null else "no grade yet"]
				if r != null:
					t += " · %d/%d classes" % [int(r.on) + int(r.late), int(r.on) + int(r.late) + int(r.miss)]
					if int(r.hwDue) > 0:
						t += " · %d homework due" % int(r.hwDue)
				lines.append(t)
			for d in [1, 2, 3, 4, 5]:
				var day := []
				for x in model.today(d, n.date if d == n.dow else ""):
					day.append("%s %s" % [x.code, Model.clock(x.start)])
				lines.append("[color=#ffffff99]%s[/color] %s" % [Model.DAYS[d], ", ".join(day) if not day.is_empty() else "free"])
			v.buttons.append(["Next class", "week"])
		elif c != null:
			var now: bool = n.h >= c.start
			var mins := int(round(((c.end - n.h) if now else (c.start - n.h)) * 60.0))
			lines.append("[b]%s[/b] %s" % [c.code, c.title])
			lines.append("[color=#ffffffc0]%s–%s · %s[/color]" % [Model.clock(c.start), Model.clock(c.end), _where_text(c)])
			var who := model.instr_of(c)
			if who != "":
				lines.append("[color=#ffffffc0]Instructor: %s[/color]" % who)
			if c.has("note"):
				lines.append("[color=#ffffff99]%s[/color]" % c.note)
			var when: String = ("In session · %d min left" % mins) if now else (("in %.1f h" % (mins / 60.0)) if mins > 90 else "starts in %d min" % mins)
			lines.append(when + (" · optional" if c.get("optional", false) else ""))
			if not now and mins > 10:
				v.buttons.append(["Skip to class", "skip"])
			v.buttons.append(["Week & grades", "week"])
			v.mini = "Classes · J  ·  %s %s %s" % [c.code, Model.clock(c.start), c.room]
		else:
			lines.append("[color=#ffffffc0]%s[/color]" % ("Done for today." if not model.today(n.dow, n.date).is_empty() else "No classes today."))
			v.buttons.append(["Next school day", "nextday"])
			v.buttons.append(["Week & grades", "week"])
		if _skipping:
			v.buttons.append(["Real time", "real"])
		v.buttons.append(["Hide · J", "toggle"])
		var due := model.hw_due()
		if due > 0 and not _week:
			lines.append("Homework due: %d · study at the Library" % due)
		v.body = "\n".join(lines)
		var G = model.gpa()
		v.foot = "%s · attended %d%s" % ["GPA —" if G == null else "GPA %.2f" % G, int(model.st.attended),
			" · SGA senator" if model.st.senator else (" · SGA %d" % int(model.st.sga) if int(model.st.sga) > 0 else "")]
	# The room you stand in: its timetable for today, as on its door.
	if ready_ and room_here != "" and model.by_room.has(Model.norm(room_here)):
		var list: Array = model.room_schedule(room_here, n.dow)
		var t := "[b]%s[/b] · %s schedule" % [room_here, Model.DAYS[n.dow]]
		if list.is_empty():
			t += "\n[color=#ffffffb0]No classes here today.[/color]"
		var shown := 0
		for m in list:
			if shown >= 8:
				t += "\n…"
				break
			var on: bool = n.h >= m.start and n.h < m.end
			var row := "%s–%s [b]%s[/b]%s%s" % [Model.clock(m.start), Model.clock(m.end), " / ".join(m.codes), (" · " + m.instr) if m.instr != "" else "", " · now" if on else ""]
			if on:
				row = "[bgcolor=#006747b0]%s[/bgcolor]" % row
			elif n.h >= m.end:
				row = "[color=#ffffff80]%s[/color]" % row
			t += "\n" + row
			shown += 1
		v.room = t
	ui.show_view(v)
