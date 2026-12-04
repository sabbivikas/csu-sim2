extends Node
## Multiplayer (parity "Multiplayer" rows; part "multiplayer", 3 Dec 2026; docs/parts/multiplayer.md): other
## players at their positions in their looks, name tags, campus chat and chat bubbles, through the same relay as
## the three.js game (tools/relay.mjs; wire format in scripts/net/protocol.gd), so one relay serves both games.
## A port of the old src/net.js:
##   - relay address: ?server= / --server= (ws://host:port or wss://...; "off" = alone), else window.CAMPUS_RELAY
##     on the deployed page, else ws://<host>:8138 when the page is served from localhost. None: single-player,
##     and this module does nothing at all (no UI, no socket).
##   - joins ('hello' with the saved look) when Play is pressed (ui.gd mode "play"; at once when there is no title),
##     sends position 10 times a second, sends 'look' when the character editor changes it (0.6 s after the last
##     change: the relay drops looks closer than 0.5 s apart).
##   - others are drawn 0.15 s behind real time, interpolated between snapshots (heading the short way round),
##     with person.gd (the avatar part's people: the 8 nearest get a skeleton, the rest the shared crowd
##     MultiMeshes), animated idle / walk / run / jump from how they move, on a bike when riding. Not drawn past
##     170 m. Name tags within 70 m; chat bubbles for 6 s (settings "tags" and "chat" turn them off).
##   - chat: Enter (settings key "chat") or / opens the box while connected; Esc closes; 140 characters.
## Reconnects after 2, 4, 8, 16, 32 s, then plays alone quietly (old behaviour).
## API: online(), status_text() (settings Online tab), peers (id -> Dictionary), stats(), say(text).
## Test switches (desktop --x / web ?x):
##   --server=ws://127.0.0.1:8138   relay address          --net-name=Name   name to join with (tests)
##   --net-chat=text                say it 3 s after joining (then every --net-chat-every=S seconds if given)
##   --net-type=text                open the chat box (a real Enter key event) and type text into it (screenshots)
##   --net-stats                    print a NET {...} line every 5 s (peers, shown, bytes per second)

const Protocol := preload("res://scripts/net/protocol.gd")
const Relay := preload("res://scripts/net/relay.gd")
const Overlay := preload("res://scripts/net/overlay.gd")
const ChatUI := preload("res://scripts/net/chat_ui.gd")
const Look := preload("res://scripts/people/look.gd")
const Person := preload("res://scripts/people/person.gd")
const Bike := preload("res://scripts/player/bike.gd")
const Body := preload("res://scripts/player/body.gd")
const C := preload("res://scripts/ui/common.gd")

const DELAY := 0.15              # seconds behind real time (old DELAY)
const RANGE := 170.0             # not drawn further than this (old RANGE)
const TAG_RANGE := 70.0          # name tags within this (old)
const SAY_SECS := 6.0
const SNAPS := 12
const RIDE_LIFT := 0.42          # the "sit" pose's seat is a chair; the saddle is 0.95 m

var main: Node
var url := ""
var relay: Relay
var me_id := 0
var me_name := ""
var count := 0
var peers := {}                  # id -> {id, name, look, node, bike, body, snaps, pos, h, riding, spd, pedal, say, say_until, seen, vis}
var overlay: Control
var chat: Control
var _root: Node3D
var _clock := 0.0
var _send_t := 0.0
var _want_join := false
var _look_t := -1.0
var _mouse_was := Input.MOUSE_MODE_VISIBLE
var _chat_btn: Button
var _show_tags := true
var _show_chat := true
var _test_chat := ""
var _test_chat_t := -1.0
var _test_chat_every := 0.0
var _stats_t := 5.0
var _last_in := 0
var _last_out := 0
var _shown := 0
var _near := 0
var _cost_us := 0
var _cost_n := 0
var _pending: Array[int] = []
var _upd_us := 0


