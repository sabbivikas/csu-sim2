extends RefCounted
## Shops, restaurants, theatres, hotels and apartment buildings around campus (data/places.json), as the three.js game
## placed them (src/places.js createPlaces, nearestWall, streetPoint): each gets a plain-text name sign on the wall
## that faces the street in its address, and a plain door under it (an awning only where a photo shows one, see
## _front). Signs glow at night.
## Plain lettering in the place's colour and plain colours only: no logos.
##
## Sources: research/places.md (which places, their addresses and kinds, checked against listings 2026-12-02; the
## map points are OSM nodes or geocoded addresses). Which wall the sign goes on is a rule (the wall facing the
## address street), not a survey. Sign sizes, heights and the door are plain generic shapes (no reference). Sign colours for Sittoo's, the reading room, the pharmacy and the dentist
## are neutral choices, not brand colours (places.md).
##
## Text: Label3D (plain text, engine default font). The old game drew the lettering into a canvas atlas.
const PropKit := preload("res://tools/outdoor/prop_kit.gd")

const CELL_W := 512.0
const CELL_H := 128.0
const TYPE := {"restaurant": "Restaurant", "cafe": "Cafe", "bakery": "Bakery", "bar": "Bar", "fast_food": "Fast food",
	"pizza": "Pizza", "hotel": "Hotel", "theatre": "Theatre", "apartments": "Apartments", "residence_hall": "Residence hall",
	"sports": "Stadium", "shop": "Shop", "pharmacy": "Pharmacy", "dentist": "Dentist", "lease": ""}
const LABEL_RANGE := 260.0          # labels stop drawing beyond this (a few pixels tall by then)

var _bs := []                       # buildings as the old game kept them: {pts, h, minx, minz, maxx, maxz, name, cx, cz}
var _grid := {}
var _tiles := {}                    # sign boards: Vector2i -> [origin, PropKit]
var stats := {}


static func _is_home(k: String) -> bool:
	return k == "apartments" or k == "residence_hall"


## The old game's inPoly (src/places.js), kept as is so edge cases match.
static func in_poly(pts: PackedVector2Array, x: float, z: float) -> bool:
	var c := false
	var j := pts.size() - 1
	for i in pts.size():
		var a := pts[i]
		var b := pts[j]
		if (a.y > z) != (b.y > z) and x < (b.x - a.x) * (z - a.y) / (b.y - a.y) + a.x:
			c = not c
		j = i
	return c


## world.json buildings as src/world.js ring() made them: metres, wound so walls face outward (reversed if the
## shoelace sum is positive), with boxes and centres.
func buildings(o) -> Array:
	if not _bs.is_empty():
		return _bs
	for b in o.world.buildings:
		var flat: Array = b.r
		var pts := PackedVector2Array()
		for i in range(0, flat.size() - 1, 2):
			pts.append(Vector2(flat[i] / 10.0, flat[i + 1] / 10.0))
		var area := 0.0
		for i in pts.size():
			var p := pts[i]
			var q := pts[(i + 1) % pts.size()]
			area += p.x * q.y - q.x * p.y
		if area > 0.0:
			pts.reverse()
		var mn := Vector2(INF, INF)
		var mx := Vector2(-INF, -INF)
		var c := Vector2.ZERO
		for p in pts:
			mn = mn.min(p)
			mx = mx.max(p)
			c += p / pts.size()
		var B := {"pts": pts, "h": float(b.h), "minx": mn.x, "minz": mn.y, "maxx": mx.x, "maxz": mx.y, "name": b.get("n", ""), "cx": c.x, "cz": c.y}
		var i0 := _bs.size()
		_bs.append(B)
		for ix in range(floori(mn.x / 40.0), floori(mx.x / 40.0) + 1):
			for iz in range(floori(mn.y / 40.0), floori(mx.y / 40.0) + 1):
				var k := Vector2i(ix, iz)
				if not _grid.has(k):
					_grid[k] = []
				_grid[k].append(i0)
	return _bs


## Is (x, z) inside any building other than B?
func _other_at(B: Dictionary, x: float, z: float) -> bool:
	for i in _grid.get(Vector2i(floori(x / 40.0), floori(z / 40.0)), []):
		var o: Dictionary = _bs[i]
		if o == B or x < o.minx or x > o.maxx or z < o.minz or z > o.maxz:
			continue
		if in_poly(o.pts, x, z):
			return true
	return false


