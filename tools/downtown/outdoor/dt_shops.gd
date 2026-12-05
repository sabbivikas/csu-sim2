extends RefCounted
## Downtown's shop fronts (stage 4): the street-level businesses on Euclid Avenue (Public Square to East 12th),
## East 4th Street, Prospect Avenue and round Public Square, from data/downtown/shops.json
## (research/downtown-2026-12-05-shops.md: every record has its sources, dates and a label).
## Each record's door point is on a mapped building wall; this module finds that wall and builds on it:
##   - a plain shop front: a low bulkhead, a glass front with a door, end posts, a sign band and a cornice
##   - the business's real current name on the sign band as plain text (no logos, no lettering styles)
##   - the glass shows a room inside (scripts/downtown/shop_window.gdshader), its lights on in the opening hours
##   - an awning (restaurants, cafes, bars: some) or a flat canopy over the door (hotels, venues, banks)
## What a record's status does:
##   open          name on the sign, room lit in its hours
##   unknown       no dated source for the business: a front with no name, lit in ordinary hours for its kind
##   closed        dark glass, no name, a small CLOSED notice on the door
##   vacant        a bare room, no name, FOR LEASE on the glass
##   not_open_yet  papered-over glass, no name
## Labels: which business is where, and that it trades, as the record says (48 verified, 30 approximate, 1 no
## reference); the door's place on the wall approximate (a few metres); the front's width, the form of every
## front, awning and sign approximate or no reference (plain forms by rule, not copied from the photos); hours as
## the record gives them, or a rule for the kind of business where it gives none (marked in HOURS below).
## East 4th Street's own signs are made by tools/downtown/landmarks/east_4th.gd: no second name is put up there.
const PropKit := preload("res://tools/outdoor/prop_kit.gd")
const Places := preload("res://tools/outdoor/places.gd")

const SHOPS := "res://data/downtown/shops.json"
const WINDOW := "res://scripts/downtown/shop_window.tres"
const TILE := 200.0
const KIND := {"restaurant": 0, "bar": 1, "cafe": 2, "shop": 3, "vacant_unit": 3, "bank": 4, "office": 4, "school": 4,
	"hotel": 5, "venue": 5, "pharmacy": 6}
const WIDTH := {"restaurant": 8.0, "bar": 7.0, "cafe": 5.5, "shop": 6.5, "vacant_unit": 7.5, "bank": 9.0, "office": 8.0,
	"school": 8.0, "hotel": 9.0, "venue": 9.0, "pharmacy": 10.0}
## Opening hours where the record has none: [weekday open, close, weekend open, close]. A RULE, not a source.
const HOURS := {"restaurant": [11, 22, 11, 23], "bar": [16, 26, 14, 26], "cafe": [7, 17, 8, 16], "shop": [10, 18, 11, 17],
	"vacant_unit": [0, 0, 0, 0], "bank": [9, 17, 0, 0], "office": [8, 18, 0, 0], "school": [8, 18, 0, 0],
	"hotel": [0, 31.9, 0, 31.9], "venue": [10, 22, 10, 23], "pharmacy": [8, 20, 9, 18]}
const BANDS := [0x23272c, 0x3b2f2a, 0x1f3a2e, 0x1d2c4a, 0x521d1d, 0x2b2b2b, 0x5d564d]
const AWNINGS := [0x7a1f1f, 0x1f4a36, 0x1b2e52, 0x222426, 0xa8956c]
const FRAME := 0x24272b
const CREAM := "#f1ecdd"
## Records that are a way into a place the game models by itself (its own entrance and name are there already), or
## that have no wall to stand on.
const SKIP := ["tower_city_center", "the_arcade", "society_for_savings", "rebol"]
## Names already put up by a landmark module (tools/downtown/landmarks/east_4th.gd): the front, without a second sign.
const NAMED := ["cle_clothing", "corner_alley", "flannery"]
## A door moved to where a walk-in interior's door is (tools/downtown/interiors/east_4th.gd): id part -> [x, z].
const DOOR_AT := {"butcher_and_the_brewer": [-1242.3, 371.0], "cordelia": [-1247.5, 408.9]}
## Places with a walk-in interior (tools/downtown/interiors/): no glass in the doorway.
const WALK_IN := ["butcher_and_the_brewer", "cordelia"]

var _rings: Array = []         # [PackedVector2Array, Rect2]
var _win := {}                 # tile key -> {v, n, t, uv, uv2, c}