func setup(m: Node) -> void:
	main = m
	url = Protocol.relay_url(m._args)
	if url == "":
		print("net: no relay address, playing alone")
		return
	_root = Node3D.new()
	_root.name = "OtherPlayers"
	main.add_child(_root)
	var poser := _RidePoser.new()
	poser.net = self
	poser.process_priority = 100         # after person.gd has posed its skeleton this frame
	add_child(poser)
	overlay = Overlay.new()
	overlay.ui_scale = main._hud_scale
	main._hud_layer.add_child(overlay)
	main._hud_layer.move_child(overlay, 0)      # tags under every HUD panel (old #tags sat under the HUD too)
	chat = ChatUI.new()
	chat.ui_scale = main._hud_scale
	main._hud_layer.add_child(chat)
	chat.submitted.connect(say)
	chat.closed.connect(_on_chat_closed)
	if DisplayServer.is_touchscreen_available() or C.is_phone(main) or main._args.has("touch"):
		_chat_btn = Button.new()
		_chat_btn.text = "Chat"
		_chat_btn.theme = C.theme(main._hud_scale)
		_chat_btn.visible = false
		_chat_btn.pressed.connect(open_chat)
		C.add_to_column(main, _chat_btn, 5)
	var av = main.features.get("avatar")
	if av and av.has_signal("look_changed"):
		av.look_changed.connect(func(_l): _look_t = 0.6)
	var st = main.features.get("settings")
	if st and st.has_signal("changed"):
		st.changed.connect(func(_k): _read_settings())
	_read_settings()
	var a: Dictionary = main._args
	_test_chat = String(a.get("net-chat", ""))
	_test_chat_every = float(a.get("net-chat-every", "0"))
	relay = Relay.new(url)
	print("net: relay ", url)


func online() -> bool:
	return relay != null and relay.is_open() and me_id != 0


func status_text() -> String:
	if relay == null:
		return "Not connected: playing alone."
	if online():
		var n := peers.size()
		return "Connected. %d other %s on campus." % [n, "player" if n == 1 else "players"]
	if relay.gave_up:
		return "Not connected: the campus relay could not be reached, playing alone."
	return "Connecting to the campus relay..."


func stats() -> Dictionary:
	return {"online": online(), "count": count, "peers": peers.size(), "shown": _shown, "skeletons": _near,
		"bytes_in": relay.bytes_in if relay else 0, "bytes_out": relay.bytes_out if relay else 0}


## Send a chat line (also what the chat box calls).
func say(text: String) -> void:
	var t := Protocol.clean_text(text)
	if t != "" and online():
		relay.send(Protocol.chat(t))


func open_chat() -> bool:
	if not online() or not _show_chat or chat.typing():
		return false
	_mouse_was = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	C.hold(main, "chat", true)
	chat.open_input()
	return true


func _open_typed(text: String) -> void:
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.keycode = KEY_ENTER
	ev.physical_keycode = KEY_ENTER
	Input.parse_input_event(ev)               # through _unhandled_input, like the real key
	await get_tree().process_frame
	await get_tree().process_frame
	if chat.typing():
		chat.set_text(text)
	print("net: chat box open=%s, player held=%s" % [chat.typing(), main.player.frozen])


func _on_chat_closed() -> void:
	C.hold(main, "chat", false)
	if _mouse_was == Input.MOUSE_MODE_CAPTURED and not C.held(main):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _read_settings() -> void:
	var st = main.features.get("settings")
	if st and "values" in st:
		_show_tags = bool(st.values.get("tags", true))
		_show_chat = bool(st.values.get("chat", true))
	if chat:
		chat.visible = _show_chat


func _my_look() -> Dictionary:
	var av = main.features.get("avatar")
	var l: Dictionary = av.look if av and "look" in av else Look.load_saved()
	var w := Protocol.wire_look(l)
	if main._args.has("net-name"):
		w.name = String(main._args["net-name"])
	return w


