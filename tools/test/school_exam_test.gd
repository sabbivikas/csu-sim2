extends SceneTree
## Exam generation (scripts/school/exams.gd): deterministic, well formed, and the same as the relay's JS
## (relay/src/rules/school.js makeExam; tools/test/school_rules_test.mjs checks the same fixture).
##   gtimeout 600 godot --headless --path . --script res://tools/test/school_exam_test.gd [-- --write]
## --write regenerates tools/test/school_exam_fixture.json (only after a deliberate change to the bank or generator).

const Exams := preload("res://scripts/school/exams.gd")
const Econ := preload("res://scripts/econ/econ.gd")
const FIXTURE := "res://tools/test/school_exam_fixture.json"
const SAMPLE := ["ACT 221", "CHM 151", "ENG 101", "MTH 181", "PSY 101", "CIS 151", "BIO 200", "PHY 243", "NUR 300",
	"ART 101", "SPN 101", "MCE 350", "UST 300", "ECE 300", "ECN 201", "HIS 111", "AF 101", "DPT 701", "CIS 606", "MTH 581"]
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL ", what)


static func sig(e: Dictionary) -> int:
	var parts := PackedStringArray()
	for q in e.q:
		parts.append(q.s)
		parts.append("|".join(PackedStringArray(q.c)))
	return Exams.hash32("\n".join(parts))


func _init() -> void:
	var data := Econ.load_data()
	var ex: Dictionary = data.exams
	ok(ex.has("bank") and ex.has("courses"), "data/exams loaded (bank, courses)")
	ok(Exams.hash32("") == 2166136261 and Exams.hash32("a") == 0xe40c292c, "FNV-1a 32 reference values")
	var codes: Array = []
	for code in SAMPLE:
		if ex.courses.c.has(code):
			codes.append(code)
	ok(codes.size() >= 12, "sample courses present (%d of %d)" % [codes.size(), SAMPLE.size()])
	# Every course, every exam, two semesters: well formed. Time it.
	var t0 := Time.get_ticks_usec()
	var n := 0
	var bad := 0
	for code in ex.courses.c:
		for exam in Exams.ORDER:
			var e := Exams.make(ex, code, exam, 1)
			n += 1
			var want: int = int(ex.bank.n[Exams.kind_of(exam)])
			if e.q.size() != want or e.key.size() != want:
				bad += 1
				continue
			for i in e.q.size():
				var cs: Array = e.q[i].c
				var uniq := {}
				for x in cs:
					uniq[x] = true
				if cs.size() != 4 or uniq.size() != 4 or int(e.key[i]) < 0 or int(e.key[i]) > 3:
					bad += 1
					break
	var us := Time.get_ticks_usec() - t0
	ok(bad == 0, "%d exams (every course x 6) well formed: 4 distinct choices, key 0..3, right length (%d bad)" % [n, bad])
	print("generated %d exams in %d ms (%.2f ms each)" % [n, us / 1000, us / 1000.0 / n])
	# Determinism: same inputs, same exam; other semester or exam, another one.
	var a := Exams.make(ex, "CHM 151", "mid", 1)
	var b := Exams.make(ex, "CHM 151", "mid", 1)
	ok(JSON.stringify(a) == JSON.stringify(b), "same course, exam, semester: identical")
	ok(sig(a) != sig(Exams.make(ex, "CHM 151", "mid", 2)), "another semester: another exam")
	ok(sig(a) != sig(Exams.make(ex, "CHM 151", "fin", 1)), "another exam: other questions")
	# The key is right: answering with the key scores 100, one wrong 90 (10 questions), nothing 0.
	ok(Exams.score(a, a.key) == 100, "key scores 100")
	var one: Array = a.key.duplicate()
	one[0] = (int(one[0]) + 1) % 4
	ok(Exams.score(a, one) == 90, "one wrong of 10: 90")
	ok(Exams.score(a, []) == 0 and Exams.score(a, ["x"]) == 0, "no answers or junk: 0")
	# The right choice really is right: the title question's key is the real title.
	var found := false
	for code in codes:
		for exam in Exams.ORDER:
			var e := Exams.make(ex, code, exam, 1)
			for i in e.q.size():
				if String(e.q[i].s).begins_with("In CSU's Fall 2026 timetable"):
					found = true
					ok(e.q[i].c[int(e.key[i])] == ex.courses.c[code][0], "%s title question keyed to the real title" % code)
	ok(found, "title questions appear in the sample")
	print("sample: ", a.title, "\n  Q1 ", a.q[0].s, "\n  ", a.q[0].c, " key ", a.key[0])
	# The fixture shared with the JS generator.
	var rows := []
	for code in codes:
		for exam in Exams.ORDER:
			for sem in [1, 7]:
				var e := Exams.make(ex, code, exam, sem)
				rows.append([code, exam, sem, e.key, sig(e)])
	if "--write" in OS.get_cmdline_user_args():
		var f := FileAccess.open(FIXTURE, FileAccess.WRITE)
		f.store_string(JSON.stringify({"_note": "Exam fixture: [code, exam, semester, key, FNV-1a of stems and choices]. Written by tools/test/school_exam_test.gd --write; checked by it and tools/test/school_rules_test.mjs.", "rows": rows}))
		f.close()
		print("fixture written: %d rows" % rows.size())
	var fx = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE)) if FileAccess.file_exists(FIXTURE) else null
	ok(fx is Dictionary, "fixture present")
	if fx is Dictionary:
		var same := 0
		for i in fx.rows.size():
			var r: Array = fx.rows[i]
			var e := Exams.make(ex, r[0], r[1], int(r[2]))
			var k := []
			for x in e.key:
				k.append(float(x))
			if JSON.stringify(k) == JSON.stringify(r[3]) and sig(e) == int(r[4]):
				same += 1
		ok(same == fx.rows.size(), "fixture matches: %d of %d" % [same, fx.rows.size()])
	print("SCHOOL EXAM TEST %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
