extends RefCounted
## The student day, ported from the three.js game's src/school.js (rules kept as they were; see
## research/school-2026-12-03.md and docs/parts/school.md).
##
## Real (data/courses.json, CSU's public CampusNet class search, Fall 2026, collected 2 Dec 2026): every course
## code, title, section, days, times, room and the instructor CSU lists. Real (CSU SGA pages, viewed 3 Dec 2026):
## the Fall 2026 senate dates, Mondays 7:00 PM, and their rooms; 2.5 GPA to become a senator.
## The game's own: which sections go in your timetable, the PhD blocks, every score.
## College time (overnight build, 4 Dec 2026): the timetable's days and hours are college days and hours
## (scripts/world/college.gd; 1 real day = 1 college week), so scripts/features/school.gd passes h = college hour,
## dow = college day (0 Sun here), date = "S<semester>W<week>". The record that counts (attendance, homework,
## exams, credits, GPA) is the server's: scripts/econ/school_rules.gd (relay/src/rules/school.js); this model finds
## where you are and what is on, keeps a local mirror for display, and queues actions in `outbox` for the feature.
## Grades (school_rules.gd grade()): 15 % attendance (on time 1, late 0.7, missed 0; missed only if you were
## playing while it met), 10 % homework, 15 % quizzes, 25 % midterm, 35 % final; before any exam that is the old
## game's 60 % attendance and 40 % homework. Every class attended sets one homework, done by 10 s in the library before that course
## meets again. Attendance: 12 s in the room (or at the building where the room is not built), from 5 min before
## the start; more than 10 min after the start is late.
## Pure logic, no nodes: tools/test/school_test.gd drives it headless.

const DOW := {"Sun": 0, "Mon": 1, "Tue": 2, "Wed": 3, "Thu": 4, "Fri": 5, "Sat": 6}
const DAYS := ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
## Room-code prefix -> the building's name (as the old game).
const BUILDINGS := {
	"BH": "Berkman Hall", "WH": "Washkewicz Hall", "FH": "Fenn Hall", "SR": "Science & Research Center", "SI": "Science & Research Center",
	"BU": "Monte Ahuja Hall (Business)", "LB": "Law Building & Law Library", "LL": "Law Building & Law Library", "UR": "Urban Building",
	"MU": "Music & Communication", "RT": "Michael Schwartz Library", "SC": "Student Center", "RC": "Recreation Center",
	"JH": "Julka Hall", "FT": "Fenn Tower",
	"CH": "College of Health", "PE": "Physical Education Building", "TA": "Theater Arts (Middough Building)",
	"FM": "Film & Media Arts (Idea Center)", "HS": "Health Sciences", "CM": "Ceramics and Manufacturing",
}
## Buildings the map data does not name: their street address points (old game, CSU address list geocoded with OSM).
const PLACES := {
	"College of Health": [-16.8, 113.1, "2112 Euclid Ave"], "Physical Education Building": [256.1, 43.4, "2451 Euclid Ave"],
	"Theater Arts (Middough Building)": [-626.4, 58.8, "1901 E 13th St"], "Film & Media Arts (Idea Center)": [-559.9, 101.5, "1375 Euclid Ave"],
	"Health Sciences": [290.8, 38.2, "2501 Euclid Ave"], "Ceramics and Manufacturing": [268.3, -318.9, "1768 E 25th St"],
}
## OSM building name fragment -> school building (first match wins, as the old game).
const NAMED := [["Julka", "Julka Hall"], ["Fenn Tower", "Fenn Tower"], ["Berkman", "Berkman Hall"], ["Washkewicz", "Washkewicz Hall"],
	["Fenn Hall", "Fenn Hall"], ["Science", "Science & Research Center"], ["Business", "Monte Ahuja Hall (Business)"],
	["Law", "Law Building & Law Library"], ["Levin", "Urban Building"], ["Music", "Music & Communication"],
	["Library", "Michael Schwartz Library"], ["Student Center", "Student Center"], ["Recreation", "Recreation Center"]]