func _ready_to_join() -> bool:
	if main._playable_ms < 0:
		return false
	var ui = main.features.get("ui")
	return ui == null or not ("mode" in ui) or ui.mode == "play"


func _unhandled_input(e: InputEvent) -> void:
	if relay == null or chat.typing():
		return
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	var st = main.features.get("settings")
	var hit := k.physical_keycode == KEY_SLASH
	if st and st.has_method("action") and InputMap.has_action(st.action("chat")):
		hit = hit or e.is_action_pressed(st.action("chat"))
	else:
		hit = hit or k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER
	var av = main.features.get("avatar")
	if hit and not (av and av.has_method("is_editor_open") and av.is_editor_open()) and open_chat():
		get_viewport().set_input_as_handled()


func _process(dt: float) -> void:
	if relay == null:
		return
	var t0 := Time.get_ticks_usec()
	_clock += dt
	var msgs: Array = relay.poll(dt)
	if relay.just_opened:
		me_id = 0
		if _want_join:
			relay.send(Protocol.hello(_my_look()))
	if relay.just_closed:
		_drop_all()
		print("net: disconnected; retrying (peers now %d)" % peers.size())
	for m in msgs:
		_on_message(m)
	if not _want_join and _ready_to_join():
		_want_join = true
		if relay.is_open():
			relay.send(Protocol.hello(_my_look()))
	if _look_t > 0.0:
		_look_t -= dt
		if _look_t <= 0.0 and online():
			relay.send(Protocol.look_msg(_my_look()))
	_send_t -= dt
	if _send_t <= 0.0 and online():
		_send_t = Protocol.SEND_EVERY
		var pl: CharacterBody3D = main.player
		relay.send(Protocol.state(pl.global_position, pl.heading, pl.riding, absf(pl.speed)))
	if _test_chat != "" and _test_chat_t >= 0.0:
		_test_chat_t -= dt
		if _test_chat_t < 0.0:
			say(_test_chat)
			if _test_chat_every > 0.0:
				_test_chat_t = _test_chat_every
	if _chat_btn:
		_chat_btn.visible = online() and _show_chat
	_build_one()
	var t1 := Time.get_ticks_usec()
	_update_peers(dt)
	_upd_us += Time.get_ticks_usec() - t1
	_cost_us += Time.get_ticks_usec() - t0
	_cost_n += 1
	if main._args.has("net-stats"):
		_stats_t -= dt
		if _stats_t <= 0.0:
			_stats_t = 5.0
			var s := stats()
			s["peers_ms"] = snappedf(_upd_us / 1000.0 / maxf(1, _cost_n), 0.001)
			_upd_us = 0
			s["net_ms"] = snappedf(_cost_us / 1000.0 / maxf(1, _cost_n), 0.001)
			_cost_us = 0
			_cost_n = 0
			s["in_bps"] = (relay.bytes_in - _last_in) / 5.0
			s["out_bps"] = (relay.bytes_out - _last_out) / 5.0
			_last_in = relay.bytes_in
			_last_out = relay.bytes_out
			print("NET ", JSON.stringify(s))


# ---- messages from the relay ----------------------------------------------------------------------------------