func build(o) -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string(SHOPS)) if FileAccess.file_exists(SHOPS) else null
	if data == null:
		print("dt_shops: no data/downtown/shops.json: no shop fronts")
		return
	for b in o.world.buildings:
		_ring(b.r)
	var campus = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	for b in campus.buildings:                  # the east end of Euclid and Prospect is on the campus map
		if float(b.r[0]) * 0.1 < -700.0:
			_ring(b.r)
	o.shadows("dt_shops", false)
	var rx := RegEx.new()
	rx.compile("(\\d{1,2}):(\\d{2})\\s*-\\s*(\\d{1,2}):(\\d{2})")
	var sign_rx := RegEx.new()
	sign_rx.compile("Sign text for the game: \"([^\"]+)\"")

	# Where each front goes: the wall nearest its door point, and its span along that wall.
	var fronts := []
	for s in data.shops:
		var id := String(s.id)
		if SKIP.any(func(k): return id.contains(k)):
			continue
		var q := Vector2(s.x, s.z)
		for k in DOOR_AT:
			if id.contains(k):
				q = Vector2(DOOR_AT[k][0], DOOR_AT[k][1])
		var w := _wall(q)
		if w.is_empty():
			print("dt_shops: no wall within 8 m of %s (%.0f, %.0f): left out" % [s.name, q.x, q.y])
			continue
		w["s"] = s
		w["want"] = float(WIDTH.get(String(s.kind), 7.0))
		fronts.append(w)
	# Fronts on one wall share it: none wider than the room to its neighbours.
	for f in fronts:
		var lo := 0.3
		var hi: float = f.len - 0.3
		for g in fronts:
			if g == f or g.ring != f.ring or g.edge != f.edge:
				continue
			var mid: float = (f.at + g.at) * 0.5
			if g.at < f.at:
				lo = maxf(lo, mid + 0.15)
			else:
				hi = minf(hi, mid - 0.15)
		var half: float = minf(f.want * 0.5, minf(f.at - lo, hi - f.at))
		if half < 1.3:                        # the door is near the wall's end: lean the front along the wall
			var a0 := clampf(f.at - f.want * 0.5, lo, maxf(lo, hi - 2.6))
			var a1 := minf(hi, a0 + f.want)
			f["x0"] = a0
			f["x1"] = a1
		else:
			f["x0"] = f.at - half
			f["x1"] = f.at + half
	var n := 0
	var n_named := 0
	for f in fronts:
		if f.x1 - f.x0 < 2.4:
			print("dt_shops: no room on the wall for %s (%.1f m): left out" % [f.s.name, f.x1 - f.x0])
			continue
		n_named += 1 if _front(o, f, rx, sign_rx) else 0
		n += 1
	# The glass: one mesh a tile.
	var mat: Material = load(WINDOW)
	for key in _win:
		var a: Dictionary = _win[key]
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = a.v
		arr[Mesh.ARRAY_NORMAL] = a.n
		arr[Mesh.ARRAY_TANGENT] = a.t
		arr[Mesh.ARRAY_TEX_UV] = a.uv
		arr[Mesh.ARRAY_TEX_UV2] = a.uv2
		arr[Mesh.ARRAY_COLOR] = a.c
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(0, mat)
		var mi := MeshInstance3D.new()
		mi.name = "dt_shop_windows"
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.node(Vector3((key.x + 0.5) * TILE, 0, (key.y + 0.5) * TILE), mi)
	print("dt_shops: %d shop fronts (%d with a name up), glass in %d tiles" % [n, n_named, _win.size()])


func _ring(flat: Array) -> void:
	var r := PackedVector2Array()
	for i in range(0, flat.size() - 1, 2):
		r.append(Vector2(float(flat[i]) * 0.1, float(flat[i + 1]) * 0.1))
	if r.size() < 3:
		return
	var box := Rect2(r[0], Vector2.ZERO)
	for p in r:
		box = box.expand(p)
	_rings.append([r, box.grow(8.0)])


## The wall nearest q: {ring, edge, a, t (unit, along), n (unit, out of the building), at (metres from a), len}.
func _wall(q: Vector2) -> Dictionary:
	var best := {}
	var bd := 8.0
	for ri in _rings.size():
		if not (_rings[ri][1] as Rect2).has_point(q):
			continue
		var r: PackedVector2Array = _rings[ri][0]
		for i in r.size():
			var a := r[i]
			var b := r[(i + 1) % r.size()]
			var l := a.distance_to(b)
			if l < 2.6:
				continue
			var t := (b - a) / l
			var at := clampf((q - a).dot(t), 0.0, l)
			var d := q.distance_to(a + t * at)
			if d < bd:
				bd = d
				var nrm := Vector2(t.y, -t.x)
				if Geometry2D.is_point_in_polygon(a + t * (l * 0.5) + nrm * 0.4, r):
					nrm = -nrm
				best = {"ring": ri, "edge": i, "a": a, "t": t, "n": nrm, "at": at, "len": l}
	return best


