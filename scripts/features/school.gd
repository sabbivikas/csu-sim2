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
## Overnight build (4 Dec 2026): college time and server records.
##   Classes meet on college time (scripts/world/college.gd: 1 real day = 1 college week, 15-week semesters), so the
##   panel shows college days and hours (and the real minutes until a class). The record that counts is the
##   server's player.school (scripts/econ/school_rules.gd, relay/src/rules/school.js) through main.features.economy
##   (request / me / changed / result); attendance, homework, exams and enrolment are requests. Without an economy
##   module the same rules run here on a local world saved as csu.school.v3. Old csu.school.v2 saves still load:
##   their timetable (and counts, once, clamped to the classes held so far this semester) is enrolled for the
##   current semester.
##   Classes need a lease: main.features.housing.has_lease() (when that module exists) gates the picker.
##   Exams (scripts/school/exams.gd): quizzes weeks 3, 6, 10, 13, midterm week 8, final week 15, taken in the
##   course's room (or building where the room is not built) on scripts/school/exam_ui.gd. The paper comes from
##   school.paper (without the key; online built with the relay's secret) and the server scores the answers.
##   Skip to class / Next school day are gone: the server keeps real time (a college hour is 8.6 real minutes).
## Test switches (desktop --x=y, web ?x=y):
##   school-pick=undergrad,PSY   choose a timetable at start (not saved)
##   school-state=res://...json  start from a saved state file (old csu.school.v2 JSON; not saved)
##   school-week                 open on Week & grades
##   school-save=off             never save

const Model := preload("res://scripts/school/model.gd")
const C := preload("res://scripts/ui/common.gd")
const UI := preload("res://scripts/school/ui.gd")
const DESKTOP_SAVE := "user://csu.school.v2.json"
const STEP := 0.25               # the model runs four times a second
const Rules := preload("res://scripts/econ/school_rules.gd")
const Exams := preload("res://scripts/school/exams.gd")
const Econ := preload("res://scripts/econ/econ.gd")
const College := preload("res://scripts/world/college.gd")
const ExamUI := preload("res://scripts/school/exam_ui.gd")
const LOCAL_KEY := "csu.school.v3"
## Errors from the server that are routine (the model asks once, the server already knows).
const QUIET := ["already counted", "not class time", "no class today", "class not over", "no homework due", "not enrolled this semester"]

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
var econ: Node = null            # main.features.economy (request, me, changed, result)
var sch: Dictionary = {}         # the server's player.school
var exams_data := {}             # {bank, courses} from data/exams
var exam_ui: Control
var _exam := {}                  # the exam in hand: {code, exam, phase: "open"|"taking"|"hand"}
var _local := {}                 # no economy module: a local world for the same rules
var _local_data := {}
var _local_t := 0.0
var _migrate := false            # an old csu.school.v2 timetable to enroll
var _enrolling := false
var _known := false              # a state has come (server or local)


func setup(m: Node) -> void:
	main = m
	_hidden = preload("res://scripts/ui/common.gd").is_phone(main) # polish: open Classes on demand.
	model = Model.new()
	ui = UI.new()
	ui.build(main._hud_layer, self, main._hud_scale)
	_style_mini()
	exam_ui = ExamUI.new()
	exam_ui.build(main._hud_layer, main._hud_scale)
	var e = main.features.get("economy")
	if e != null and e.has_method("request") and e.has_method("me"):
		econ = e
		if e.has_signal("changed"):
			e.changed.connect(_on_state)
		if e.has_signal("result"):
			e.result.connect(_on_result)
	else:
		_local_start()
	_load_exams()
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
			_migrate = true      # enroll it (not saved locally)
	_sync()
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
	else:
		raw = C.load_text(Model.KEY, DESKTOP_SAVE)
	if raw != "" and model.from_json(raw):
		print("school: progress loaded (%s, %s, attended %d)" % [model.st.type, model.st.subject, model.st.attended])
		if model.has_timetable():
			_hidden = true          # already chosen: start folded to the Classes button
			_migrate = true         # enroll it this semester if the server has no timetable