func _on_message(m: Dictionary) -> void:
	match String(m.t):
		"count":
			count = int(m.get("n", 0))
			chat.set_count(count)
		"welcome":
			me_id = int(m.get("id", 0))
			me_name = String(m.get("name", ""))
			var key := "Enter"
			var st = main.features.get("settings")
			if st and st.has_method("key_label"):
				key = st.key_label("chat")
			chat.line("", "You are %s. Press %s to chat." % [me_name, key])
			if _test_chat != "":
				_test_chat_t = 3.0
			if main._args.has("net-type"):        # tests: open the chat box with text typed, as Enter would
				_open_typed.call_deferred(String(main._args["net-type"]))
			print("net: joined as %s (id %d)" % [me_name, me_id])
		"join":
			_add_peer(int(m.get("id", 0)), String(m.get("name", "")), m.get("look", {}))
		"look":
			var id := int(m.get("id", 0))
			if peers.has(id):
				var p: Dictionary = peers[id]
				p.name = String(m.get("name", p.name))
				p.look = Look.clean(m.get("look", {}))
				if p.node:
					p.node.set_look(p.look)
			elif id == me_id:
				me_name = String(m.get("name", me_name))
		"leave":
			_remove_peer(int(m.get("id", 0)))
		"snap":
			var list = m.get("p", [])
			if not (list is Array):
				return
			for e in list:
				if not (e is Array) or e.size() < 6:
					continue
				var p = peers.get(int(e[0]))
				if p == null:
					continue
				var s: Array = p.snaps
				s.append([_clock, float(e[1]), float(e[2]), float(e[3]), float(e[4]), float(e[5])])
				if s.size() > SNAPS:
					s.pop_front()
		"chat":
			var id := int(m.get("id", 0))
			var text := String(m.get("text", ""))
			var mine := id == me_id
			chat.line("You" if mine else String(m.get("name", "")), text, mine)
			if peers.has(id):
				peers[id].say = text
				peers[id].say_until = _clock + SAY_SECS


func _add_peer(id: int, nm: String, look) -> void:
	if id == 0 or peers.has(id) or id == me_id:
		return
	# The body is built later, one per frame (_build_one): a new look's mesh takes a few ms to build, and 50
	# players arrive at once when you join.
	peers[id] = {"id": id, "name": nm, "look": Look.clean(look), "node": null, "bike": null, "body": null, "snaps": [],
		"pos": Vector3.ZERO, "h": 0.0, "riding": false, "spd": 0.0, "moved": 0.0, "pedal": 0.0, "ride_w": 0.0, "say": "",
		"say_until": 0.0, "seen": false, "vis": false}
	_pending.append(id)


## Build the body of one waiting player (the nearest first is not worth sorting for: they all arrive together).
func _build_one() -> void:
	while not _pending.is_empty():
		var id: int = _pending.pop_front()
		var p = peers.get(id)
		if p == null or p.node != null:
			continue
		var av = main.features.get("avatar")
		var node: Node3D
		if av and av.has_method("make_person"):
			node = av.make_person(p.look)          # whatever arrives was checked by Look.clean before it is drawn
		else:
			node = Person.new()
			node.set_look(p.look)
		node.name = "Player%d" % id
		node.add_to_group("npc")             # solid (scripts/crowds/bodies.gd)
		node.visible = false
		_root.add_child(node)
		p.node = node
		return


func _remove_peer(id: int) -> void:
	var p = peers.get(id)
	if p == null:
		return
	if p.node:
		p.node.queue_free()
	if p.bike:
		p.bike.queue_free()
	peers.erase(id)


func _drop_all() -> void:
	for id in peers.keys():
		_remove_peer(id)
	me_id = 0
	count = 0
	if chat:
		chat.set_count(0)
		if chat.typing():
			chat.close_input()


# ---- drawing others -------------------------------------------------------------------------------------------

