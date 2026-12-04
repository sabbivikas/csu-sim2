extends RefCounted
## One WebSocket connection to the campus relay (WebSocketPeer: browsers have no other socket; the desktop build
## uses the same class). Call poll() every frame; it returns the messages that arrived (parsed dictionaries).
## Reconnects like the old net.js: after a drop, wait 2, 4, 8, 16, 32 s, then give up quietly.
##   var r := preload("res://scripts/net/relay.gd").new(url); r.poll(dt) -> Array; r.send(text); r.is_open()

const Protocol := preload("res://scripts/net/protocol.gd")
const MAX_RETRIES := 5

var url := ""
var ws: WebSocketPeer
var retry := 0
var gave_up := false
var bytes_in := 0
var bytes_out := 0
var msgs_in := 0
var opened := false              # true from the first open frame after each (re)connect until it closes
var just_opened := false         # true for one poll() after it opens
var just_closed := false         # true for one poll() after it closes
var _wait := 0.0
var _out := []                   # reused by poll()


func _init(u: String) -> void:
	url = u
	_connect()


func _connect() -> void:
	ws = WebSocketPeer.new()
	ws.inbound_buffer_size = 1 << 20      # a burst of joins (50 looks) fits
	ws.outbound_buffer_size = 1 << 16
	ws.max_queued_packets = 4096
	if ws.connect_to_url(url) != OK:
		ws = null
		_schedule()


func _schedule() -> void:
	if retry >= MAX_RETRIES:
		gave_up = true
		return
	_wait = 2.0 * pow(2.0, retry)
	retry += 1


func is_open() -> bool:
	return ws != null and ws.get_ready_state() == WebSocketPeer.STATE_OPEN


func send(text: String) -> void:
	if is_open():
		ws.send_text(text)
		bytes_out += text.length()


func close() -> void:
	if ws:
		ws.close()
	gave_up = true


## Messages received since the last call (the same Array object each time; read it before the next poll).
func poll(dt: float) -> Array:
	_out.clear()
	just_opened = false
	just_closed = false
	if ws == null:
		if gave_up:
			return _out
		_wait -= dt
		if _wait <= 0.0:
			_connect()
		return _out
	ws.poll()
	var st := ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		if not opened:
			opened = true
			just_opened = true
			retry = 0
		while ws.get_available_packet_count() > 0:
			var pkt := ws.get_packet()
			bytes_in += pkt.size()
			var m := Protocol.parse(pkt.get_string_from_utf8())
			if not m.is_empty():
				msgs_in += 1
				_out.append(m)
	elif st == WebSocketPeer.STATE_CLOSED:
		if opened:
			just_closed = true
		opened = false
		ws = null
		if not gave_up:
			_schedule()
	return _out
