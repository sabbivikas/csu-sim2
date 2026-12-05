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
## Overnight build (4 Dec 2026, docs/overnight/contract.md, docs/overnight/net.md):
##   - position at most 5 a second, nothing while standing still (one final position when stopping), a {t:'ping'}
##     after 50 s of silence so idle sockets are not cut (the relay can answer it without waking up).
##   - account: {t:'acct'} right after connecting (resume with the id + key account.gd keeps on the device, or create
##     a guest), 'hello' once it is answered (or after 3 s: an old relay never answers). {t:'profile'} with the name
##     and look after that and whenever the look changes. Account messages go to account.gd (signal account_msg),
##     economy messages (res / st / ev) to economy.gd (signal econ_msg).
##   - emotes: send_emote(name) up; received ones are played on that person (person.play_emote if the animation
##     part has it, else a wave), held while they stand still.
##   - zone hand-off {t:'hop', url} (same host only): reconnect quietly and resume; others stay drawn and are matched
##     to their new ids by account id ('aid' in join) or name; those not seen again within 4 s are removed.
##   - at most 30 full characters (12 on phones; the nearest), the shared crowd beyond, none beyond 170 m.
## API: online(), status_text() (settings Online tab), peers (id -> Dictionary), stats(), say(text),
##      send_emote(e), recover(code), send_text(json), has_relay(), connected(), acct_ok, acct_id.
## Test switches (desktop --x / web ?x):
##   --server=ws://127.0.0.1:8138   relay address          --net-name=Name   name to join with (tests)
##   --net-chat=text                say it 3 s after joining (then every --net-chat-every=S seconds if given)
##   --net-type=text                open the chat box (a real Enter key event) and type text into it (screenshots)
##   --net-stats                    print a NET {...} line every 5 s (peers, shown, bytes per second)
##   --net-emote=dance              send that emote 4 s after joining (then every --net-emote-every=S seconds)
##   --net-log                      print chat and emotes received ("net: chat from ...", "net: emote from ...")
##   --net-walk=S                   after joining, walk the player round a 3 m circle for S seconds, then stand still
##                                  (tests the 5-a-second limit and the silence when standing)

const Protocol := preload("res://scripts/net/protocol.gd")
const Weather := preload("res://scripts/features/weather.gd")
const Relay := preload("res://scripts/net/relay.gd")
const Overlay := preload("res://scripts/net/overlay.gd")
const ChatUI := preload("res://scripts/net/chat_ui.gd")
const Look := preload("res://scripts/people/look.gd")
const Person := preload("res://scripts/people/person.gd")
const AvatarF := preload("res://scripts/features/avatar.gd")
const Bike := preload("res://scripts/player/bike.gd")
const Body := preload("res://scripts/player/body.gd")
const C := preload("res://scripts/ui/common.gd")

const DELAY := 0.15              # seconds behind real time (old DELAY)
const RANGE := 170.0             # not drawn further than this (old RANGE)
const TAG_RANGE := 70.0          # name tags within this (old)
const SAY_SECS := 6.0
const SNAPS := 12
const RIDE_LIFT := 0.42          # the "sit" pose's seat is a chair; the saddle is 0.95 m
const FULL_MAX := 30             # full characters (skeletons) among other players, the nearest (owner's brief)
const FULL_MAX_PHONE := 12
const ACCT_WAIT := 3.0           # seconds to wait for the account answer before 'hello' anyway (old relays)
const EMOTE_SECS := 6.0          # how long a received emote plays when the person has no emote_length()
const HOP_KEEP := 4.0            # seconds others stay drawn after a hand-off without being seen again

signal account_msg(m: Dictionary)     # {t:'acct'} / {t:'err'}: for account.gd
signal econ_msg(m: Dictionary)        # {t:'res'} / {t:'st'} / {t:'ev'}: for economy.gd
signal session_ready(m: Dictionary)   # the account answer arrived (m is the whole {t:'acct', id, st, ...})
signal emoted(id: int, e: String)

