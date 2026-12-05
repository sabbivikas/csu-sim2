extends RefCounted
## The campus relay's wire format, exactly as the three.js game's tools/relay.mjs and src/net.js use it, so one
## relay serves both games (part "multiplayer", 3 Dec 2026). JSON text frames:
##   up    {t:'hello', look}   {t:'look', look}   {t:'s', x, y, z, h, r, v}   {t:'chat', text}
##   down  {t:'welcome', id, name}  {t:'count', n}  {t:'join', id, name, look}  {t:'leave', id}
##         {t:'look', id, name, look}  {t:'snap', p:[[id, x, y, z, h, r, v], ...]}  {t:'chat', id, name, text}
## Positions are world metres (+x east, +z south; the same projection in both games). Headings differ: the old
## game's h = 0 faces +Z, this game's 0 faces -Z, so h_old = heading + PI (wrapped to -PI..PI).
## Limits the relay enforces: 's' at most ~20 a second (we send 5, none while standing still), 'chat' one a second
## and 140 characters, 'look' one per 500 ms, frames up to 1024 bytes, 80 connections (old relay). The Cloudflare
## relay (relay/PROTOCOL.md): 's' 5/s, chat 1/s, look 2/s, emote 1/s, act 4/s, 12 connections per IP, 600 per shard.
## Overnight build (4 Dec 2026, docs/overnight/contract.md), new messages only the Godot client sends; an old relay
## ignores them (unknown 't' falls through), so the classic three.js game and old relays keep working:
##   up    {t:'acct'} (create a guest) | {t:'acct', id, key} (resume) | {t:'acct', google_token} (reserved)
##         {t:'recover', code}  {t:'profile', name, look}  {t:'act', rid, a, p}  {t:'emote', e}  {t:'ping'}
##   down  {t:'acct', id, key?, code?, st}  {t:'err', e}  {t:'res', rid, ok, err, st}  {t:'st', st}
##         {t:'ev', kind, text}  {t:'emote', id, e}  {t:'hop', url}  {t:'pong'}
##   const Protocol := preload("res://scripts/net/protocol.gd")

const CHAT_LEN := 140
const SEND_EVERY := 0.2          # seconds between 's' messages: at most 5 a second (old net.js sent 10)
const KEEPALIVE := 50.0          # seconds of silence (standing still) before a {t:'ping'}
const STILL_M := 0.03            # moved less than this (m) since the last 's' ...
const STILL_H := 0.03            # ... and turned less than this (rad) and the same speed band: nothing is sent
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
	preload("res://scripts/wardrobe/wire.gd").attach(out, look) # styles
	out["name"] = String(look.get("name", ""))
	return out


# ---- overnight build: accounts, economy, emotes, zone hand-off ----------------------------------------------------

## Account: resume with the id and secret key stored on this device, or create a guest when there is none.
static func acct(id: String, key: String) -> String:
	if id != "" and key != "":
		return JSON.stringify({"t": "acct", "id": id, "key": key})
	return JSON.stringify({"t": "acct"})


## Reserved for Google sign-in later; the relay answers {t:'err', e:'not yet'}.
static func acct_google(token: String) -> String:
	return JSON.stringify({"t": "acct", "google_token": token})


## The recovery code as the player typed it: letters and digits only, upper case (spaces and dashes dropped).
static func clean_code(code: String) -> String:
	var out := ""
	for c in code.to_upper():
		if (c >= "A" and c <= "Z") or (c >= "0" and c <= "9"):
			out += c
	return out.substr(0, 64)


static func recover(code: String) -> String:
	return JSON.stringify({"t": "recover", "code": clean_code(code)})


static func profile(name: String, look: Dictionary) -> String:
	return JSON.stringify({"t": "profile", "name": clean_text(name).substr(0, 16), "look": wire_look(look)})


static func act(rid: int, action: String, params: Dictionary) -> String:
	return JSON.stringify({"t": "act", "rid": rid, "a": action, "p": params})


static func emote(e: String) -> String:
	return JSON.stringify({"t": "emote", "e": clean_emote(e)})


## An emote name: lower-case letters, digits and _ only, at most 16 ("" if nothing is left). Names are whatever the
## animation part offers (wave, dance, ...); a name a client does not know is played as a wave or ignored.
static func clean_emote(e) -> String:
	if not (e is String):
		return ""
	var out := ""
	for c in String(e).to_lower():
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") or c == "_":
			out += c
	return out.substr(0, 16)


static func ping() -> String:
	return '{"t":"ping"}'


## Whether a position is worth sending: false while standing still (same place, heading, riding, speed band), so a
## player who stands still sends nothing; the first call after stopping is still true (the final position).
## last: the values of the last 's' sent, [x, y, z, h, r, v] (empty = nothing sent yet).
static func moved_since(last: Array, p: Vector3, heading: float, riding: bool, speed: float) -> bool:
	if last.size() < 6:
		return true
	if Vector3(last[0], last[1], last[2]).distance_to(p) > STILL_M:
		return true
	if absf(angle_difference(float(last[3]), heading)) > STILL_H:
		return true
	if bool(last[4]) != riding:
		return true
	return absf(float(last[5]) - clampf(speed, 0.0, 20.0)) > 0.1


## A zone hand-off address is only followed to the same scheme and host as the relay we were given (the account
## key is sent to it); anything else is ignored.
static func hop_ok(from_url: String, to_url: String) -> bool:
	var a := _scheme_host(from_url)
	var b := _scheme_host(to_url)
	return a != "" and a == b


static func _scheme_host(u: String) -> String:
	var i := u.find("://")
	if i < 0:
		return ""
	var scheme := u.substr(0, i)
	if not (scheme == "ws" or scheme == "wss"):
		return ""
	var rest := u.substr(i + 3)
	for sep in ["/", "?", "#"]:
		var j := rest.find(sep)
		if j >= 0:
			rest = rest.substr(0, j)
	return scheme + "://" + rest.to_lower()
