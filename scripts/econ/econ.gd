extends RefCounted
## The offline / single-player economy runner (overnight build, 4 Dec 2026; docs/overnight/contract.md "Economy:
## one set of rules, two runners"). The same pure rules the relay runs in JS, in GDScript:
##   scripts/econ/<domain>_rules.gd   static func apply(world, pid, action, params, now, data) -> Dictionary
## for the actions "<domain>.*" (housing, jobs, school; written by those parts). This file only dispatches by the
## action's prefix, keeps a failed action from changing anything (the rules get a deep copy), and normalises the
## answer to {ok, error, world, events}. A domain whose file does not exist yet answers like the relay's stubs:
## "<domain>.tick" ok and unchanged, anything else "not available yet"; an unknown prefix "unknown action".
##
## data (the static data the rules read), the same keys in the relay (docs/overnight/net.md):
##   {college: data/college.json, housing: data/housing.json, jobs: data/jobs.json,
##    exams: {<path below data/exams without .json>: its JSON, ...}}       (missing files are {}; as relay/tools/gen.mjs)
## Also "core.state" (read-only, as relay/src/rules/core.js).
##   const Econ := preload("res://scripts/econ/econ.gd")

const DOMAINS := ["housing", "jobs", "school"]
const LEDGER_MAX := 50

static var _rules := {}          # domain -> Script (or null when the file is not there)
static var _broken := {}         # domain -> true when the file is there but does not compile


static func rules_for(domain: String) -> Script:
	if domain == "food": # codex/food: offline catalog purchases use the same transactional runner.
		return preload("res://scripts/food/rules.gd")
	if not _rules.has(domain):
		var path := "res://scripts/econ/%s_rules.gd" % domain
		var scr: Script = null
		if domain.is_valid_identifier() and ResourceLoader.exists(path):
			scr = load(path)
			if scr == null or not scr.can_instantiate():      # a parse error: treated as not there yet
				push_error("econ: %s does not compile; its actions answer 'not available yet'" % path)
				_broken[domain] = true
				scr = null
		_rules[domain] = scr
	return _rules[domain]


## True when scripts/econ/<domain>_rules.gd exists but does not compile.
static func broken(domain: String) -> bool:
	rules_for(domain)
	return _broken.has(domain)


## Domains whose rules exist in this build.
static func domains() -> Array:
	var out := []
	for d in DOMAINS:
		if rules_for(d) != null:
			out.append(d)
	return out


## Run one action. world is not changed; the answer's world is the new one (the same as world when ok is false).
static func apply(world: Dictionary, pid: String, action: String, params: Dictionary, now: int, data: Dictionary) -> Dictionary:
	var dot := action.find(".")
	var domain := action.substr(0, dot) if dot > 0 else ""
	if domain == "core":                # relay/src/rules/core.js, the same answers
		if not world.get("players", {}).has(pid):
			return {"ok": false, "error": "no such player", "world": world, "events": []}
		if action == "core.state":
			return {"ok": true, "error": "", "world": world, "events": []}
		return {"ok": false, "error": "unknown action", "world": world, "events": []}
	var scr := rules_for(domain) if domain != "" else null
	if scr == null or not scr.has_method("apply"):
		if domain in DOMAINS:           # not written yet: as relay/src/rules/stubs/<domain>.js
			if action == domain + ".tick":
				return {"ok": true, "error": "", "world": world, "events": []}
			return {"ok": false, "error": "not available yet", "world": world, "events": []}
		return {"ok": false, "error": "unknown action", "world": world, "events": []}
	var w := world.duplicate(true)
	for k in ["players", "units", "groups"]:
		if not (w.get(k) is Dictionary):
			w[k] = {}
	var r = scr.apply(w, pid, action, params.duplicate(true), now, data)
	if not (r is Dictionary):
		return {"ok": false, "error": "rules gave no answer", "world": world, "events": []}
	var ok := bool(r.get("ok", false))
	var ev = r.get("events", [])
	var nw = r.get("world", w)
	return {"ok": ok, "error": str(r.get("error", "")),
		"world": nw if (ok and nw is Dictionary) else world, "events": ev if ev is Array else []}


## A new player as the contract describes it: start money from data/college.json, origin not chosen yet.
static func new_player(pid: String, name: String, now: int, data: Dictionary) -> Dictionary:
	var college: Dictionary = data.get("college", {})
	return {"id": pid, "name": name, "origin": "", "money": int(college.get("start_money_cents", 500000)),
		"created": now, "lease": "", "housing": {}, "jobs": {}, "school": {}, "ledger": []}


## The state a client sees: the player's dictionary plus the units and groups they belong to.
static func state_for(world: Dictionary, pid: String) -> Dictionary:
	var pl = world.get("players", {}).get(pid, null)
	if not (pl is Dictionary):
		return {}
	var st: Dictionary = pl.duplicate(true)
	var units := {}
	var groups := {}
	var lease := str(pl.get("lease", ""))
	for uid in world.get("units", {}):
		var u = world.units[uid]
		if uid == lease or _has_member(u, pid):
			units[uid] = u.duplicate(true) if u is Dictionary else u
	for gid in world.get("groups", {}):
		var g = world.groups[gid]
		if _has_member(g, pid):
			groups[gid] = g.duplicate(true) if g is Dictionary else g
	st["units"] = units
	st["groups"] = groups
	return st


static func _has_member(row, pid: String) -> bool:
	if not (row is Dictionary):
		return false
	for k in ["members", "occupants", "tenants"]:
		var m = row.get(k, null)
		if m is Array and pid in m:
			return true
		if m is Dictionary and m.has(pid):
			return true
	return false


## The static data the rules read (res://data/...). exams: every data/exams/*.json by file name.
static func load_data() -> Dictionary:
	var d := {"college": _json("res://data/college.json"), "housing": _json("res://data/housing.json"),
		"jobs": _json("res://data/jobs.json"), "exams": {}}
	_walk_exams("res://data/exams", "", d.exams)
	return d


## Like relay/tools/gen.mjs: every .json under data/exams, keyed by its path below it without .json ("sub/file").
static func _walk_exams(dir: String, rel: String, out: Dictionary) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".json"):
			out[rel + f.get_basename()] = _json(dir + "/" + f)
	for sub in DirAccess.get_directories_at(dir):
		_walk_exams(dir + "/" + sub, rel + sub + "/", out)


static func _json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return {}
	var j := JSON.new()
	return j.data if j.parse(FileAccess.get_file_as_string(path)) == OK and j.data != null else {}