func _hours(s: Dictionary, rx: RegEx) -> Array:
	var kind := String(s.kind)
	var h: Array = (HOURS.get(kind, [10, 18, 10, 18]) as Array).duplicate()
	if s.hours is String:
		var txt := String(s.hours)
		var m := rx.search_all(txt)
		if txt.to_lower().contains("24 hours"):
			h = [0, 31.9, 0, 31.9]
		elif m.size() > 0:
			var first := _span(m[0])
			var last := _span(m[m.size() - 1]) if m.size() > 1 and (txt.contains("Sat") or txt.contains("Sun")) else first
			h = [first[0], first[1], last[0], last[1]]
	return h


func _span(m: RegExMatch) -> Array:
	var a := float(m.get_string(1)) + float(m.get_string(2)) / 60.0
	var b := float(m.get_string(3)) + float(m.get_string(4)) / 60.0
	if b <= a:
		b += 24.0
	return [a, minf(b, 31.9)]


func _name(s: Dictionary, sign_rx: RegEx) -> String:
	var m := sign_rx.search(String(s.get("notes", "")))
	if m:
		return m.get_string(1)
	var t := String(s.name)
	var cut := t.find(" (")
	if cut > 0:
		t = t.substr(0, cut)
	return t


## One front. Returns whether a name went up.
func _front(o, f: Dictionary, rx: RegEx, sign_rx: RegEx) -> bool:
	var s: Dictionary = f.s
	var id := String(s.id)
	var kind := String(s.kind)
	var status := String(s.status)
	var W: float = f.x1 - f.x0
	var hw := W * 0.5
	var c2: Vector2 = f.a + f.t * ((f.x0 + f.x1) * 0.5)
	var n3 := Vector3(f.n.x, 0, f.n.y)
	var t3 := Vector3.UP.cross(n3)                 # to the right, seen from the street
	var B := Basis(t3, Vector3.UP, n3)
	var c0 := Vector3(c2.x, 0, c2.y)
	var flip: float = -1.0 if t3.dot(Vector3(f.t.x, 0, f.t.y)) < 0.0 else 1.0
	var xd: float = clampf((f.at - (f.x0 + f.x1) * 0.5) * flip, -hw + 1.3, hw - 1.3)      # the door, where the record has it
	var seed := float(absi(hash(id)) % 1000) / 1000.0
	var k: PropKit = o.geo(c0, "dt_shops")
	k.collide = false
	var band: int = BANDS[absi(hash(id + "b")) % BANDS.size()]
	var state := 0
	if status == "closed":
		state = 1
	elif status == "vacant":
		state = 2
		band = 0x8a857c
	elif status == "not_open_yet":
		state = 3
		band = 0x8a857c
	var wide := kind in ["hotel", "venue", "bank"]
	var walk: bool = WALK_IN.any(func(x): return id.contains(x))      # its doorway stands open: no leaf, no handle
	var dw := 1.9 if wide or walk else 1.05

	var at := func(x: float, y: float, z: float) -> Vector3: return c0 + B * Vector3(x, y, z)
	k.add_box(at.call(0, 0.225, 0.07), Vector3(hw, 0.225, 0.07), 0x3a3c3f, B)                     # bulkhead
	for e in [-1.0, 1.0]:
		k.add_box(at.call(e * (hw - 0.09), 1.72, 0.08), Vector3(0.09, 1.28, 0.08), FRAME, B)       # end posts
		k.add_box(at.call(xd + e * dw * 0.5, 1.24, 0.09), Vector3(0.035, 1.2, 0.045), FRAME, B)     # door posts
	k.add_box(at.call(xd, 2.42, 0.09), Vector3(dw * 0.5 + 0.035, 0.035, 0.045), FRAME, B)         # door head
	if wide and not walk:
		k.add_box(at.call(xd, 1.24, 0.09), Vector3(0.025, 1.2, 0.04), FRAME, B)                    # the pair's meeting stile
	if not walk:
		k.add_box(at.call(xd + dw * 0.5 - 0.18, 1.05, 0.13), Vector3(0.02, 0.16, 0.02), 0xb9b4a6, B)   # handle
	k.add_box(at.call(0, 3.36, 0.09), Vector3(hw, 0.36, 0.09), band, B)                            # sign band
	k.add_box(at.call(0, 3.77, 0.11), Vector3(hw + 0.05, 0.05, 0.13), 0x4a4d50, B)                 # cornice
	k.add_box(at.call(0, 3.02, 0.08), Vector3(hw, 0.035, 0.07), FRAME, B)                          # window head

	# glass: the whole front above the bulkhead, and the door's lower part
	var code := float(KIND.get(kind, 3) * 8 + state) + minf(seed, 0.99)
	var h := _hours(s, rx)
	var hc := Color(h[0] / 32.0, h[1] / 32.0, h[2] / 32.0, h[3] / 32.0)
	_glass(c0, B, -hw + 0.18, xd - dw * 0.5, 0.45, 2.99, hw, W, code, hc)
	_glass(c0, B, xd + dw * 0.5, hw - 0.18, 0.45, 2.99, hw, W, code, hc)
	_glass(c0, B, xd - dw * 0.5, xd + dw * 0.5, 2.45, 2.99, hw, W, code, hc)
	if not walk:                                              # a walk-in place's doorway stands open
		_glass(c0, B, xd - dw * 0.5, xd + dw * 0.5, 0.05, 2.39, hw, W, code, hc)

	# awning or canopy
	if kind in ["restaurant", "cafe", "bar"] and state == 0 and seed < 0.55:
		var colr: int = AWNINGS[absi(hash(id + "a")) % AWNINGS.size()]
		var Bs := B * Basis(Vector3.RIGHT, deg_to_rad(20.0))
		k.add_box(at.call(0, 2.83, 0.66), Vector3(hw - 0.12, 0.025, 0.62), colr, Bs)
		k.add_box(at.call(0, 2.52, 1.25), Vector3(hw - 0.12, 0.1, 0.015), colr, B)
	elif wide and state == 0:
		k.add_box(at.call(xd, 3.03, 0.95), Vector3(minf(hw, dw * 0.5 + 1.1), 0.08, 0.9), 0x2a2d31, B)

	# words: plain text only
	var named := false
	var show_name: bool = status == "open" and String(s.street) != "east_4th" and not NAMED.any(func(x): return id.contains(x))
	if show_name:
		var text := _name(s, sign_rx).to_upper()
		var line := clampf((W - 0.7) / (0.56 * maxf(4.0, text.length())), 0.16, 0.46)
		var l: Label3D = Places._label(text, 64, line / 64.0 * 0.82, Color.html(CREAM), B, 2)
		l.name = "dt_shop_label"
		o.node(at.call(0, 3.36, 0.2), l)
		named = true
	elif state == 2:
		var l: Label3D = Places._label("FOR LEASE", 48, 0.22 / 48.0, Color.html("#f4f4f0"), B, 2)
		l.name = "dt_shop_label"
		var left: float = (xd - dw * 0.5) - (-hw + 0.18)              # the wider pane beside the door
		var right: float = (hw - 0.18) - (xd + dw * 0.5)
		o.node(at.call((-hw + 0.18 + left * 0.5) if left > right else (hw - 0.18 - right * 0.5), 1.75, 0.075), l)
	elif state == 1:
		var l: Label3D = Places._label("CLOSED", 48, 0.11 / 48.0, Color.html("#f4f4f0"), B, 2)
		l.name = "dt_shop_label"
		o.node(at.call(xd, 1.55, 0.075), l)
	return named


func _glass(c0: Vector3, B: Basis, x0: float, x1: float, y0: float, y1: float, hw: float, W: float, code: float, hours: Color) -> void:
	if x1 - x0 < 0.2:
		return
	var key := Vector2i(floori(c0.x / TILE), floori(c0.z / TILE))
	if not _win.has(key):
		_win[key] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "t": PackedFloat32Array(), "uv": PackedVector2Array(),
			"uv2": PackedVector2Array(), "c": PackedColorArray()}
	var a: Dictionary = _win[key]
	var org := Vector3((key.x + 0.5) * TILE, 0, (key.y + 0.5) * TILE)
	var q := [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]
	for i in [0, 2, 1, 0, 3, 2]:                 # clockwise seen from the street (Godot's front face)
		var p: Vector2 = q[i]
		a.v.append(c0 + B * Vector3(p.x, p.y, 0.06) - org)
		a.n.append(B.z)
		a.t.append_array([B.x.x, B.x.y, B.x.z, 1.0])
		a.uv.append(Vector2(p.x + hw, p.y))
		a.uv2.append(Vector2(W, code))
		a.c.append(hours)