## The wall of a nearby building closest to the point (src/places.js nearestWall). With `street` (the nearest point
## of the address street), a wall that faces that street wins over a nearer one facing a side street or a neighbour.
func _nearest_wall(x: float, z: float, street, max_dist := 40.0) -> Dictionary:
	var best := {}
	var bd := INF
	for B in _bs:
		if x < B.minx - 75 or x > B.maxx + 75 or z < B.minz - 75 or z > B.maxz + 75:
			continue
		var P: PackedVector2Array = B.pts
		for i in P.size():
			var a := P[i]
			var b := P[(i + 1) % P.size()]
			var dx := b.x - a.x
			var dz := b.y - a.y
			var L2 := dx * dx + dz * dz
			if L2 < 16.0:                                                # skip walls under 4 m
				continue
			var t := clampf(((x - a.x) * dx + (z - a.y) * dz) / L2, 0.0, 1.0)
			var d := Vector2(a.x + dx * t - x, a.y + dz * t - z).length()
			if d > (75.0 if street != null else max_dist):
				continue
			var cost := d
			if street != null:
				var L := sqrt(L2)
				var wx := a.x + dx * t
				var wz := a.y + dz * t
				var nx := dz / L
				var nz := -dx / L
				if in_poly(P, (a.x + b.x) / 2 + nx * 0.5, (a.y + b.y) / 2 + nz * 0.5):
					nx = -nx; nz = -nz
				var sx: float = street.x - wx
				var sz: float = street.y - wz
				var sd := Vector2(sx, sz).length()
				if sd == 0.0:
					sd = 1.0
				var faces := (nx * sx + nz * sz) / sd > 0.6
				if faces:                                                # open to the street, not a light well
					for k in [3.0, 8.0, 14.0]:
						if _other_at(B, wx + nx * k, wz + nz * k):
							faces = false
							break
				if not faces:
					cost += 1e6 if d > max_dist else 60.0
			if cost < bd:
				bd = cost
				best = {"B": B, "a": a, "b": b, "t": t, "L": sqrt(L2)}
	if best.is_empty():
		return best
	var a: Vector2 = best.a
	var b: Vector2 = best.b
	var L: float = best.L
	var nx := (b.y - a.y) / L
	var nz := -(b.x - a.x) / L
	if in_poly(best.B.pts, (a.x + b.x) / 2 + nx * 0.5, (a.y + b.y) / 2 + nz * 0.5):
		nx = -nx; nz = -nz
	best.nx = nx
	best.nz = nz
	return best


## "1836 Euclid Ave" -> the nearest point of Euclid Avenue's centre line to (x, z) (within 120 m), or null.
func _street_point(o, address: String, x: float, z: float):
	var re := RegEx.create_from_string("(?:^|\\s)((?:E|W|East|West)\\s+\\d+\\w*|[A-Z][a-z]+)\\s+(Ave|St|Rd|Blvd)\\b")
	var m := re.search(address)
	if m == null:
		return null
	var nm := m.get_string(1)
	if nm.begins_with("E "):
		nm = "East " + nm.substr(2)
	elif nm.begins_with("W "):
		nm = "West " + nm.substr(2)
	nm += " " + {"Ave": "Avenue", "St": "Street", "Rd": "Road", "Blvd": "Boulevard"}[m.get_string(2)]
	var best = null
	var bd := 120.0
	for r in o.world.roads:
		var rn: String = r.get("n", "")
		if rn == "" or not rn.begins_with(nm):
			continue
		var p: Array = r.p
		var i := 0
		while i + 3 < p.size():
			var ax: float = p[i] / 10.0
			var az: float = p[i + 1] / 10.0
			var dx: float = p[i + 2] / 10.0 - ax
			var dz: float = p[i + 3] / 10.0 - az
			var L2 := dx * dx + dz * dz
			if L2 == 0.0:
				L2 = 1.0
			var t := clampf(((x - ax) * dx + (z - az) * dz) / L2, 0.0, 1.0)
			var d := Vector2(ax + dx * t - x, az + dz * t - z).length()
			if d < bd:
				bd = d
				best = Vector2(ax + dx * t, az + dz * t)
			i += 2
	return best


## Where every place's sign and door go, without building anything (the Playhouse module reads the theatres).
## Each entry: the places.json fields plus x, z (2 m out from the sign), door (1.2 m out), and spot (the wall frame).
func layout(o) -> Array:
	buildings(o)
	var placed := []
	for p in o.places.get("places", []):
		if p.get("unplaced", false):                                     # no confirmed address or building yet (owner)
			continue
		var k: String = p.k
		var x: float = p.at[0]
		var z: float = p.at[1]
		if k == "sports":                                                # a stadium has no shop front
			var q: Dictionary = p.duplicate()
			q.merge({"type": TYPE[k], "x": x, "z": z, "r": 75.0, "spot": null}, true)
			placed.append(q)
			continue
		var street = null if p.get("wall", "") == "nearest" else _street_point(o, p.get("a", ""), x, z)
		var W := _nearest_wall(x, z, street)
		if W.is_empty():
			continue
		var a: Vector2 = W.a
		var b: Vector2 = W.b
		var L: float = W.L
		var u := (b - a) / L
		var home := _is_home(k)
		var w := minf(L - 1.0, 9.0 if home else 8.0 if k == "theatre" else 3.4 if k == "lease" else 5.2)
		var h := w / 4.0
		var s := maxf(w / 2 + 0.3, minf(L - w / 2 - 0.3, W.t * L))  # on the wall, clear of the corners
		var c := a + u * s
		var y: float = minf(W.B.h - h - 1.2, 8.5) if home else 6.2 if k == "theatre" else 3.75
		var q: Dictionary = p.duplicate()
		q.merge({"type": TYPE.get(k, ""), "x": c.x + W.nx * 2, "z": c.y + W.nz * 2, "door": Vector2(c.x + W.nx * 1.2, c.y + W.nz * 1.2),
			"spot": {"o": c, "u": u, "n": Vector2(W.nx, W.nz), "w": w, "h": h, "y": y, "B": W.B}}, true)
		placed.append(q)
	return placed


