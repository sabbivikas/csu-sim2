extends RefCounted
## Street furniture on campus, ported from the three.js game's src/furniture.js (createFurniture): benches, trash
## cans, bike racks, building name signs and wayfinding posts, set out along the mapped footpaths.
## Nothing here is surveyed: the real campus has these things, but their exact spots are not in the map data, so they
## are placed by rule (the same rules and order as the old code) and kept off roads, out of buildings and clear of
## the shop doors and awnings in data/places.json. Sign lettering is plain text (Open Sans SemiBold, baked into
## geometry): no logos or seals.
## Label: placed by rule.
##
## Draw calls per tile: one MultiMesh each for benches, bins, racks, sign bodies and post poles; one merged mesh for
## the post blades and one for all the lettering.
## The old code's doors came from src/places.js (placed shop fronts); _shop_doors() recomputes them from
## data/places.json with the same wall-picking rule (nearestWall / streetPoint there).
## Not ported (gameplay, later): seats for students, entrances for the crowd and ambience, and the collision grid.
const PropKit := preload("res://tools/outdoor/prop_kit.gd")

const DOOR_CLEAR := 7.0              # metres kept free round every shop door (the awning and patio fit inside this)
const CAP := {"bench": 90, "bin": 50, "rack": 24, "sign": 30, "post": 14}     # the desktop caps (phone had fewer)
const WOOD := 0x8a6a45
const IRON := 0x2b2f33
const GREEN := 0x0f5c43
const STEEL := 0x9aa1a6
const BLADE := 0x14493a
const INK := 0xf2f1ea
const SNOW_OFF := 0.2                # old material: snow 0.8 (keeps most of it); lettering keeps none
const CELL := 40.0

var o
# buildings, as the old world.js had them: ring wound like world.js ring(), box, centroid
var bpts := []                       # PackedVector2Array per building
var bbox := []                       # Rect2
var bc := PackedVector2Array()       # centroid (mean of the ring points)
var bgrid := {}
var road_segs := []                  # [ax, az, bx, bz, hw]
var road_grid := {}
var walks := []                      # {p: PackedVector2Array, len, w}
var walk_grid := {}
var doors := PackedVector2Array()
var items := []                      # {kind, x, z, r, label}
var item_grid := {}
var short_re := RegEx.new()

var bench_mesh: ArrayMesh
var bin_mesh: ArrayMesh
var rack_mesh: ArrayMesh
var sign_mesh: ArrayMesh
var post_mesh: ArrayMesh
var text_cache := {}


