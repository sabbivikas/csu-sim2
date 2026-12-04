extends SceneTree
## Checks for scripts/net/protocol.gd (part "multiplayer"): the wire format matches the old relay / net.js.
##   godot --headless --path . --script res://tools/net/test_protocol.gd     (PASS/FAIL lines; exit 1 on a failure)

const P := preload("res://scripts/net/protocol.gd")
var fails := 0


func ok(name: String, cond: bool) -> void:
	print(("PASS " if cond else "FAIL ") + name)
	if not cond:
		fails += 1


func _init() -> void:
	# Headings: Godot 0 faces -Z; old 0 faces +Z. Facing north (-Z) is old PI; east (+X) is Godot -PI/2, old PI/2.
	ok("north", absf(absf(P.old_heading(0.0)) - PI) < 1e-5)
	ok("east", absf(P.old_heading(-PI / 2.0) - PI / 2.0) < 1e-5)
	for h in [-3.0, -1.0, 0.0, 0.5, 2.9]:
		ok("round trip %s" % h, absf(angle_difference(P.godot_heading(P.old_heading(h)), h)) < 1e-5)
	var s: Dictionary = JSON.parse_string(P.state(Vector3(1.234, 0.5, -66.555), -PI / 2.0, true, 6.54))
	ok("state t", s.t == "s")
	ok("state rounding", is_equal_approx(s.x, 1.23) and (is_equal_approx(s.z, -66.56) or is_equal_approx(s.z, -66.55)))
	ok("state h", is_equal_approx(s.h, 1.57))
	ok("state r v", s.r == 1 and is_equal_approx(s.v, 6.5))
	ok("chat clean", P.clean_text("  hi\nthere\u0007 ") == "hi there")
	ok("chat length", P.clean_text("x".repeat(300)).length() == 140)
	var c: Dictionary = JSON.parse_string(P.chat("hello"))
	ok("chat msg", c.t == "chat" and c.text == "hello")
	var w := P.wire_look({"body": "f", "skin": 0x7d5236, "scarf": "yes", "eyes": 2, "name": "Ana"})
	ok("wire look keeps old fields", w.body == "f" and w.skin == 0x7d5236 and w.name == "Ana")
	ok("wire look drops new fields", not w.has("scarf") and not w.has("eyes"))
	ok("hello under 1024 bytes", P.hello(w).length() < 1024)
	ok("parse bad", P.parse("{nope").is_empty() and P.parse("[1,2]").is_empty())
	ok("parse snap", P.parse('{"t":"snap","p":[[3,1,0,2,0.5,0,1.3]]}').p[0][0] == 3)
	ok("url off", P.relay_url({"server": "off"}) == "")
	ok("url host", P.relay_url({"server": "127.0.0.1:8138"}) == "ws://127.0.0.1:8138")
	ok("url none desktop", P.relay_url({}) == "")
	# overnight build: 5 a second, nothing while standing still, accounts, economy, emotes, hand-off
	ok("send rate 5/s", P.SEND_EVERY >= 0.2 - 1e-6)
	var at := Vector3(10, 0.5, -20)
	ok("first position is sent", P.moved_since([], at, 1.0, false, 0.0))
	var last := [at.x, at.y, at.z, 1.0, false, 1.4]
	ok("walking on is sent", P.moved_since(last, at + Vector3(0.28, 0, 0), 1.0, false, 1.4))
	ok("stopping sends the final position", P.moved_since(last, at, 1.0, false, 0.0))
	last = [at.x, at.y, at.z, 1.0, false, 0.0]
	ok("standing still sends nothing", not P.moved_since(last, at + Vector3(0.01, 0, 0), 1.01, false, 0.0))
	ok("turning on the spot is sent", P.moved_since(last, at, 1.5, false, 0.0))
	ok("mounting a bike is sent", P.moved_since(last, at, 1.0, true, 0.0))
	ok("heading wrap still", not P.moved_since([0, 0, 0, PI - 0.005, false, 0.0], Vector3.ZERO, -PI + 0.005, false, 0.0))
	var a: Dictionary = JSON.parse_string(P.acct("", ""))
	ok("acct create", a.t == "acct" and not a.has("id") and not a.has("key"))
	a = JSON.parse_string(P.acct("u_123", "sekret"))
	ok("acct resume", a.t == "acct" and a.id == "u_123" and a.key == "sekret")
	a = JSON.parse_string(P.acct_google("tok"))
	ok("acct google reserved", a.t == "acct" and a.google_token == "tok" and not a.has("id"))
	ok("code clean", P.clean_code(" abcd-efgh 23 ") == "ABCDEFGH23")
	a = JSON.parse_string(P.recover("wxyz-1234"))
	ok("recover", a.t == "recover" and a.code == "WXYZ1234")
	a = JSON.parse_string(P.profile("Ana\n" + "x".repeat(30), {"body": "f", "scarf": "y", "name": "Ana"}))
	ok("profile", a.t == "profile" and a.name.length() <= 16 and a.look.body == "f" and not a.look.has("scarf"))
	ok("profile under 1024 bytes", P.profile("Ana", w).length() < 1024)
	a = JSON.parse_string(P.act(7, "housing.sign", {"unit": "u1"}))
	ok("act", a.t == "act" and int(a.rid) == 7 and a.a == "housing.sign" and a.p.unit == "u1")
	a = JSON.parse_string(P.emote("Dance!"))
	ok("emote up", a.t == "emote" and a.e == "dance")
	ok("emote clean", P.clean_emote("<script>") == "script" and P.clean_emote(5) == "" and P.clean_emote("x".repeat(40)).length() == 16)
	ok("ping", P.parse(P.ping()).t == "ping")
	var d := P.parse('{"t":"acct","id":"u1","key":"k","code":"ABCD2345","st":{"money":200000}}')
	ok("parse acct down", d.t == "acct" and d.code == "ABCD2345" and int(d.st.money) == 200000)
	d = P.parse('{"t":"res","rid":7,"ok":false,"err":"no money","st":{}}')
	ok("parse res", d.t == "res" and int(d.rid) == 7 and d.ok == false and d.err == "no money")
	d = P.parse('{"t":"ev","kind":"rent","text":"Rent is due"}')
	ok("parse ev", d.kind == "rent")
	d = P.parse('{"t":"emote","id":4,"e":"wave"}')
	ok("parse emote down", int(d.id) == 4 and d.e == "wave")
	ok("hop same host", P.hop_ok("wss://relay.csusimulator.com/", "wss://relay.csusimulator.com/z/east?x=1"))
	ok("hop port counts", not P.hop_ok("ws://127.0.0.1:8140", "ws://127.0.0.1:8141"))
	ok("hop other host refused", not P.hop_ok("wss://relay.csusimulator.com", "wss://evil.example.com/relay.csusimulator.com"))
	ok("hop other scheme refused", not P.hop_ok("wss://relay.csusimulator.com", "ws://relay.csusimulator.com") and not P.hop_ok("wss://a", "http://a"))
	# the modules that use these parse and load
	for path in ["res://scripts/net/relay.gd", "res://scripts/features/net.gd", "res://scripts/features/account.gd",
			"res://scripts/features/economy.gd", "res://scripts/econ/econ.gd"]:
		var scr = load(path)
		ok("loads " + path.get_file(), scr is Script and scr.can_instantiate())
	print("fails: %d" % fails)
	quit(1 if fails else 0)
