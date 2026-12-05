extends Node
## Dining service in the Student Center (parity rows "Viking Marketplace and retail food spots open at real hours",
## "Student Center floors 2 and 3: dining hall ..."). The counters are baked by tools/interiors/student_center.gd;
## this module opens and shuts them at the hours in data/hours.json (through scripts/features/hours.gd, so --time and
## ?time move them too):
##   - shutters (roll-down grilles over the serving counters) are down while a place is closed;
##   - gates (the Marketplace entrance, the Viking Express front) block the way while closed;
##   - menu boards' live line shows the meal period now ("Lunch until 4:00 pm", from the Marketplace's meal periods
##     in hours.json) or "Closed: opens Sat 8 am".
## Near a counter (same floor, within 7 m) a small HUD line says the same.
## Meta read from the chunk (in_SC_hall): "dining": [{key, name, at, floor, shutters, gates, boards}] (node names).
## codex/food: shutters, boards and NPCs use checkout availability even when the door-hours feature is disabled.
## Args: --dining-debug prints each place's state when it changes.

const Availability := preload("res://scripts/food/availability.gd")
const CHUNK := "in_SC_hall"
const TICK_S := 1.0
const DAYS := ["sun", "mon", "tue", "wed", "thu", "fri", "sat"]

var main: Node
var _root: Node3D
var _places: Array = []          # [{d: meta entry, shutters: [Node3D], gates: [StaticBody3D], boards: [Label3D], open: int, text: String}]
var _t := 0.0
var _hud: Label
var _debug := false


func setup(m: Node) -> void:
	main = m
	_debug = main._args.has("dining-debug") if "_args" in main else false
	main.streamer.chunk_loaded.connect(_on_chunk)
	_hud = Label.new()
	_hud.visible = false
	_hud.add_theme_font_size_override("font_size", int(15 * main._hud_scale))
	_hud.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_hud.add_theme_constant_override("outline_size", 5)
	_hud.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_hud.position.y += 56 * main._hud_scale
	_hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main._hud_layer.add_child(_hud)


func _on_chunk(id: String) -> void:
	# codex/food: correct the two baked signs at the former 2215 Chester storefront on stream-in.
	if id in ["in_R_yum", "t_0_-1"] and not Availability.operating("YumVillage"):
		_mark_former_yum(main.streamer.loaded[id], id == "in_R_yum")
	if id != CHUNK:
		return
	_root = main.streamer.loaded[id]
	_places.clear()
	for d in _root.get_meta("dining", []):
		var p := {"d": d, "shutters": [], "gates": [], "boards": [], "open": -1, "text": ""}
		for n in d.shutters:
			var s := _root.get_node_or_null(NodePath(n))
			if s:
				p.shutters.append(s)
		for n in d.gates:
			var g := _root.get_node_or_null(NodePath(n))
			if g:
				p.gates.append(g)
		for n in d.boards:
			var b := _root.get_node_or_null(NodePath(n))
			if b:
				p.boards.append(b)
		_places.append(p)
	_t = TICK_S
	_tick()


static func _mark_former_yum(chunk: Node3D, interior: bool) -> void:
	var labels := chunk.find_children("*", "Label3D", true, false)
	for label in labels:
		if label.text != "YumVillage":
			continue
		label.text = "Moved" if interior else "YumVillage moved"
		for other in labels:
			if other == label:
				continue
			if interior:
				other.hide() # The former counter's generic menu screens.
			elif other.text == "RESTAURANT" and label.position.distance_to(other.position) < 1.0:
				other.text = "2207 CHESTER AVE"
		break


func _hours() -> Node:
	return main.features.get("hours")


func _process(delta: float) -> void:
	if _places.is_empty() or not is_instance_valid(_root):
		return
	_t += delta
	if _t >= TICK_S:
		_t = 0.0
		_tick()