func build(oo) -> void:
	o = oo
	short_re.compile("^Cleveland State University |^CSU |, CSU$| Campus at CSU.*$|/Main Classroom Building$")
	_index_buildings()
	_index_roads()
	doors = _shop_doors()
	_make_meshes()
	o.shadows("furniture_text", false)

	var count := {"bench": 0, "bin": 0, "rack": 0, "sign": 0, "post": 0}
	var named := {}                  # building index -> true: named buildings inside the campus
	for i in o.world.buildings.size():
		var b: Dictionary = o.world.buildings[i]
		if b.get("n", "") != "" and _in_poly(o.campus, bc[i].x, bc[i].y):
			named[i] = true

	# Building name signs and bike racks by the entrances: where a footpath ends at a named campus building.
	var entrances := []
	for W in walks:
		var p: PackedVector2Array = W.p
		for end in [0, p.size() - 1]:
			var e := p[end]
			var q := p[1 if end == 0 else p.size() - 2]
			var il := e.distance_to(q)
			if il == 0.0: il = 1.0
			var ix := (e.x - q.x) / il
			var iz := (e.y - q.y) / il             # carrying on past the end of the path
			var bi := -1
			for k in [0.0, 1.5, 3.0, 4.5]:
				var hit := _at(e.x + ix * k, e.y + iz * k)
				if hit >= 0 and named.has(hit):
					bi = hit
					break
			if bi < 0:
				continue
			var ox := -ix
			var oz := -iz                           # out of the building, back along the path
			var d := 0.0
			while d < 12.0 and _at(e.x + ox * d, e.y + oz * d) >= 0:
				d += 0.5
			var x := e.x + ox * (d + 2.5)
			var z := e.y + oz * (d + 2.5)
			if _at(x, z) >= 0:
				continue
			var near := false
			for en in entrances:
				if Vector2(en.x - x, en.z - z).length() < 14.0:
					near = true
					break
			if near:
				continue
			entrances.append({"x": x, "z": z, "yaw": atan2(ox, oz), "name": _short(o.world.buildings[bi].n), "ox": ox, "oz": oz})
	for e in entrances:
		var sx: float = -e.oz
		var sz: float = e.ox                       # to the side of the door
		var twin := false                          # one sign per building front
		for it in items:
			if it.kind == "sign" and it.label == e.name and Vector2(it.x - e.x, it.z - e.z).length() < 90.0:
				twin = true
				break
		if not twin and count.sign < CAP.sign and _put("sign", e.x + sx * 4.2 + e.ox * 1.5, e.z + sz * 4.2 + e.oz * 1.5, e.yaw, 1.3, e.name):
			count.sign += 1
		if count.rack < CAP.rack and _put("rack", e.x - sx * 6.0 + e.ox * 2.5, e.z - sz * 6.0 + e.oz * 2.5, e.yaw + PI / 2.0, 2.0):
			count.rack += 1

	# Benches every 40 m or so along the longer paths, set back from the edge and facing the path; a trash can by
	# every second one.
	var order := range(walks.size())
	order.sort_custom(func(a, b): return walks[a].len > walks[b].len or (walks[a].len == walks[b].len and a < b))   # stable, as JS
	var alt := 1.0
	for wi in order:
		var W: Dictionary = walks[wi]
		if W.len < 34.0 or count.bench >= CAP.bench:
			continue
		var p: PackedVector2Array = W.p
		var acc := 14.0
		for i in p.size() - 1:
			var a := p[i]
			var b := p[i + 1]
			var l := a.distance_to(b)
			if l == 0.0: l = 1.0
			var dx := (b.x - a.x) / l
			var dz := (b.y - a.y) / l
			var d := 40.0 - acc
			while d < l:
				alt = -alt
				var off: float = W.w / 2.0 + 1.1
				var x := a.x + dx * d - dz * off * alt
				var z := a.y + dz * d + dx * off * alt
				var yaw := atan2(dz * alt, -dx * alt)          # the seat looks back at the path
				if not (count.bench >= CAP.bench or _on_walk(x, z, 0.3) or not _put("bench", x, z, yaw, 1.0)):
					count.bench += 1
					if count.bench % 2 == 0 and count.bin < CAP.bin and _put("bin", x + dx * 2.8, z + dz * 2.8, yaw, 0.4):
						count.bin += 1
				d += 40.0
			acc = fmod(acc + l, 40.0)

	# Wayfinding posts where three or more paths meet, pointing at the three nearest named buildings.
	var nodes := {}
	var keys := []                                       # insertion order, as a JS Map
	for W in walks:
		for e in [W.p[0], W.p[W.p.size() - 1]]:
			var k := "%d,%d" % [_jsround(e.x / 3.0), _jsround(e.y / 3.0)]
			if not nodes.has(k):
				nodes[k] = []
				keys.append(k)
			nodes[k].append(e)
	var lists := []
	for k in keys:
		if nodes[k].size() >= 3:
			lists.append([nodes[k], lists.size()])
	lists.sort_custom(func(a, b): return a[0].size() > b[0].size() or (a[0].size() == b[0].size() and a[1] < b[1]))
	for entry in lists:
		if count.post >= CAP.post:
			break
		var at: Vector2 = entry[0][0]
		var x := at.x
		var z := at.y
		var close := false
		for it in items:
			if it.kind == "post" and Vector2(it.x - x, it.z - z).length() < 60.0:
				close = true
				break
		if close:
			continue
		var cand := []
		for bi in named:
			var d := Vector2(bc[bi].x - x, bc[bi].y - z).length()
			if d > 25.0 and d < 320.0:
				cand.append([bi, d, cand.size()])
		cand.sort_custom(func(a, b): return a[1] < b[1] or (a[1] == b[1] and a[2] < b[2]))
		var blades := []                                 # [name, heading]: one blade per name
		for c in cand:
			var nm := _short(o.world.buildings[c[0]].n)
			var dup := false
			for bl in blades:
				if bl[0] == nm:
					dup = true
			if dup:
				continue
			blades.append([nm, atan2(bc[c[0]].x - x, bc[c[0]].y - z)])
			if blades.size() == 3:
				break
		if blades.is_empty():
			continue
		for off in [Vector2(1.8, 1.8), Vector2(-1.8, 1.8), Vector2(1.8, -1.8), Vector2(-1.8, -1.8)]:
			if not _on_walk(x + off.x, z + off.y, 0.2) and _put("post", x + off.x, z + off.y, 0.0, 0.3, blades):
				count.post += 1
				break
	print("furniture: ", count, " doors kept clear: ", doors.size())


