extends SceneTree
## Runs every tests/econ/*_cases.json action case (docs/overnight/contract.md, "Shared test vectors") against the
## GDScript rules through scripts/econ/econ.gd, the same cases relay/test/rules.test.mjs runs against the JS rules.
##   gtimeout 600 godot --headless --path . --script res://tests/test_econ_rules.gd
## Case: {name, world, pid, action, params, now, data?, expect: {ok, error?, money?: {pid: cents},
##        paths?: {"players.p1.housing.status": value, ...}}}
## data: Econ.load_data() (the real data files), with a case's own "data" keys laid over it.
## Entries without "action" (e.g. college_cases.json, the college clock's vectors) are not action cases: skipped.
## Prints PASS/FAIL per case and a final count; exit code 1 on any failure.

const Econ := preload("res://scripts/econ/econ.gd")

var passed := 0
var failed := 0
var skipped := 0


func _init() -> void:
	var data := Econ.load_data()
	_self_checks(data)
	var files := []
	for f in DirAccess.get_files_at("res://tests/econ"):
		if f.ends_with("_cases.json"):
			files.append(f)
	files.sort()
	for f in files:
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string("res://tests/econ/" + f)) != OK or not (j.data is Array):
			_fail("%s: not a JSON array (%s)" % [f, j.get_error_message()])
			continue
		var n := 0
		for c in j.data:
			if not (c is Dictionary) or not c.has("action"):
				skipped += 1
				continue
			n += 1
			_run_case(f, c, data)
		print("-- %s: %d action cases" % [f, n])
	for d in Econ.DOMAINS:
		if Econ.broken(d):
			_fail("scripts/econ/%s_rules.gd does not compile (parse error above)" % d)
	print("econ rules: %d passed, %d failed, %d skipped (not action cases); domains with rules: %s" % [passed, failed,
		skipped, ", ".join(Econ.domains())])
	quit(1 if failed > 0 else 0)


func _run_case(file: String, c: Dictionary, base: Dictionary) -> void:
	var name := "%s: %s" % [file.get_basename(), str(c.get("name", "?"))]
	var data := base
	if c.get("data") is Dictionary:
		data = base.duplicate()
		for k in c.data:
			data[k] = c.data[k]
	var world = c.get("world", {})
	var params = c.get("params", {})
	var r := Econ.apply(world if world is Dictionary else {}, str(c.get("pid", "")), str(c.action),
		params if params is Dictionary else {}, int(c.get("now", 0)), data)
	var ex: Dictionary = c.get("expect", {})
	var why := []
	if ex.has("ok") and bool(ex.ok) != r.ok:
		why.append("ok %s, expected %s (error '%s')" % [r.ok, ex.ok, r.error])
	if ex.has("error") and str(ex.error) != r.error:
		why.append("error '%s', expected '%s'" % [r.error, ex.error])
	var w: Dictionary = r.world
	if ex.get("money") is Dictionary:
		for pid in ex.money:
			var got = _path(w, ["players", pid, "money"])
			if not _same(got, ex.money[pid]):
				why.append("money[%s] %s, expected %s" % [pid, got, ex.money[pid]])
	if ex.get("paths") is Dictionary:
		for p in ex.paths:
			var got = _path(w, String(p).split("."))
			if not _same(got, ex.paths[p]):
				why.append("%s = %s, expected %s" % [p, JSON.stringify(got), JSON.stringify(ex.paths[p])])
	if why.is_empty():
		passed += 1
		print("PASS " + name)
	else:
		_fail(name + ": " + "; ".join(why))


func _fail(text: String) -> void:
	failed += 1
	print("FAIL " + text)


## A value at a dotted path: dictionaries by key, arrays by index. null when it is not there.
static func _path(v, keys) -> Variant:
	for k in keys:
		if v is Dictionary:
			if not v.has(k):
				return null
			v = v[k]
		elif v is Array and String(k).is_valid_int() and int(k) >= 0 and int(k) < v.size():
			v = v[int(k)]
		else:
			return null
	return v


## Equal as JSON values: numbers by value (JSON gives floats, rules may give ints), containers deeply.
static func _same(a, b) -> bool:
	var na := a is int or a is float
	var nb := b is int or b is float
	if na or nb:
		return na and nb and absf(float(a) - float(b)) < 1e-6
	if a is Dictionary and b is Dictionary:
		if a.size() != b.size():
			return false
		for k in a:
			if not b.has(k) or not _same(a[k], b[k]):
				return false
		return true
	if a is Array and b is Array:
		if a.size() != b.size():
			return false
		for i in a.size():
			if not _same(a[i], b[i]):
				return false
		return true
	if a is StringName or b is StringName:
		return str(a) == str(b)
	return typeof(a) == typeof(b) and a == b


## The runner's own behaviour, whatever rules exist.
func _self_checks(data: Dictionary) -> void:
	var w := {"players": {"p1": Econ.new_player("p1", "A", 1796360400, data)}}
	var r := Econ.apply(w, "p1", "nosuch.thing", {}, 1796360400, data)
	_check("runner: unknown domain fails", not r.ok and r.error == "unknown action" and r.world == w)
	r = Econ.apply(w, "p1", "noprefix", {}, 1796360400, data)
	_check("runner: action without a prefix fails", not r.ok)
	_check("runner: new player has start money", int(w.players.p1.money) == int(data.college.get("start_money_cents", 200000)))
	_check("runner: new player origin empty", w.players.p1.origin == "" and w.players.p1.lease == "")
	var st := Econ.state_for({"players": w.players, "units": {"u1": {"occupants": ["p1"]}, "u2": {}},
		"groups": {"g1": {"members": ["p1"]}, "g2": {"members": ["p2"]}}}, "p1")
	_check("runner: state has own units and groups", st.units.has("u1") and not st.units.has("u2") and st.groups.has("g1") and not st.groups.has("g2"))
	_check("runner: path lookup", _path({"a": {"b": [5, {"c": 7}]}}, ["a", "b", "1", "c"]) == 7)
	_check("runner: same numbers int/float", _same(200000, 200000.0) and not _same(1, "1"))


func _check(name: String, cond: bool) -> void:
	if cond:
		passed += 1
		print("PASS " + name)
	else:
		_fail(name)