func _update_peers(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var cp := cam.global_position
	var at := _clock - DELAY
	overlay.ensure(peers.size())
	var n := 0
	var shown := 0
	var inside: bool = main.interiors.inside if main.interiors else false
	var tags_on: bool = _show_tags and main._hud_layer.visible
	for p in peers.values():
		var s: Array = p.snaps
		var node: Node3D = p.node
		if s.is_empty() or node == null:
			continue
		var a: Array = s[0]
		var b: Array = s[s.size() - 1]
		for i in s.size() - 1:
			if s[i][0] <= at and s[i + 1][0] >= at:
				a = s[i]
				b = s[i + 1]
				break
		var u := clampf((at - a[0]) / (b[0] - a[0]), 0.0, 1.0) if b[0] > a[0] else 1.0
		var pos := Vector3(lerpf(a[1], b[1], u), lerpf(a[2], b[2], u), lerpf(a[3], b[3], u))
		var h: float = a[4] + angle_difference(a[4], b[4]) * u
		var moved := Vector2(pos.x - p.pos.x, pos.z - p.pos.z).length() if p.seen else 0.0
		var vy: float = (pos.y - p.pos.y) / dt if p.seen and dt > 0.0 else 0.0
		p.pos = pos
		p.h = Protocol.godot_heading(h)
		p.riding = b[5] > 0.5
		p.moved = moved
		p.seen = true
		var d := Vector2(pos.x - cp.x, pos.z - cp.z).length()
		var vis := d < RANGE
		if vis != p.vis:
			p.vis = vis
			node.visible = vis
		if not vis:
			if p.bike:
				p.bike.visible = false
			continue
		shown += 1
		# Speed over the whole buffer (about a second), not frame to frame: the relay samples positions every
		# 100 ms on its own clock, so single steps alternate between none and double and the legs would flicker.
		var f: Array = s[0]
		var span: float = b[0] - f[0]
		var spd := minf(Vector2(b[1] - f[1], b[3] - f[3]).length() / span, 12.0) if span > 0.05 else 0.0
		p.spd = lerpf(p.spd, spd, 1.0 - exp(-6.0 * dt))
		var anim := "idle"
		if p.riding:
			anim = "sit"
		elif absf(vy) > 1.5:
			anim = "jump"
		else:
			anim = "run" if p.spd > 4.0 else ("walk" if p.spd > 0.15 else "idle")
		node.play(anim, 0.12 if anim == "jump" else 0.2)
		node.set_speed(0.0 if p.riding else p.spd)
		var xf := Transform3D(Basis(Vector3.UP, p.h), pos)
		if p.riding:
			xf.origin += Vector3(0, RIDE_LIFT, 0) + xf.basis * Vector3(0, 0, 0.22)
		node.global_transform = xf
		node.indoor = inside
		if p.riding:
			if p.bike == null:
				p.bike = Bike.new()
				p.bike.top_level = true
				_root.add_child(p.bike)
			p.bike.visible = true
			p.bike.place(pos, p.h, true, moved)
		elif p.bike:
			p.bike.visible = false
		if tags_on and d < TAG_RANGE:
			var head := pos + Vector3(0, 2.05 + (RIDE_LIFT if p.riding else 0.0), 0)
			if not cam.is_position_behind(head):
				overlay.at[n] = cam.unproject_position(head)
				overlay.names[n] = p.name
				overlay.says[n] = p.say if (_show_chat and _clock < p.say_until) else ""
				n += 1
	_shown = shown
	overlay.n = n
	overlay.queue_redraw()


## Riders near the camera: the pedalling pose (scripts/player/body.gd numbers) over person.gd's "sit", applied
## after person.gd has posed the skeleton (process_priority 100). Far riders keep the crowd's "sit".
class _RidePoser extends Node:
	var net: Node
	var _near := 0

	func _process(dt: float) -> void:
		var near := 0
		for p in net.peers.values():
			var node: Node3D = p.node
			if node == null or not p.vis or node.skeleton == null:
				continue
			if node._far_id == 0:
				near += 1
			var want := 1.0 if p.riding else 0.0
			p.ride_w += (want - p.ride_w) * minf(1.0, dt * 8.0)
			if p.ride_w < 0.002 or node._far_id != 0:
				continue
			if p.body == null:
				p.body = Body.new()
			p.pedal = fmod(p.pedal + p.moved * 2.2, TAU)
			var s := sin(p.pedal)
			var c := cos(p.pedal)
			p.body._set_pose(1.15 + 0.42 * s, 1.5 + 0.5 * c, 1.15 - 0.42 * s, 1.5 - 0.5 * c, 1.05, 1.05, -0.25, 0.42, 0.1)
			p.body._blend(node.skeleton, p.ride_w)
		net._near = near
