extends SceneTree
## Headless flow through the school rules on college time (scripts/econ/econ.gd runner, school_rules.gd):
## no lease -> lease -> enroll (real sections) -> attend a whole semester (some late, some missed) -> homework ->
## four quizzes, midterm and final answered from the exam papers -> end of semester: grades, credits, GPA ->
## a bad semester: academic notice, then suspension -> back -> enough credits: walk at commencement -> degree.
##   gtimeout 600 godot --headless --path . --script res://tools/test/school_flow_test.gd

const Econ := preload("res://scripts/econ/econ.gd")
const Exams := preload("res://scripts/school/exams.gd")
const Rules := preload("res://scripts/econ/school_rules.gd")
const College := preload("res://scripts/world/college.gd")
var fails := 0
var checks := 0
var data: Dictionary
var w: Dictionary


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL ", what)
	else:
		print("ok   ", what)


func T(sem: int, week: int, dow: int, hour: float) -> int:
	return int(round(College.to_unix(sem, week, dow, hour)))


func act(action: String, params: Dictionary, now: int) -> Dictionary:
	var r := Econ.apply(w, "p1", action, params, now, data)
	if r.ok:
		w = r.world
	for e in r.events:
		print("     event: ", e.text)
	return r


func S() -> Dictionary:
	return w.players.p1.school


## A semester: attend every meeting (late on every 5th, missed every 7th), homework after each class,
## quizzes and exams answered with `right` share of the key.
func semester(sem: int, right: float) -> void:
	var items: Array = S().items
	var n_att := 0
	for week in range(1, 16):
		for dow in 7:
			var mdow := (dow + 1) % 7
			for it in items:
				if not mdow in it.days.map(func(x): return int(x)):
					continue
				n_att += 1
				var start: float = float(it.start)
				if n_att % 7 == 0:
					act("school.attend", {"code": it.code, "missed": true}, T(sem, week, dow, float(it.end) + 0.1))
				else:
					var h: float = start + (0.3 if n_att % 5 == 0 else 0.02)
					act("school.attend", {"code": it.code}, T(sem, week, dow, h))
					if String(it.get("kind", "")) == "":
						act("school.homework", {"code": it.code}, T(sem, week, dow, float(it.end) + 0.5))
		for e in Exams.in_week(week):
			for it in items:
				if String(it.get("kind", "")) != "":
					continue
				var t0 := T(sem, week, 2, 20.0)
				act("school.exam", {"code": it.code, "exam": e}, t0)
				var paper := Exams.make(data.exams, it.code, e, sem)
				var ans := []
				for i in paper.key.size():
					ans.append(int(paper.key[i]) if float(i) < right * paper.key.size() else (int(paper.key[i]) + 1) % 4)
				act("school.exam", {"code": it.code, "exam": e, "answers": ans}, t0 + 300)