func _save() -> void:
	model.dirty = false
	if not _save_on:
		return
	C.save_text(Model.KEY, model.to_json(), DESKTOP_SAVE)


# ---- Clock ----

## College time now: h (college hour), dow (0 Sun .. 6 Sat), date ("S1W3": one key per college week), sem, week.
func _now() -> Dictionary:
	return Model.college_ctx(Clock.unix())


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
	if econ == null:
		_local_t -= delta
		if _local_t <= 0.0 and not _local.is_empty():
			_local_t = 60.0
			_req("school.tick", {})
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
		while not model.outbox.is_empty():
			var a: Array = model.outbox.pop_front()
			_req(a[0], a[1])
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
	if a=="summary" and main.features.has("story"):
		main.features.story.open("graduation")
		return
	if a=="toggle" and ui and ui.handheld:
		main.features.smartphone.open_app("School")
		return
	var n := _now()
	if a.begins_with("type:"):
		_pending = a.substr(5)
	elif a.begins_with("subject:"):
		if _pending != "":
			model.choose(_pending, a.substr(8), _passed())
			_pending = ""
			_enroll_model()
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
	elif a == "real":
		_skipping = false
		Clock._offset_s = _real_offset
	elif a.begins_with("exam:"):
		var p := a.split(":")
		start_exam(p[1], p[2])
	_render()


# ---- Server records (economy) ----

## No economy module: the same rules on a local world (csu.school.v3; tests and builds without the net part).
func _local_start() -> void:
	_local_data = Econ.load_data()
	var saved = C.load_json(LOCAL_KEY)
	_local = saved if saved is Dictionary and saved.get("players") is Dictionary else {"players": {}, "units": {}, "groups": {}}
	if not _local.players.has("local"):
		_local.players["local"] = Econ.new_player("local", "", int(Clock.unix()), _local_data)
	_local.players.local.lease = "local" if _lease_ok() else ""
	_local_t = 0.0
	_on_state.call_deferred(Econ.state_for(_local, "local"))


func _req(action: String, params: Dictionary) -> void:
	if econ != null:
		econ.request(action, params)
		return
	if _local.is_empty():
		return
	_local.players.local.lease = "local" if _lease_ok() else ""
	var r := Econ.apply(_local, "local", action, params, int(Clock.unix()), _local_data)
	if r.ok:
		_local = r.world
		if _save_on:
			C.save_json(LOCAL_KEY, _local)
	for e in r.events:
		if e is Dictionary:
			ui.toast(String(e.get("text", "")))
	_on_state(Econ.state_for(_local, "local"))
	_on_result(action, r.ok, r.error, {})


## The server's state changed: keep the model's timetable and records in step with player.school.
func _on_state(st: Dictionary) -> void:
	if st.is_empty():
		return
	_known = true
	sch = Rules._sch(st.duplicate(true)) if st.get("school") is Dictionary else Rules._sch({})
	_sync()
	_render_t = 0.0


func _sync() -> void:
	if not _known or not ready_:
		return
	var n := _now()
	if not sch.items.is_empty() and int(sch.sem) == n.sem:
		var items := []
		for it in sch.items:
			var x: Dictionary = it.duplicate(true)
			var days := []
			for d in x.get("days", []):
				days.append(int(d))
			x.days = days
			x.start = float(x.start)
			x.end = float(x.end)
			x.building = model.building_of(String(x.room))
			if String(x.get("kind", "")) == "":
				x.erase("kind")
			items.append(x)
		model.st.type = sch.level
		model.st.subject = sch.subject
		model.st.items = items
		var rec := {}
		for code in sch.rec:
			rec[code] = sch.rec[code].duplicate(true)
		model.st.rec = rec
		model.dirty = true
		_migrate = false
	elif _migrate and model.has_timetable() and not _enrolling:
		_enroll_model(true)          # an old csu.school.v2 timetable (or a test pick): enroll it this semester
	elif not _migrate and model.has_timetable() and not _enrolling:
		model.reset_choice()          # last semester's timetable: choose again (passed courses are left out)
		_hidden = false