var main: Node
var url := ""
var relay: Relay
var campus_weather: Dictionary = Weather.FAIR
var _weather_interval := -1
var _weather_expires := 0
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
var acct_ok := false             # this connection's account was answered
var acct_id := ""
var _acct_wait := -1.0
var _cover_relay := false # styles: per socket, including shard hops
var _hello_due := false
var _last_position_ms := -1000
var _last_s := []                # [x, y, z, h, r, v] of the last 's' sent
var _full_max := FULL_MAX
var _rank_t := 0.0
var _orig_max_near := -1
var _hop_stale := {}             # old peer id -> true, after a hand-off until matched or HOP_KEEP passes
var _hop_t := -1.0
var _silent_welcome := false
var _profile_t := -1.0
var _log := false
var _test_emote := ""
var _test_emote_t := -1.0
var _test_emote_every := 0.0
var _walk_t := -1.0
var _walk_c := Vector3.ZERO
var _walk_a := 0.0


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
		av.look_changed.connect(_appearance_changed) # styles
	var st = main.features.get("settings")
	if st and st.has_signal("changed"):
		st.changed.connect(func(_k): _read_settings())
	_read_settings()
	var a: Dictionary = main._args
	_test_chat = String(a.get("net-chat", ""))
	_test_chat_every = float(a.get("net-chat-every", "0"))
	_test_emote = Protocol.clean_emote(String(a.get("net-emote", "")))
	_test_emote_every = float(a.get("net-emote-every", "0"))
	_log = a.has("net-log")
	_full_max = FULL_MAX_PHONE if C.is_phone(main) else FULL_MAX
	relay = Relay.new(url)
	print("net: relay ", url)


## Close the socket before the engine shuts down (an open WebSocketPeer at exit aborted the desktop build).
func _exit_tree() -> void:
	if relay:
		relay.close()
		relay.ws = null


## Everyone drawn with a skeleton right now (other players, NPCs, the player), for the stats line.
func _people_near() -> int:
	var n := 0
	var S: Script = Person
	var all = S.get("_all")
	if all is Array:
		for p in all:
			if is_instance_valid(p) and p.is_visible_in_tree() and p.get("_far_id") == 0:
				n += 1
	return n


func online() -> bool:
	return relay != null and relay.is_open() and me_id != 0


## A relay address was given (multiplayer and accounts are possible this session).
func has_relay() -> bool:
	return relay != null


## The socket is open (joined or not).
func connected() -> bool:
	return relay != null and relay.is_open()


## The relay stopped retrying: playing alone for the rest of the session.
func gave_up() -> bool:
	return relay == null or relay.gave_up


## Send one message (a JSON string from protocol.gd) if connected; false otherwise.
func send_text(text: String) -> bool:
	if not connected():
		return false
	relay.send(text)
	return true


## Checkout sends this ordinary movement sample before the action on the same socket.
## A move inside the rate limit waits for the next slot. An identical fresh sample already suffices.
func refresh_position() -> bool:
	if not online(): return false
	return _send_position(true)


func _send_position(force: bool) -> bool:
	var pl: CharacterBody3D = main.player
	var pos := pl.global_position
	var spd := absf(pl.speed)
	var moved := Protocol.moved_since(_last_s, pos, pl.heading, pl.riding, spd)
	var now := Time.get_ticks_msec()
	if now - _last_position_ms < ceili(Protocol.SEND_EVERY * 1000):
		return force and not moved
	if not force and not moved: return false
	relay.send(Protocol.state(pos, pl.heading, pl.riding, spd))
	_last_position_ms = now
	_last_s = [pos.x, pos.y, pos.z, pl.heading, pl.riding, clampf(spd, 0.0, 20.0)]
	return true


## The player's look or name changed outside the character editor (account recovery): send 'look' and 'profile'.
func refresh_look() -> void:
	_look_t = 0.1


## Play on another device: ask the relay for the account behind a recovery code (answer through account_msg).
func recover(code: String) -> bool:
	_profile_t = -1.0                    # no profile for the old account now: it would land on the recovered one
	return send_text(Protocol.recover(code))


## The player's emote, for everyone within 60 m (the animation part plays it on the player's own body).
func send_emote(e: String) -> bool:
	var c := Protocol.clean_emote(e)
	if c == "" or not online():
		return false
	relay.send(Protocol.emote(c))
	return true


