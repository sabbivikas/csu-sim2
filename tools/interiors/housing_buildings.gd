extends SceneTree
## Housing interiors (overnight build, 4 Dec 2026; docs/overnight/housing.md): for every building in data/housing.json
## a lobby behind the street door (front desk, mailboxes; Residence Life room 198 in Euclid Commons), a stair to the
## second floor, a hall and corridor there, and one model unit of each listing built from its published floor plan
## (room count, beds, baths, kitchen; sizes approximate where the plan gives none). 1900 Euclid Lofts: its lobby,
## stair, elevator and corridors are tools/interiors/lofts.gd (not touched); this tool adds only the rentable 2-bedroom
## units behind the corridor doors k02 on floors 4 to 8, never apartment 301 or anything on floor 3.
##   godot --headless --path . --script res://tools/interiors/housing_buildings.gd
## Writes res://world/chunks/in_HOUSING_<ID>.scn and res://world/manifest_parts/housing.json ({chunks, homes,
## offices, doors}: scripts/features/housing.gd reads homes/offices/doors).
##
## Sources: research/housing-2026-12-04.md (CSU incoming and returning floor plan guides, listing pages, viewed 4 Dec
## 2026). The street door is where tools/outdoor/places.gd puts each place's door (Fenn Tower has no place pin yet:
## the same rule is run on a pin on its Euclid Avenue wall, integration request in docs/overnight/housing.md).
## Every zone text says what is approximate. Furniture is plain boxes and kit props.

const Kit := preload("res://tools/interiors/kit.gd")
const Places := preload("res://tools/outdoor/places.gd")

const H := 3.2                  # storey height in these buildings: approximate (no section drawings found)
const LOBBY_D := 7.2            # lobby depth from the street wall
const CORR := 2.0               # floor-2 corridor width
const ST := {"u0": -7.0, "u1": -4.2, "mid": -5.6, "v0": 0.6, "door": 2.2, "far": 5.8, "v1": 7.2}
const FENN_PIN := Vector2(257.3, 41.7)   # on Fenn Tower's Euclid Ave wall (OSM 353119792), for places.gd's rule

# Plans: w x d metres (unit-local x along the corridor, z away from it), front strip depth, bedrooms, beds per
# bedroom, baths, ensuite, kitchen, living room, washer/dryer. Sources in data/housing.json "plan".
const PLANS := {
	"fenn:double": {"w": 4.4, "d": 5.6, "front": 1.9, "rooms": [2], "baths": 1, "ensuite": false, "kitchen": false, "living": false, "wd": false},
	"fenn:quad": {"w": 8.4, "d": 6.4, "front": 2.6, "rooms": [2, 2], "baths": 2, "ensuite": false, "kitchen": false, "living": true, "wd": false},
	"ec:4bd2ba": {"w": 13.6, "d": 7.0, "front": 3.6, "rooms": [1, 1, 1, 1], "baths": 2, "ensuite": false, "kitchen": true, "living": true, "wd": false},
	"edge:4bd4ba": {"w": 14.0, "d": 9.0, "front": 3.8, "rooms": [1, 1, 1, 1], "baths": 4, "ensuite": true, "kitchen": true, "living": true, "wd": true},
	"langston:4bd4ba": {"w": 14.0, "d": 10.0, "front": 4.2, "rooms": [1, 1, 1, 1], "baths": 4, "ensuite": true, "kitchen": true, "living": true, "wd": true},
	"lumen:vignette": {"w": 12.4, "d": 8.4, "front": 3.8, "rooms": [2, 2], "baths": 2, "ensuite": true, "kitchen": true, "living": true, "wd": true},
	"towerpress:3br": {"w": 14.0, "d": 10.0, "front": 4.4, "rooms": [2, 1, 1], "baths": 2, "ensuite": false, "kitchen": true, "living": true, "wd": false},
	"grand:1br": {"w": 8.0, "d": 7.6, "front": 3.6, "rooms": [2], "baths": 1, "ensuite": false, "kitchen": true, "living": true, "wd": false},
	"ustudios:studio": {"w": 6.0, "d": 7.0, "front": 2.6, "rooms": [], "baths": 1, "ensuite": false, "kitchen": true, "living": false, "wd": false},
	"lofts:2br": {"w": 10.2, "d": 9.8, "front": 4.2, "rooms": [2, 2], "baths": 2, "ensuite": true, "kitchen": true, "living": true, "wd": true},
}
# Looks (no photo references for these interiors: plain choices, said in each zone text).
const LOOK := {
	"fenn": {"wall": 0xe8e3d6, "accent": 0x00674b, "floor": "terrazzo", "floor_col": 0xcfc6b2, "apt_floor": "vct", "apt_col": 0xcfc8b8},
	"ec": {"wall": 0xe6e1d3, "accent": 0x00674b, "floor": "vct", "floor_col": 0xd4cfc2, "apt_floor": "vct", "apt_col": 0xc9c2b2},
	"edge": {"wall": 0xe4e4e0, "accent": 0x3a4a5a, "floor": "wood", "floor_col": 0x8c6a4a, "apt_floor": "wood", "apt_col": 0x9a7a5a},
	"langston": {"wall": 0xe6e2da, "accent": 0x5a4a3a, "floor": "wood", "floor_col": 0x7a5c40, "apt_floor": "wood", "apt_col": 0x8f7050},
	"lumen": {"wall": 0xeae8e2, "accent": 0x2a2a30, "floor": "terrazzo", "floor_col": 0xbdb8ae, "apt_floor": "wood", "apt_col": 0xa08466},
	"towerpress": {"wall": 0xd9d2c6, "accent": 0x7a3a2a, "floor": "plain", "floor_col": 0x8a8780, "apt_floor": "wood", "apt_col": 0x8a6a48},
	"grand": {"wall": 0xe9e2d0, "accent": 0x6a4a2a, "floor": "terrazzo", "floor_col": 0xd8cfbc, "apt_floor": "wood", "apt_col": 0x9a7650},
	"ustudios": {"wall": 0xe2ded4, "accent": 0x4a5a4a, "floor": "vct", "floor_col": 0xc9c4b6, "apt_floor": "vct", "apt_col": 0xc4bcaa},
	"lofts": {"wall": 0xd9cdb8, "accent": 0x4a3526, "floor": "wood", "floor_col": 0x8f8a84, "apt_floor": "wood", "apt_col": 0x8f8a84},
}
const BLANKETS := [0x9c4a3a, 0x3d6a8a, 0x70785a, 0x8a6aa0, 0xb8894a, 0x4f7f78]
const WOOD := 0x7a5a3a
const COUNTER := 0x3b3d40
const CAB := 0xb7926a
const STEEL := 0xd9dadb
const TILE := 0xd6d0c4
const WHITE := 0xf4f3ef

