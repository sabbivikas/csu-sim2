extends SceneTree
## Headless checks for the school model (scripts/school/model.gd): parsing, timetable, attendance, homework,
## grades, GPA, senate, old saves.  godot --headless --path . --script res://tools/test/school_test.gd
## Overnight build (4 Dec 2026): classes run on college time. The checks above the "College time" block are
## unchanged: the model still takes (hour, day, date key); only what the feature passes changed (college hour and
## day, date key "S<sem>W<week>" instead of a calendar date), so the old dates below are just keys. Grades now come
## from scripts/econ/school_rules.gd (attendance, homework, quizzes, midterm, final); with no exams taken yet they
## are the old 60/40, so the old grade checks hold. New checks at the end: college clock, outbox actions, exam
## weights, timetables that skip passed courses.

const Model := preload("res://scripts/school/model.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL ", what)
	else:
		print("ok   ", what)


func _init() -> void:
	var f := FileAccess.open("res://data/courses.json", FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	var m := Model.new()
	var t0 := Time.get_ticks_usec()
	m.load_courses(d)
	print("load_courses: %d us" % (Time.get_ticks_usec() - t0))
	# Parsing: the timetable as CSU listed it.
	ok(d.rows.size() == 1491, "1,491 meetings in courses.json (%d)" % d.rows.size())
	var codes := {}
	for r in d.rows:
		codes[r[1]] = true
	ok(codes.size() == 895, "895 courses (%d)" % codes.size())
	ok(m.sections.size() == 1491, "every meeting parsed (%d)" % m.sections.size())
	ok(is_equal_approx(Model.parse_time("9:10 AM"), 9.0 + 10.0 / 60.0), "9:10 AM")
	ok(is_equal_approx(Model.parse_time("12:25 PM"), 12.0 + 25.0 / 60.0), "12:25 PM")
	ok(is_equal_approx(Model.parse_time("12:05 AM"), 5.0 / 60.0), "12:05 AM")
	ok(Model.clock(18.5) == "6:30 PM" and Model.clock(0.0) == "12:00 AM", "clock text")
	ok(Model.parse_room("BH 405, floor 4: 80 seats") == "BH 405", "room from zone text")
	ok(Model.parse_room("Berkman Hall 201: 228 seats") == "BH 201", "hall from zone text")
	ok(Model.parse_room("Berkman Hall: stairs") == "", "no room in a stair zone")
	ok(m.building_of("UR 112") == "Urban Building" and m.building_of("SC Atrium") == "Student Center", "buildings by prefix")
	ok(Model.school_building("Michael Schwartz Library, CSU") == "Michael Schwartz Library", "library from the OSM name")
	var act := m.sections.filter(func(s): return s.code == "ACT 221" and s.sect == "1")
	ok(act.size() == 1 and act[0].days == [1, 3, 5] and act[0].room == "BU 202" and act[0].instr == "", "ACT 221-1 as CSU lists it (instructor name not loaded: no real names, owner rule)")
	# Rooms for crowds and teachers: BH 405 on Wednesday at 12:30 has CHM 151.
	var s405: Array = m.sessions_now("BH 405", 12.5, 3)
	ok(s405.size() == 1 and "CHM 151" in s405[0].codes and s405[0].instr == "", "sessions_now(BH 405, Wed 12:30), no instructor name")
	ok(m.in_session("BH405", 12.5, 3) and not m.in_session("BH 405", 12.5, 0), "in_session")
	var ris: Array = m.rooms_in_session(10.5, 2)
	ok(ris.size() > 20, "rooms in session Tue 10:30: %d" % ris.size())
	var sched: Array = m.room_schedule("BH 405", 3)
	ok(sched.size() >= 2 and sched[0].start <= sched[1].start, "room schedule sorted")
	# Timetable: Berkman rooms count as built, and are picked first.
	for n in ["405", "201", "301"]:
		m.mark_built("BH " + n)
	var subs: Array = m.subjects_for("undergrad")
	ok("ENG" in subs and subs.size() > 40, "undergrad subjects (%d)" % subs.size())
	var items: Array = m.choose("undergrad", "PSY")
	ok(items.size() >= 3 and items.size() <= 5, "undergrad PSY timetable: %d blocks" % items.size())
	var clash := false
	for i in items.size():
		for j in range(i + 1, items.size()):
			if Model.clash(items[i], items[j]):
				clash = true
	ok(not clash, "no clashes")
	var phd: Array = m.build_timetable("phd", "CHM")
	ok(phd.any(func(x): return x.get("kind", "") != ""), "PhD gets the game's blocks that fit (%d items)" % phd.size())
	# Attendance in a built room: 12 s in BH 405 for a fake class.
	m.reset_state()
	m.st.type = "undergrad"
	m.st.subject = "TST"
	m.st.items = [{"code": "TST 100", "title": "Test", "days": [3], "start": 10.0, "end": 11.0, "room": "BH 405", "building": "Berkman Hall"},
		{"code": "TST 200", "title": "Test 2", "days": [3], "start": 12.0, "end": 13.0, "room": "WH 405", "building": "Washkewicz Hall"}]
	var date := "2026-12-02"
	var ctx := {"h": 9.98, "dow": 3, "date": date, "room": "BH 405", "building": "Berkman Hall", "library": false, "x": null, "z": null, "playing": true}
	var msgs := []
	for i in 130:     # 13 s in 0.1 s steps
		msgs.append_array(m.update(0.1, ctx))
	ok(m.st.done.get(Model.key_of(m.st.items[0], 3, date)) == 1, "attended after 12 s")
	ok(m.st.rec["TST 100"].on == 1 and m.st.rec["TST 100"].hwDue == 1, "on time, homework set")
	ok(msgs.any(func(s): return s.begins_with("Attended TST 100")), "attended message")
	# Elsewhere in Berkman (not the room): nothing.
	ctx.room = "BH 301"
	ctx.h = 12.3
	ctx.building = "Berkman Hall"
	for i in 130:
		m.update(0.1, ctx)
	ok(not m.st.done.has(Model.key_of(m.st.items[1], 3, date)), "not attended from the wrong building")
	# Late: WH 405 is not built, so being in Washkewicz Hall counts; 20 min after the start.
	ctx.building = "Washkewicz Hall"
	ctx.room = ""
	for i in 130:
		m.update(0.1, ctx)
	ok(m.st.rec["TST 200"].late == 1, "late after 10 min (building counts where the room is not built)")
	# Homework in the library: 10 s clears one.
	ctx.library = true
	ctx.building = "Michael Schwartz Library"
	ctx.h = 14.0
	for i in 105:
		m.update(0.1, ctx)
	ok(m.st.rec["TST 100"].hwDone == 1 and m.st.rec["TST 100"].hwDue == 0, "homework done in the library")
	ctx.library = false
	# Grades: TST 100 on time + homework done = 100 % A; TST 200 late, homework not yet due = 0.6*0.7+0.4 = 82 % B-.
	var g1 = m.grade_of("TST 100")
	var g2 = m.grade_of("TST 200")
	ok(g1.letter == "A" and g1.pct == 100, "grade A 100 (%s)" % str(g1))
	ok(g2.letter == "B-" and g2.pct == 82, "grade B- 82 (%s)" % str(g2))
	ok(is_equal_approx(m.gpa(), (4.0 + 2.7) / 2.0), "GPA 3.35 (%s)" % str(m.gpa()))
	# Missed: playing through a class without going counts as missed (next Wednesday).
	var date2 := "2026-12-09"
	ctx.date = date2
	ctx.building = ""
	ctx.h = 10.5
	m.update(0.1, ctx)
	ctx.h = 11.01
	var mm: Array = m.update(0.1, ctx)
	ok(m.st.rec["TST 100"].miss == 1 and mm.has("Missed TST 100."), "missed when played through")
	var g3 = m.grade_of("TST 100")
	ok(g3.pct == 70 and g3.letter == "C", "after a miss: 0.6*1/2+0.4 = 70 %% C (%s)" % str(g3))
	# Homework missed when the course meets again before it is done.
	m.st.rec["TST 100"].hwDue = 1
	ctx.date = "2026-12-16"
	ctx.h = 10.0
	ctx.room = "BH 405"
	ctx.building = "Berkman Hall"
	for i in 130:
		m.update(0.1, ctx)
	ok(m.st.rec["TST 100"].hwMiss == 1, "old homework missed at the next class")
	# Senate: Monday 7 pm, CSU's room on a listed date; senator at 2.5 GPA after 4 classes.
	var sga: Dictionary = m.sga_item("2026-10-26")
	ok(sga.room == "BH 201" and sga.start == 19.0 and sga.days == [1], "senate 26 Oct 2026: BH 201, 7 pm (CSU)")
	ok(m.sga_item("2026-12-07").room == "SC Ballroom", "senate off the list: the game's weekly meeting")
	ok(m.today(1, "2026-12-07").any(func(x): return x.code == "SGA"), "senate on Monday's list")
	m.st.attended = 4
	for code in m.st.rec:
		m.st.rec[code] = {"on": 3, "late": 0, "miss": 0, "hwDue": 0, "hwDone": 1, "hwMiss": 0}
	var sctx := {"h": 19.0, "dow": 1, "date": "2026-12-07", "room": "", "building": "Student Center", "library": false, "x": null, "z": null, "playing": true}
	var sm := []
	for i in 130:
		sm.append_array(m.update(0.1, sctx))
	ok(m.gpa() >= 2.5 and m.st.senator, "senator at GPA %.2f" % m.gpa())
	# Next-class reminder.
	var nctx := {"h": 9.85, "dow": 3, "date": "2026-12-23", "room": "", "building": "", "library": false, "x": null, "z": null, "playing": true}
	var nm: Array = m.update(0.1, nctx)
	ok(nm.any(func(s): return s.begins_with("Next: TST 100")), "next-class reminder 10 min before")
	# Old saves: csu.school.v2 written by the three.js game (numbers as JS writes them).
	var old := '{"type":"undergrad","subject":"PSY","items":[{"code":"PSY 101","title":"General Psychology","days":[1,3,5],"start":9.166666666666666,"end":10,"room":"BH 405","building":"Berkman Hall"}],"done":{"2026-11-30|1|PSY 101":1},"attended":3,"late":1,"sga":0,"rec":{"PSY 101":{"on":2,"late":1,"miss":0,"hwDue":1,"hwDone":1,"hwMiss":0}},"senator":false}'
	var m2 := Model.new()
	m2.load_courses(d)
	ok(m2.from_json(old), "old v2 save loads")
	ok(m2.st.items[0].days == [1, 3, 5] and m2.st.attended == 3 and m2.hw_due() == 1, "old save fields")
	var gp = m2.grade_of("PSY 101")
	ok(gp != null and gp.pct == 94, "old save grade (2 on, 1 late, 1/1 hw: 0.6*2.7/3+0.4 = 94 %%): %s" % str(gp))
	ok(m2.from_json(m2.to_json()) and m2.st.rec["PSY 101"].on == 2, "round trip")
	ok(not m2.from_json("not json") and not m2.from_json(""), "bad save ignored")
	# ---- College time (overnight build) ----
	var E := 1796360400.0
	var cx := Model.college_ctx(E + 9.0 * 86400.0 / 168.0 + 10.0 * 86400.0 / 7.0)   # 10 college days and 9 college hours after the epoch
	ok(cx.date == "S1W2" and cx.dow == 4 and absf(cx.h - 9.0) < 1e-6, "college clock: epoch + 10 college days + 9 h = week 2, Thu 9:00 (%s)" % str(cx))
	var cy := Model.college_ctx(E + 15.0 * 86400.0)
	ok(cy.sem == 2 and cy.week == 1 and cy.dow == 1, "15 real days later: semester 2, week 1, Monday")
	# Outbox: attending queues school.attend, the library queues school.homework, a missed class queues missed.
	m.reset_state()
	m.st.type = "undergrad"
	m.st.subject = "TST"
	m.st.items = [{"code": "TST 100", "title": "Test", "days": [3], "start": 10.0, "end": 11.0, "room": "BH 405", "building": "Berkman Hall"}]
	m.outbox.clear()
	var c2 := {"h": 10.0, "dow": 3, "date": "S1W2", "room": "BH 405", "building": "Berkman Hall", "library": false, "x": null, "z": null, "playing": true}
	for i in 130:
		m.update(0.1, c2)
	ok(m.outbox.size() == 1 and m.outbox[0][0] == "school.attend" and m.outbox[0][1].code == "TST 100", "attendance queued for the server: %s" % str(m.outbox))
	c2.library = true
	c2.room = ""
	c2.h = 12.0
	for i in 105:
		m.update(0.1, c2)
	ok(m.outbox.size() == 2 and m.outbox[1][0] == "school.homework", "homework queued")
	c2.library = false
	c2.date = "S1W3"
	c2.h = 10.5
	m.update(0.1, c2)
	c2.h = 11.01
	m.update(0.1, c2)
	ok(m.outbox.size() == 3 and m.outbox[2][1].get("missed", false) == true, "missed class queued as missed")
	# Exams count: an A in attendance and homework with a 50 % midterm is (15 + 10 + 12.5) / 50 = 75 %.
	m.st.rec["TST 100"] = {"on": 3, "late": 0, "miss": 0, "hwDue": 0, "hwDone": 3, "hwMiss": 0, "ex": {"mid": 50}}
	var gx = m.grade_of("TST 100")
	ok(gx.pct == 75 and gx.letter == "C", "midterm weighs in: 75 %% C (%s)" % str(gx))
	# Passed courses are not picked again; the timetable fills from other subjects when the subject runs out.
	var first: Array = m.build_timetable("undergrad", "PSY")
	var ex := {}
	for x in first:
		ex[x.code] = true
	var second: Array = m.build_timetable("undergrad", "PSY", ex)
	ok(second.size() >= 3 and not second.any(func(x): return ex.has(x.code)), "next semester skips passed courses (%d new)" % second.size())
	var all_psy := {}
	for x in m.sections:
		if x.subj == "PSY" or x.code == "ENG 101" or x.code == "MTH 181":
			all_psy[x.code] = true
	var third: Array = m.build_timetable("undergrad", "PSY", all_psy)
	ok(third.size() >= 4, "subject used up: filled from other subjects (%d)" % third.size())
	print("SCHOOL TEST %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