# --- where things may stand -------------------------------------------------------------------------------------

func _index_buildings() -> void:
	for i in o.world.buildings.size():
		var r := Geo.ring2d(o.world.buildings[i].r)
		var a := 0.0
		for k in r.size():
			var p := r[k]
			var q := r[(k + 1) % r.size()]
			a += p.x * q.y - q.x * p.y
		if a > 0.0:
			r.reverse()                                  # wound as world.js ring() winds it
		bpts.append(r)
		var box := Rect2(r[0], Vector2.ZERO)
		var cx := 0.0
		var cz := 0.0
		for p in r:
			box = box.expand(p)
			cx += p.x / r.size()
			cz += p.y / r.size()
		bbox.append(box)
		bc.append(Vector2(cx, cz))
		for gx in range(floori(box.position.x / CELL), floori(box.end.x / CELL) + 1):
			for gz in range(floori(box.position.y / CELL), floori(box.end.y / CELL) + 1):
				var k := Vector2i(gx, gz)
				if not bgrid.has(k):
					bgrid[k] = []
				bgrid[k].append(i)


## The first building (by index, as world.js buildingAt) containing the point, or -1.
func _at(x: float, z: float, skip := -1) -> int:
	var list = bgrid.get(Vector2i(floori(x / CELL), floori(z / CELL)))
	if list:
		for i in list:
			if i == skip:
				continue
			var b: Rect2 = bbox[i]
			if x >= b.position.x and x <= b.end.x and z >= b.position.y and z <= b.end.y and _in_poly(bpts[i], x, z):
				return i
	return -1


static func _in_poly(pts: PackedVector2Array, x: float, z: float) -> bool:
	var c := false
	var j := pts.size() - 1
	for i in pts.size():
		var a := pts[i]
		var b := pts[j]
		if (a.y > z) != (b.y > z) and x < (b.x - a.x) * (z - a.y) / (b.y - a.y) + a.x:
			c = not c
		j = i
	return c


static func _seg_dist(x: float, z: float, ax: float, az: float, bx: float, bz: float) -> float:
	var dx := bx - ax
	var dz := bz - az
	var l2 := dx * dx + dz * dz
	if l2 == 0.0: l2 = 1.0
	var t := clampf(((x - ax) * dx + (z - az) * dz) / l2, 0.0, 1.0)
	return Vector2(ax + dx * t - x, az + dz * t - z).length()


static func _grid_add(grid: Dictionary, a: Vector2, b: Vector2, pad: float, v) -> void:
	for gx in range(floori((minf(a.x, b.x) - pad) / CELL), floori((maxf(a.x, b.x) + pad) / CELL) + 1):
		for gz in range(floori((minf(a.y, b.y) - pad) / CELL), floori((maxf(a.y, b.y) + pad) / CELL) + 1):
			var k := Vector2i(gx, gz)
			if not grid.has(k):
				grid[k] = []
			grid[k].append(v)


func _index_roads() -> void:
	for r in o.world.roads:
		if r.k == "road":
			var p := Geo.ring2d(r.p)
			for i in p.size() - 1:
				var s := [p[i].x, p[i].y, p[i + 1].x, p[i + 1].y, r.w / 2.0]
				road_segs.append(s)
				_grid_add(road_grid, p[i], p[i + 1], r.w / 2.0 + 4.0, s)    # pads used are at most 3.2 m
		elif r.k == "walk":
			var p := Geo.ring2d(r.p)
			var mid := p[p.size() / 2]
			if not _in_poly(o.campus, mid.x, mid.y):
				continue
			var len := 0.0
			for i in p.size() - 1:
				len += p[i].distance_to(p[i + 1])
			var w: float = r.w if r.get("w", 0) else 2.0
			var W := {"p": p, "len": len, "w": w}
			walks.append(W)
			for i in p.size() - 1:
				_grid_add(walk_grid, p[i], p[i + 1], w / 2.0 + 1.0, [p[i].x, p[i].y, p[i + 1].x, p[i + 1].y, w / 2.0])


