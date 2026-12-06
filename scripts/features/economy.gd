extends Node
## The economy client (overnight build, 4 Dec 2026; docs/overnight/contract.md "Client side"), main.features.economy.
## Domain parts (housing, jobs, school) only call request() and read me(); they never write money.
##
##   request(action: String, params: Dictionary) -> void    e.g. request("housing.sign", {"unit": "fenn-1204"})
##   signal result(action, ok, error, state)               the answer to each request (always emitted, deferred)
##   signal changed(state)                                 whenever this player's state changed
##   signal event(kind, text)                              rent reminders etc. (also shown as a banner)
##   me() -> Dictionary                                    the last known state: Player + {units, groups}
##   online() -> bool                                      true when the server runs the rules (relay account)
##   money() -> int                                        me().money in cents
##
## Online (a relay account answered): {t:'act', rid, a, p} on net.gd's socket; the server answers
## {t:'res', rid, ok, err, st} and pushes {t:'st', st} and {t:'ev', kind, text}. Requests made while the socket is
## reconnecting wait (up to 20 s), then fail with "offline".
## Offline (no relay address, or no account within 10 s of starting): scripts/econ/econ.gd runs the GDScript rules
## on a world saved under "csu.econ.v1" (localStorage on the web, user://csu.econ.v1.json on desktop), with
## <domain>.tick for the player at the start and once a minute. Which of the two is decided once per session
## (so a late connection does not swap money in the middle of play); requests before that wait for it.
## Test switches: --econ-offline (always offline), --econ-reset (forget the offline world), --econ-log (print
## every result), --econ-try=action:{json params} (one request 2 s after the mode is decided; tests).

signal result(action: String, ok: bool, error: String, state: Dictionary)
signal changed(state: Dictionary)
signal event(kind: String, text: String)

const Econ := preload("res://scripts/econ/econ.gd")
const Protocol := preload("res://scripts/net/protocol.gd")
const C := preload("res://scripts/ui/common.gd")
const STORE := "csu.econ.v1"
const LOCAL_PID := "local"
const DECIDE_SECS := 10.0
const TICK_SECS := 60.0
const ONLINE_WAIT := 20.0
const RES_TIMEOUT := 15.0

var main: Node
var net: Node
var mode := ""                   # "" (deciding), "online", "offline"
var _st := {}
var _world := {}
var _pid := LOCAL_PID
var _data := {}
var _rid := 0
var _pending := {}               # rid -> {a, t}
var _waiting := []               # [action, params, since] made before the mode was known / while reconnecting
var _decide_t := DECIDE_SECS
var _tick_t := TICK_SECS
var _log := false


func setup(m: Node) -> void:
	main = m
	net = m.features.get("net")
	_log = m._args.has("econ-log")
	if net and net.has_signal("econ_msg"):
		net.econ_msg.connect(_on_msg)
		net.session_ready.connect(_on_session)
	_first_mode.call_deferred()          # after every feature's setup (net.gd sets up after this one)


func _first_mode() -> void:
	if main._args.has("econ-offline"):
		_go_offline("--econ-offline")
	elif net == null or not net.has_method("has_relay") or not net.has_relay():
		_go_offline("no relay")


func me() -> Dictionary:
	return _st


func money() -> int:
	return int(_st.get("money", 0))


func online() -> bool:
	return mode == "online" and net != null and net.acct_ok and net.connected()


func request(action: String, params: Dictionary = {}) -> void:
	if mode == "":
		_waiting.append([action, params, Time.get_ticks_msec()])
	elif mode == "online":
		if online():
			_send(action, params)
		else:
			_waiting.append([action, params, Time.get_ticks_msec()])
	else:
		_run_local(action, params)


# ---- online -----------------------------------------------------------------------------------------------------

func _on_session(m: Dictionary) -> void:
	if mode == "offline":
		return                           # decided for this session (see the header)
	if mode == "":
		mode = "online"
		print("economy: online (server rules)")
	var st = m.get("st", {})
	if st is Dictionary and not st.is_empty():
		_set_state(st)
	_flush()


func _send(action: String, params: Dictionary) -> void:
	_rid += 1
	_pending[_rid] = {"a": action, "t": Time.get_ticks_msec()}
	net.send_text(Protocol.act(_rid, action, params))


func _on_msg(m: Dictionary) -> void:
	match String(m.t):
		"res":
			var rid := int(m.get("rid", 0))
			var p = _pending.get(rid)
			_pending.erase(rid)
			var st = m.get("st", null)
			if st is Dictionary and not st.is_empty():
				_set_state(st)
			var ok := bool(m.get("ok", false))
			_answer(p.a if p else "", ok, str(m.get("err", "")))
		"st":
			var st = m.get("st", {})
			if st is Dictionary:
				_set_state(st)
		"ev":
			_event(str(m.get("kind", "")), str(m.get("text", "")))


