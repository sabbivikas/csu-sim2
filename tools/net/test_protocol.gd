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
	print("fails: %d" % fails)
	quit(1 if fails else 0)