## Enroll the model's timetable. legacy: also send the old save's counts (the server takes them once, clamped).
func _enroll_model(legacy := false) -> void:
	if not model.has_timetable():
		return
	if not _lease_ok():
		return
	var items := []
	for it in model.st.items:
		if it.has("kind"):
			if String(it.kind) != "sga":
				items.append({"code": it.code, "room": it.room})
			continue
		var sect := String(it.get("sect", ""))
		if sect == "":
			for x in model.sections:
				if x.code == it.code and absf(float(x.start) - float(it.start)) < 0.01:
					sect = x.sect
					break
		items.append({"code": it.code, "sect": sect, "start": int(round(float(it.start) * 60.0))})
	var p := {"level": String(model.st.type), "subject": String(model.st.subject), "items": items}
	if legacy and not model.st.rec.is_empty():
		p["legacy"] = model.st.rec.duplicate(true)
	_enrolling = true
	_req("school.enroll", p)


## Courses passed before (left out of a new timetable).
func _passed() -> Dictionary:
	var out := {}
	for h in sch.get("hist", []):
		if h is Array and h.size() >= 7 and int(h[6]) == 1:
			out[String(h[1])] = true
	return out


func _lease_ok() -> bool:
	var h = main.features.get("housing")
	if h != null and h.has_method("has_lease"):
		return bool(h.has_lease())
	return true                      # no housing module in this build: nothing to gate on


func _on_result(action: String, ok: bool, error: String, _st: Dictionary) -> void:
	if not action.begins_with("school."):
		return
	if action == "school.enroll":
		_enrolling = false
		if not ok and error != "find housing first":
			_migrate = false
			ui.toast("Could not enroll: %s" % error)
			model.reset_choice()
			_hidden = false
		_render_t = 0.0
		return
	if (action == "school.exam" or action == "school.paper") and not _exam.is_empty():
		_exam_result(ok, error)
		return
	if not ok and not error in QUIET:
		ui.toast("School: %s" % error)


# ---- Exams ----

func _load_exams() -> void:
	for k in ["bank", "courses"]:
		var path := "res://data/exams/%s.json" % k
		if FileAccess.file_exists(path):
			exams_data[k] = JSON.parse_string(FileAccess.get_file_as_string(path))
		elif OS.has_feature("web"):
			_fetch_exam_file.call_deferred(k)


## Web: the exam files (about 14 KB and 104 KB, a fraction of that brotli) come after play starts.
func _fetch_exam_file(k: String) -> void:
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
			exams_data[k] = JSON.parse_string(b.get_string_from_utf8()))
	req.request(base + "data/exams/%s.json" % k)


## Exams open this college week for courses in the timetable, not taken yet: [[code, exam, item]].
func exams_due() -> Array:
	var out := []
	if sch.is_empty() or int(sch.get("sem", 0)) != _now().sem:
		return out
	for e in Exams.in_week(_now().week):
		for it in sch.items:
			if String(it.get("kind", "")) != "":
				continue
			var r = sch.rec.get(it.code)
			if r is Dictionary and r.get("ex") is Dictionary and r.ex.has(e):
				continue
			out.append([String(it.code), e, it])
	return out


## Where an exam is taken: the course's room (built), else its building; the same test as attendance.
func at_exam_place(code: String) -> bool:
	if not model.has_timetable():
		return false
	for it in model.st.items:
		if it.code == code:
			return model._at(it, {"room": _where.get("room", ""), "building": _where.get("building", ""), "x": _where.get("x"), "z": _where.get("z")})
	return false


## The paper comes from the rules (school.paper puts it, without the key, in school.open.paper; online the relay
## mixes a secret into it, so the client cannot build the key: review 4 Dec 2026, finding 7). A relay of the previous
## release answers "unknown action": then the exam is opened the old way and the paper built here (public seed).
func start_exam(code: String, exam: String) -> void:
	if not exam_ui.state in ["", "result"]:
		return
	_exam = {"code": code, "exam": exam, "phase": "paper"}
	_req("school.paper", {"code": code, "exam": exam})