## Interior chunk key (world/chunks/in_<key>.scn) -> school building.
const CHUNK_BUILDING := {
	"BH": "Berkman Hall", "BU": "Monte Ahuja Hall (Business)", "FH": "Fenn Hall", "LAW": "Law Building & Law Library",
	"MU": "Music & Communication", "RC": "Recreation Center", "SC": "Student Center", "SR": "Science & Research Center",
	"UR": "Urban Building", "WH": "Washkewicz Hall", "JH": "Julka Hall", "FT": "Fenn Tower",
	"RT": "Michael Schwartz Library", "LIB": "Michael Schwartz Library", "MSL": "Michael Schwartz Library", "LIBRARY": "Michael Schwartz Library",
}
const LEVELS := {
	"undergrad": {"label": "Undergraduate", "sub": "Day classes, 100 to 400 level", "l": "UGRD", "lo": 100, "hi": 499, "n": 4},
	"masters": {"label": "Master's", "sub": "Graduate classes, many in the evening", "l": "GRAD", "lo": 500, "hi": 699, "n": 3},
	"phd": {"label": "PhD", "sub": "Doctoral classes, teaching and research", "l": "GRAD", "lo": 600, "hi": 999, "n": 2},
}
const LEVEL_ORDER := ["undergrad", "masters", "phd"]
const LETTERS := [[93, "A", 4.0], [90, "A-", 3.7], [87, "B+", 3.3], [83, "B", 3.0], [80, "B-", 2.7], [77, "C+", 2.3], [70, "C", 2.0], [60, "D", 1.0], [-1, "F", 0.0]]
const KEY := "csu.school.v2"
const ATTEND_S := 12.0          # seconds in the room for a class to count
const STUDY_S := 10.0           # seconds in the library for one homework
const EARLY_H := 5.0 / 60.0     # you can arrive 5 min before the start
const LATE_H := 10.0 / 60.0     # more than 10 min after the start is late
const SENATOR_GPA := 2.5        # S4 (election rules): 2.5 for Senate positions
const SENATOR_CLASSES := 4      # the old game's code (attended >= 4)
## CSU SGA, Fall 2026 Senate Meeting Dates (S2, viewed 3 Dec 2026): Mondays 7:00 PM.
const SGA_DATES := {"2026-09-14": "SC Atrium", "2026-09-28": "WH 405", "2026-10-12": "SC Ballroom", "2026-10-26": "BH 201",
	"2026-11-09": "SC Ballroom", "2026-11-23": "UR 112", "2026-11-30": "SC Atrium"}
const SGA_DOW := 1
const SGA_START := 19.0
const SGA_END := 20.0           # approximate: a 2025 meeting adjourned at 7:44 PM (S3)
const SGA_ROOM_OTHER := "SC Ballroom"
const Rules := preload("res://scripts/econ/school_rules.gd")
const College := preload("res://scripts/world/college.gd")

var sections: Array = []        # {l, code, title, sect, comp, cap, instr, days[], start, end, room, building, num, subj}
var subjects: Dictionary = {}   # subject code -> name
var term := ""
var by_room: Dictionary = {}    # norm(room) -> Array of sections
var built: Dictionary = {}      # norm(room) -> true: rooms you must stand in (baked interiors)
var room_floor: Dictionary = {} # norm(room) -> floor number, where known
var st: Dictionary = {}
var watched: Dictionary = {}
var in_room_for := 0.0
var arrive_h := 0.0
var last_key := ""
var study_t := 0.0
var _warned: Dictionary = {}    # next-class reminders already given
var dirty := false              # st changed: save it
var outbox: Array = []          # [action, params] for the feature to send (school.attend, school.homework)


func _init() -> void:
	reset_state()


func reset_state() -> void:
	st = {"type": null, "subject": null, "items": null, "done": {}, "attended": 0, "late": 0, "sga": 0, "rec": {}, "senator": false}


## The model's clock for a real unix time: college hour, college day (0 Sun .. 6 Sat, as the timetable), and a
## "date" key per college week ("S1W3"), plus semester and week.
static func college_ctx(unix: float) -> Dictionary:
	var c := College.at(unix)
	return {"h": float(c.hour), "dow": (int(c.dow) + 1) % 7, "date": "S%dW%d" % [c.semester, c.week],
		"sem": int(c.semester), "week": int(c.week)}


static func norm(room: String) -> String:
	return room.replace(" ", "").to_upper()


static func parse_time(s: String) -> float:
	var re := RegEx.create_from_string("^(\\d+):(\\d+) (AM|PM)$")
	var m := re.search(s.strip_edges())
	if m == null:
		return NAN
	return float(int(m.get_string(1)) % 12) + (12.0 if m.get_string(3) == "PM" else 0.0) + float(m.get_string(2)) / 60.0