func _on_road(x: float, z: float, pad: float) -> bool:
	for s in road_grid.get(Vector2i(floori(x / CELL), floori(z / CELL)), []):
		if absf(x - (s[0] + s[2]) / 2.0) < 120.0 and absf(z - (s[1] + s[3]) / 2.0) < 120.0 and _seg_dist(x, z, s[0], s[1], s[2], s[3]) < s[4] + pad:
			return true
	return false


func _on_walk(x: float, z: float, pad: float) -> bool:
	for s in walk_grid.get(Vector2i(floori(x / CELL), floori(z / CELL)), []):
		if _seg_dist(x, z, s[0], s[1], s[2], s[3]) < s[4] + pad:
			return true
	return false


func _free(x: float, z: float, r: float) -> bool:
	if _at(x, z) >= 0 or _at(x + r, z) >= 0 or _at(x - r, z) >= 0 or _at(x, z + r) >= 0 or _at(x, z - r) >= 0:
		return false
	if _on_road(x, z, 1.2 + r):
		return false
	for d in doors:
		if Vector2(d.x - x, d.y - z).length() < DOOR_CLEAR:
			return false
	for it in items:
		if Vector2(it.x - x, it.z - z).length() < it.r + r + 1.2:
			return false
	return true


func _short(name: String) -> String:
	return short_re.sub(name, "", true)


static func _jsround(v: float) -> int:
	return floori(v + 0.5)                               # Math.round: halves go up


# --- the shop doors (src/places.js placement, door spot only) -----------------------------------------------------

func _shop_doors() -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in o.places.get("places", []):
		var x: float = p.at[0]
		var z: float = p.at[1]
		if p.k == "sports":
			continue                                      # a stadium has no shop front
		if String(p.get("name", "")) == "1900 Euclid Lofts":
			continue                                      # its interior (in_LOFTS_1900) has its own glass doors
		var street = null if p.get("wall", "") == "nearest" else _street_point(p.get("a", ""), x, z)
		var W := _nearest_wall(x, z, street, 40.0)
		if W.is_empty():
			continue
		var a: Vector2 = W.a
		var b: Vector2 = W.b
		var L: float = W.L
		var ux := (b.x - a.x) / L
		var uz := (b.y - a.y) / L
		var home: bool = p.k == "apartments" or p.k == "residence_hall"
		var w := minf(L - 1.0, 9.0 if home else 8.0 if p.k == "theatre" else 3.4 if p.k == "lease" else 5.2)
		var s := maxf(w / 2.0 + 0.3, minf(L - w / 2.0 - 0.3, W.t * L))
		out.append(Vector2(a.x + ux * s + W.nx * 1.2, a.y + uz * s + W.nz * 1.2))
	return out


func _street_point(address: String, x: float, z: float):
	var re := RegEx.new()
	re.compile("(?:^|\\s)((?:E|W|East|West)\\s+\\d+\\w*|[A-Z][a-z]+)\\s+(Ave|St|Rd|Blvd)\\b")
	var m := re.search(address)
	if m == null:
		return null
	var nm := m.get_string(1)
	if nm.begins_with("E ") or nm.begins_with("E\t"):
		nm = "East " + nm.substr(2)
	elif nm.begins_with("W ") or nm.begins_with("W\t"):
		nm = "West " + nm.substr(2)
	nm += " " + {"Ave": "Avenue", "St": "Street", "Rd": "Road", "Blvd": "Boulevard"}[m.get_string(2)]
	var best = null
	var bd := 120.0
	for r in o.world.roads:
		var rn: String = r.get("n", "") if r.get("n") else ""
		if rn == "" or not rn.begins_with(nm):
			continue
		var f: Array = r.p
		var i := 0
		while i + 3 < f.size():
			var ax: float = f[i] / 10.0
			var az: float = f[i + 1] / 10.0
			var dx: float = f[i + 2] / 10.0 - ax
			var dz: float = f[i + 3] / 10.0 - az
			var l2 := dx * dx + dz * dz
			if l2 == 0.0: l2 = 1.0
			var t := clampf(((x - ax) * dx + (z - az) * dz) / l2, 0.0, 1.0)
			var d := Vector2(ax + dx * t - x, az + dz * t - z).length()
			if d < bd:
				bd = d
				best = Vector2(ax + dx * t, az + dz * t)
			i += 2
	return best