var data := {}
var F: Transform3D              # building frame -> world (u along the street wall, v inward, y up)
var K                           # kit of the current part
var parts := {}
var order: Array = []
var zones: Array = []
var entrances: Array = []
var S := {"ou": 0.0, "ov": 0.0, "sx": 1.0, "sz": 1.0}    # unit-local frame inside the building frame
var Y0 := 0.0                   # floor height of the unit being built
var homes := {}
var offices: Array = []
var doors: Array = []
var chunks: Array = []
var _bed_no := 0
var _ring := PackedVector2Array()
var _report: Array = []
var SD := 1.0                   # 1: stair on the west (-u) side of the lobby; -1: everything mirrored (stair east)


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/housing.json"))
	var placed := _place_doors()
	for b in data.buildings:
		var id: String = b.id
		var types := []
		for t in data.types:
			if t.building == id:
				types.append(t)
		_reset()
		if id == "lofts":
			_lofts(b, types)
		else:
			if not placed.has(id):
				push_warning("housing: no street door for " + id)
				continue
			_building(b, types, placed[id])
		chunks.append(_save("in_HOUSING_" + id.to_upper(), b))
	var part := {"about": "Housing interiors: lobbies, stairs, corridors and one model unit per listing (tools/interiors/housing_buildings.gd, docs/overnight/housing.md)",
		"chunks": chunks, "homes": homes, "offices": offices, "doors": doors}
	var f := FileAccess.open("res://world/manifest_parts/housing.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(part, "\t", true))
	f.close()
	for r in _report:
		print(r)
	print("HOUSING baked %d chunks in %d ms" % [chunks.size(), Time.get_ticks_msec() - t0])
	quit()


func _reset() -> void:
	SD = 1.0
	parts = {}
	order = []
	zones = []
	entrances = []
	S = {"ou": 0.0, "ov": 0.0, "sx": 1.0, "sz": 1.0}
	Y0 = 0.0


# --- where the doors are (places.gd's own rule) -------------------------------------------------------------------

func _place_doors() -> Dictionary:
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var places: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/places.json"))
	var list: Array = places.places.duplicate()
	var have_fenn := false
	for p in list:
		if p.n == "Fenn Tower":
			have_fenn = true
	if not have_fenn:
		list.append({"n": "Fenn Tower", "k": "residence_hall", "at": [FENN_PIN.x, FENN_PIN.y], "a": "2401 Euclid Ave"})
	var pl := Places.new()
	var out := {}
	var laid: Array = pl.layout({"world": world, "places": {"places": list}})
	for b in data.buildings:
		for q in laid:
			if q.n == b.name and q.get("spot") != null:
				out[b.id] = q
	return out


# --- frames and helpers -----------------------------------------------------------------------------------------------

func P(u: float, v: float) -> Vector2:
	var p := F * Vector3(SD * u, 0, v)
	return Vector2(p.x, p.z)


func W3(u: float, y: float, v: float) -> Vector3:
	return F * Vector3(SD * u, y, v)


## Unit-local (x, z) -> building (u, v).
func L(x: float, z: float) -> Vector2:
	return Vector2(S.ou + S.sx * x, S.ov + S.sz * z)


func at(u: float, y: float, v: float, du: float, dv: float) -> Transform3D:
	var z := (F.basis * Vector3(SD * du, 0, dv)).normalized()
	var x := Vector3(z.z, 0, -z.x)
	return Transform3D(Basis(x, Vector3.UP, z), W3(u, y, v) + z * 0.004)


## A frame at unit-local (x, z), floor Y0 + y, facing local direction (dx, dz).
func atl(x: float, y: float, z: float, dx: float, dz: float) -> Transform3D:
	var p := L(x, z)
	return at(p.x, Y0 + y, p.y, S.sx * dx, S.sz * dz)


func B(u0: float, u1: float, y0: float, y1: float, v0: float, v1: float, col, collide := false, finish := 1.0, glow := 0.0) -> void:
	K.box(F, Vector3(minf(SD * u0, SD * u1), y0, minf(v0, v1)), Vector3(maxf(SD * u0, SD * u1), y1, maxf(v0, v1)), col, finish, glow, collide)


## A box in unit-local coordinates, heights above Y0.
func BL(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col, collide := false, finish := 1.0, glow := 0.0) -> void:
	var a := L(x0, z0)
	var b := L(x1, z1)
	B(a.x, b.x, Y0 + y0, Y0 + y1, a.y, b.y, col, collide, finish, glow)


## A wall in unit-local coordinates from (x0, z0) to (x1, z1); openings [[t0, t1, lo, hi]] along it from its start.
func WLL(x0: float, z0: float, x1: float, z1: float, y0: float, y1: float, col, openings := []) -> void:
	var a := L(x0, z0)
	var b := L(x1, z1)
	var ops := []
	for o in openings:
		ops.append([o[0], o[1], Y0 + y0 + o[2], Y0 + y0 + o[3]])
	K.wall(P(a.x, a.y), P(b.x, b.y), Y0 + y0, Y0 + y1, col, ops, true)


func rect(u0: float, u1: float, v0: float, v1: float) -> PackedVector2Array:
	var r := PackedVector2Array([P(minf(u0, u1), minf(v0, v1)), P(maxf(u0, u1), minf(v0, v1)), P(maxf(u0, u1), maxf(v0, v1)), P(minf(u0, u1), maxf(v0, v1))])
	if SD < 0.0:                 # keep the world winding (one-sided collision faces) when mirrored
		r.reverse()
	return r


func rect_l(x0: float, x1: float, z0: float, z1: float) -> PackedVector2Array:
	var a := L(x0, z0)
	var b := L(x1, z1)
	return rect(a.x, b.x, a.y, b.y)


func zone_poly(poly: PackedVector2Array, y0: float, y1: float, text: String, open := false) -> void:
	zones.append({"poly": poly, "y0": y0, "y1": y1, "text": text, "open": open})


func _part(name: String, r: Vector2) -> void:
	if not parts.has(name):
		parts[name] = {"kit": Kit.new(), "range": r}
		order.append(name)
	K = parts[name].kit


func _ramp(u0: float, u1: float, va: float, ya: float, vb: float, yb: float) -> void:
	if SD < 0.0:
		var tu := u0
		u0 = u1
		u1 = tu
	var a := W3(u0, ya, va)
	var b := W3(u1, ya, va)
	var c := W3(u1, yb, vb)
	var d := W3(u0, yb, vb)
	K.faces.append_array(PackedVector3Array([a, b, c, a, c, d]))


func _inside(u: float, v: float) -> bool:
	var p := P(u, v)
	return Places.in_poly(_ring, p.x, p.y)


func _rect_inside(u0: float, u1: float, v0: float, v1: float, m := 0.4) -> bool:
	var nu := int(ceil((u1 - u0) / 1.0))
	var nv := int(ceil((v1 - v0) / 1.0))
	for i in nu + 1:
		for j in nv + 1:
			var u := lerpf(u0 + m, u1 - m, float(i) / maxf(1, nu))
			var v := lerpf(v0 + m, v1 - m, float(j) / maxf(1, nv))
			if not _inside(u, v):
				return false
	return true


func _label(t: Transform3D, p: Vector3, s: String, h: float, col := Color(0.95, 0.93, 0.88)) -> Label3D:
	return K.text(t, p, s, h, col)


# --- a building --------------------------------------------------------------------------------------------------------

func _building(b: Dictionary, types: Array, q: Dictionary) -> void:
	var sp: Dictionary = q.spot
	_ring = sp.B.pts
	var c: Vector2 = sp.o
	var u2: Vector2 = sp.u
	var inward := -Vector2(sp.n)
	# A proper rotation: X x Y = Z, i.e. inward = (-u.y, u.x); else run u the other way.
	if Vector2(-u2.y, u2.x).dot(inward) < 0.0:
		u2 = -u2
	F = Transform3D(Basis(Vector3(u2.x, 0, u2.y), Vector3.UP, Vector3(inward.x, 0, inward.y)), Vector3(c.x, 0, c.y))
	var look: Dictionary = LOOK[b.id]
	var wtot := 0.0
	for t in types:
		wtot += float(PLANS["%s:%s" % [b.id, t.id]].w) + 0.2
	var dmax := 0.0
	for t in types:
		dmax = maxf(dmax, float(PLANS["%s:%s" % [b.id, t.id]].d))
	var vc := LOBBY_D
	var vu := vc + CORR
	var east := 8.4 if b.id == "ec" else 4.2
	# Which side the stair goes (the lobby must hold the door), then where along the corridor the units go: as
	# close to centred as the footprint allows.
	var start := -wtot / 2.0
	var fits := false
	var core_ok := false
	var moved := 0.0
	var F0 := F
	# Try the sign's door first; a building whose wing there is too narrow gets its entrance further along the same
	# wall (Euclid Commons: Residence Life is at its north entrance; the sign's door is on a narrow wing).
	# Candidate frames: the sign's door wall shifted along, then every long enough outline edge (nearest first).
	var cands := []
	for i in range(0, 90):
		for sg in ([1.0] if i == 0 else [1.0, -1.0]):
			cands.append([F0.basis, F0.origin + F0.basis.x * (sg * i), sg * i])
	var extra := []
	for i in _ring.size():
		var pa: Vector2 = _ring[i]
		var pb: Vector2 = _ring[(i + 1) % _ring.size()]
		var len := pa.distance_to(pb)
		if len < 10.0:
			continue
		var ud := (pb - pa) / len
		var t := 5.0
		while t <= len - 5.0:
			var o := pa + ud * t
			var nrm := Vector2(-ud.y, ud.x)
			if Places.in_poly(_ring, o.x + nrm.x * 0.6, o.y + nrm.y * 0.6):
				nrm = -nrm
			var inw := -nrm
			var uu := ud
			if Vector2(-uu.y, uu.x).dot(inw) < 0.0:
				uu = -uu
			extra.append([Basis(Vector3(uu.x, 0, uu.y), Vector3.UP, Vector3(inw.x, 0, inw.y)), Vector3(o.x, 0, o.y), o.distance_to(c)])
			t += 1.0
	extra.sort_custom(func(p, q): return p[2] < q[2])
	cands.append_array(extra)
	for cd in cands:
		F = Transform3D(cd[0], cd[1])
		SD = 1.0
		if not (_inside(0.0, 0.6) and not _inside(0.0, -0.6)):
			continue
		for sd in [1.0, -1.0]:
			SD = sd
			core_ok = _rect_inside(ST.u0 - 0.1, east, 0.3, LOBBY_D)
			if not core_ok:
				continue
			for k in 41:
				var off := (k / 2) * 1.0 * (1.0 if k % 2 == 0 else -1.0)
				var s0 := -wtot / 2.0 + off
				if _rect_inside(s0, s0 + wtot, vu, vu + dmax) and _rect_inside(minf(s0, ST.u0), maxf(s0 + wtot, 4.2), vc, vu):
					start = s0
					fits = true
					break
			if fits:
				break
		if fits:
			moved = (Vector2(F.origin.x, F.origin.z) - c).length()
			break
	if not fits:
		F = F0
	if moved != 0.0:
		var o := Vector2(F.origin.x, F.origin.z)
		_report.append("  %s: entrance %.0f m from the sign's door, at (%.1f, %.1f)" % [b.name, moved, o.x, o.y])
		c = o
	if not fits:
		SD = 1.0
		if OS.get_cmdline_user_args().has("--grid"):
			for vv in range(0, 24):
				var line := ""
				for uu in range(-14, 15):
					line += "#" if _inside(uu, vv + 0.5) else "."
				print("%2d %s" % [vv, line])
	var umin := INF
	var umax := -INF
	var vmax := -INF
	for p in _ring:
		var lp := F.affine_inverse() * Vector3(p.x, 0, p.y)
		umin = minf(umin, lp.x)
		umax = maxf(umax, lp.x)
		vmax = maxf(vmax, lp.z)
	_report.append("  %s: door (%.1f, %.1f), outline u %.1f..%.1f v ..%.1f; stair %s; units %.1f m wide x %.1f m deep at u %.1f: %s; lobby and stair inside: %s" % [b.name, c.x, c.y, umin, umax, vmax, "west" if SD > 0 else "east (mirrored)", wtot, dmax, start, "fits" if fits else "DOES NOT FIT the OSM outline", core_ok])
	_part("F1", Vector2(-3.0, H - 0.4))
	_lobby(b, look)
	_part("Core", Vector2.ZERO)
	_stair(b, look)
	_part("F2", Vector2(H - 2.2, 2.0 * H - 0.4))
	# A walking path from the lobby up the stair to the floor-2 corridor (tours and tests).
	var path := []
	for pq in [[0.0, 0.0, 3.0], [-3.2, 0.0, 1.4], [-4.9, 0.0, 1.4], [-4.9, H / 2.0, 6.4], [-6.3, H / 2.0, 6.4], [-6.3, H, 1.4], [-3.2, H, 1.4], [-3.2, H, LOBBY_D + 1.0]]:
		path.append(_a(W3(pq[0], pq[1], pq[2])))
	doors[doors.size() - 1]["path"] = path
	var cu0 := minf(start, ST.u0)
	var cu1 := maxf(start + wtot, 4.2)
	_upper(b, look, cu0, cu1)
	# The corridor's far wall is the units' own corridor walls; close it where no unit is (the stair end, the far end
	# and the slots between units), or the corridor opens onto the outside (fuzz test, 4 Dec 2026).
	var wc: int = look.wall
	if start + 0.1 > cu0 + 0.01:
		K.wall(P(cu0, vu), P(start + 0.12, vu), H, 2.0 * H - 0.3, wc, [], true)
	if start + wtot - 0.1 < cu1 - 0.01:
		K.wall(P(start + wtot - 0.12, vu), P(cu1, vu), H, 2.0 * H - 0.3, wc, [], true)
	var x := start
	for t in types:
		var key := "%s:%s" % [b.id, t.id]
		var pl: Dictionary = PLANS[key]
		S = {"ou": x + 0.1, "ov": vu, "sx": 1.0, "sz": 1.0}
		Y0 = H
		_unit(b, t, pl, look, key)
		S = {"ou": 0.0, "ov": 0.0, "sx": 1.0, "sz": 1.0}
		Y0 = 0.0
		x += float(pl.w) + 0.2
		if x < start + wtot - 0.1:   # the slot to the next unit
			K.wall(P(x - 0.12, vu), P(x + 0.12, vu), H, 2.0 * H - 0.3, wc, [], true)
	# A collision-only lid at the floor-2 ceilings (both faces): floor 3 is not built, and a probe that climbed the
	# furniture walked out over the wall tops (fuzz test, 4 Dec 2026).
	var lu0 := minf(cu0, ST.u0) - 0.3
	var lu1 := cu1 + 0.3
	var ly := 2.0 * H - 0.3
	var la := W3(lu0, ly, 0.0)
	var lb := W3(lu1, ly, 0.0)
	var lc := W3(lu1, ly, vu + dmax + 0.3)
	var ld := W3(lu0, ly, vu + dmax + 0.3)
	K.faces.append_array(PackedVector3Array([la, lb, lc, la, lc, ld, la, lc, lb, la, ld, lc]))


func _lobby(b: Dictionary, look: Dictionary) -> void:
	var yc := H - 0.3
	var east := 8.4 if b.id == "ec" else 4.2
	K.flooring(rect(-4.1, 4.1, 0.25, LOBBY_D), 0.02, look.floor, look.floor_col, true, 0.5)
	K.ceiling(rect(-4.1, 4.1, 0.25, LOBBY_D), yc, "plain", 0xf1efe8)
	var ap := rect(-2.2, 2.2, -3.2, 0.25)                 # the doorstep apron: collision only
	K.faces.append_array(PackedVector3Array([_v3(ap[0], 0.02), _v3(ap[1], 0.02), _v3(ap[2], 0.02), _v3(ap[0], 0.02), _v3(ap[2], 0.02), _v3(ap[3], 0.02)]))
	# Street wall with glass double doors standing open.
	K.wall(P(-4.2, 0.35), P(4.2, 0.35), 0.0, yc, look.wall, [[3.2, 5.2, 0.0, 2.5]], true)
	K.door(at(0.0, 0.0, 0.35, 0, 1), {"w": 2.0, "h": 2.5, "double": true, "glass_door": true, "open": 90.0, "swing_in": true, "leaf": 0x2b2b2b, "frame": 0x2b2b2b})
	K.exit_sign(at(0.0, 0.0, 0.36, 0, 1), {"y": 2.62})
	# West: the stair door. East: Residence Life 198 (Euclid Commons) or a plain wall. Back: elevator and staff door.
	K.wall(P(-4.1, 0.3), P(-4.1, LOBBY_D + 0.1), 0.0, yc, look.wall, [[0.45, 1.75, 0.0, 2.2]], true)
	K.door(at(-4.1, 0.0, 1.4, 1, 0), {"w": 1.3, "h": 2.2, "open": 100.0, "swing_in": true, "hinge": "right" if SD > 0.0 else "left", "leaf": WOOD, "vision": false})
	K.box(at(-4.1, 0.0, 1.4, 1, 0), Vector3(-0.4, 2.3, 0.0), Vector3(0.4, 2.5, 0.012), look.accent)
	_label(at(-4.1, 0.0, 1.4, 1, 0), Vector3(0, 2.4, 0.014), "STAIRS", 0.06)
	if b.id == "ec":
		K.wall(P(4.1, 0.3), P(4.1, LOBBY_D + 0.1), 0.0, yc, look.wall, [[2.0, 3.0, 0.0, 2.15]], true)
		K.door(at(4.1, 0.0, 2.8, -1, 0), {"w": 1.0, "h": 2.15, "open": 95.0, "swing_in": true, "number": "EC 198"})
		var ws := at(4.1, 0.0, 5.0, -1, 0)
		K.box(ws, Vector3(-0.9, 1.6, 0.0), Vector3(0.9, 2.2, 0.03), look.accent)
		_label(ws, Vector3(0, 2.0, 0.032), "RESIDENCE LIFE", 0.08)
		_label(ws, Vector3(0, 1.78, 0.032), "Room 198  ·  Housing office", 0.05)
		_res_life(look, yc)
	else:
		K.wall(P(4.1, 0.3), P(4.1, LOBBY_D + 0.1), 0.0, yc, look.wall, [], true)
	K.wall(P(-4.2, LOBBY_D), P(4.2, LOBBY_D), 0.0, yc, look.wall, [[1.4, 2.4, 0.0, 2.15]], true)
	K.door(at(-2.3, 0.0, LOBBY_D, 0, -1), {"w": 1.0, "h": 2.15, "leaf": WOOD, "vision": false})
	_label(at(-2.3, 0.0, LOBBY_D, 0, -1), Vector3(0, 2.3, 0.0), "STAFF ONLY", 0.05, Color(0.3, 0.3, 0.3))
	if int(b.floors) > 3:
		# Elevator doors (closed: the stair is the walkable way to floor 2; the car is not built).
		var et := at(2.0, 0.0, LOBBY_D, 0, -1)
		K.box(et, Vector3(-0.66, 0.0, 0.0), Vector3(0.66, 2.3, 0.02), 0x9a9c9e)
		K.box(et, Vector3(-0.6, 0.0, 0.02), Vector3(-0.005, 2.2, 0.03), STEEL)
		K.box(et, Vector3(0.005, 0.0, 0.02), Vector3(0.6, 2.2, 0.03), STEEL)
		K.box(et, Vector3(0.8, 1.0, 0.0), Vector3(0.92, 1.25, 0.02), 0x1c1c1e)
		K.box(et, Vector3(-0.2, 2.4, 0.0), Vector3(0.2, 2.65, 0.012), 0x1c1a18)
		_label(et, Vector3(0, 2.52, 0.013), "1-%d" % int(b.floors), 0.09, Color(0.95, 0.85, 0.63))
	# Front desk (a hall desk on campus, the leasing desk off campus), mailboxes, a name board, a bench.
	# Flush with the west wall: a 0.55 m slot between them wedged the player (fuzz test, 4 Dec 2026).
	B(-4.05, -1.2, 0.0, 1.05, 3.2, 4.0, WOOD, true)
	B(-4.05, -1.12, 1.05, 1.1, 3.12, 4.08, COUNTER)
	K.place("chair_class", Transform3D(F.basis.rotated(Vector3.UP, PI), W3(-2.4, 0.0, 4.6)))
	var dt := at(-2.4, 0.0, 4.02, 0, -1)
	_label(dt, Vector3(0, 0.75, 0.0), ("FRONT DESK" if b.campus else "LEASING OFFICE"), 0.07, Color(0.92, 0.9, 0.85))
	if not b.campus:
		offices.append({"name": b.name + " leasing", "kind": b.id, "at": _a(W3(-2.4, 0.0, 2.6))})
	var mt := at(-4.1, 0.0, 5.05, 1, 0)
	K.box(mt, Vector3(-1.0, 0.85, 0.0), Vector3(1.0, 1.75, 0.03), 0x6f6a5a)
	for i in 24:
		var mx := -0.95 + (i % 8) * 0.24
		var my := 0.9 + int(i / 8) * 0.28
		K.box(mt, Vector3(mx, my, 0.03), Vector3(mx + 0.22, my + 0.24, 0.04), 0xa9a58f)
	_label(mt, Vector3(0, 1.85, 0.01), "MAIL", 0.06)
	var nb := at(0.0, 0.0, LOBBY_D, 0, -1)
	K.box(nb, Vector3(-1.0, 2.4, 0.0), Vector3(1.0, 2.85, 0.03), look.accent)
	_label(nb, Vector3(0, 2.62, 0.032), str(b.name).to_upper(), 0.11)
	K.place("bench", Transform3D(F.basis.rotated(Vector3.UP, -SD * PI / 2.0), W3(3.55, 0.0, 4.6)))
	K.notice_board(at(4.1, 0.0, 1.6, -1, 0) if b.id != "ec" else at(-4.1, 0.0, 6.6, 1, 0), {"w": 1.0, "h": 0.7, "y": 1.1, "papers": 5, "seed": int(b.floors)})
	for v in [2.2, 5.2]:
		B(-0.3, 0.3, yc - 0.03, yc, v - 0.3, v + 0.3, 0xfff3d6, false, 1.0, 1.5)
	var src := "CSU Residence Life (2026-27 rates and floor plan guides)" if b.campus else "listing pages"
	zone_poly(rect(-4.1, 4.1, 0.25, 3.0), -0.5, yc, "%s lobby by the street door (%s). Built plain: no photo of this lobby was used; size, colours, desk and mailboxes are approximate (house style). Sources for the building: %s, viewed 4 Dec 2026." % [b.name, b.address, src], true)
	zone_poly(rect(-4.1, 4.1, 3.0, LOBBY_D), -0.5, yc, "%s lobby: %s, the stair to floor 2 (west door)%s. Approximate (no plan of the lobby found)." % [b.name, "front desk" if b.campus else "leasing desk (where you sign)", ", the elevator doors (car not built)" if int(b.floors) > 3 else ""])
	var near := rect(-0.9, 0.9, -0.4, 1.6)
	var far := rect(-2.0, 2.0, -2.9, -1.3)
	zone_poly(rect(-1.0, 1.0, -3.2, 0.25), -0.5, 3.0, "%s street door: where the outdoor sign's door is (tools/outdoor/places.gd)." % b.name, true)
	var out := (F.basis * Vector3(0, 0, -1)).normalized() * 1.6
	entrances.append({"name": b.name, "near": near, "far": far, "hours": "", "at": W3(0.0, 0.05, -1.6),
		"portal": Vector4(F.origin.x, F.origin.z, out.x, out.z), "portal_y": Vector3(0.0, 2.55, 1.05)})
	doors.append({"building": b.id, "street": _a(W3(0.0, 0.0, -1.6)), "lobby": _a(W3(0.0, 0.0, 3.0))})


func _res_life(look: Dictionary, yc: float) -> void:
	# Euclid Commons room 198, Residence Life (CSU: the housing office is in Euclid Commons room 198, north entrance).
	K.flooring(rect(4.15, 8.3, 0.3, LOBBY_D), 0.02, "carpet", Kit.CARPET_CHARCOAL)
	K.ceiling(rect(4.15, 8.3, 0.3, LOBBY_D), yc, "lay_in_led")
	K.wall(P(4.1, 0.35), P(8.4, 0.35), 0.0, yc, look.wall, [], true)
	K.wall(P(8.3, 0.3), P(8.3, LOBBY_D + 0.1), 0.0, yc, look.wall, [], true)
	K.wall(P(4.1, LOBBY_D), P(8.4, LOBBY_D), 0.0, yc, look.wall, [], true)
	B(4.8, 7.8, 0.0, 1.05, 4.0, 4.7, WOOD, true)          # the counter
	B(4.75, 7.85, 1.05, 1.1, 3.95, 4.75, COUNTER)
	for x in [5.5, 7.1]:
		K.place("chair_class", Transform3D(F.basis, W3(x, 0.0, 5.4)))
		K.place("chair_class", Transform3D(F.basis.rotated(Vector3.UP, PI), W3(x, 0.0, 3.3)))
	K.place("shelf", Transform3D(F.basis.rotated(Vector3.UP, -SD * PI / 2.0), W3(8.25, 0.0, 2.0)))
	K.place("table", Transform3D(F.basis, W3(5.3, 0.0, 1.5)))
	var ws := at(6.2, 0.0, LOBBY_D, 0, -1)
	K.box(ws, Vector3(-1.3, 1.5, 0.0), Vector3(1.3, 2.3, 0.03), look.accent)
	_label(ws, Vector3(0, 2.05, 0.032), "RESIDENCE LIFE · EC 198", 0.09)
	_label(ws, Vector3(0, 1.75, 0.032), "Fenn Tower · Euclid Commons · The Edge · The Langston", 0.045)
	K.clock(at(8.3, 0.0, 4.2, -1, 0), {"y": 2.3, "live": true})
	B(6.0, 6.4, yc - 0.03, yc, 3.6, 4.0, 0xfff3d6, false, 1.0, 1.5)
	offices.append({"name": "Residence Life (Euclid Commons 198)", "kind": "campus", "at": _a(W3(6.2, 0.0, 3.2))})
	zone_poly(rect(4.15, 8.3, 0.3, LOBBY_D), -0.5, yc, "Residence Life, Euclid Commons room 198: where CSU housing is signed. The room number and that the office is in Euclid Commons (north entrance) are from csuohio.edu (viewed 4 Dec 2026); its size, counter and furniture are approximate (no photo used).")


func _stair(b: Dictionary, look: Dictionary) -> void:
	var top := 2.0 * H
	K.wall(P(-7.1, ST.v0 - 0.2), P(-7.1, ST.v1 + 0.1), 0.0, top, 0xe9e2d2, [], true)
	K.wall(P(-7.2, ST.v0 - 0.15), P(-4.1, ST.v0 - 0.15), 0.0, top, 0xe9e2d2, [], true)
	K.wall(P(-7.2, ST.v1 + 0.05), P(-4.1, ST.v1 + 0.05), 0.0, top, 0xe9e2d2, [], true)
	var run: float = ST.far - ST.door
	for k in 2:
		var y0 := k * H
		K.flooring(rect(ST.u0, ST.u1, ST.v0, ST.door), y0 + 0.01, "plain", 0xe4e0d6)
		B(ST.u0, ST.u1, y0 - 0.25, y0, ST.v0, ST.door, 0xf1efe8)
		if k == 0:
			B(ST.u0, ST.mid, 0.0, 1.0, ST.door - 0.04, ST.door + 0.04, WOOD, true)
		else:
			B(ST.mid, ST.u1, y0, y0 + 1.0, ST.door - 0.04, ST.door + 0.04, WOOD, true)
			break
		var yh := y0 + H / 2.0
		K.flooring(rect(ST.u0, ST.u1, ST.far, ST.v1), yh, "plain", 0xe4e0d6)
		B(ST.u0, ST.u1, yh - 0.25, yh, ST.far, ST.v1, 0xf1efe8)
		var rise := H / 20.0
		# The steps are what you see; the ramps under them are what you walk on. Steps baked solid
		# (tools/bake_collision.gd) would leave 16 cm risers the player can't climb, so they stay out of the bake.
		var was: bool = K.k.collide
		K.k.collide = false
		for i in 10:
			var a: float = ST.door + i * run / 10.0
			var col := 0xdedad0 if i % 2 else 0xd2cdc2
			B(ST.mid + 0.05, ST.u1, y0 + i * rise - 0.15, y0 + (i + 1) * rise, a, a + run / 10.0, col)
			var bb: float = ST.far - (i + 1) * run / 10.0
			B(ST.u0, ST.mid - 0.05, yh + i * rise - 0.15, yh + (i + 1) * rise, bb, bb + run / 10.0, col)
		K.k.collide = was
		_ramp(ST.mid + 0.05, ST.u1, ST.door, y0, ST.far, yh)
		_ramp(ST.u0, ST.mid - 0.05, ST.far, yh, ST.door, y0 + H)
		K.wall(P(ST.mid, ST.door + 0.3), P(ST.mid, ST.far), y0, y0 + H, 0xe9e2d2, [], true)
		B(ST.mid - 0.05, ST.mid + 0.05, y0 + H, y0 + H + 0.06, ST.door + 0.3, ST.far, WOOD)
		B(ST.u0 + 0.6, ST.u0 + 1.2, y0 + 2.6, y0 + 2.63, 3.6, 4.2, 0xfff0cf, false, 1.0, 1.6)
	K.ceiling(rect(ST.u0, ST.u1, ST.v0, ST.v1), top - 0.3, "plain", 0xf1efe8)
	zone_poly(rect(ST.u0, ST.u1, ST.v0 - 0.1, ST.v1), -0.5, top, "%s stair, ground floor to floor 2 (the floors above are not built). Switchback stair: approximate (no stair plan found); %s." % [b.name, "the building has %d floors and elevators" % int(b.floors) if int(b.floors) > 3 else "a low-rise building"])


func _upper(b: Dictionary, look: Dictionary, cu0: float, cu1: float) -> void:
	var y0 := H
	var yc := 2.0 * H - 0.3
	var vu := LOBBY_D + CORR
	# Hall over the lobby, opening onto the corridor that runs past the units.
	K.flooring(rect(-4.1, 4.1, 0.25, LOBBY_D), y0, look.apt_floor if look.floor == "wood" else "carpet", Kit.CARPET_CHARCOAL if look.floor != "wood" else look.floor_col)
	K.ceiling(rect(-4.1, 4.1, 0.25, LOBBY_D), yc, "plain", 0xf1efe8)
	K.wall(P(-4.2, 0.35), P(4.2, 0.35), y0, yc, look.wall, [], true)
	K.wall(P(-4.1, 0.3), P(-4.1, LOBBY_D), y0, yc, look.wall, [[0.45, 1.75, 0.0 + y0, 2.2 + y0]], true)
	K.door(at(-4.1, y0, 1.4, 1, 0), {"w": 1.3, "h": 2.2, "open": 100.0, "swing_in": true, "hinge": "right" if SD > 0.0 else "left", "leaf": WOOD, "vision": false})
	K.wall(P(4.1, 0.3), P(4.1, LOBBY_D), y0, yc, look.wall, [], true)
	K.notice_board(at(4.1, y0, 3.5, -1, 0), {"w": 1.0, "h": 0.7, "y": 1.15, "papers": 4, "seed": 7})
	K.exit_sign(at(-4.1, y0, 1.4, 1, 0), {"y": 2.62})
	# Corridor.
	K.flooring(rect(cu0, cu1, LOBBY_D, vu), y0, "carpet", Kit.CARPET_CHARCOAL)
	K.ceiling(rect(cu0, cu1, LOBBY_D, vu), yc, "plain", 0xf1efe8)
	if cu0 < -4.1:
		K.wall(P(cu0 - 0.1, LOBBY_D), P(-4.1, LOBBY_D), y0, yc, look.wall, [], true)
	if cu1 > 4.1:
		K.wall(P(4.1, LOBBY_D), P(cu1 + 0.1, LOBBY_D), y0, yc, look.wall, [], true)
	K.wall(P(cu0, LOBBY_D - 0.1), P(cu0, vu + 0.1), y0, yc, look.wall, [], true)
	K.wall(P(cu1, LOBBY_D - 0.1), P(cu1, vu + 0.1), y0, yc, look.wall, [], true)
	var u := cu0 + 2.0
	while u < cu1:
		B(u - 0.15, u + 0.15, yc - 0.03, yc, LOBBY_D + 0.85, LOBBY_D + 1.15, 0xfff0cf, false, 1.0, 1.6)
		u += 5.0
	zone_poly(rect(-4.1, 4.1, 0.25, LOBBY_D), y0 - 0.5, yc, "%s, floor 2: the hall at the top of the stair. Approximate: no plan of the halls or corridors was found; built plain." % b.name)
	zone_poly(rect(cu0, cu1, LOBBY_D, vu), y0 - 0.5, yc, "%s, floor 2 corridor to the model units. Approximate (house style: carpet, plain walls)." % b.name)


# --- a unit ------------------------------------------------------------------------------------------------------------

## One model unit in the current unit frame S (x 0..w along the corridor, z 0..d away from it; floor Y0). The corridor
## wall (z 0) gets the entry door. Front strip z 0..front: entry, kitchen, living room, shared baths at the ends;
## bedrooms side by side behind it (ensuite baths in their front corners).
func _unit(b: Dictionary, t: Dictionary, pl: Dictionary, look: Dictionary, key: String) -> void:
	var w: float = pl.w
	var d: float = pl.d
	var fr: float = pl.front
	var yc := H - 0.3
	var rooms: Array = pl.rooms
	var n := rooms.size()
	var ens: bool = pl.ensuite
	var nb: int = pl.baths
	var wall_c: int = look.wall
	K.flooring(rect_l(0.0, w, 0.0, d), Y0, look.apt_floor, look.apt_col)
	K.ceiling(rect_l(0.0, w, 0.0, d), Y0 + yc, "plain", 0xf3f1ea)
	# Shared baths in the front strip, at the ends.
	var baths_front := [] if (ens and n > 0) else ([[0.0, 1.9]] if nb == 1 else [[0.0, 1.9], [w - 1.9, w]])
	var free0 := 0.0
	var free1 := w
	for bt in baths_front:
		if bt[0] == 0.0:
			free0 = bt[1]
		else:
			free1 = bt[0]
	var door_x := (free0 + free1) / 2.0 if n != 0 else free0 + 1.0
	# Outer walls: the corridor wall with the entry, the far wall, the two sides.
	WLL(0.0, 0.0, w, 0.0, 0.0, yc, wall_c, [[door_x - 0.5, door_x + 0.5, 0.0, 2.15]])
	var dt := atl(door_x, 0.0, 0.0, 0, -1)                # corridor side
	K.door(dt, {"w": 1.0, "h": 2.15, "open": 95.0, "swing_in": true, "leaf": WOOD, "vision": false})
	WLL(0.0, d, w, d, 0.0, yc, wall_c)
	WLL(0.0, -0.05, 0.0, d + 0.05, 0.0, yc, wall_c)
	WLL(w, -0.05, w, d + 0.05, 0.0, yc, wall_c)
	var plate := atl(door_x + 0.75, 0.0, -0.01, 0, -1)
	K.box(plate, Vector3(-0.17, 1.42, 0.0), Vector3(0.17, 1.62, 0.012), 0x3c3f42)
	var hp := atl(door_x, 0.0, 1.2, 0, 1)
	homes[key] = {"at": _a(hp.origin), "door": _a(atl(door_x, 0.0, -0.8, 0, -1).origin), "plate": _a(plate * Vector3(0, 1.52, 0.014)),
		"face": _a(plate.basis.z), "building": b.id, "type": t.id}
	# Shared baths.
	for bt in baths_front:
		var x0: float = bt[0]
		var x1: float = bt[1]
		var inner := x1 if x0 == 0.0 else x0
		var dir := 1.0 if x0 == 0.0 else -1.0
		WLL(inner, 0.0, inner, fr, 0.0, yc, wall_c, [[fr - 1.15, fr - 0.3, 0.0, 2.1]])
		_bath(x0, x1, 0.0, fr, dir)
	# Bedrooms.
	if n > 0:
		var bw := w / n
		var front_ops := []
		for i in n:
			var rx0 := i * bw
			var dx := rx0 + bw - 0.7
			front_ops.append([dx - 0.45, dx + 0.45, 0.0, 2.1])
		# Partition between the front strip and the bedrooms (inside the bath spans it is the bath's back wall).
		WLL(0.0, fr, w, fr, 0.0, yc, wall_c, front_ops)
		for i in n:
			var rx0 := i * bw
			var rx1 := rx0 + bw
			if i > 0:
				WLL(rx0, fr, rx0, d, 0.0, yc, wall_c)
			_bedroom(rx0, rx1, fr, d, int(rooms[i]), ens, i)
	else:
		# Studio: one room, the bed at the back.
		_bed(w - 1.1, d - 2.1, false, 1.0)
		_desk(0.15, d - 1.5, 1, 0)
		_wardrobe(w - 1.15, fr + 0.1, 0, 1)
	# Kitchen along the corridor wall, living room in front of the bedrooms.
	if pl.kitchen:
		var kx0 := free0 + 0.15
		var kx1 := minf(door_x - 0.7, kx0 + 3.2)
		if kx1 - kx0 < 1.6:
			kx0 = door_x + 0.7
			kx1 = minf(free1 - 0.15, kx0 + 3.2)
		_kitchen(kx0, kx1)
		if pl.living and n > 0:
			var tx := minf(door_x + 1.6, free1 - 1.0)
			K.place("table_round", Transform3D(F.basis, W3(L(tx, fr * 0.55).x, Y0, L(tx, fr * 0.55).y)))
	if pl.living and n > 0:
		var sx := (free0 + door_x) / 2.0 if not pl.kitchen else (door_x + free1) / 2.0 + 0.6
		sx = clampf(sx, free0 + 1.2, free1 - 1.2)
		var so := L(sx, fr - 0.55)
		K.place("sofa", Transform3D(F.basis.rotated(Vector3.UP, PI if S.sz > 0 else 0.0), W3(so.x, Y0, so.y)))
		BL(sx - 0.45, sx + 0.45, 0.0, 0.42, fr - 1.75, fr - 1.25, WOOD, true)
		if not pl.kitchen:
			K.place("chair_lounge", Transform3D(F.basis, W3(L(sx - 1.6, fr - 1.5).x, Y0, L(sx - 1.6, fr - 1.5).y)))
	if pl.wd:
		var wx := free1 - 0.75 if not baths_front.size() == 2 else free1 - 0.75
		BL(wx, wx + 0.65, 0.0, 0.9, 0.08, 0.72, WHITE, true)
		BL(wx, wx + 0.65, 0.9, 1.8, 0.08, 0.72, WHITE, true)
		BL(wx + 0.1, wx + 0.55, 0.3, 0.75, 0.72, 0.73, 0x9aa0a6)
	if not pl.kitchen and n > 0:
		_wardrobe(free0 + 0.1, 0.1, 0, 1)
	for i in 3:
		var lx := (i + 0.5) * w / 3.0
		BL(lx - 0.2, lx + 0.2, yc - 0.03, yc, fr / 2.0 - 0.2, fr / 2.0 + 0.2, 0xfff3d6, false, 1.0, 1.4)
	var plan_txt: String = t.plan
	zone_poly(rect_l(0.0, w, 0.0, d), Y0 - 0.5, Y0 + yc, "%s, the model unit: %s. Room count, beds, baths and kitchen from the published plan (%s, viewed 4 Dec 2026); the sizes (%.1f x %.1f m, %s) and furniture positions are approximate. Every unit of this listing is built as this one." % [t.name, plan_txt, t.src, w, d, t.sqft_label])


func _bedroom(x0: float, x1: float, z0: float, z1: float, beds: int, ens: bool, _i: int) -> void:
	var yc := H - 0.3
	if ens:
		var bx1 := x0 + 1.7
		WLL(bx1, z0, bx1, z0 + 2.0, 0.0, yc, 0xe9e6de, [[0.95, 1.8, 0.0, 2.1]])
		WLL(x0, z0 + 2.0, bx1 + 0.05, z0 + 2.0, 0.0, yc, 0xe9e6de)
		_bath(x0, bx1, z0, z0 + 2.0, 1.0)
	if beds == 2:
		_bed(x0 + 0.12, z1 - 2.08, false, 1.0)
		_bed(x1 - 1.1, z1 - 2.08, false, 1.0)
		if ens:
			_desk(x1 - 1.35, z0 + 2.2, 0, 1)
			_wardrobe(x0 + 0.1, z0 + 2.1, 0, 1)
		else:
			_desk(x0 + 0.12, z0 + 0.12, 0, 1)
			if x1 - x0 > 3.9:
				_desk(x0 + 1.35, z0 + 0.12, 0, 1)
			if x1 - x0 > 3.9:
				_wardrobe(x0 + 1.3, z1 - 0.62, 0, -1)
				_wardrobe(x0 + 2.0, z1 - 0.62, 0, -1)
	else:
		_bed(x1 - 1.1, z1 - 2.08, false, 1.0)
		_desk(x0 + 0.12, z1 - 0.7, 0, -1)
		_wardrobe(x0 + 0.1, (z0 + 2.1) if ens else (z0 + 0.1), 0, 1)
	BL((x0 + x1) / 2.0 - 0.2, (x0 + x1) / 2.0 + 0.2, yc - 0.03, yc, (z0 + z1) / 2.0 - 0.2, (z0 + z1) / 2.0 + 0.2, 0xfff3d6, false, 1.0, 1.4)


## A twin bed (head against the far wall): frame, mattress, pillow, blanket.
func _bed(x0: float, z0: float, _along_x: bool, _h: float) -> void:
	var hue: int = BLANKETS[_bed_no % BLANKETS.size()]
	_bed_no += 1
	BL(x0, x0 + 0.98, 0.0, 0.32, z0, z0 + 2.0, WOOD, true)
	BL(x0 + 0.03, x0 + 0.95, 0.32, 0.5, z0 + 0.03, z0 + 1.97, 0xeeeae0)
	BL(x0 + 0.18, x0 + 0.8, 0.5, 0.6, z0 + 1.5, z0 + 1.9, 0xfbfaf5)
	BL(x0 + 0.01, x0 + 0.97, 0.5, 0.56, z0 + 0.04, z0 + 1.42, hue)
	BL(x0, x0 + 0.98, 0.32, 0.85, z0 + 1.96, z0 + 2.0, WOOD)


func _desk(x0: float, z0: float, _dx: int, dz: int) -> void:
	BL(x0, x0 + 1.1, 0.72, 0.76, z0, z0 + 0.6, WOOD, true)
	for p in [[x0, z0], [x0 + 1.05, z0], [x0, z0 + 0.55], [x0 + 1.05, z0 + 0.55]]:
		BL(p[0], p[0] + 0.05, 0.0, 0.72, p[1], p[1] + 0.05, 0x3a3a3a)
	var cz := z0 - 0.45 if dz < 0 else z0 + 1.05
	var c := L(x0 + 0.55, cz)
	K.place("chair_class", Transform3D(F.basis.rotated(Vector3.UP, 0.0 if (dz < 0) == (S.sz > 0) else PI), W3(c.x, Y0, c.y)))
	BL(x0 + 0.3, x0 + 0.75, 0.76, 0.78, z0 + 0.15, z0 + 0.45, 0x2a2c30)     # a laptop


func _wardrobe(x0: float, z0: float, _dx: int, _dz: int) -> void:
	BL(x0, x0 + 0.65, 0.0, 2.0, z0, z0 + 0.6, 0xc9b38f, true)
	BL(x0 + 0.32, x0 + 0.33, 0.1, 1.9, z0 + 0.6, z0 + 0.61, 0x6a5a40)


func _kitchen(x0: float, x1: float) -> void:
	BL(x0, x1 - 0.8, 0.0, 0.88, 0.08, 0.7, CAB, true)
	BL(x0 - 0.02, x1 - 0.78, 0.88, 0.92, 0.06, 0.72, COUNTER)
	BL(x0, x1 - 0.8, 1.45, 2.15, 0.08, 0.42, CAB)
	BL(x0 + 0.2, x0 + 0.8, 0.92, 0.94, 0.15, 0.6, 0x1c1c1e)                   # cooktop
	BL(x0 + 1.0, x0 + 1.5, 0.9, 0.93, 0.15, 0.55, STEEL)                      # sink
	BL(x1 - 0.78, x1 - 0.05, 0.0, 1.85, 0.08, 0.78, STEEL, true)              # fridge


func _bath(x0: float, x1: float, z0: float, z1: float, _dir: float) -> void:
	K.flooring(rect_l(x0 + 0.02, x1 - 0.02, z0 + 0.02, z1 - 0.02), Y0 + 0.012, "vct", TILE, false, 0.3)
	var far := z0 + 0.05 if z1 - z0 < 2.1 else z0 + 0.05
	BL(x0 + 0.05, x0 + 0.95, 0.0, 0.08, far, far + 0.9, WHITE, true)          # shower tray
	BL(x0 + 0.05, x0 + 0.95, 0.08, 2.0, far + 0.9, far + 0.92, 0xb9c9d0)     # screen
	BL(x1 - 0.55, x1 - 0.1, 0.0, 0.42, z1 - 0.75, z1 - 0.3, WHITE, true)     # toilet
	BL(x1 - 0.5, x1 - 0.1, 0.42, 0.8, z1 - 0.3, z1 - 0.12, WHITE)
	BL(x0 + 0.05, x0 + 0.6, 0.0, 0.85, z1 - 0.65, z1 - 0.1, WHITE, true)     # vanity
	BL(x0 + 0.05, x0 + 0.06, 1.1, 1.8, z1 - 0.6, z1 - 0.15, 0xc8d4da)


# --- 1900 Euclid Lofts: the rentable 2-bedroom units on floors 4-8 ---------------------------------------------------

## The Lofts frame exactly as tools/interiors/lofts.gd builds it (read, not changed): u east along Euclid from the
## street door, v inward. Units k02 sit north of each upper corridor (v < 11.9), west of the stair (u < -7.2), the
## door at u -8.6 on the corridor wall v 11.9 (lofts.gd _corridor: a shut door numbered k02 on floors 4-8).
func _lofts(b: Dictionary, types: Array) -> void:
	var w: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var ring := PackedVector2Array()
	var h := 0.0
	for bb in w.buildings:
		if int(bb.id) == int(b.osm):
			for i in range(0, bb.r.size() - 1, 2):
				ring.append(Vector2(bb.r[i] / 10.0, bb.r[i + 1] / 10.0))
			h = float(bb.h)
	var pin := Vector2(float(b.at[0]), float(b.at[1]))
	var best := INF
	var a := Vector2.ZERO
	var b2 := Vector2.ZERO
	for i in ring.size():
		var p := ring[i]
		var q := ring[(i + 1) % ring.size()]
		var c := Geometry2D.get_closest_point_to_segment(pin, p, q)
		if c.distance_to(pin) < best:
			best = c.distance_to(pin)
			a = p
			b2 = q
	if b2.x < a.x:
		var tt := a
		a = b2
		b2 = tt
	var u := (b2 - a).normalized()
	var door := a + u * (pin - a).dot(u)
	var inward := Vector2(-u.y, u.x)
	if not Geometry2D.is_point_in_polygon((a + b2) / 2.0 + inward * 0.5, ring):
		inward = -inward
	F = Transform3D(Basis(Vector3(u.x, 0, u.y), Vector3.UP, Vector3(inward.x, 0, inward.y)), Vector3(door.x, 0, door.y))
	var LH := h / 8.0
	var t: Dictionary = types[0]
	var pl: Dictionary = PLANS["lofts:2br"]
	var look: Dictionary = LOOK.lofts
	# Unit-local x runs west from the door side (u -7.25 .. -17.45), z runs from the corridor wall (v 11.85) to the
	# street (v 2.05): S maps x -> u = -7.25 - x, z -> v = 11.85 - z. The entry door must land at u -8.6:
	# door_x (centre of the front strip between the two ensuite plans) is w / 2, so the unit is shifted to put the
	# lofts.gd door there: the unit spans u -8.6 + w/2 .. -8.6 - w/2 is not free (the stair is at u > -7.1), so the
	# unit is built from u -7.25 westwards and its own entry door is moved to x 1.35 (u -8.6).
	_report.append("  1900 Euclid Lofts: frame door (%.1f, %.1f), storey %.2f m; units k02 on floors 4-8" % [door.x, door.y, LH])
	for k in range(3, 8):
		var num := (k + 1) * 100 + 2
		_part("F%d" % (k + 1), Vector2(k * LH - 2.2, k * LH + LH - 0.4))
		S = {"ou": -7.25, "ov": 11.85, "sx": -1.0, "sz": -1.0}
		Y0 = k * LH
		_lofts_unit(b, t, pl, look, num, LH)
		doors.append({"building": "lofts", "unit": "lofts:2br:%d" % num, "out": _a(W3(-8.6, Y0 + 0.05, 12.7)), "in": _a(W3(-8.6, Y0 + 0.05, 11.0)),
			"face": _a((F.basis * Vector3(0, 0, -1)).normalized())})
	S = {"ou": 0.0, "ov": 0.0, "sx": 1.0, "sz": 1.0}
	Y0 = 0.0


func _lofts_unit(b: Dictionary, t: Dictionary, pl: Dictionary, look: Dictionary, num: int, LH: float) -> void:
	var w: float = pl.w
	var d: float = pl.d
	var fr: float = pl.front
	var yc := LH - 0.3
	var wall_c: int = look.wall
	K.flooring(rect_l(0.0, w, 0.0, d), Y0, look.apt_floor, look.apt_col)
	K.ceiling(rect_l(0.0, w, 0.0, d), Y0 + yc, "plain", 0xf3f1ea)
	# On the corridor side lofts.gd's corridor wall (v 11.9, u -10.2..-7.2) with the shut door k02 is the wall; west
	# of the corridor's end (u < -10.2, x > 2.95) the unit has its own.
	WLL(2.9, 0.0, w, 0.0, 0.0, yc, wall_c)
	WLL(0.0, d, w, d, 0.0, yc, wall_c)
	WLL(w, -0.05, w, d + 0.05, 0.0, yc, wall_c)
	WLL(0.0, -0.05, 0.0, d + 0.05, 0.0, yc, wall_c)
	# Street-side windows (the Lofts' Euclid front: tall windows, ForRent photos): frames only, see-through glass.
	for i in 3:
		var wx := 1.6 + i * 3.4
		BL(wx, wx + 1.4, 0.8, 0.85, d - 0.12, d - 0.02, 0x2b2b2b)
	var key := "lofts:2br"
	var hp := atl(1.35, 0.0, 1.2, 0, 1)
	if not homes.has(key):
		homes[key] = {"at": _a(hp.origin), "door": _a(atl(1.35, 0.0, -0.8, 0, -1).origin), "building": "lofts", "type": "2br",
			"per_floor": {}}
	homes[key].per_floor[str(num)] = _a(hp.origin)
	var rooms: Array = pl.rooms
	var bw := w / rooms.size()
	var ops := []
	for i in rooms.size():
		var dx := i * bw + bw - 0.7
		ops.append([dx - 0.45, dx + 0.45, 0.0, 2.1])
	WLL(0.0, fr, w, fr, 0.0, yc, wall_c, ops)
	for i in rooms.size():
		if i > 0:
			WLL(i * bw, fr, i * bw, d, 0.0, yc, wall_c)
		_bedroom(i * bw, (i + 1) * bw, fr, d, int(rooms[i]), true, i)
	_kitchen(2.4, 5.6)
	var so := L(7.4, fr - 0.55)
	K.place("sofa", Transform3D(F.basis, W3(so.x, Y0, so.y)))
	BL(6.95, 7.85, 0.0, 0.42, fr - 1.75, fr - 1.25, WOOD, true)
	BL(9.3, 9.95, 0.0, 0.9, 0.3, 0.95, WHITE, true)
	BL(9.3, 9.95, 0.9, 1.8, 0.3, 0.95, WHITE, true)
	for i in 3:
		var lx := (i + 0.5) * w / 3.0
		BL(lx - 0.2, lx + 0.2, yc - 0.03, yc, fr / 2.0 - 0.2, fr / 2.0 + 0.2, 0xfff3d6, false, 1.0, 1.4)
	zone_poly(rect_l(0.0, w, 0.0, d), Y0 - 0.5, Y0 + yc, "1900 Euclid Lofts apartment %d: a 2-bedroom 2-bath loft (listing: 2BR 2BA, 886-1,143 sq ft, ForRent search snippet viewed 4 Dec 2026). Layout approximate: no floor plan of the Lofts was found; it sits where lofts.gd's corridor door %d leads. Not apartment 301 (never rentable)." % [num, num])


# --- output ----------------------------------------------------------------------------------------------------------

func _v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


static func _a(v: Vector3) -> Array:
	return [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]


func _save(id: String, b: Dictionary) -> Dictionary:
	var root := Node3D.new()
	root.name = id
	root.visible = false
	var tris := 0
	var nf := 0
	for name in order:
		var p: Dictionary = parts[name]
		var node := Node3D.new()
		node.name = name
		if p.range != Vector2.ZERO:
			node.set_meta("y_range", p.range)
		root.add_child(node)
		node.owner = root
		p.kit.attach(node)
		Kit._own(node, root)
		tris += p.kit.tris()
		nf += p.kit.faces.size() / 3
	root.set_meta("zones", zones)
	root.set_meta("entrances", entrances)
	root.set_meta("rooms", [])
	root.set_meta("housing", {"building": b.id})
	var ps := PackedScene.new()
	ps.pack(root)
	var path := "res://world/chunks/%s.scn" % id
	ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
	var c := Vector2.ZERO
	var nz := 0
	for z in zones:
		for q in z.poly:
			c += q
			nz += 1
	c /= maxf(1, nz)
	var r := 0.0
	var top := 0.0
	for z in zones:
		top = maxf(top, float(z.y1))
		for q in z.poly:
			r = maxf(r, q.distance_to(c))
	_report.append("  %s: %d tris, %d collision faces, %d zones, %d bytes" % [id, tris, nf, zones.size(), FileAccess.get_file_as_bytes(path).size()])
	root.free()
	return {"id": id, "path": path, "kind": "interior", "cx": c.x, "cz": c.y, "r": r + 40.0, "top": top}