static func clock(h: float) -> String:
	var H := int(floor(h))
	var M := mini(59, int(round((h - H) * 60.0)))
	return "%d:%02d %s" % [((H + 11) % 12) + 1, M, "PM" if H >= 12 and H < 24 else "AM"]


static func school_building(map_name: String) -> String:
	if map_name == "":
		return ""
	for kv in NAMED:
		if map_name.contains(kv[0]):
			return kv[1]
	return ""


## A room code at the start of a text: "BH 405, floor 4: ..." -> "BH 405"; "Berkman Hall 201: ..." -> "BH 201".
static func parse_room(text: String) -> String:
	var re := RegEx.create_from_string("^([A-Z]{2,3}) ?(\\d{1,4}[A-Z]?)\\b")
	var m := re.search(text)
	if m:
		return "%s %s" % [m.get_string(1), m.get_string(2)]
	var re2 := RegEx.create_from_string("^Berkman Hall (\\d{3}[A-Z]?)\\b")
	m = re2.search(text)
	if m:
		return "BH " + m.get_string(1)
	return ""


func building_of(room: String) -> String:
	var re := RegEx.create_from_string("^[A-Z]+")
	var m := re.search(room)
	return BUILDINGS.get(m.get_string() if m else "", "")


## data/courses.json: {term, source, subjects, rows: [[level, code, title, sect, comp, cap, days, times, room, instr]]}.
func load_courses(d: Dictionary) -> void:
	term = String(d.get("term", ""))
	subjects = d.get("subjects", {})
	sections.clear()
	by_room.clear()
	for r in d.get("rows", []):
		var tm := String(r[7]).split("-")
		if tm.size() != 2:
			continue
		var days := []
		for x in String(r[6]).split(","):
			if DOW.has(x.strip_edges()):
				days.append(DOW[x.strip_edges()])
		var s := {"l": r[0], "code": r[1], "title": r[2], "sect": str(r[3]), "comp": r[4], "cap": int(r[5]),
			"instr": "", "days": days,      # instructor names are real people: not shown (owner rule; courses.json keeps them)
			"start": parse_time(tm[0]), "end": parse_time(tm[1]), "room": r[8], "building": building_of(r[8]),
			"num": String(r[1]).get_slice(" ", 1).to_int(), "subj": String(r[1]).get_slice(" ", 0)}
		if days.is_empty() or is_nan(s.start) or not s.end > s.start or s.building == "":
			continue
		sections.append(s)
		var k := norm(s.room)
		if not by_room.has(k):
			by_room[k] = []
		by_room[k].append(s)


func mark_built(room: String, floor := -1) -> void:
	built[norm(room)] = true
	if floor >= 0:
		room_floor[norm(room)] = floor


static func clash(a: Dictionary, b: Dictionary) -> bool:
	for d in a.days:
		if int(d) in b.days.map(func(x): return int(x)):
			return a.start < b.end and b.start < a.end
	return false


func subjects_for(type: String) -> Array:
	var L: Dictionary = LEVELS[type]
	var seen := {}
	for x in sections:
		if x.l == L.l and x.num >= L.lo and x.num <= L.hi:
			seen[x.subj] = seen.get(x.subj, 0) + 1
	var out := []
	for s in seen:
		if seen[s] >= 2:
			out.append(s)
	out.sort()
	return out


func _built_first(a: Dictionary, b: Dictionary) -> bool:
	var ba := built.has(norm(a.room))
	var bb := built.has(norm(b.room))
	if ba != bb:
		return ba
	return a.num < b.num


