extends SceneTree
## Economy parity replay (review 4 Dec 2026): replays every step of a trace written by tools/test/econ_parity.mjs
## (the server's JS rules) through the GDScript rules (scripts/econ/econ.gd) and compares ok, error, the whole world
## after the step and the events. Each step starts from the JS world before it, so one difference does not cascade.
## The world goes in as JSON gives it (numbers as floats, like the offline save after a reload); integral numbers in
## params become ints (offline params are native GDScript values).
##   node tools/test/econ_parity.mjs 120 60 1 /tmp/t.json
##   godot --headless --path . --script res://tools/test/econ_parity.gd -- --trace=/tmp/t.json
## Without --trace it reads $TMPDIR/econ_parity.json, where econ_parity.mjs writes by default (tools/test/all.sh).
## Prints the first differences per action (at most 3 each) and "ECON PARITY: N steps, M differ"; exit 1 when M > 0.

const Econ := preload("res://scripts/econ/econ.gd")


func _init() -> void:
	var tmp := OS.get_environment("TMPDIR") if OS.get_environment("TMPDIR") != "" else "/tmp"
	var trace := tmp.path_join("econ_parity.json")       # where econ_parity.mjs writes by default (os.tmpdir())
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--trace="):
			trace = a.substr(8)
	var j := JSON.new()
	if trace == "" or j.parse(FileAccess.get_file_as_string(trace)) != OK:
		print("ECON PARITY: no trace (--trace=<file from tools/test/econ_parity.mjs>)")
		quit(1)
		return
	var data := Econ.load_data()
	var steps := 0
	var bad := 0
	var shown := {}
	var by_action := {}
	for sc in j.data.scenarios:
		var d := data
		if str(sc.get("secret", "")) != "":           # the relay's EXAM_SECRET, as the JS side ran it
			d = data.duplicate()
			d["exam_secret"] = str(sc.secret)
		for st in sc.steps:
			steps += 1
			var r := Econ.apply(st.w, str(st.pid), str(st.a), _ints(st.p), int(st.now), d)
			var why := []
			if r.ok != bool(st.ok):
				why.append("ok %s (error '%s'), JS %s (error '%s')" % [r.ok, r.error, st.ok, st.error])
			elif r.error != str(st.error):
				why.append("error '%s', JS '%s'" % [r.error, st.error])
			else:
				_diff(r.world, st.after, "world", why)
				_diff(_texts(r.events), _texts(st.events), "events", why)
			if why.is_empty():
				continue
			bad += 1
			var key := str(st.a)
			by_action[key] = int(by_action.get(key, 0)) + 1
			if int(shown.get(key, 0)) < 3:
				shown[key] = int(shown.get(key, 0)) + 1
				print("DIFF %s by %s at %d params %s:\n    %s" % [key, st.pid, int(st.now), JSON.stringify(st.p).left(300), "\n    ".join(why.slice(0, 6))])
	print("differences by action: %s" % JSON.stringify(by_action))
	print("ECON PARITY: %d steps, %d differ, RESULT: %s" % [steps, bad, "OK" if bad == 0 else "FAILED"])
	quit(1 if bad > 0 else 0)


static func _ints(v) -> Variant:
	if v is float and v == floorf(v) and absf(v) < 9.0e15:
		return int(v)
	if v is Dictionary:
		var o := {}
		for k in v:
			o[k] = _ints(v[k])
		return o
	if v is Array:
		var a := []
		for x in v:
			a.append(_ints(x))
		return a
	return v


static func _texts(evs) -> Array:
	var out := []
	for e in evs:
		out.append("%s|%s|%s" % [e.get("to", ""), e.get("kind", ""), e.get("text", "")] if e is Dictionary else str(e))
	return out


## Differences between a (GDScript) and b (JS) as JSON values; numbers by value.
static func _diff(a, b, path: String, out: Array) -> void:
	if out.size() > 8:
		return
	var na := a is int or a is float
	var nb := b is int or b is float
	if na or nb:
		if not (na and nb and absf(float(a) - float(b)) < 1e-6):
			out.append("%s: GD %s, JS %s" % [path, JSON.stringify(a), JSON.stringify(b)])
		return
	if a is Dictionary and b is Dictionary:
		for k in a:
			if not b.has(k):
				out.append("%s.%s: GD %s, JS missing" % [path, k, JSON.stringify(a[k]).left(120)])
			else:
				_diff(a[k], b[k], "%s.%s" % [path, k], out)
		for k in b:
			if not a.has(k):
				out.append("%s.%s: GD missing, JS %s" % [path, k, JSON.stringify(b[k]).left(120)])
		return
	if a is Array and b is Array:
		if a.size() != b.size():
			out.append("%s: GD %d items %s, JS %d items %s" % [path, a.size(), JSON.stringify(a).left(200), b.size(), JSON.stringify(b).left(200)])
			return
		for i in a.size():
			_diff(a[i], b[i], "%s[%d]" % [path, i], out)
		return
	if str(a) != str(b) or typeof(a) != typeof(b) and not (a is StringName or b is StringName):
		out.append("%s: GD %s, JS %s" % [path, JSON.stringify(a).left(200), JSON.stringify(b).left(200)])