func _init() -> void:
	data = Econ.load_data()
	w = {"players": {"p1": Econ.new_player("p1", "Riley", T(1, 1, 0, 0.0), data)}, "units": {}, "groups": {}}
	var enroll := {"level": "undergrad", "subject": "ACT", "items": [{"code": "ACT 221", "sect": "1"}, {"code": "PSY 101", "sect": "2"},
		{"code": "ENG 101", "sect": "2"}, {"code": "MTH 181", "sect": "6"}]}
	var r := act("school.enroll", enroll, T(1, 1, 0, 8.0))
	ok(not r.ok and r.error == "find housing first", "classes locked until a lease")
	w.players.p1.lease = "fenn:double:201"        # the housing part signs leases; here we just set one
	r = act("school.enroll", enroll, T(1, 1, 0, 8.0))
	ok(r.ok and S().items.size() == 4, "enrolled in 4 real sections (%s)" % r.error)
	if not r.ok:
		quit(1)
		return
	ok(Rules.in_progress(S()) == 13, "13 credits in progress (MTH 181 is 4, verified): %d" % Rules.in_progress(S()))
	# Timing checks on the way.
	r = act("school.exam", {"code": "ACT 221", "exam": "mid"}, T(1, 3, 1, 10.0))
	ok(not r.ok and r.error == "Midterm is in week 8", "midterm not open in week 3")
	semester(1, 0.9)
	var rec: Dictionary = S().rec["ACT 221"]
	ok(int(rec.on) + int(rec.late) + int(rec.miss) == 45, "45 ACT 221 meetings in 15 college weeks (MWF): %d" % (int(rec.on) + int(rec.late) + int(rec.miss)))
	ok(rec.ex.size() == 6, "6 exams taken: %s" % str(rec.ex))
	var g = Rules.grade(rec, "undergrad", false)
	print("     ACT 221 before the end: ", g)
	ok(g != null and g.letter in ["A", "A-", "B+"], "good grade in progress (%s)" % str(g))
	act("school.tick", {}, T(1, 15, 6, 23.0))
	ok(int(S().sem) == 1, "no grades until the semester is over")
	act("school.tick", {}, T(2, 1, 0, 0.5))
	ok(int(S().credits) == 13 and int(S().att_cr) == 13, "semester 1: 13 credits earned (%d)" % int(S().credits))
	ok(Rules.gpa(S()) >= 3.0 and S().standing == "good", "GPA %.2f, good standing" % Rules.gpa(S()))
	# A bad semester: nothing but showing up late and missing exams.
	act("school.enroll", {"level": "undergrad", "subject": "ACT", "items": [{"code": "ACT 222", "sect": "2"}]}, T(2, 1, 0, 8.0))
	ok(S().items.size() == 1 and int(S().sem) == 2, "semester 2 enrolled")
	act("school.attend", {"code": "ACT 222"}, T(2, 1, 0, 9.4))
	act("school.tick", {}, T(3, 1, 0, 0.5))
	ok(S().hist[-1][3] == "F" and int(S().credits) == 13, "semester 2: F, no credits (%s)" % str(S().hist[-1]))
	print("     cumulative GPA now %.2f" % Rules.gpa(S()))
	ok(S().standing == "good" if Rules.gpa(S()) >= 2.0 else S().standing == "probation", "standing follows the 2.0 line (%s)" % S().standing)
	# Two more failed semesters: academic notice, then suspension.
	for sem in [3, 4]:
		r = act("school.enroll", {"level": "undergrad", "subject": "ACT", "items": [{"code": "ACT 222", "sect": "3"}, {"code": "ANT 102", "sect": "1"},
			{"code": "CHM 151", "sect": "1"}]}, T(sem, 1, 0, 8.0))
		ok(r.ok, "semester %d enrolled (%s)" % [sem, r.error])
		act("school.tick", {}, T(sem + 1, 1, 0, 0.5))
		print("     after semester %d: GPA %.2f, %s" % [sem, Rules.gpa(S()), S().standing])
	ok(S().standing == "suspended" and int(S().susp_until) == 7, "suspended after notice and another bad term (until semester %d)" % int(S().susp_until))
	r = act("school.enroll", enroll, T(5, 1, 0, 8.0))
	ok(not r.ok and r.error.begins_with("suspended"), "cannot enroll while suspended")
	act("school.tick", {}, T(7, 1, 0, 0.5))
	ok(S().standing == "probation", "back on academic notice in semester 7")
	# Fast-forward credits (as if many semesters passed) and walk at commencement.
	S().credits = 111
	S().att_cr = 120
	S().qp10 = 3000
	r = act("school.enroll", {"level": "undergrad", "subject": "ACT", "items": [{"code": "ACT 221", "sect": "1"}, {"code": "PSY 101", "sect": "2"},
		{"code": "CHM 151", "sect": "1"}, {"code": "ENG 101", "sect": "2"}]}, T(7, 1, 0, 8.0))
	ok(not r.ok and r.error == "ACT 221 already passed", "passed courses are not taken again")
	r = act("school.enroll", {"level": "undergrad", "subject": "ACT", "items": [{"code": "CHM 151", "sect": "1"}, {"code": "ANT 102", "sect": "1"},
		{"code": "ACT 222", "sect": "1"}]}, T(7, 1, 0, 8.0))
	ok(r.ok, "semester 7 enrolled (%s)" % r.error)
	var have: int = int(S().credits) + Rules.in_progress(S())
	print("     credits earned %d + in progress %d" % [int(S().credits), Rules.in_progress(S())])
	r = act("school.graduate", {}, T(7, 14, 5, 13.0))
	ok(not r.ok, "no walking outside commencement (%s)" % r.error)
	semester(7, 1.0)
	r = act("school.graduate", {}, T(7, 15, 5, 13.0))
	ok(r.ok == (have >= 120), "commencement, Saturday of week 15 at 1 pm: %s (%d credits counted)" % ["walked" if r.ok else r.error, have])
	act("school.tick", {}, T(8, 1, 0, 0.5))
	var degs: Array = S().degrees
	ok(have < 120 or (degs.size() == 1 and degs[0].level == "undergrad"), "degree conferred after the grades: %s" % str(degs))
	if degs.size() == 1:
		ok(S().level == "" and int(S().credits) == 0, "record reset for a master's next")
		r = act("school.enroll", {"level": "masters", "subject": "CIS", "items": [{"code": "CIS 524", "sect": "2"}]}, T(8, 1, 0, 8.0))
		ok(r.ok and int(S().need) == 32, "master's in CIS enrolled, 32 credits to go")
	print("SCHOOL FLOW TEST %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