func _nearest_wall(x: float, z: float, street, max_dist: float) -> Dictionary:
	var best := {}
	var bd := INF
	for bi in bpts.size():
		var bx: Rect2 = bbox[bi]
		if x < bx.position.x - 75 or x > bx.end.x + 75 or z < bx.position.y - 75 or z > bx.end.y + 75:
			continue
		var P: PackedVector2Array = bpts[bi]
		for i in P.size():
			var a := P[i]
			var b := P[(i + 1) % P.size()]
			var dx := b.x - a.x
			var dz := b.y - a.y
			var l2 := dx * dx + dz * dz
			if l2 < 16.0:
				continue                                  # skip walls under 4 m
			var t := clampf(((x - a.x) * dx + (z - a.y) * dz) / l2, 0.0, 1.0)
			var d := Vector2(a.x + dx * t - x, a.y + dz * t - z).length()
			if d > (75.0 if street != null else max_dist):
				continue
			var cost := d
			if street != null:
				var L := sqrt(l2)
				var wx := a.x + dx * t
				var wz := a.y + dz * t
				var nx := dz / L
				var nz := -dx / L
				if _in_poly(P, (a.x + b.x) / 2.0 + nx * 0.5, (a.y + b.y) / 2.0 + nz * 0.5):
					nx = -nx
					nz = -nz
				var sx: float = street.x - wx
				var sz: float = street.y - wz
				var sd := Vector2(sx, sz).length()
				if sd == 0.0: sd = 1.0
				var faces := (nx * sx + nz * sz) / sd > 0.6     # open to the street, not a light well
				if faces:
					for k in [3.0, 8.0, 14.0]:
						if _at(wx + nx * k, wz + nz * k, bi) >= 0:
							faces = false
							break
				if not faces:
					cost += 1e6 if d > max_dist else 60.0
			if cost < bd:
				bd = cost
				best = {"bi": bi, "a": a, "b": b, "t": t, "L": sqrt(l2)}
	if best.is_empty():
		return best
	var A: Vector2 = best.a
	var B: Vector2 = best.b
	var nx: float = (B.y - A.y) / best.L
	var nz: float = -(B.x - A.x) / best.L
	if _in_poly(bpts[best.bi], (A.x + B.x) / 2.0 + nx * 0.5, (A.y + B.y) / 2.0 + nz * 0.5):
		nx = -nx
		nz = -nz
	best.nx = nx
	best.nz = nz
	return best


# --- geometry -------------------------------------------------------------------------------------------------

## A box in an item's own frame: centre (ox, oy, oz), size w across (x), h up, d deep (z).
static func _box(k: PropKit, ox: float, oy: float, oz: float, w: float, h: float, d: float, hex, xf := Transform3D()) -> void:
	k.add_box(xf * Vector3(ox, oy, oz), Vector3(w, h, d) * 0.5, hex, xf.basis, 0.0, SNOW_OFF)


func _make_meshes() -> void:
	var k := PropKit.new()                                # bench: faces +z
	for sx in [-0.75, 0.75]:
		_box(k, sx, 0.22, 0, 0.07, 0.44, 0.5, IRON)
		_box(k, sx, 0.66, -0.24, 0.07, 0.46, 0.06, IRON)
	for dz in [-0.16, 0.0, 0.16]:
		_box(k, 0, 0.46, dz, 1.7, 0.04, 0.13, WOOD)
	for dy in [0.62, 0.8]:
		_box(k, 0, dy, -0.26, 1.7, 0.12, 0.04, WOOD)
	bench_mesh = k.mesh()
	k = PropKit.new()                                     # trash can
	_box(k, 0, 0.45, 0, 0.52, 0.9, 0.52, GREEN)
	_box(k, 0, 0.93, 0, 0.58, 0.07, 0.58, IRON)
	_box(k, 0, 0.74, 0.262, 0.3, 0.12, 0.01, 0x0b0d0e)
	bin_mesh = k.mesh()
	k = PropKit.new()                                     # a row of five hoops with a bike or two leaning on them
	for i in range(-2, 3):
		for dz in [-0.3, 0.3]:
			_box(k, i * 0.75, 0.42, dz, 0.05, 0.84, 0.05, STEEL)
		_box(k, i * 0.75, 0.84, 0, 0.05, 0.05, 0.65, STEEL)
	for bike in [[-1.6, 0x2e6fb0], [0.35, 0xb5412e]]:
		var i: float = bike[0]
		_box(k, i, 0.34, -0.5, 0.04, 0.62, 0.62, 0x1c1d1f)
		_box(k, i, 0.34, 0.5, 0.04, 0.62, 0.62, 0x1c1d1f)
		_box(k, i, 0.62, 0, 0.05, 0.06, 1.0, bike[1])
		_box(k, i, 0.86, -0.28, 0.12, 0.05, 0.2, 0x1c1d1f)
		_box(k, i, 0.92, 0.42, 0.42, 0.04, 0.04, 0x1c1d1f)
	rack_mesh = k.mesh()
	k = PropKit.new()                                     # a low building-name sign (lettering added per sign)
	_box(k, 0, 0.12, 0, 2.5, 0.24, 0.42, 0xb7b1a4)
	_box(k, 0, 0.72, 0, 2.3, 0.96, 0.2, GREEN)
	sign_mesh = k.mesh()
	k = PropKit.new()                                     # wayfinding post (blades added per post)
	_box(k, 0, 1.55, 0, 0.1, 3.1, 0.1, IRON)
	_box(k, 0, 3.14, 0, 0.16, 0.08, 0.16, IRON)
	post_mesh = k.mesh()