func _flush() -> void:
	var w := _waiting
	_waiting = []
	for r in w:
		request(r[0], r[1])


# ---- offline ----------------------------------------------------------------------------------------------------

func _go_offline(why: String) -> void:
	if mode != "":
		return
	mode = "offline"
	_data = Econ.load_data()
	if main._args.has("econ-reset"):
		C.save_json(STORE, {})
	var saved = C.load_json(STORE)
	_world = saved.get("world", {}) if saved is Dictionary and saved.get("world", null) is Dictionary else {}
	for k in ["players", "units", "groups"]:
		if not (_world.get(k) is Dictionary):
			_world[k] = {}
	if not _world.players.has(_pid):
		_world.players[_pid] = Econ.new_player(_pid, _my_name(), _now(), _data)
		_save()
	print("economy: offline (%s), rules for %s" % [why, ", ".join(Econ.domains()) if not Econ.domains().is_empty() else "nothing yet"])
	_tick_all()
	_set_state(Econ.state_for(_world, _pid))
	_flush()


func _run_local(action: String, params: Dictionary) -> void:
	var r := Econ.apply(_world, _pid, action, params, _now(), _data)
	if r.ok:
		_world = r.world
		_save()
		_set_state(Econ.state_for(_world, _pid))
	for e in r.events:
		if e is Dictionary and str(e.get("to", _pid)) == _pid:
			_event(str(e.get("kind", "")), str(e.get("text", "")))
	_answer(action, r.ok, r.error)


func _tick_all() -> void:
	var any := false
	for d in Econ.domains():
		var r := Econ.apply(_world, _pid, d + ".tick", {}, _now(), _data)
		if r.ok:
			_world = r.world
			any = true
		for e in r.events:
			if e is Dictionary and str(e.get("to", _pid)) == _pid:
				_event(str(e.get("kind", "")), str(e.get("text", "")))
	if any:
		_save()
		_set_state(Econ.state_for(_world, _pid))


func _save() -> void:
	C.save_json(STORE, {"v": 1, "pid": _pid, "world": _world})


func _my_name() -> String:
	var av = main.features.get("avatar")
	if av and "look" in av and av.look is Dictionary:
		return String(av.look.get("name", ""))
	return ""


func _now() -> int:
	return int(Clock.unix())          # --time tours drive the offline rules (school agent's request)


# ---- both -------------------------------------------------------------------------------------------------------

func _set_state(st: Dictionary) -> void:
	_st = st
	changed.emit(_st)


func _answer(action: String, ok: bool, err: String) -> void:
	if _log:
		print("economy: %s %s %s money=%d" % [action, "ok" if ok else "FAILED", err, money()])
	result.emit.call_deferred(action, ok, err, _st)


func _event(kind: String, text: String) -> void:
	if text == "":
		return
	event.emit(kind, text)
	var phone = main.features.get("smartphone")
	if phone and is_instance_valid(phone.notice) and phone.notice.tooltip_text == text: return
	var ui = main.features.get("ui")
	if ui and ui.has_method("show_banner"):
		ui.show_banner(text, 5.0)


func _process(dt: float) -> void:
	if mode == "":
		_decide_t -= dt
		if _decide_t <= 0.0 or (net and net.has_method("gave_up") and net.gave_up()):
			_go_offline("no account from the relay within %d s" % int(DECIDE_SECS))
		return
	if main._args.has("econ-try") and not has_meta("tried"):
		set_meta("tried", true)
		_try(String(main._args["econ-try"]))
	if mode == "offline":
		_tick_t -= dt
		if _tick_t <= 0.0:
			_tick_t = TICK_SECS
			_tick_all()
		return
	# online: flush what waited for a reconnect, fail what waited too long
	var now := Time.get_ticks_msec()
	if not _waiting.is_empty():
		if online():
			_flush()
		else:
			var keep := []
			for r in _waiting:
				if now - int(r[2]) > ONLINE_WAIT * 1000 or net.gave_up():
					_answer(r[0], false, "offline")
				else:
					keep.append(r)
			_waiting = keep
	for rid in _pending.keys():
		if now - int(_pending[rid].t) > RES_TIMEOUT * 1000:
			var a: String = _pending[rid].a
			_pending.erase(rid)
			_answer(a, false, "timeout")


func _try(spec: String) -> void:
	await get_tree().create_timer(2.0).timeout
	var i := spec.find(":")
	var a := spec if i < 0 else spec.substr(0, i)
	var p = JSON.parse_string(spec.substr(i + 1)) if i >= 0 else {}
	request(a, p if p is Dictionary else {})