func build_timetable(type: String, subj: String, exclude := {}) -> Array:
	var L: Dictionary = LEVELS[type]
	var picked := []
	var codes := {}
	var add := func(pool: Array, mx: int) -> void:
		for x in pool:
			if picked.size() >= mx:
				break
			if codes.has(x.code) or exclude.has(x.code):
				continue
			var bad := false
			for p in picked:
				if clash(p, x):
					bad = true
					break
			if bad:
				continue
			picked.append({"code": x.code, "title": x.title, "days": x.days.duplicate(), "start": x.start, "end": x.end,
				"room": x.room, "building": x.building, "sect": x.sect, "instr": x.instr})
			codes[x.code] = true
	var mine := sections.filter(func(x): return x.l == L.l and x.subj == subj and x.num >= L.lo and x.num <= L.hi and x.comp == "LEC")
	mine.sort_custom(_built_first)
	add.call(mine, L.n)
	if type == "undergrad":
		var core := sections.filter(func(x): return x.code == "ENG 101" or x.code == "MTH 181")
		core.sort_custom(func(a, b): return built.has(norm(a.room)) and not built.has(norm(b.room)))
		add.call(core, L.n + 1)
	# Subject used up (courses already passed): fill with other subjects' lectures at the level (college time:
	# a degree takes many semesters; the old game had one).
	var want: int = L.n + (1 if type == "undergrad" else 0)
	if picked.filter(func(x): return not x.has("kind")).size() < want:
		var more := sections.filter(func(x): return x.l == L.l and x.num >= L.lo and x.num <= L.hi and x.comp == "LEC" and x.subj != subj)
		more.sort_custom(_built_first)
		add.call(more, want)
	if type == "phd":     # the game's own blocks, in the room of the first class
		var room: String = picked[0].room if not picked.is_empty() else (mine[0].room if not mine.is_empty() else "BH 201")
		for x in [{"code": "TA", "title": "Teach a %s section" % subj, "days": [1, 3], "start": 10.25, "end": 11.0833, "kind": "teach"},
				{"code": "LAB", "title": "Research block", "days": [1, 2, 3, 4, 5], "start": 13.5, "end": 14.5, "kind": "research"},
				{"code": "ADV", "title": "Advisor meeting", "days": [5], "start": 15.0, "end": 15.75, "kind": "meeting"}]:
			var it: Dictionary = x.duplicate()
			it.room = room
			it.building = building_of(room)
			var bad := false
			for p in picked:
				if clash(p, it):
					bad = true
			if not bad:
				picked.append(it)
	return picked


func choose(type: String, subj: String, exclude := {}) -> Array:
	var items := build_timetable(type, subj, exclude)
	st.type = type
	st.subject = subj
	st.items = items
	dirty = true
	return items


func reset_choice() -> void:
	st.type = null
	st.subject = null
	st.items = null
	st.rec = {}
	st.senator = false
	dirty = true


func has_timetable() -> bool:
	return st.type != null and st.items != null


## The senate meeting on a Monday (S2): the listed room on CSU's dates, else the game's weekly one.
func sga_item(date: String) -> Dictionary:
	var real := SGA_DATES.has(date)
	var room: String = SGA_DATES[date] if real else SGA_ROOM_OTHER
	return {"code": "SGA", "title": "Student Government senate meeting", "days": [SGA_DOW], "start": SGA_START, "end": SGA_END,
		"room": room, "building": building_of(room), "kind": "sga", "optional": true,
		"note": "CSU's Fall 2026 date and room" if real else "the game's weekly meeting (CSU meets every other Monday)"}


func today(dow: int, date: String) -> Array:
	var out := []
	if not has_timetable():
		return out
	for c in st.items:
		if dow in c.days:
			out.append(c)
	if dow == SGA_DOW:
		out.append(sga_item(date))
	out.sort_custom(func(a, b): return a.start < b.start)
	return out


static func key_of(c: Dictionary, dow: int, date: String) -> String:
	return "%s|%d|%s" % [date, dow, c.code]


## The class in session, else the next one today.
func next_up(h: float, dow: int, date: String) -> Variant:
	var list := today(dow, date).filter(func(c): return not st.done.has(key_of(c, dow, date)))
	for c in list:
		if h >= c.start - 0.001 and h < c.end:
			return c
	for c in list:
		if c.start > h:
			return c
	return null


func rec(code: String) -> Dictionary:
	if not st.rec.has(code):
		st.rec[code] = {"on": 0, "late": 0, "miss": 0, "hwDue": 0, "hwDone": 0, "hwMiss": 0}
	return st.rec[code]


func grade_of(code: String) -> Variant:
	if not st.rec.has(code):
		return null
	var g = Rules.grade(st.rec[code], String(st.type) if st.type != null else "undergrad", false)
	if g == null:
		return null
	return {"pct": g.pct, "letter": g.letter, "points": g.p10 / 10.0}


func gpa() -> Variant:
	if not has_timetable():
		return null
	var sum := 0.0
	var n := 0
	for c in st.items:
		if c.has("kind"):
			continue
		var g = grade_of(c.code)
		if g != null:
			sum += g.points
			n += 1
	return sum / n if n > 0 else null