func _put(kind: String, x: float, z: float, yaw: float, r: float, extra = null) -> bool:
	if not _free(x, z, r):
		return false
	items.append({"kind": kind, "x": x, "z": z, "r": r, "label": extra if kind == "sign" else null})
	var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(x, 0, z))
	match kind:
		"bench": o.instance("furniture_benches", bench_mesh, xf)
		"bin": o.instance("furniture_bins", bin_mesh, xf)
		"rack": o.instance("furniture_racks", rack_mesh, xf)
		"sign":
			o.instance("furniture_signs", sign_mesh, xf)
			_text(xf, Vector3(0, 0.72, 0.105), 2.2, 0.41, extra, false)
			_text(xf, Vector3(0, 0.72, -0.105), 2.2, 0.41, extra, true)
		"post":
			o.instance("furniture_posts", post_mesh, Transform3D(Basis(), Vector3(x, 0, z)))
			var kit: PropKit = o.geo(Vector3(x, 0, z), "furniture_blades")
			for i in extra.size():
				var y: float = 2.82 - i * 0.3
				var bxf := Transform3D(Basis(Vector3.UP, extra[i][1] - PI / 2.0), Vector3(x, 0, z))   # the blade's long side runs toward the place
				_box(kit, 0.62, y, 0, 1.2, 0.24, 0.04, BLADE, bxf)
				_text(bxf, Vector3(0.62, y, 0.022), 1.14, 0.214, extra[i][0], false)
				_text(bxf, Vector3(0.62, y, -0.022), 1.14, 0.214, extra[i][0], true)
	return true


## White lettering on a vertical panel w x h whose centre is `c` in the item's frame `xf`, facing the frame's +z
## (or -z with `back`). Sized as the old canvas atlas sized it: 54 px in a 96 px cell, shrunk (to 20 px at least)
## until it fits 36 px short of the cell's 512 px width.
func _text(xf: Transform3D, c: Vector3, w: float, h: float, label: String, back: bool) -> void:
	var key := "%s|%f" % [label, h]
	if not text_cache.has(key):
		var px := h / 96.0
		var size := 54
		var tm := TextMesh.new()
		tm.text = label
		tm.depth = 0.0
		tm.curve_step = 5.0
		tm.pixel_size = px
		tm.font_size = size
		var limit := w * (512.0 - 36.0) / 512.0           # the cell's width maps onto the lettering quad's w
		while size > 20 and tm.get_aabb().size.x > limit:
			size -= 2
			tm.font_size = size
		var a := tm.get_mesh_arrays()
		text_cache[key] = [a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_INDEX]]
	var t: Array = text_cache[key]
	var lxf := xf * Transform3D(Basis(Vector3.UP, PI) if back else Basis(), c)
	var kit: PropKit = o.geo(xf.origin, "furniture_text")
	var vs: PackedVector3Array = t[0]
	var idx: PackedInt32Array = t[1]
	var nrm := (lxf.basis * Vector3(0, 0, 1)).normalized()
	for i in range(0, idx.size(), 3):
		kit.add_tri(lxf * vs[idx[i]], lxf * vs[idx[i + 1]], lxf * vs[idx[i + 2]], INK, 0.0, 1.0, nrm)
