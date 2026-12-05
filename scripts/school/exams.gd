extends RefCounted
## Exams (overnight build, 4 Dec 2026): quizzes, a midterm and a final for every course, multiple choice, built
## from templates (no AI): the course's real code, title, subject and level from data/exams/courses.json plus the
## subject family's facts in data/exams/bank.json. Deterministic: the same course, exam and semester always give
## the same questions, choices and key, here and in relay/src/rules/school.js (same hash, same PRNG, same order;
## tools/test/school_exam_test.gd checks both against tests/econ/school_exam_fixture.json).
##   const Exams := preload("res://scripts/school/exams.gd")
##   Exams.make(data.exams, "CHM 151", "q3", 1) -> {id, kind, title, q: [{s, c: [4]}], key: [int]}
##   Exams.make(data.exams, "CHM 151", "q3", 1, salt): online, with the relay's secret (the client never has it; it
##   gets the paper without the key from school.paper, see scripts/econ/school_rules.gd)
## data.exams = {bank: data/exams/bank.json, courses: data/exams/courses.json} (as scripts/econ/econ.gd loads them).
##
## Schedule (game rule, college time): quizzes in weeks 3, 6, 10 and 13; the midterm in week 8; the final in week 15.
## Each can be taken once, any day of its week; quiz 5 questions, midterm 10, final 15 (bank.json "n").

const M32 := 0xFFFFFFFF
const ORDER := ["q3", "q6", "mid", "q10", "q13", "fin"]
const WEEK := {"q3": 3, "q6": 6, "mid": 8, "q10": 10, "q13": 13, "fin": 15}
const NAME := {"q3": "Quiz 1", "q6": "Quiz 2", "mid": "Midterm", "q10": "Quiz 3", "q13": "Quiz 4", "fin": "Final exam"}
const LIMIT_S := {"quiz": 600, "mid": 1200, "fin": 1800}     # real seconds from opening to handing in

static var _idx_src = null
static var _idx := {}


static func kind_of(exam: String) -> String:
	return "quiz" if exam.begins_with("q") else exam


## FNV-1a, 32 bit, over the UTF-8 bytes.
static func hash32(s: String) -> int:
	var h := 2166136261
	for b in s.to_utf8_buffer():
		h = h ^ b
		h = (h * 16777619) & M32
	return h


## xorshift32 state in a one-element array.
static func _next(r: Array) -> int:
	var x: int = r[0]
	x = x ^ ((x << 13) & M32)
	x = x ^ (x >> 17)
	x = x ^ ((x << 5) & M32)
	r[0] = x
	return x


static func _int(r: Array, n: int) -> int:
	return _next(r) % n


static func _rng(seed: String) -> Array:
	var h := hash32(seed)
	return [h if h != 0 else 0x9E3779B9]