func hw_due() -> int:
	var n := 0
	if has_timetable():
		for c in st.items:
			if st.rec.has(c.code):
				n += int(st.rec[c.code].hwDue)
	return n


## The instructor CSU lists for a timetable item (also for timetables saved before names were collected).
## Always "" now: the owner's rule is no real people's names in the game, so CSU's instructor names are not shown.
func instr_of(_x: Dictionary) -> String:
	return ""


## A room's meetings on a day of the week, in time order (cross-listed sections at the same time merged).
func room_schedule(room: String, dow: int) -> Array:
	var out := []
	for q in by_room.get(norm(room), []):
		if not dow in q.days:
			continue
		var same = null
		for o in out:
			if absf(o.start - q.start) < 0.001 and absf(o.end - q.end) < 0.001:
				same = o
				break
		if same != null:
			if not q.code in same.codes:
				same.codes.append(q.code)
			if same.instr == "":
				same.instr = q.instr
			same.cap += q.cap
		else:
			out.append({"start": q.start, "end": q.end, "codes": [q.code], "title": q.title, "instr": q.instr, "cap": q.cap, "room": q.room})
	out.sort_custom(func(a, b): return a.start < b.start)
	return out


# ---- For crowds and teachers ----

func in_session(room: String, h: float, dow: int) -> bool:
	for q in by_room.get(norm(room), []):
		if dow in q.days and h >= q.start and h < q.end:
			return true
	return false


## The meetings in this room right now: [{start, end, codes, title, instr, cap, room}] (usually 0 or 1).
func sessions_now(room: String, h: float, dow: int) -> Array:
	return room_schedule(room, dow).filter(func(m): return h >= m.start and h < m.end)


## Every room with a class meeting now: [{room, building, codes, title, instr, cap, start, end, built}].
func rooms_in_session(h: float, dow: int) -> Array:
	var out := []
	for k in by_room:
		var room: String = by_room[k][0].room
		for m in sessions_now(room, h, dow):
			out.append({"room": room, "building": building_of(room), "codes": m.codes, "title": m.title, "instr": m.instr,
				"cap": m.cap, "start": m.start, "end": m.end, "built": built.has(k)})
	return out


# ---- Every frame (the feature calls this a few times a second) ----

## ctx: h, dow, date (YYYY-MM-DD, Cleveland), room (code or ""), building (school name or ""), library (bool),
## x, z (outdoors, else null), playing. Returns messages to show.
func update(dt: float, ctx: Dictionary) -> Array:
	var msgs := []
	if not has_timetable():
		return msgs
	var h: float = ctx.h
	var dow: int = ctx.dow
	var date: String = ctx.date
	var list := today(dow, date)
	var c = null
	for x in list:
		if not st.done.has(key_of(x, dow, date)) and h >= x.start - EARLY_H and h < x.end and _at(x, ctx):
			c = x
			break
	if c != null:
		var k := key_of(c, dow, date)
		if k != last_key:
			last_key = k
			in_room_for = 0.0
		if in_room_for == 0.0:
			arrive_h = h
		in_room_for += dt
		if in_room_for > ATTEND_S and not st.done.has(k):
			var late: bool = arrive_h > float(c.start) + LATE_H
			st.done[k] = 1
			st.attended = int(st.attended) + 1
			if late:
				st.late = int(st.late) + 1
			var kind: String = c.get("kind", "")
			if kind == "sga":
				st.sga = int(st.sga) + 1
			var extra := ""
			if kind != "sga":
				outbox.append(["school.attend", {"code": c.code}])
			if kind == "":
				var r := rec(c.code)
				if late:
					r.late = int(r.late) + 1
				else:
					r.on = int(r.on) + 1
				if int(r.hwDue) > 0:
					r.hwMiss = int(r.hwMiss) + int(r.hwDue)
					extra = " %d homework missed." % int(r.hwDue)
					r.hwDue = 0
				r.hwDue = 1
			elif kind == "sga" and not st.senator:
				var G = gpa()
				if G != null and G >= SENATOR_GPA and int(st.attended) >= SENATOR_CLASSES:
					st.senator = true
					extra = " You have the 2.5 GPA to serve: you are now a senator."
				else:
					extra = " Senators need a 2.5 GPA and a few classes behind them."
			dirty = true
			var m := ""
			if kind == "sga":
				m = "You sat in on the SGA senate meeting."
			elif kind == "teach":
				m = "You taught your section%s." % (" (late)" if late else "")
			elif kind != "":
				m = "%s: done." % c.title
			else:
				m = "Attended %s %s%s. Homework set." % [c.code, c.title, " (late)" if late else ""]
			msgs.append(m + extra)
	else:
		in_room_for = 0.0
	# Classes you were playing through but did not attend count as missed.
	if ctx.get("playing", true):
		for x in list:
			var k := key_of(x, dow, date)
			if h >= x.start and h < x.end:
				watched[k] = 1
			elif h >= x.end and watched.has(k) and not st.done.has(k):
				st.done[k] = 2
				watched.erase(k)
				if x.get("kind", "") != "sga":
					outbox.append(["school.attend", {"code": x.code, "missed": true}])
				if not x.has("kind"):
					rec(x.code).miss = int(rec(x.code).miss) + 1
					msgs.append("Missed %s." % x.code)
				dirty = true
	# Homework: ten seconds in the library clears one.
	if ctx.get("library", false) and hw_due() > 0:
		study_t += dt
		if study_t > STUDY_S:
			study_t = 0.0
			for x in st.items:
				if st.rec.has(x.code) and int(st.rec[x.code].hwDue) > 0:
					var r: Dictionary = st.rec[x.code]
					r.hwDue = int(r.hwDue) - 1
					r.hwDone = int(r.hwDone) + 1
					outbox.append(["school.homework", {"code": x.code}])
					dirty = true
					msgs.append("%s homework done." % x.code)
					break
	else:
		study_t = 0.0
	# Next-class reminder, once, 10 minutes before.
	var n = next_up(h, dow, date)
	if n != null and h < n.start and n.start - h <= 10.0 / 60.0:
		var k := key_of(n, dow, date)
		if not _warned.has(k):
			_warned[k] = true
			msgs.append("Next: %s at %s in %s." % [n.code, clock(n.start), n.room])
	return msgs


