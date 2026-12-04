extends SceneTree
## The overnight protocol against a running relay (no game, headless): accounts, recovery, profile, economy actions,
## chat, emotes, ping. Uses the client's own scripts/net/relay.gd and protocol.gd, four connections at once.
##   node tools/net/mock_relay.mjs 8150 &            (or the real relay: cd relay && npx wrangler@4 dev --local)
##   gtimeout 120 godot --headless --path . --script res://tools/net/test_live.gd -- --server=ws://127.0.0.1:8150
## PASS/FAIL lines, a count, exit 1 on a failure.
## --zones (a relay started with SHARDS=zones): also walks a player from the main lawn into west campus and checks
## the zone hand-off: {t:'hop', url} to the same host, a quiet reconnect with the account, and that a player on
## the lawn side of the border still sees them afterwards.

const P := preload("res://scripts/net/protocol.gd")
const Relay := preload("res://scripts/net/relay.gd")

var fails := 0
var passes := 0
var url := "ws://127.0.0.1:8150"
var zones := false


func ok(name: String, cond: bool, info := "") -> void:
	print(("PASS " if cond else "FAIL ") + name + ("" if cond or info == "" else "  (" + info + ")"))
	if cond:
		passes += 1
	else:
		fails += 1


class Cl:
	var r
	var got: Array = []
	func _init(u: String) -> void:
		r = load("res://scripts/net/relay.gd").new(u)
	func pump(dt: float) -> void:
		for m in r.poll(dt):
			got.append(m.duplicate(true))
	func find(t: String, f := Callable()) -> Dictionary:
		for m in got:
			if m.t == t and (not f.is_valid() or f.call(m)):
				return m
		return {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--server="):
			url = a.substr(9)
		if a == "--zones":
			zones = true
	_run.call_deferred()


func _wait(cls: Array, cond: Callable, secs := 5.0) -> bool:
	var t := 0.0
	while t < secs:
		await process_frame
		var dt := 1.0 / 60.0
		t += dt
		OS.delay_msec(10)
		for c in cls:
			c.pump(dt)
		if cond.call():
			return true
	return false


func _run() -> void:
	print("live relay test against ", url)
	var a := Cl.new(url)
	var b := Cl.new(url)
	ok("both connect", await _wait([a, b], func(): return a.r.is_open() and b.r.is_open(), 8.0))
	a.r.send(P.acct("", ""))
	b.r.send(P.acct("", ""))
	ok("guest accounts created", await _wait([a, b], func(): return not a.find("acct").is_empty() and not b.find("acct").is_empty()))
	var aa := a.find("acct")
	var ba := b.find("acct")
	var code := str(aa.get("code", ""))
	ok("acct has id, key, code", str(aa.get("id", "")) != "" and str(aa.get("key", "")) != "" and code.length() >= 6, JSON.stringify(aa).substr(0, 200))
	ok("two accounts differ", aa.get("id") != ba.get("id"))
	var st = aa.get("st", {})
	ok("new player state: start money, origin ''", st is Dictionary and int(st.get("money", -1)) == 200000 and str(st.get("origin", "x")) == "", JSON.stringify(st).substr(0, 200))
	var look := P.wire_look({"body": "f", "top": "hoodie", "skin": 0x7d5236, "name": "Live A"})
	a.r.send(P.profile("Live A", look))
	a.r.send(P.hello(look))
	b.r.send(P.hello(P.wire_look({"name": "Live B"})))
	ok("welcome", await _wait([a, b], func(): return not a.find("welcome").is_empty() and not b.find("welcome").is_empty()))
	var aid := int(a.find("welcome").get("id", 0))
	var bid := int(b.find("welcome").get("id", 0))
	a.r.send(P.state(Vector3(-3.2, 0.9, 66.5), 0.0, false, 0.0))
	b.r.send(P.state(Vector3(-1.2, 0.9, 66.5), 0.0, false, 0.0))
	ok("B sees A join with name", await _wait([a, b], func(): return not b.find("join", func(m): return int(m.id) == aid).is_empty()))
	var j := b.find("join", func(m): return int(m.id) == aid)
	ok("join name", str(j.get("name", "")) == "Live A", JSON.stringify(j).substr(0, 200))
	ok("B gets snaps with A", await _wait([a, b], func(): return not b.find("snap", func(m): return m.p.any(func(e): return int(e[0]) == aid)).is_empty()))
	await _wait([a, b], func(): return false, 1.2)
	a.r.send(P.chat("hello from A"))
	ok("chat reaches B", await _wait([a, b], func(): return not b.find("chat", func(m): return m.text == "hello from A").is_empty()))
	a.r.send(P.emote("wave"))
	ok("emote reaches B with A's id", await _wait([a, b], func(): return not b.find("emote", func(m): return int(m.get("id", 0)) == aid and m.e == "wave").is_empty()))
	ok("A does not get its own emote", a.find("emote", func(m): return int(m.get("id", 0)) == aid).is_empty())
	a.r.send(P.act(1, "core.state", {}))
	ok("act core.state answered", await _wait([a], func(): return not a.find("res", func(m): return int(m.rid) == 1).is_empty()))
	var r := a.find("res", func(m): return int(m.rid) == 1)
	ok("res ok with st", r.get("ok") == true and int(r.get("st", {}).get("money", -1)) == 200000, JSON.stringify(r).substr(0, 200))
	a.r.send(P.act(2, "nosuch.thing", {}))
	ok("unknown action refused", await _wait([a], func(): return not a.find("res", func(m): return int(m.rid) == 2).is_empty()))
	r = a.find("res", func(m): return int(m.rid) == 2)
	ok("res not ok, error given", r.get("ok") == false and str(r.get("err", "")) != "", JSON.stringify(r))
	# another device: recovery code, then resume with id + key
	var c := Cl.new(url)
	var d := Cl.new(url)
	ok("third and fourth connect", await _wait([c, d], func(): return c.r.is_open() and d.r.is_open(), 8.0))
	c.r.send(P.recover(code.to_lower().insert(4, "-")))   # typed in lower case with a dash
	d.r.send(P.recover("ZZZZZZZZZZZZ"))
	ok("recover answered", await _wait([c, d], func(): return not c.find("acct").is_empty() and not (d.find("err").is_empty() and d.find("acct").is_empty())))
	var ca := c.find("acct")
	ok("recover gives A's account and a key", str(ca.get("id", "")) == str(aa.id) and str(ca.get("key", "")) != "", JSON.stringify(ca).substr(0, 200))
	ok("recover gives no new code", not ca.has("code") or str(ca.code) == "")
	var nm := str(ca.get("name", ca.get("profile", {}).get("name", "")))     # relay: top level; mock: in profile
	ok("server kept the name (profile)", nm == "Live A", JSON.stringify(ca).substr(0, 300))
	ok("bad code refused", not d.find("err").is_empty() and d.find("acct").is_empty())
	var e := Cl.new(url)
	ok("fifth connects", await _wait([e], func(): return e.r.is_open(), 8.0))
	e.r.send(P.acct(str(ca.id), str(ca.key)))
	ok("resume with id + key", await _wait([e], func(): return not e.find("acct").is_empty()))
	ok("resumed same id", str(e.find("acct").get("id", "")) == str(aa.id))
	var f := Cl.new(url)
	ok("sixth connects", await _wait([f], func(): return f.r.is_open(), 8.0))
	f.r.send(P.acct(str(aa.id), "wrong-key"))
	f.r.send(P.acct_google("token"))
	ok("wrong key / google refused", await _wait([f], func(): return f.got.filter(func(m): return m.t == "err").size() >= 1, 5.0))
	ok("wrong key gives no account", f.find("acct").is_empty())
	a.r.send(P.ping())
	var pong := await _wait([a], func(): return not a.find("pong").is_empty(), 3.0)
	print("info: ping answered with pong: ", pong)
	for x in [a, b, c, d, e, f]:
		x.r.close()
	if zones:
		await _zones()
	print("live: %d passed, %d failed" % [passes, fails])
	quit(1 if fails else 0)


func _zones() -> void:
	var a := Cl.new(url)
	var b := Cl.new(url)
	ok("zones: connect", await _wait([a, b], func(): return a.r.is_open() and b.r.is_open(), 8.0))
	a.r.send(P.acct("", ""))
	b.r.send(P.acct("", ""))
	ok("zones: accounts", await _wait([a, b], func(): return not a.find("acct").is_empty() and not b.find("acct").is_empty()))
	var aa := a.find("acct")
	a.r.send(P.hello(P.wire_look({"name": "Walker"})))
	b.r.send(P.hello(P.wire_look({"name": "Watcher"})))
	await _wait([a, b], func(): return not a.find("welcome").is_empty() and not b.find("welcome").is_empty())
	b.r.send(P.state(Vector3(-110, 0.9, 66), 0.0, false, 0.0))
	var x := 0.0
	var hop := {}
	for i in 140:                         # 4 m every 0.2 s (20 m/s) from the lawn into west campus
		x = maxf(-260.0, x - 4.0)
		a.r.send(P.state(Vector3(x, 0.9, 66), -PI / 2.0, false, 6.0))
		await _wait([a, b], func(): return false, 0.2)
		hop = a.find("hop")
		if not hop.is_empty():
			break
	ok("zones: hop received crossing into west campus", not hop.is_empty(), "walked to x=%d" % x)
	if hop.is_empty():
		return
	var to := str(hop.get("url", ""))
	ok("zones: hop url passes the client's same-host rule", P.hop_ok(url, to), to)
	a.got.clear()
	a.r.hop(to)
	ok("zones: reconnected", await _wait([a, b], func(): return a.r.is_open(), 8.0))
	a.r.send(P.acct(str(aa.id), str(aa.key)))
	ok("zones: account resumed on the new shard", await _wait([a, b], func(): return str(a.find("acct").get("id", "")) == str(aa.id)))
	a.r.send(P.hello(P.wire_look({"name": "Walker"})))
	ok("zones: welcome on the new shard", await _wait([a, b], func(): return not a.find("welcome").is_empty()))
	var nid := int(a.find("welcome").get("id", 0))
	for i in 10:
		a.r.send(P.state(Vector3(x + i * 0.5, 0.9, 66), PI / 2.0, false, 1.0))
		await _wait([a, b], func(): return false, 0.2)
	ok("zones: the watcher across the border still gets the walker", await _wait([a, b], func():
		return not b.find("snap", func(m): return m.p.any(func(e): return int(e[0]) == nid)).is_empty(), 6.0), "new id %d" % nid)
	a.r.close()
	b.r.close()