func _exam_result(ok: bool, error: String) -> void:
	var phase := String(_exam.get("phase", ""))
	if phase == "paper" and not ok and error == "unknown action":     # previous relay release
		if not exams_data.has("bank") or not exams_data.has("courses"):
			ui.toast("The exam papers are still loading.")
			_exam = {}
			return
		_exam.phase = "open"
		_req("school.exam", {"code": _exam.code, "exam": _exam.exam})
		return
	if phase == "paper" or phase == "open":
		if not ok:
			ui.toast("Exam: %s" % error)
			_exam = {}
			return
		var title := ""
		var q := []
		var op = sch.get("open", {})
		if phase == "paper":
			var pp = op.get("paper", {}) if op is Dictionary else {}
			if pp is Dictionary and pp.get("q") is Array:
				title = String(pp.get("title", ""))
				q = pp.q
		else:
			var e := Exams.make(exams_data, _exam.code, _exam.exam, _now().sem)
			if not e.is_empty():
				title = e.title
				q = e.q
		if q.is_empty():
			ui.toast("No exam for %s." % _exam.code)
			_exam = {}
			return
		_exam.phase = "taking"
		var limit := float(Exams.LIMIT_S[Exams.kind_of(_exam.exam)])
		if op is Dictionary and op.has("at"):
			limit -= maxf(0.0, Clock.unix() - float(op.at)) if econ == null else 0.0
		C.hold(main, "exam", true)
		exam_ui.open(title, q, limit, func(ans: Array):
			_exam.phase = "hand"
			_req("school.exam", {"code": _exam.code, "exam": _exam.exam, "answers": ans}))
	elif phase == "hand":
		var code: String = _exam.code
		var exam: String = _exam.exam
		_exam = {}
		C.hold(main, "exam", false)
		if not ok:
			exam_ui.show_result("Could not hand in: %s" % error)
			return
		var r = sch.rec.get(code, {})
		var pct = r.get("ex", {}).get(exam) if r is Dictionary else null
		var g = Rules.grade(r, String(sch.level), false) if r is Dictionary else null
		exam_ui.show_result("%s, %s: %s.%s" % [Exams.NAME[exam], code, ("%d%%" % int(pct)) if pct != null else "recorded",
			(" Course grade so far: %s (%d%%)." % [g.letter, g.pct]) if g != null else ""])
		_render_t = 0.0