func _at(c: Dictionary, ctx: Dictionary) -> bool:
	var room: String = c.room
	if built.has(norm(room)):
		return norm(String(ctx.get("room", ""))) == norm(room)
	var b: String = ctx.get("building", "")
	if b != "" and b == c.building:
		return true
	if PLACES.has(c.building) and ctx.get("x") != null:
		var p: Array = PLACES[c.building]
		return Vector2(float(ctx.x) - p[0], float(ctx.z) - p[1]).length() < 32.0
	return false


# ---- Saving: the old game's csu.school.v2 format ----

## Full precision: class times are hours as floats (9:10 is 9.166666666666666), and the three.js game matches a
## timetable item to its section with ===, so the default 15 digits would break that match after a save here.
func to_json() -> String:
	return JSON.stringify(st, "", false, true)


## Load a saved state (the old game's or ours). Returns false if it was not usable.
func from_json(raw: String) -> bool:
	if raw == "" or raw == "null":
		return false
	var j := JSON.new()
	if j.parse(raw) != OK:
		return false
	var d = j.data
	if typeof(d) != TYPE_DICTIONARY:
		return false
	reset_state()
	for k in d:
		st[k] = d[k]
	for k in ["attended", "late", "sga"]:
		st[k] = int(st.get(k, 0)) if st.get(k) != null else 0
	if typeof(st.get("done")) != TYPE_DICTIONARY:
		st.done = {}
	if typeof(st.get("rec")) != TYPE_DICTIONARY:
		st.rec = {}
	for code in st.rec:
		var r: Dictionary = st.rec[code]
		for f in ["on", "late", "miss", "hwDue", "hwDone", "hwMiss"]:
			r[f] = int(r.get(f, 0)) if r.get(f) != null else 0
	st.senator = bool(st.get("senator", false))
	if typeof(st.get("items")) == TYPE_ARRAY:
		var items := []
		for it in st.items:
			if typeof(it) != TYPE_DICTIONARY:
				continue
			var days := []
			for x in it.get("days", []):
				days.append(int(x))
			it.days = days
			it.start = float(it.get("start", 0))
			it.end = float(it.get("end", 0))
			it.code = String(it.get("code", ""))
			it.room = String(it.get("room", ""))
			it.building = String(it.get("building", building_of(it.room)))
			items.append(it)
		st.items = items
	else:
		st.items = null
	if st.get("type") != null and not LEVELS.has(String(st.type)):
		st.type = null
	if st.items == null:
		st.type = null
	return true