func _tick() -> void:
	var h := _hours()
	for p in _places:
		var key: String = p.d.key
		var open := serving(key)
		var text := _line(h, key, open)
		if int(open) != p.open:
			p.open = int(open)
			for s in p.shutters:
				s.visible = not open
			for g in p.gates:
				g.visible = not open
				var sh: CollisionShape3D = g.get_node_or_null("Shape")
				if sh:
					sh.disabled = open
			if _debug:
				print("DINING %s %s  %s" % [key, "open" if open else "closed", text])
		if text != p.text:
			p.text = text
			for b in p.boards:
				b.text = text
	_near()


## The board's live line: the meal period now (Marketplace), "Open until …", or "Closed: opens …".
func _line(h: Node, key: String, open: bool) -> String:
	if h == null:
		return "Open" if open else "Closed"
	# Clock hours can extend beyond the last meal, e.g. Friday 19:00–20:00.
	if not open and h.is_open(key):
		return "Closed for food service"
	var nc: String = h.next_change(key)
	if not open:
		return "Closed" + ((": " + nc) if nc.begins_with("opens ") else "")
	var meal := _meal(h.place(key))
	if meal != "":
		return meal
	return "Open" + ((", " + nc) if nc != "" else "")


## The meal period now from the place's "meals" (hours.json, S3): {"mon-thu": {"breakfast": "07:30-11:00", ...}, ...}.
func _meal(place: Dictionary) -> String:
	var meals: Dictionary = place.get("meals", {})
	if meals.is_empty():
		return ""
	var t := Clock.local_dict()
	var now: int = int(t.hour) * 60 + int(t.minute)
	var day: String = DAYS[int(t.weekday)]
	for dk in meals:
		if not _day_in(String(dk), day):
			continue
		var per: Dictionary = meals[dk]
		for name in per:
			var span := String(per[name]).split("-")
			if span.size() != 2:
				continue
			var a := _min(span[0])
			var b := _min(span[1])
			if now >= a and now < b:
				return "%s until %s" % [String(name).capitalize(), _clock(b)]
	return ""


func _day_in(dk: String, day: String) -> bool:
	if dk == "daily":
		return true
	var parts := dk.split("-")
	if parts.size() == 1:
		return parts[0] == day
	var i0 := DAYS.find(parts[0])
	var i1 := DAYS.find(parts[1])
	var i := DAYS.find(day)
	if i0 < 0 or i1 < 0:
		return false
	return (i >= i0 and i <= i1) if i0 <= i1 else (i >= i0 or i <= i1)


static func _min(hm: String) -> int:
	var p := hm.strip_edges().split(":")
	return int(p[0]) * 60 + (int(p[1]) if p.size() > 1 else 0)


static func _clock(m: int) -> String:
	var hh := (m / 60) % 24
	var mm := m % 60
	var ap := "am" if hh < 12 else "pm"
	var h12 := hh % 12
	if h12 == 0:
		h12 = 12
	return ("%d %s" % [h12, ap]) if mm == 0 else ("%d:%02d %s" % [h12, mm, ap])


## The HUD line near a counter: the place's name and its state.
func _near() -> void:
	var pl: CharacterBody3D = main.player
	var best := {}
	var bd := 7.0
	if main.interiors.inside and pl:
		var q := pl.global_position
		for p in _places:
			var at: Vector3 = p.d.at
			if absf(q.y - at.y) > 2.0:
				continue
			var d := Vector2(at.x - q.x, at.z - q.z).length()
			if d < bd:
				bd = d
				best = p
	_hud.visible = not best.is_empty()
	if _hud.visible:
		_hud.text = "%s · %s" % [best.d.name, best.text if best.text != "" else ("open" if best.open == 1 else "closed")]


## For other modules (crowds): is this dining place serving now? key: hours.json key.
func serving(key: String) -> bool:
	if key == "viking_marketplace":
		for station in 4:
			if Availability.open_at("market_%d" % station):
				return true
		return false
	return Availability.open_at(key)