func _real_text(minutes: float) -> String:
	if minutes < 1.0:
		return "under a minute"
	if minutes < 90.0:
		return "%d min" % int(round(minutes))
	return "%.1f h" % (minutes / 60.0)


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
	elif not _lease_ok() and (sch.get("walked",0)>0 or not sch.get("degrees",[]).is_empty()):
		v.head = "Graduation"
		v.body = "Degree conferred" if not sch.get("degrees",[]).is_empty() else "You walked the stage!"
		v.buttons.append(["View summary", "summary"])
	elif not _lease_ok():
		v["housing_locked"] = true # polish: compact mobile housing hint
		v.head = "Classes · find housing first"
		v.body = "Classes open once you have signed a lease: CSU housing (Residence Life, Euclid Commons room 198) or an off-campus apartment."
		v.mini = "Classes" if preload("res://scripts/ui/common.gd").is_phone(main) else "Classes · find housing first · J"
		v.buttons.append(["Close", "toggle"]) # polish
	elif _enrolling:
		v.head = "Classes"
		v.body = "Enrolling…"
	elif not model.has_timetable() and _pending == "" and String(sch.get("level", "")) != "":
		_pending = String(sch.level)      # mid-degree: a new semester, same level; pick the subject (passed courses are left out)
		_render.call_deferred()
		return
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
		v.head = "%s: your subject%s" % [Model.LEVELS[_pending].label, (" · semester %d" % n.sem) if not sch.get("hist", []).is_empty() else ""]
		var subs := []
		for s in model.subjects_for(_pending):
			subs.append([s, "%s · %s" % [s, model.subjects.get(s, "")]])
		v.subjects = subs
		v.buttons = [["Back", "back"]]
	else:
		var L: Dictionary = Model.LEVELS[model.st.type]
		v.mini = "Classes · %s · J" % L.label
		v.head = "%s · %s · Week %d · %s %s" % [L.label, model.st.subject, n.week, Model.DAYS[n.dow], Model.clock(n.h)]
		var c = model.next_up(n.h, n.dow, n.date)
		var lines := []
		if _week:
			for x in model.st.items:
				if x.has("kind"):
					continue
				var g = model.grade_of(x.code)
				var r = model.st.rec.get(x.code)
				var t := "[b]%s[/b] %s · %d cr" % [x.code, ("%s (%d%%)" % [g.letter, g.pct]) if g != null else "no grade yet", int(x.get("credits", 3))]
				if r != null:
					t += " · %d/%d classes" % [int(r.on) + int(r.late), int(r.on) + int(r.late) + int(r.miss)]
					if int(r.hwDue) > 0:
						t += " · %d homework due" % int(r.hwDue)
					var exs := []
					for e in Exams.ORDER:
						if r.get("ex", {}).has(e):
							exs.append("%s %d" % [Exams.NAME[e].replace("Quiz ", "Q").replace("Final exam", "Final"), int(r.ex[e])])
					if not exs.is_empty():
						t += " · " + ", ".join(exs)
				lines.append(t)
			lines.append("[color=#ffffff99]Exams: quizzes weeks 3, 6, 10, 13 · midterm week 8 · final week 15[/color]")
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
			var real_min := mins * College.hour_s() / 3600.0
			var when: String = ("In session · %d min left" % mins) if now else (("in %.1f h" % (mins / 60.0)) if mins > 90 else "starts in %d min" % mins)
			lines.append(when + " college time (%s real)" % _real_text(real_min) + (" · optional" if c.get("optional", false) else ""))
			v.buttons.append(["Week & grades", "week"])
			v.mini = "Classes · J  ·  %s %s %s" % [c.code, Model.clock(c.start), c.room]
		else:
			lines.append("[color=#ffffffc0]%s[/color]" % ("Done for today." if not model.today(n.dow, n.date).is_empty() else "No classes today."))
			lines.append("[color=#ffffff99]A college day is %s real; the next one starts in %s.[/color]" % [_real_text(College.day_s() / 60.0), _real_text((24.0 - n.h) * College.hour_s() / 60.0)])
			v.buttons.append(["Week & grades", "week"])
		if _skipping:
			v.buttons.append(["Real time", "real"])
		v.buttons.append(["Hide · J", "toggle"])
		var due := model.hw_due()
		if due > 0 and not _week:
			lines.append("Homework due: %d · study at the Library" % due)
		for d in exams_due():
			var it: Dictionary = d[2]
			if at_exam_place(d[0]):
				v.buttons.push_front(["Take %s · %s" % [Exams.NAME[d[1]], d[0]], "exam:%s:%s" % [d[0], d[1]]])
				v.mini = "Classes · J  ·  %s %s now" % [Exams.NAME[d[1]], d[0]]
			else:
				lines.append("[color=#ffd479]%s this week · %s: take it in %s (any day of week %d)[/color]" % [Exams.NAME[d[1]], d[0], it.get("room", ""), n.week])
		v.body = "\n".join(lines)
		var G := Rules.gpa(sch) if not sch.is_empty() else -1.0
		var standing := String(sch.get("standing", "good"))
		v.foot = "Credits %d%s of %d · %s%s · attended %d%s" % [int(sch.get("credits", 0)),
			(" (+%d)" % Rules.in_progress(sch)) if Rules.in_progress(sch) > 0 else "", int(sch.get("need", 0)),
			"GPA —" if G < 0 else "GPA %.2f" % G,
			{"probation": " · academic notice", "suspended": " · suspended"}.get(standing, ""), int(model.st.attended),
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
	if main.features.has("story"): v.mini = "Classes · J"
	ui.show_view(v)
