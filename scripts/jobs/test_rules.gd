extends SceneTree
## Quick runner for tests/econ/jobs_cases.json against scripts/econ/jobs_rules.gd (jobs agent; the shared runner is
## tests/test_econ_rules.gd). Also runs every case through scripts/econ/econ.gd when it is there (the offline path).
##   gtimeout 600 godot --headless --path . --script res://scripts/jobs/test_rules.gd
const Rules := preload("res://scripts/econ/jobs_rules.gd")


func _init() -> void:
	var data := {"college": _json("res://data/college.json"), "jobs": _json("res://data/jobs.json"), "housing": {}, "exams": {}}
	var cases: Array = _json("res://tests/econ/jobs_cases.json")
	var econ = load("res://scripts/econ/econ.gd") if ResourceLoader.exists("res://scripts/econ/econ.gd") else null
	var passed := 0
	var failed := 0
	for c in cases:
		var w: Dictionary = c.world.duplicate(true)
		var r: Dictionary = Rules.apply(w, c.pid, c.action, c.params, int(c.now), data)
		var bad := _check(c, r)
		if econ:      # the same case through the offline dispatcher (deep copy, failed actions change nothing)
			var r2: Dictionary = econ.apply(c.world, c.pid, c.action, c.params, int(c.now), data)
			for b in _check(c, r2):
				bad.append("econ.gd: " + b)
		if bad.is_empty():
			passed += 1
		else:
			failed += 1
			print("FAIL ", c.name, ": ", "; ".join(bad))
	print("jobs rules (GDScript): %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _check(c: Dictionary, r: Dictionary) -> Array:
	var bad := []
	if bool(r.ok) != bool(c.expect.ok):
		bad.append("ok %s (%s)" % [r.ok, r.error])
	if c.expect.has("error") and str(r.error) != str(c.expect.error):
		bad.append("error \"%s\"" % r.error)
	for pid in c.expect.get("money", {}):
		var m = r.world.players[pid].money
		if not _eq(m, c.expect.money[pid]):
			bad.append("money %s != %s" % [m, c.expect.money[pid]])
	for path in c.expect.get("paths", {}):
		var x = r.world
		for k in String(path).split("."):
			x = x.get(k) if x is Dictionary else null
		if not _eq(x, c.expect.paths[path]):
			bad.append("%s = %s != %s" % [path, JSON.stringify(x), JSON.stringify(c.expect.paths[path])])
	return bad


static func _eq(a, b) -> bool:
	if (a is int or a is float) and (b is int or b is float):
		return float(a) == float(b)
	if a is Array and b is Array:
		if a.size() != b.size():
			return false
		for i in a.size():
			if not _eq(a[i], b[i]):
				return false
		return true
	if a is Dictionary and b is Dictionary:
		if a.size() != b.size():
			return false
		for k in a:
			if not b.has(k) or not _eq(a[k], b[k]):
				return false
		return true
	return typeof(a) == typeof(b) and a == b


static func _json(p: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(p))