## k distinct picks from pool (partial Fisher-Yates on a copy).
static func _pick(r: Array, pool: Array, k: int) -> Array:
	var a := pool.duplicate()
	var out := []
	for i in mini(k, a.size()):
		var j := i + _int(r, a.size() - i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t
		out.append(a[i])
	return out


static func _shuffle(r: Array, a: Array) -> void:
	var i := a.size() - 1
	while i > 0:
		var j := _int(r, i + 1)
		var t = a[i]
		a[i] = a[j]
		a[j] = t
		i -= 1


## Indexes built once per data: family of each subject, titles by subject, sorted subject codes.
static func _index(ex: Dictionary) -> Dictionary:
	if _idx_src != null and is_same(_idx_src, ex):
		return _idx
	var bank: Dictionary = ex.get("bank", {})
	var courses: Dictionary = ex.get("courses", {})
	var fam_of := {}
	for f in bank.get("fam", {}):
		for s in String(bank.fam[f][0]).split(" ", false):
			fam_of[s] = f
	var titles := {}             # subject -> [distinct titles in file order]
	var all_titles := []
	var seen := {}
	var c: Dictionary = courses.get("c", {})
	for code in c:
		var t: String = c[code][0]
		var s: String = c[code][1]
		if not titles.has(s):
			titles[s] = []
		if not t in titles[s]:
			titles[s].append(t)
		if not seen.has(t):
			seen[t] = true
			all_titles.append(t)
	var subj_codes: Array = courses.get("subj", {}).keys()
	subj_codes.sort()
	_idx = {"fam_of": fam_of, "titles": titles, "all_titles": all_titles, "subj_codes": subj_codes}
	_idx_src = ex
	return _idx


static func level_index(num: int) -> int:
	return 0 if num < 300 else (1 if num < 500 else (2 if num < 700 else 3))


## One exam. Empty dictionary when the course is unknown.
## salt: a server-only secret (the relay's EXAM_SECRET) mixed into the seed online; "" (offline, tests, a relay
## without the secret) gives the public paper.
static func make(ex: Dictionary, code: String, exam: String, sem: int, salt: String = "") -> Dictionary:
	var bank: Dictionary = ex.get("bank", {})
	var courses: Dictionary = ex.get("courses", {})
	var c: Dictionary = courses.get("c", {})
	if not c.has(code) or not WEEK.has(exam):
		return {}
	var I := _index(ex)
	var row: Array = c[code]
	var title: String = row[0]
	var subj: String = row[1]
	var num: int = int(row[2])
	var sname: String = courses.get("subj", {}).get(subj, subj)
	var fam: String = I.fam_of.get(subj, "hum")
	var facts: Array = bank.fam[fam][1]
	var gen: Array = bank.get("gen", [])
	var cand := [["T", 0], ["S", 0], ["L", 0]]
	for i in facts.size():
		cand.append(["F", i])
		cand.append(["D", i])
	for i in gen.size():
		cand.append(["G", i])
	var r := _rng(("%s|%s|%d" % [code, exam, sem]) + (("|" + salt) if salt != "" else ""))
	_shuffle(r, cand)
	var n: int = int(bank.n[kind_of(exam)])
	var qs := []
	var key := []
	for k in mini(n, cand.size()):
		var t: String = cand[k][0]
		var i: int = cand[k][1]
		var stem := ""
		var right := ""
		var pool := []
		if t == "T":
			stem = "In CSU's Fall 2026 timetable, what is the title of %s?" % code
			right = title
			for x in I.titles.get(subj, []):
				if x != right:
					pool.append(x)
			if pool.size() < 3:
				for x in I.all_titles:
					if x != right and not x in pool:
						pool.append(x)
					if pool.size() >= 12:
						break
		elif t == "S":
			stem = "\"%s\" (%s) is taught in which subject?" % [title, code]
			right = sname
			for s in I.subj_codes:
				var nm: String = courses.subj[s]
				if nm != right:
					pool.append(nm)
		elif t == "L":
			stem = "Going by its number, what level of course is %s?" % code
			right = bank.levels[level_index(num)]
			for x in bank.levels:
				if x != right:
					pool.append(x)
		elif t == "F":
			stem = "In %s, what does \"%s\" mean?" % [sname, facts[i][0]]
			right = facts[i][1]
			for j in facts.size():
				if j != i:
					pool.append(facts[j][1])
		elif t == "D":
			stem = "In %s, which term means: %s?" % [sname, facts[i][1]]
			right = facts[i][0]
			for j in facts.size():
				if j != i:
					pool.append(facts[j][0])
		else:
			stem = "At a university, what is a \"%s\"?" % gen[i][0]
			right = gen[i][1]
			for j in gen.size():
				if j != i:
					pool.append(gen[j][1])
		var base := [right]
		base.append_array(_pick(r, pool, 3))
		var perm := []
		for j in base.size():
			perm.append(j)
		_shuffle(r, perm)
		var choices := []
		var at := 0
		for j in perm.size():
			choices.append(base[perm[j]])
			if perm[j] == 0:
				at = j
		qs.append({"s": stem, "c": choices})
		key.append(at)
	return {"id": "%s|%s|%d" % [code, exam, sem], "kind": kind_of(exam), "title": "%s · %s %s" % [NAME[exam], code, title], "q": qs, "key": key}


## Percent right (0..100, rounded) for answers (ints, one per question; anything else counts wrong).
static func score(e: Dictionary, answers: Array) -> int:
	var key: Array = e.get("key", [])
	if key.is_empty():
		return 0
	var right := 0
	for i in key.size():
		if i < answers.size() and (answers[i] is int or answers[i] is float) and int(answers[i]) == int(key[i]) and float(answers[i]) == float(int(answers[i])):
			right += 1
	return int(round(100.0 * right / key.size()))


## The exams of a week (college week of the semester) in ORDER: ["q3"] in week 3, ["fin"] in week 15, else [].
static func in_week(week: int) -> Array:
	var out := []
	for e in ORDER:
		if WEEK[e] == week:
			out.append(e)
	return out