func build(o) -> void:
	var placed := layout(o)
	o.shadows("places_fronts", true)
	var n_signs := 0
	for p in placed:
		if p.spot == null:
			continue
		_sign(o, p)
		_front(o, p)
		n_signs += 1
	var mat := _material()
	var tris := 0
	for key in _tiles:
		var origin: Vector3 = _tiles[key][0]
		var k: PropKit = _tiles[key][1]
		for i in k.v.size():
			k.v[i] -= origin
		tris += k.v.size() / 3
		var name := "places_signs_%d_%d" % [key.x, key.y]
		o.shadows(name, false)
		o.instance(name, k.mesh(mat), Transform3D(Basis(), origin))
	var kinds := {}
	for p in o.places.get("places", []):
		kinds[p.k] = kinds.get(p.k, 0) + 1
	stats = {"entries": o.places.get("places", []).size(), "signs": n_signs, "sign_tris": tris, "kinds": kinds}
	print("places: ", stats)


static func _material() -> ShaderMaterial:
	var path := "res://world/materials/places_sign.tres"
	if ResourceLoader.exists(path):
		return load(path)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/places_sign.gdshader")
	ResourceSaver.save(m, path)
	m.take_over_path(path)
	return m


func _kit(p: Vector3) -> PropKit:
	var key := Vector2i(floori(p.x / 200.0), floori(p.z / 200.0))
	if not _tiles.has(key):
		_tiles[key] = [Vector3(key.x * 200.0 + 100.0, 0.0, key.y * 200.0 + 100.0), PropKit.new()]
	return _tiles[key][1]


