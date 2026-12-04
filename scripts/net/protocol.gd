extends RefCounted
## The campus relay's wire format, exactly as the three.js game's tools/relay.mjs and src/net.js use it, so one
## relay serves both games (part "multiplayer", 3 Dec 2026). JSON text frames:
##   up    {t:'hello', look}   {t:'look', look}   {t:'s', x, y, z, h, r, v}   {t:'chat', text}
##   down  {t:'welcome', id, name}  {t:'count', n}  {t:'join', id, name, look}  {t:'leave', id}
##         {t:'look', id, name, look}  {t:'snap', p:[[id, x, y, z, h, r, v], ...]}  {t:'chat', id, name, text}
## Positions are world metres (+x east, +z south; the same projection in both games). Headings differ: the old
## game's h = 0 faces +Z, this game's 0 faces -Z, so h_old = heading + PI (wrapped to -PI..PI).
## Limits the relay enforces: 's' at most ~20 a second (we send 10), 'chat' one a second and 140 characters,
## 'look' one per 500 ms, frames up to 1024 bytes, 80 connections.
##   const Protocol := preload("res://scripts/net/protocol.gd")

const CHAT_LEN := 140
const SEND_EVERY := 0.1          # seconds between 's' messages (old net.js)
const DEFAULT_PORT := 8138


## Where the relay is: ?server= / --server= first, then window.CAMPUS_RELAY on the deployed page, then
## ws://<host>:8138 when the page itself is served from localhost (old relayUrl()). "" means play alone.
## ?server=off (or none) forces single-player.
static func relay_url(args: Dictionary) -> String:
	if args.has("server"):
		var s := String(args.server).strip_edges()
		if s in ["", "off", "none", "0"]:
			return ""
		if not (s.begins_with("ws://") or s.begins_with("wss://")):
			s = "ws://" + s
		return s
	if OS.has_feature("web"):
		var w = JavaScriptBridge.eval("(function(){try{return window.CAMPUS_RELAY||''}catch(e){return ''}})()", true)
		if w != null and str(w) != "":
			return str(w)
		var host = JavaScriptBridge.eval("location.hostname", true)
		if host != null and str(host) in ["localhost", "127.0.0.1"]:
			return "ws://%s:%d" % [str(host), DEFAULT_PORT]
	return ""


static func old_heading(godot_heading: float) -> float:
	return wrapf(godot_heading + PI, -PI, PI)


static func godot_heading(old_h: float) -> float:
	return wrapf(old_h + PI, -PI, PI)


static func hello(look: Dictionary) -> String:
	return JSON.stringify({"t": "hello", "look": look})


static func look_msg(look: Dictionary) -> String:
	return JSON.stringify({"t": "look", "look": look})


## Position message, rounded as net.js rounds it (two decimals, speed one).
static func state(p: Vector3, heading: float, riding: bool, speed: float) -> String:
	return '{"t":"s","x":%.2f,"y":%.2f,"z":%.2f,"h":%.2f,"r":%d,"v":%.1f}' % [p.x, p.y, p.z, old_heading(heading),
		1 if riding else 0, clampf(speed, 0.0, 20.0)]


static func chat(text: String) -> String:
	return JSON.stringify({"t": "chat", "text": clean_text(text)})


## Control characters out, trimmed, at most 140 characters (the relay does the same again).
static func clean_text(text: String) -> String:
	var out := ""
	for i in text.length():
		var c := text.unicode_at(i)
		out += " " if (c < 32 or c == 127) else text[i]
	return out.strip_edges().substr(0, CHAT_LEN)


## A parsed message, or {} if it is not one (malformed messages are ignored, as in net.js).
static func parse(text: String) -> Dictionary:
	var j := JSON.new()
	if j.parse(text) != OK:          # quietly: JSON.parse_string would print an error per bad message
		return {}
	var v = j.data
	if v is Dictionary and v.has("t") and v.t is String:
		return v
	return {}


## The look we send: only the fields the relay keeps (cleanLook in relay.mjs), plus the name.
static func wire_look(look: Dictionary) -> Dictionary:
	const STR := ["body", "top", "hair", "bottom", "hat", "shoes", "bag", "glasses", "height", "face", "facialHair", "lanyard"]
	const NUM := ["hairColor", "skin", "topColor", "pants", "hatColor", "shoeColor"]
	var out := {}
	for k in STR:
		if look.has(k) and look[k] is String:
			out[k] = look[k]
	for k in NUM:
		if look.has(k) and (look[k] is int or look[k] is float):
			out[k] = int(look[k])
	out["name"] = String(look.get("name", ""))
	return out