func status_text() -> String:
	if relay == null:
		return "Not connected: playing alone."
	if connected() and _acct_wait <= 0.0 and not _safe_look_channel(): # styles
		return "Playing privately. This relay cannot protect your face covering."
	if online():
		var n := peers.size()
		return "Connected. %d other %s on campus." % [n, "player" if n == 1 else "players"]
	if relay.gave_up:
		return "Not connected: the campus relay could not be reached, playing alone."
	return "Connecting to the campus relay..."


func stats() -> Dictionary:
	var S: Script = Person
	return {"online": online(), "count": count, "peers": peers.size(), "shown": _shown, "skeletons": _near,
		"max_near": S.get("max_near"), "people_near": _people_near(),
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


func _appearance_changed(l: Dictionary) -> void:
	_look_t = 0.6
	if l.get("hat") in ["niqab", "facecover"] and connected():
		if _cover_relay and online():
			relay.send(Protocol.look_msg(_my_look()))
		elif not _cover_relay and online():
			relay.ws.close(1000, "Covered appearance needs a compatible relay")


func _safe_look_channel() -> bool:
	if _cover_relay:
		return true
	var av = main.features.get("avatar")
	var l: Dictionary = av.look if av and "look" in av else Look.load_saved()
	return l.get("hat") not in ["niqab", "facecover"]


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
	if _weather_expires > 0 and Time.get_unix_time_from_system() >= _weather_expires:
		_weather_expires = 0
		_set_weather(Weather.FAIR)
	if relay == null:
		return
	var t0 := Time.get_ticks_usec()
	_clock += dt
	var msgs: Array = relay.poll(dt)
	if relay.just_opened:
		_cover_relay = false # styles
		relay.send('{"t":"cover","v":2}')
		me_id = 0
		acct_ok = false
		_last_s = []
		_hello_due = true
		_acct_wait = ACCT_WAIT
		var ac = main.features.get("account")
		relay.send(Protocol.acct(ac.id(), ac.key()) if ac and ac.has_method("key") else Protocol.acct("", ""))
		if relay.hopped:                   # zone hand-off: keep drawing everyone until they are seen again
			_silent_welcome = true
			for id in peers:
				_hop_stale[id] = true
			print("net: zone hand-off to ", relay.url)
	if relay.just_closed:
		_drop_all()
		acct_ok = false
		print("net: disconnected; retrying (peers now %d)" % peers.size())
	for m in msgs:
		_on_message(m)
	if not _want_join and _ready_to_join():
		_want_join = true
	if _acct_wait > 0.0:
		_acct_wait -= dt
	if _hello_due and _want_join and relay.is_open() and (acct_ok or _acct_wait <= 0.0) and _safe_look_channel():
		_hello_due = false
		relay.send(Protocol.hello(_my_look()))
	if _hop_t > 0.0:
		_hop_t -= dt
		if _hop_t <= 0.0:
			var lost := _hop_stale.size()
			for id in _hop_stale.keys():
				_remove_peer(id)
			_hop_stale.clear()
			print("net: hand-off kept %d players drawn, %d not seen again" % [peers.size(), lost])
	if _look_t > 0.0:
		_look_t -= dt
		if _look_t <= 0.0:
			if online() and _safe_look_channel():
				relay.send(Protocol.look_msg(_my_look()))
			_profile_t = 0.01
	if _profile_t > 0.0:
		_profile_t -= dt
		if _profile_t <= 0.0 and acct_ok and connected() and _safe_look_channel():
			var l := _my_look()
			relay.send(Protocol.profile(String(l.get("name", "")), l))
	if _walk_t > 0.0:
		_walk_t -= dt
		_walk_a += dt * 1.4 / 3.0
		var pl3: CharacterBody3D = main.player
		pl3.global_position = _walk_c + Vector3(cos(_walk_a) * 3.0 - 3.0, 0, sin(_walk_a) * 3.0)
		pl3.velocity = Vector3.ZERO
		if _walk_t <= 0.0:
			print("net: test walk done, standing still")
	_send_t -= dt
	if _send_t <= 0.0 and online():
		_send_t = Protocol.SEND_EVERY
		if not _send_position(false) and Time.get_ticks_msec() - relay.last_send_ms > int(Protocol.KEEPALIVE * 1000.0):
			relay.send(Protocol.ping())
	if _test_emote != "" and _test_emote_t >= 0.0:
		_test_emote_t -= dt
		if _test_emote_t < 0.0:
			print("net: emote sent ", _test_emote, " ", send_emote(_test_emote))
			if _test_emote_every > 0.0:
				_test_emote_t = _test_emote_every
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

## One reading per relay interval, including across zone hops and reconnects.
func _receive_weather(message: Dictionary) -> void:
	var interval = message.get("interval")
	var expires = message.get("expires")
	var reading = message.get("current")
	if typeof(interval) not in [TYPE_INT, TYPE_FLOAT] or typeof(expires) not in [TYPE_INT, TYPE_FLOAT]:
		return
	if int(interval) <= _weather_interval or not message.has("current"):
		return
	if reading != null:
		if not reading is Dictionary or typeof(reading.get("weather_code")) not in [TYPE_INT, TYPE_FLOAT]:
			return
		for key in ["temperature_2m", "cloud_cover", "wind_direction_10m", "wind_speed_10m", "snow_depth"]:
			if reading.has(key) and typeof(reading[key]) not in [TYPE_INT, TYPE_FLOAT, TYPE_NIL]:
				return
		if reading.has("cloud_cover") and reading.cloud_cover == null:
			return
	_weather_interval = int(interval)
	if reading != null and int(expires) > Time.get_unix_time_from_system():
		_weather_expires = int(expires)
		_set_weather(Weather.shape(reading))
	else:
		_weather_expires = 0
		_set_weather(Weather.FAIR)


func _set_weather(reading: Dictionary) -> void:
	campus_weather = reading
	var weather = main.features.get("weather")
	if weather:
		weather.refresh_relay_weather()


func _on_message(m: Dictionary) -> void:
	match String(m.t):
		"weather":
			_receive_weather(m)
		"cover": # styles
			_cover_relay = m.get("v") == 2
		"count":
			count = int(m.get("n", 0))
			chat.set_count(count)
		"welcome":
			me_id = int(m.get("id", 0))
			me_name = String(m.get("name", ""))
			if _silent_welcome:            # after a zone hand-off: nothing to tell the player
				_silent_welcome = false
				_hop_t = HOP_KEEP
				print("net: rejoined after hand-off as %s (id %d)" % [me_name, me_id])
				return
			if _test_emote != "":
				_test_emote_t = 4.0
			if main._args.has("net-walk") and _walk_t < 0.0:
				_walk_t = float(main._args["net-walk"])
				_walk_c = main.player.global_position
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
			var jid := int(m.get("id", 0))
			if not _hop_stale.is_empty() and _adopt(jid, m):
				return
			_add_peer(jid, String(m.get("name", "")), m.get("look", {}))
			if peers.has(jid):
				peers[jid].aid = str(m.get("aid", ""))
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
			if _log:
				print("net: chat from %s: %s" % [m.get("name", ""), text])
			if peers.has(id):
				peers[id].say = text
				peers[id].say_until = _clock + SAY_SECS
		"acct":
			acct_ok = true
			acct_id = str(m.get("id", ""))
			account_msg.emit(m)
			session_ready.emit(m)
			_profile_t = 0.5
			print("net: account ready (%s)" % ("new guest" if m.has("code") else "resumed"))
		"err":
			account_msg.emit(m)
			print("net: relay says ", String(str(m.get("e", ""))).substr(0, 80))
		"res", "st", "ev":
			econ_msg.emit(m)
		"emote":
			_on_emote(m)
		"hop":
			var to := str(m.get("url", ""))
			if Protocol.hop_ok(relay.url, to):
				relay.hop(to)
			else:
				print("net: ignored a hand-off to another host")


func _on_emote(m: Dictionary) -> void:
	var id := int(m.get("id", 0))
	var e := Protocol.clean_emote(m.get("e", ""))
	if id == me_id or e == "":
		return
	var p = peers.get(id)
	if p == null:
		return
	var node: Node3D = p.node
	var secs := EMOTE_SECS
	if node and node.has_method("emote_length"):
		secs = maxf(1.0, float(node.emote_length(e)))
	p.emote = e
	p.emote_until = _clock + secs
	if _log:
		print("net: emote from %s: %s" % [p.get("name", id), e])
	if node:
		if node.has_method("play_emote"):
			node.play_emote(e)
		else:
			node.play("wave", 0.2)
	emoted.emit(id, e)
	if _log:
		print("net: emote from %s: %s" % [p.name, e])


## After a zone hand-off: a player joining under a new id who was drawn before (same account id, else same name)
## keeps their body, place and movement history.
func _adopt(new_id: int, m: Dictionary) -> bool:
	var aid := str(m.get("aid", ""))
	var nm := String(m.get("name", ""))
	for old in _hop_stale.keys():
		var p = peers.get(old)
		if p == null:
			_hop_stale.erase(old)
			continue
		if (aid != "" and p.aid == aid) or (aid == "" and nm != "" and p.name == nm):
			_hop_stale.erase(old)
			peers.erase(old)
			p.id = new_id
			if p.node:
				p.node.name = "Player%d" % new_id
			peers[new_id] = p
			return true
	return false


func _add_peer(id: int, nm: String, look) -> void:
	if id == 0 or peers.has(id) or id == me_id:
		return
	# The body is built later, one per frame (_build_one): a new look's mesh takes a few ms to build, and 50
	# players arrive at once when you join.
	peers[id] = {"id": id, "name": nm, "look": Look.clean(look), "node": null, "bike": null, "body": null, "snaps": [],
		"pos": Vector3.ZERO, "h": 0.0, "riding": false, "spd": 0.0, "moved": 0.0, "pedal": 0.0, "ride_w": 0.0, "say": "",
		"say_until": 0.0, "seen": false, "vis": false, "aid": "", "emote": "", "emote_until": 0.0, "d": 0.0,
		"lod0": -1.0}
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
		if "view_distance" in node:
			node.view_distance = RANGE
		if "lod_distance" in node:
			p.lod0 = node.lod_distance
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
	_hop_stale.erase(id)


func _drop_all() -> void:
	for id in peers.keys():
		_remove_peer(id)
	me_id = 0
	count = 0
	_hop_stale.clear()
	_hop_t = -1.0
	_silent_welcome = false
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
		p.d = d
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
		# Teleport steps (a tour, an elevator hop) are left out, so they neither read as a sprint nor hide one.
		var spd := AvatarF.snap_speed(s)
		p.spd = lerpf(p.spd, spd, 1.0 - exp(-6.0 * dt))
		var anim := "idle"
		if p.riding:
			anim = "sit"
		elif absf(vy) > 1.5:
			anim = "jump"
		else:
			anim = "run" if p.spd > 4.0 else ("walk" if p.spd > 0.15 else "idle")
		if p.emote != "":
			if _clock < p.emote_until and p.spd < 0.3 and anim == "idle":
				anim = ""                  # the emote keeps playing while they stand still
			else:
				p.emote = ""
				if node.has_method("stop_emote"):
					node.stop_emote()
		if anim != "":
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
	_rank_t -= dt
	if _rank_t <= 0.0:
		_rank_t = 0.25
		_rank_full()


## At most _full_max full characters among other players: the nearest keep person.gd's own level of detail, the
## rest are drawn by the shared crowd (lod_distance 0). person.gd's global budget (max_near, shared with NPCs) is
## raised to the same number while other players are around, and put back when they have gone.
func _rank_full() -> void:
	var S: Script = Person
	if peers.is_empty():
		if _orig_max_near >= 0:
			S.set("max_near", _orig_max_near)
			_orig_max_near = -1
		return
	if _orig_max_near < 0 and S.get("max_near") != null:
		_orig_max_near = int(S.get("max_near"))
		S.set("max_near", maxi(_orig_max_near, _full_max))
	var list := []
	for p in peers.values():
		if p.node and p.vis and p.lod0 >= 0.0:
			list.append(p)
	list.sort_custom(func(a, b): return a.d < b.d)
	for i in list.size():
		list[i].node.lod_distance = list[i].lod0 if i < _full_max else 0.0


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