## The sign board: the place's colour with a thin inset border (lighter on dark colours, darker on light ones),
## as drawSign drew it on its 512 x 128 canvas cell, then the name and the kind of place as plain text.
func _sign(o, p: Dictionary) -> void:
	var W: Dictionary = p.spot
	var u: Vector2 = W.u
	var nn: Vector2 = W.n
	var w: float = W.w
	var h: float = W.h
	var y: float = W.y
	var px := w / CELL_W                                                  # metres per canvas pixel
	var U := Vector3(u.x, 0, u.y)
	var N := Vector3(nn.x, 0, nn.y)
	var c0 := Vector3(W.o.x, 0, W.o.y) + N * 0.02
	var col := Color.html(p.c)
	var lin := col.srgb_to_linear()
	var dark := lin.r * 0.3 + lin.g * 0.59 + lin.b * 0.11 < 0.55
	var edge := col.lerp(Color.WHITE, 0.55) if dark else col.lerp(Color.BLACK, 0.45)
	var k := _kit(c0)
	var rect := func(x0: float, y0: float, x1: float, y1: float, cc: Color) -> void:   # canvas pixels, y down
		var a := c0 + U * (x0 - CELL_W / 2) * px + Vector3.UP * (y + h - y0 * px)
		var b := c0 + U * (x1 - CELL_W / 2) * px + Vector3.UP * (y + h - y0 * px)
		var cc2 := c0 + U * (x1 - CELL_W / 2) * px + Vector3.UP * (y + h - y1 * px)
		var d := c0 + U * (x0 - CELL_W / 2) * px + Vector3.UP * (y + h - y1 * px)
		k.add_quad(a, b, cc2, d, cc, 1.0, 1.0, N)
	# the border: strokeRect at 8 px inset, 6 px wide -> a band from 5 to 11 px in from the edge
	rect.call(0, 0, CELL_W, 5, col); rect.call(0, CELL_H - 5, CELL_W, CELL_H, col)
	rect.call(0, 5, 5, CELL_H - 5, col); rect.call(CELL_W - 5, 5, CELL_W, CELL_H - 5, col)
	rect.call(5, 5, CELL_W - 5, 11, edge); rect.call(5, CELL_H - 11, CELL_W - 5, CELL_H - 5, edge)
	rect.call(5, 11, 11, CELL_H - 11, edge); rect.call(CELL_W - 11, 11, CELL_W - 5, CELL_H - 11, edge)
	rect.call(11, 11, CELL_W - 11, CELL_H - 11, col)
	# lettering: the name (64 px, shrunk to fit 464 px), and the kind of place under it (24 px, upper case)
	var ink := Color.html("#fbf7ee") if dark else Color.html("#1c1d21")
	var font := ThemeDB.fallback_font
	var size := 64
	var fs := size
	while true:
		fs = size
		size -= 2
		if not (font.get_string_size(p.n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > CELL_W - 48 and size > 20):
			break
	var sub: String = p.type
	var basis := Basis(Vector3.UP.cross(N), Vector3.UP, N)               # reads left to right from the street
	var face := c0 + N * 0.02
	o.node(face + Vector3.UP * (y + h - (CELL_H / 2 - (12.0 if sub != "" else 0.0)) * px), _label(p.n, fs, px, ink, basis, 3))
	if sub != "":
		o.node(face + Vector3.UP * (y + h - (CELL_H - 26) * px), _label(sub.to_upper(), 24, px, ink, basis, 1))


static func _label(text: String, fs: int, px: float, ink: Color, basis: Basis, bold: int) -> Label3D:
	var l := Label3D.new()
	l.name = "places_label"
	l.text = text
	l.font_size = fs
	l.pixel_size = px
	l.modulate = ink
	l.outline_modulate = ink                                              # a same-colour outline stands in for bold
	l.outline_size = bold
	l.basis = basis
	l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.double_sided = false
	l.visibility_range_end = LABEL_RANGE
	return l


## A box along the wall, a little darker underneath (vertices below its centre at 0.72), as src/places.js box().
static func _box(k: PropKit, centre: Vector3, size: Vector3, u: Vector3, colour) -> void:
	var lin := PropKit.col(colour).srgb_to_linear()
	var low := Color(lin.r * 0.72, lin.g * 0.72, lin.b * 0.72)
	var ax := [u, Vector3.UP, u.cross(Vector3.UP)]
	var hs := [size.x / 2, size.y / 2, size.z / 2]
	for i in 3:
		for sgn in [-1.0, 1.0]:
			var nrm: Vector3 = ax[i] * sgn
			var e1: Vector3 = ax[(i + 1) % 3] * hs[(i + 1) % 3]
			var e2: Vector3 = ax[(i + 2) % 3] * hs[(i + 2) % 3]
			var f: Vector3 = centre + nrm * hs[i]
			var q := [f - e1 - e2, f + e1 - e2, f + e1 + e2, f - e1 + e2]
			for tri in [[0, 1, 2], [0, 2, 3]]:
				var a: Vector3 = q[tri[0]]
				var b: Vector3 = q[tri[1]]
				var c: Vector3 = q[tri[2]]
				if (b - a).cross(c - a).dot(nrm) > 0.0:                   # Godot: clockwise front faces
					var t := b; b = c; c = t
				for v in [a, b, c]:
					k.v.append(v); k.n.append(nrm)
					k.c.append(low if v.y < centre.y - 1e-4 else lin)
					k.uv.append(Vector2.ZERO)


## Every place's front (owner, 3 Dec 2026): a plain door under its plain-text name, nothing invented. An awning only
## where a viewed street photo shows one: places.json `awning` (its colour, "#rrggbb") with `awning_src` (the photo,
## research/places-photos-2026-12-03.md). Theatres get their marquees from tools/outdoor/playhouse.gd; the stadium
## (Krenzler Field) is an open field and gets no door. The old game's generic windows, planters, papered glass,
## lobby glazing and patio tables are gone: no photo showed them.
func _front(o, p: Dictionary) -> void:
	var W: Dictionary = p.spot
	var k: String = p.k
	if k == "sports":
		return
	var u := Vector3(W.u.x, 0, W.u.y)
	var nn := Vector3(W.n.x, 0, W.n.y)
	var c0 := Vector3(W.o.x, 0, W.o.y)
	var w: float = W.w
	var kit: PropKit = o.geo(c0, "places_fronts")
	var part := func(along: float, cy: float, wid: float, hgt: float, dep: float, colour, out_by := -1.0) -> void:
		if out_by < 0.0:
			out_by = dep / 2
		_box(kit, c0 + u * along + nn * out_by + Vector3.UP * cy, Vector3(wid, hgt, dep), u, colour)
	part.call(0.0, 1.1, 1.05, 2.2, 0.1, 0x241f1c)                                 # a plain door
	var aw := String(p.get("awning", ""))
	if aw != "" and String(p.get("awning_src", "")) != "":
		part.call(0.0, 3.2, minf(w + 0.4, 8.0), 0.45, 1.3, Color.html(aw))       # awning seen in a photo
