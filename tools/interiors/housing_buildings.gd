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
# Looks. From photos where research/interiors-photos-2026-12-04.md (viewed 4 Dec 2026) has them (IDs in "src"; hex
# values are estimates read off photos), else plain house-style choices; each zone text says which.
#   wall: partition walls; outer/outer_fin: the unit's outer walls (brick at Tower Press); floor/floor_col: lobby;
#   apt_*: unit floor; bed_*: bedroom floor; door: entry door leaf; kit: kitchen layout (run, l_bar, bar, island,
#   peninsula); cab/top/appl: cabinets, counter, appliances; win: window style on the unit's far wall; corr: the
#   floor-2 corridor; seen / approx: what the unit zone text says is from photos and what is still approximate.
const LOOK := {
	"fenn": {"wall": 0xe9e4da, "accent": 0x00674b, "floor": "plain", "floor_col": 0x4a4a48, "apt_floor": "wood", "apt_col": 0x9a9a98,
		"door": 0x9a7a58, "desk": 0xc9a87a, "desk_leg": 0x1e1e20, "beds": "raised", "bed_frame": 0x1e1e20, "drawer": 0xc9a87a,
		"sofa": 0x3a3a3c, "win": "single", "shade": 0x1e1e20,
		"corr": {"floor": "wood", "col": 0xa8a49c, "ceil": "lay_in"}, "src": "FT-6, FT-2, FT-3",
		"seen": "cream-white walls, grey vinyl plank (vinyl, not carpet: CSU News, Jul 2026), a round flush LED ceiling light, the two bed nooks of a double either side of a half-height partition, twin beds raised on black metal frames over light maple drawer units, maple-top desks on black frames, black roller shades, a charcoal armchair in the suite living area (frames of CSU's own tour videos, Oct-Nov 2026; FT-2 renderings for the rest)",
		"approx": "sizes, furniture positions, the bath (not seen)"},
	"ec": {"wall": 0xe6e0d2, "accent": 0x00674b, "floor": "vct", "floor_col": 0xd4cfc2, "apt_floor": "wood", "apt_col": 0xb89468,
		"bed_floor": "carpet", "bed_col": 0x8e8a84, "door": 0x3a3c40, "kit": "run", "cab": 0x8a4a2a, "top": 0xa8907a, "appl": 0x1c1c1e,
		"desk": 0x8a4a2a, "desk_leg": 0x6a3a22, "sofa": 0x4e4440, "win": "double", "shade": 0xf2f0ea,
		"corr": {"floor": "wood", "col": 0xb89468, "wall": 0xd8d0bc, "lower": 0xa49e90, "rail": 0x8a6a48, "ceil": "troffer"}, "src": "EC-1, EC-2",
		"seen": "the plan (four bedrooms in a row on the window wall with the living room in the middle bay, a hall in front, kitchen and dining on the corridor side by the door, a bath at each end with a double-sink alcove), light oak-look plank, grey bedroom carpet, cherry shaker cabinets in one straight run, tan granite-look counter, black appliances, a cherry dining table on black legs, a dark brown sofa, a charcoal entry door (Matterport 3D tour of the 4-bedroom unit, undated)",
		"approx": "exact room sizes (the tour gives no dimensions), the bedroom carpet colour (seen only from the plan view)"},
	"edge": {"wall": 0xf0efeb, "accent": 0x3a4a5a, "floor": "wood", "floor_col": 0x8c6a4a, "apt_floor": "wood", "apt_col": 0x8a7e70,
		"bed_floor": "carpet", "bed_col": 0x6a6e70, "door": 0x7a5a40, "kit": "l_bar", "cab": 0x3e322a, "top": 0xd8d6d0, "appl": 0x1c1c1e,
		"stools": 3, "pend": true, "duct": true, "win": "ftc", "shade": 0x5a5c5e, "src": "ED-1",
		"seen": "espresso flat-slab cabinets, a white-and-grey granite L with a raised bar and three stools, black appliances, two cylinder pendants, white walls, grey-brown wood-look plank, grey carpet tile in the bedrooms, a big window wall, an exposed grey spiral duct, walnut-look doors (Greystar listing photos, undated)",
		"approx": "the plan and sizes (no plan photo), furniture positions"},
	"langston": {"wall": 0xc8c4bc, "accent": 0x5a4a3a, "floor": "wood", "floor_col": 0x7a5c40, "apt_floor": "wood", "apt_col": 0x4a2e20,
		"bed_floor": "carpet", "bed_col": 0xbfb4a0, "door": 0xf2f0ea, "kit": "bar", "cab": 0x3a2a20, "top": 0xa8a296, "appl": 0xd9dadb,
		"stools": 2, "pend": true, "win": "double", "shade": 0xf2f0ea, "src": "LA-1",
		"seen": "espresso shaker cabinets, grey-beige laminate counters, a raised breakfast bar with two black stools, stainless appliances (black in another unit), cylinder pendants, dark brown wood-look floor, beige bedroom carpet, light greige walls, white six-panel doors, white mini-blinds on double-hung windows (Greystar listing photos, undated)",
		"approx": "the plan and sizes, furniture positions"},
	"lumen": {"wall": 0xeae8e2, "accent": 0x1a1a1a, "floor": "terrazzo", "floor_col": 0xece8e2, "apt_floor": "wood", "apt_col": 0x4a4a4c,
		"door": 0x6a6a6c, "kit": "island", "cab": 0xb0a08a, "top": 0xeeece8, "appl": 0xd9dadb, "splash": true, "hood": true, "stools": 3,
		"win": "ftc", "shade": 0x2a2a2c, "src": "LU-1",
		"seen": "dark grey wood-look plank, warm grey wood-grain slab cabinets, white marble-look quartz counters with a full-height backsplash, a long island with stools, a stainless hood, floor-to-ceiling windows with dark roller shades (RentCafe photos, undated; the unit photos may be virtually staged)",
		"approx": "the plan follows the Vignette plan render loosely; sizes and furniture positions"},
	"towerpress": {"wall": 0xe8e4dc, "accent": 0x7a3a2a, "floor": "plain", "floor_col": 0x8a8680, "apt_floor": "plain", "apt_col": 0x8a8680,
		"outer": 0x9a5a40, "outer_fin": 9.18, "door": 0x3a3c40, "kit": "l_bar", "cab": 0xf0eee8, "top": 0x1e1e20, "appl": 0xd9dadb,
		"stools": 2, "duct": true, "win": "arched", "frame": 0x1e2a40,
		"corr": {"floor": "plain", "col": 0x8a8680, "wall": 0x9a5a40, "fin": 9.18}, "src": "TP-1",
		"seen": "polished grey concrete floors, exposed red brick walls, exposed silver spiral ducts, tall arched windows with dark navy frames, white shaker cabinets with a black granite L and bar, stainless appliances; the common halls in exposed brick and polished concrete (Tower Press Development photos, undated)",
		"approx": "the plan and sizes (no plan), furniture positions, the ceiling height (the real lofts are much taller)"},
	"grand": {"wall": 0xeeede8, "accent": 0x7a4a2a, "floor": "terrazzo", "floor_col": 0xe4e2de, "apt_floor": "wood", "apt_col": 0xa09484,
		"door": 0x4a4a4c, "kit": "island", "cab": 0x4a4a4c, "top": 0xeeece8, "appl": 0xd9dadb, "stools": 2, "shelves": true, "win": "tall",
		"shade": 0xf2f0ea, "src": "EG-1, EG-2",
		"seen": "charcoal wood-grain slab cabinets, a white quartz counter and island, stainless appliances, open shelves, light grey-tan wood-look plank, white walls, tall windows (ForRent listing photos, undated)",
		"approx": "the plan and sizes, furniture positions"},
	"ustudios": {"wall": 0x8c8c8a, "accent": 0x4a5a4a, "floor": "vct", "floor_col": 0xd8c9ac, "apt_floor": "wood", "apt_col": 0x6e6c6a,
		"door": 0xf2f0ea, "kit": "peninsula", "cab": 0xf0eee8, "top": 0xeeece8, "pen_base": 0x8c8c8a, "appl": 0x1c1c1e, "stools": 2, "pend": true,
		"base": 0xf4f3ef, "heater": true, "win": "strip", "shade": 0xf2f0ea, "slide": true, "src": "US-1",
		"seen": "mid-grey walls with white trim and tall white baseboards, grey wood-look plank, white shaker cabinets, a white quartz peninsula on a grey base with glass pendants, a black fridge, wide strip windows over baseboard heaters, white sliding closet doors (ForRent photos of the renovated 1-bedroom plans, undated)",
		"approx": "the studio itself (the photos are of 1-bedroom plans: no true studio was found), its plan and sizes"},
	"lofts": {"wall": 0xd9cdb8, "accent": 0x4a3526, "floor": "wood", "floor_col": 0x8f8a84, "apt_floor": "wood", "apt_col": 0x8f8a84},
}
const BLANKETS := [0x9c4a3a, 0x3d6a8a, 0x70785a, 0x8a6aa0, 0xb8894a, 0x4f7f78]
const WOOD := 0x7a5a3a
const COUNTER := 0x3b3d40
const CAB := 0xb7926a
const STEEL := 0xd9dadb
const TILE := 0xd6d0c4
const WHITE := 0xf4f3ef
const RESEARCH := "research/interiors-photos-2026-12-04.md"
const SKY := 0xcfe0ee              # what a window shows (a flat lit panel: no texture)

var data := {}
var F: Transform3D              # building frame -> world (u along the street wall, v inward, y up)
var K                           # kit of the current part
var parts := {}
var order: Array = []
var room_names: Array = [] # polish: player-facing labels in the model units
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
var LK: Dictionary = {}         # the LOOK of the unit being built (kitchen, bed and window helpers read it)
var _unit_doors: Array = []     # building u of each model unit's entry door (corridor wainscot skips them)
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
	room_names = []
	entrances = []
	S = {"ou": 0.0, "ov": 0.0, "sx": 1.0, "sz": 1.0}
	Y0 = 0.0
	LK = {}
	_unit_doors = []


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
func WLL(x0: float, z0: float, x1: float, z1: float, y0: float, y1: float, col, openings := [], finish := 1.0) -> void:
	var a := L(x0, z0)
	var b := L(x1, z1)
	var ops := []
	for o in openings:
		ops.append([o[0], o[1], Y0 + y0 + o[2], Y0 + y0 + o[3]])
	K.wall(P(a.x, a.y), P(b.x, b.y), Y0 + y0, Y0 + y1, col, ops, true, finish)


func rect(u0: float, u1: float, v0: float, v1: float) -> PackedVector2Array:
	var r := PackedVector2Array([P(minf(u0, u1), minf(v0, v1)), P(maxf(u0, u1), minf(v0, v1)), P(maxf(u0, u1), maxf(v0, v1)), P(minf(u0, u1), maxf(v0, v1))])
	if SD < 0.0:                 # keep the world winding (one-sided collision faces) when mirrored
		r.reverse()
	return r


func rect_l(x0: float, x1: float, z0: float, z1: float) -> PackedVector2Array:
	var a := L(x0, z0)
	var b := L(x1, z1)
	return rect(a.x, b.x, a.y, b.y)


# polish: add a region using the same transform as the room's furniture.
func room_name(title: String, x0: float, x1: float, z0: float, z1: float) -> void:
	room_names.append({"title": title, "poly": rect_l(x0, x1, z0, z1), "floor": Y0})


func bedroom_door(x: float, z: float, width: float, title: String) -> void:
	var frame := atl(x, 0.0, z, 0, -1)
	K.door(frame, {"frame_solid": false, "w": width, "h": 2.05, "open": 90.0,
		"swing_in": true, "leaf": LK.get("door", WOOD), "vision": false})
	_label(frame, Vector3(0, 2.22, 0.014), title, 0.08)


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
	K.ramp(a, b, c, d)          # the invisible stair ramp (Kit.RAMP_LAYER)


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
	var co: Dictionary = look.get("corr", {})
	if co.has("lower"):
		# Euclid Commons (EC-2): a grey-taupe lower wall under a wood chair rail on both corridor walls, broken at the
		# hall opening and the unit doors.
		var mid := P((cu0 + cu1) / 2.0, (LOBBY_D + vu) / 2.0)
		var far_skip := []
		for du in _unit_doors:
			far_skip.append([du - cu0 - 0.6, du - cu0 + 0.6])
		K.wall_finish(P(cu0, LOBBY_D + 0.01), P(cu1, LOBBY_D + 0.01), H, mid, {"rail": 0.9, "rail_colour": co.rail, "wainscot": co.lower, "skip": [[-4.1 - cu0, 4.1 - cu0]]})
		K.wall_finish(P(cu0, vu - 0.01), P(cu1, vu - 0.01), H, mid, {"rail": 0.9, "rail_colour": co.rail, "wainscot": co.lower, "skip": far_skip})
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
	# Lobby walls: Tower Press in the exposed brick of its common corridor (TP-1); University Studios' grey is its
	# units' (US-1), not the lobby's, so the lobby keeps house style.
	var lw: int = look.get("outer", 0xe6d6b8 if b.id == "ustudios" else look.wall)
	var lf: float = look.get("outer_fin", 1.0)
	K.flooring(rect(-4.1, 4.1, 0.25, LOBBY_D), 0.02, look.floor, look.floor_col, true, {"lumen": 0.15, "ustudios": 0.12, "fenn": 0.1}.get(b.id, 0.5))
	K.ceiling(rect(-4.1, 4.1, 0.25, LOBBY_D), yc, "plain", 0xf1efe8)
	var ap := rect(-2.2, 2.2, -3.2, 0.25)                 # the doorstep apron: collision only
	K.faces.append_array(PackedVector3Array([_v3(ap[0], 0.02), _v3(ap[1], 0.02), _v3(ap[2], 0.02), _v3(ap[0], 0.02), _v3(ap[2], 0.02), _v3(ap[3], 0.02)]))
	# Street wall with glass double doors standing open (The Lumen: a glass curtain wall either side, LU-1).
	var street_ops := [[3.2, 5.2, 0.0, 2.5]]
	if b.id == "lumen":
		street_ops = [[0.4, 3.0, 0.1, yc - 0.15], [3.2, 5.2, 0.0, 2.5], [5.4, 8.0, 0.1, yc - 0.15]]
		for wu in [-2.5, 2.5]:
			K.window(at(wu, 0.0, 0.35, 0, 1), 2.6, {"sill": 0.1, "h": yc - 0.25, "mullions": 1, "frame": 0x1a1a1a})
	K.wall(P(-4.2, 0.35), P(4.2, 0.35), 0.0, yc, lw, street_ops, true, lf)
	K.door(at(0.0, 0.0, 0.35, 0, 1), {"frame_solid": false, "w": 2.0, "h": 2.5, "double": true, "glass_door": true, "open": 90.0, "swing_in": true, "leaf": 0x2b2b2b, "frame": 0x2b2b2b})
	K.exit_sign(at(0.0, 0.0, 0.36, 0, 1), {"y": 2.62})
	# West: the stair door. East: Residence Life 198 (Euclid Commons) or a plain wall. Back: elevator and staff door.
	K.wall(P(-4.1, 0.3), P(-4.1, LOBBY_D + 0.1), 0.0, yc, lw, [[0.45, 1.75, 0.0, 2.2]], true, lf)
	K.door(at(-4.1, 0.0, 1.4, 1, 0), {"frame_solid": false, "w": 1.3, "h": 2.2, "open": 100.0, "swing_in": true, "hinge": "right" if SD > 0.0 else "left", "leaf": WOOD, "vision": false})
	K.box(at(-4.1, 0.0, 1.4, 1, 0), Vector3(-0.4, 2.3, 0.0), Vector3(0.4, 2.5, 0.012), look.accent)
	_label(at(-4.1, 0.0, 1.4, 1, 0), Vector3(0, 2.4, 0.014), "STAIRS", 0.06)
	if b.id == "ec":
		K.wall(P(4.1, 0.3), P(4.1, LOBBY_D + 0.1), 0.0, yc, lw, [[2.0, 3.0, 0.0, 2.15]], true, lf)
		K.door(at(4.1, 0.0, 2.8, -1, 0), {"frame_solid": false, "w": 1.0, "h": 2.15, "open": 95.0, "swing_in": true, "number": "EC 198"})
		var ws := at(4.1, 0.0, 5.0, -1, 0)
		K.box(ws, Vector3(-0.9, 1.6, 0.0), Vector3(0.9, 2.2, 0.03), look.accent)
		_label(ws, Vector3(0, 2.0, 0.032), "RESIDENCE LIFE", 0.08)
		_label(ws, Vector3(0, 1.78, 0.032), "Room 198  ·  Housing office", 0.05)
		_res_life(look, yc)
	else:
		K.wall(P(4.1, 0.3), P(4.1, LOBBY_D + 0.1), 0.0, yc, lw, [], true, lf)
	K.wall(P(-4.2, LOBBY_D), P(4.2, LOBBY_D), 0.0, yc, lw, [[1.4, 2.4, 0.0, 2.15]], true, lf)
	K.door(at(-2.3, 0.0, LOBBY_D, 0, -1), {"frame_solid": false, "w": 1.0, "h": 2.15, "leaf": WOOD, "vision": false})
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
	if b.id == "grand":
		# Euclid Grand: the reception desk at the back of the lobby in front of a walnut-panelled wall (EG-2 places
		# the desk; EG-1 shows the walnut wall). A 1.1 m aisle behind it, clear of the staff door and the elevator.
		B(-1.5, 1.1, 0.0, yc, LOBBY_D - 0.04, LOBBY_D - 0.01, 0x7a4a2a, false, Kit.FINISH.wood_panel)
		B(-1.3, 1.0, 0.0, 1.05, 5.4, 6.1, 0x7a4a2a, true, Kit.FINISH.wood_panel)
		B(-1.36, 1.06, 1.05, 1.1, 5.34, 6.16, 0xeeece8)
		K.place("chair_class", Transform3D(F.basis.rotated(Vector3.UP, PI), W3(-0.15, 0.0, 6.6)))
		_label(at(-0.15, 0.0, 5.38, 0, -1), Vector3(0, 0.75, 0.0), "LEASING OFFICE", 0.07, Color(0.95, 0.92, 0.86))
		offices.append({"name": b.name + " leasing", "kind": b.id, "at": _a(W3(-0.15, 0.0, 4.4))})
	else:
		# Flush with the west wall: a 0.55 m slot between them wedged the player (fuzz test, 4 Dec 2026).
		var dfr: int = {"lumen": 0xf0eeea, "fenn": 0xeeedea, "ustudios": 0x6b2a1e}.get(b.id, WOOD)
		var dtop: int = {"lumen": 0x111111, "fenn": 0xeeedea, "ustudios": 0x2a2a28}.get(b.id, COUNTER)
		# A reception desk, not a block: a front panel to the counter ledge (1.1 m) on the visitors' side, a work
		# surface at 0.76 m behind it with an end panel, a chair behind (owner, 4 Dec 2026: the solid block read as a
		# desk on its side). On the lobby floor (0.02).
		var dfin: float = Kit.FINISH.terrazzo if b.id == "lumen" else 1.0
		B(-4.05, -1.2, 0.02, 1.05, 3.2, 3.32, dfr, true, dfin)                    # front panel
		B(-4.05, -1.12, 1.05, 1.1, 3.12, 3.55, dtop)                              # counter ledge
		B(-1.32, -1.2, 0.02, 0.72, 3.32, 4.0, dfr, true, dfin)                    # end panel
		B(-4.05, -1.2, 0.72, 0.76, 3.32, 4.0, dtop if b.id != "lumen" else 0xe8e6e2) # work surface
		B(-3.0, -2.55, 0.76, 1.06, 3.62, 3.66, 0x1a1a1c)                          # a monitor on its stand
		B(-2.8, -2.75, 0.76, 0.86, 3.62, 3.75, 0x2a2a2c)
		_lobby_desk_dress(b, yc)
		K.place("chair_class", Transform3D(F.basis.rotated(Vector3.UP, PI), W3(-2.4, 0.02, 4.45)))
		var dt := at(-2.4, 0.0, 4.02, 0, -1)
		_label(dt, Vector3(0, 0.75, 0.0), ("FRONT DESK" if b.campus else "LEASING OFFICE"), 0.07, Color(0.92, 0.9, 0.85))
		if not b.campus:
			offices.append({"name": b.name + " leasing", "kind": b.id, "at": _a(W3(-2.4, 0.0, 2.6))})
	var mt := at(-4.1, 0.0, 5.05, 1, 0)
	K.box(mt, Vector3(-1.0, 0.85, 0.0), Vector3(1.0, 1.75, 0.03), 0x6f6a5a if b.id != "lumen" else 0x1a1614)
	for i in 24:
		var mx := -0.95 + (i % 8) * 0.24
		var my := 0.9 + int(i / 8) * 0.28
		K.box(mt, Vector3(mx, my, 0.03), Vector3(mx + 0.22, my + 0.24, 0.04), 0xa9a58f if b.id != "lumen" else 0x2a2522)
	_label(mt, Vector3(0, 1.85, 0.01), "MAIL", 0.06)
	var nb := at(0.0, 0.0, LOBBY_D, 0, -1)
	K.box(nb, Vector3(-1.0, 2.4, 0.0), Vector3(1.0, 2.85, 0.03), look.accent)
	_label(nb, Vector3(0, 2.62, 0.032), str(b.name).to_upper(), 0.11)
	if b.id == "lumen":
		# The Lumen (LU-1): black bands inlaid in the white floor, mirror-black glass-clad columns, cove lighting, a red
		# upholstered bench (flush with the east wall: no slot to wedge in).
		for bv in [1.3, 3.4, 5.5]:
			B(-4.1, 4.1, 0.02, 0.026, bv - 0.07, bv + 0.07, 0x1a1a1a)
		for cv in [1.8, 5.4]:
			B(2.1, 2.7, 0.0, yc, cv - 0.3, cv + 0.3, 0x111214, true)
		B(3.5, 4.08, 0.0, 0.45, 3.6, 5.0, 0xa01a20, true)
		B(3.9, 4.08, 0.45, 0.85, 3.6, 5.0, 0xa01a20)
		for e in [[-4.0, 4.0, 0.4, 0.55], [-4.0, 4.0, LOBBY_D - 0.15, LOBBY_D - 0.05], [-4.0, -3.85, 0.4, LOBBY_D - 0.05], [3.85, 4.0, 0.4, LOBBY_D - 0.05]]:
			B(e[0], e[1], yc - 0.05, yc - 0.02, e[2], e[3], 0xfff6e6, false, 1.0, 1.8)
	elif b.id == "grand":
		# Euclid Grand (EG-1): an orange leather sofa (flush with the east wall) and blue armchairs on a rug.
		K.flooring(rect(1.2, 3.9, 3.3, 5.9), 0.026, "carpet", 0x8a7a6a, false, 0.6)
		B(3.2, 4.08, 0.026, 0.45, 3.5, 5.7, 0xc06a30, true)                    # on the rug
		B(3.75, 4.08, 0.45, 0.9, 3.5, 5.7, 0xc06a30)
		for cv in [3.8, 5.0]:
			B(1.5, 2.2, 0.026, 0.42, cv - 0.35, cv + 0.35, 0x2a5a9a)               # on the rug (0.026)
			B(1.5, 1.65, 0.42, 0.85, cv - 0.35, cv + 0.35, 0x2a5a9a)
	elif b.id != "fenn":
		K.place("bench", Transform3D(F.basis.rotated(Vector3.UP, -SD * PI / 2.0), W3(3.55, 0.0, 4.6)))
	K.notice_board(at(4.1, 0.0, 1.6, -1, 0) if b.id != "ec" else at(-4.1, 0.0, 6.6, 1, 0), {"w": 1.0, "h": 0.7, "y": 1.1, "papers": 5, "seed": int(b.floors)})
	for v in [2.2, 5.2]:
		B(-0.3, 0.3, yc - 0.03, yc, v - 0.3, v + 0.3, 0xfff3d6, false, 1.0, 1.5)
	var src := "CSU Residence Life (2026-27 rates and floor plan guides)" if b.campus else "listing pages"
	var lobby_txt := "%s lobby by the street door (%s). Built plain: no photo of this lobby was found (%s); size, colours, desk and mailboxes are approximate (house style). Sources for the building: %s, viewed 4 Dec 2026." % [b.name, b.address, RESEARCH, src]
	match b.id:
		"lumen":
			lobby_txt = "The Lumen lobby (%s): white large-format floor with black inlaid bands, black glass-clad columns, cove lighting, a red upholstered bench, a glass curtain wall with double glass doors, from the RentCafe lobby photo (LU-1, undated) and Yelp photos (LU-2, LU-3; %s): the concierge desk with a white marble front and a raised glossy black ledge, in front of a dark feature wall in a red frame (its mosaic is an artwork: not modelled), dark bronze mailboxes and black parcel lockers (the real ones are in a separate mail room). Still approximate: the room's size and shape, the desk's place (free-standing in the real lobby), which street face the door is on." % [b.address, RESEARCH]
		"grand":
			lobby_txt = "Euclid Grand lobby (%s): a walnut-panelled wall with the reception desk at the back, a light tile floor, an orange sofa and blue armchairs on a rug, stainless elevator doors (ForRent photos EG-1, undated; the desk's place from the architect's 2019-20 rendering EG-2; %s). Still approximate: the size (the real lobby is double height, with an open stair to a mezzanine: not built), which Euclid Ave door is used." % [b.address, RESEARCH]
		"fenn":
			lobby_txt = "Fenn Tower lobby (%s): the 24-hour community desk, from frames of CSU's own tour videos (YouTube, Oct-Nov 2026; FT-6 in %s): a white solid-surface desk, a wall TV with a welcome screen, dark walnut wall panels, a dark green ceiling with round wood-rimmed coffers and white globe pendants, a dark grey floor, a long communal table with tan barrel chairs. Packages are handed over at the desk (no mailroom photo found: the mailboxes are approximate). Still approximate: the lobby's size and shape, where the desk stands, the entrance face (FT-7)." % [b.address, RESEARCH]
		"ustudios":
			lobby_txt = "University Studios lobby (%s): the front desk from the building's own photos on Yelp (posted Jan 2018; US-2 in %s): a cherry-wood desk with thin light inlay lines and a dark granite top, the name in plain brushed-metal letters on the beige wall over it, two wall sconces, a cherry beam grid over the desk, beige tile on the diagonal, sage-green wainscot with a cherry chair rail and base. The real desk is curved and free-standing (built straight here); old photos: it may have changed. Size and mailboxes approximate." % [b.address, RESEARCH]
		"edge":
			lobby_txt = "The Edge lobby (%s): no photo of the residents' lobby or a desk was found; an orange wood-veneer feature wall with a TV and a bank of charcoal parcel lockers are from the building's 2020 virtual tour video (ED-3, %s). Size, desk and mailboxes approximate." % [b.address, RESEARCH]
		"towerpress":
			lobby_txt = "Tower Press lobby (%s): no photo of the lobby was found; its exposed red brick and polished concrete follow the photos of the common corridor (TP-1, %s). Size, desk and mailboxes approximate; which street face the residents' door is on is not known." % [b.address, RESEARCH]
	zone_poly(rect(-4.1, 4.1, 0.25, 3.0), -0.5, yc, lobby_txt, true)
	zone_poly(rect(-4.1, 4.1, 3.0, LOBBY_D), -0.5, yc, "%s lobby: %s, the stair to floor 2 (west door)%s. Approximate (no plan of the lobby found)." % [b.name, "front desk" if b.campus else "leasing desk (where you sign)", ", the elevator doors (car not built)" if int(b.floors) > 3 else ""])
	var near := rect(-0.9, 0.9, -0.4, 1.6)
	var far := rect(-2.0, 2.0, -2.9, -1.3)
	zone_poly(rect(-1.0, 1.0, -3.2, 0.25), -0.5, 3.0, "%s street door: where the outdoor sign's door is (tools/outdoor/places.gd)." % b.name, true)
	var out := (F.basis * Vector3(0, 0, -1)).normalized() * 1.6
	entrances.append({"name": b.name, "near": near, "far": far, "hours": "", "at": W3(0.0, 0.05, -1.6),
		"portal": Vector4(F.origin.x, F.origin.z, out.x, out.z), "portal_y": Vector3(0.0, 2.55, 1.05)})
	doors.append({"building": b.id, "street": _a(W3(0.0, 0.0, -1.6)), "lobby": _a(W3(0.0, 0.0, 3.0))})


## Lobby dressing from photos found in the gap search (research/interiors-photos-2026-12-04.md, 4 Dec 2026).
## The desk is the shared one (flush with the west wall, u -4.05..-1.2, v 3.2..4.0); the stair door is on the west
## wall at v 0.45..1.75, the mailboxes at v 4.05..6.05, the staff door and elevator on the back wall.
func _lobby_desk_dress(b: Dictionary, yc: float) -> void:
	match b.id:
		"fenn":
			# FT-6 (CSU tour video frames, Oct-Nov 2026): a wall TV with a welcome screen over the white desk, dark
			# walnut panels on the back wall, a dark green ceiling with round light-wood-rimmed coffers and white
			# globe pendants, a long dark communal table with tan barrel chairs.
			var tv := at(-4.1, 0.0, 3.6, 1, 0)
			K.box(tv, Vector3(-0.62, 1.55, 0.0), Vector3(0.62, 2.27, 0.05), 0x101012)
			K.panel(tv, -0.58, 1.59, 0.58, 2.23, 0.052, 0x1a6a5a, 1.0, 0.5)
			_label(tv, Vector3(0, 1.95, 0.054), "WELCOME TO\nFENN TOWER", 0.07, Color(0.95, 0.97, 0.95))
			B(-4.1, -2.85, 0.0, yc, LOBBY_D - 0.06, LOBBY_D - 0.02, 0x4b3a2e, false, Kit.FINISH.wood_panel)
			B(-1.75, 1.3, 0.0, yc, LOBBY_D - 0.06, LOBBY_D - 0.02, 0x4b3a2e, false, Kit.FINISH.wood_panel)
			B(-4.1, 4.1, yc - 0.012, yc - 0.004, 0.3, LOBBY_D - 0.05, 0x1f4a35)
			for c in [[-1.6, 1.9, 1.0], [1.9, 2.3, 1.1], [0.4, 5.4, 1.2]]:
				var n := 12
				for i in n:
					var a0 := TAU * i / n
					var a1 := TAU * (i + 1) / n
					var pa := Vector2(c[0] + cos(a0) * c[2], c[1] + sin(a0) * c[2])
					var pb := Vector2(c[0] + cos(a1) * c[2], c[1] + sin(a1) * c[2])
					var m := (pa + pb) / 2.0
					var half := pa.distance_to(pb) / 2.0 + 0.02
					var bas := F.basis * Basis(Vector3.UP, -atan2(pb.y - pa.y, SD * (pb.x - pa.x)))
					K.box(Transform3D(bas, W3(m.x, yc - 0.16, m.y)), Vector3(-half, 0.0, -0.06), Vector3(half, 0.15, 0.06), 0xb08a5a)
				var g := W3(c[0], yc - 0.75 - 0.1 * c[2], c[1])
				K.k.add_cyl(g + Vector3(0, 0.17, 0), W3(c[0], yc, c[1]), 0.006, 0.006, 0x1a1a1a, 4)       # its rod, to the ceiling
				K.k.add_cyl(g - Vector3(0, 0.17, 0), g + Vector3(0, 0.17, 0), 0.17, 0.17, 0xfff6e4, 10, 1.6)
			B(1.3, 2.3, 0.72, 0.77, 2.6, 5.8, 0x3a2a20, true, Kit.FINISH.wood_panel)
			for lv in [2.9, 5.5]:
				B(1.7, 1.9, 0.0, 0.72, lv - 0.1, lv + 0.1, 0x1a1a1a, true)
			for cv in [3.1, 4.2, 5.3]:
				for cu in [0.75, 2.85]:
					B(cu - 0.27, cu + 0.27, 0.0, 0.45, cv - 0.27, cv + 0.27, 0xc9a576)
					var back: float = cu - 0.27 if cu < 1.8 else cu + 0.17
					B(back, back + 0.1, 0.45, 0.8, cv - 0.27, cv + 0.27, 0xc9a576)
		"ustudios":
			# US-2 (Yelp, Jan 2018): plain brushed-metal letters on the beige wall over the desk, two sconces, a cherry
			# beam grid over it, sage wainscot with a cherry rail and base on the other walls.
			var nw := at(-4.1, 0.0, 3.6, 1, 0)
			_label(nw, Vector3(0, 2.05, 0.03), "UNIVERSITY\nSTUDIOS", 0.16, Color(0.78, 0.78, 0.76))
			for sv in [2.5, 4.7]:
				var sc := at(-4.1, 0.0, sv, 1, 0)
				K.box(sc, Vector3(-0.08, 1.75, 0.0), Vector3(0.08, 2.15, 0.08), 0xfff0d0, 1.0, 1.4)
			for gv in [3.0, 3.6, 4.2]:
				B(-4.05, -1.0, yc - 0.15, yc, gv - 0.05, gv + 0.05, 0x6b2a1e)
			for gu in [-3.3, -2.4, -1.5]:
				B(gu - 0.05, gu + 0.05, yc - 0.15, yc, 2.7, 4.5, 0x6b2a1e)
			B(-4.05, -1.0, yc - 0.03, yc, 2.7, 4.5, 0xfff0d0, false, 1.0, 1.3)
			B(-1.2, -1.19, 0.3, 0.31, 3.2, 4.0, 0xd8c8a0)                     # inlay lines on the desk front
			B(-1.2, -1.19, 0.75, 0.76, 3.2, 4.0, 0xd8c8a0)
			K.wall_finish(P(4.1, 0.4), P(4.1, LOBBY_D - 0.05), 0.0, P(0.0, 3.6), {"base": 0.15, "base_colour": 0x6b2a1e, "rail": 0.9, "rail_colour": 0x6b2a1e, "wainscot": 0xb9bfa4})
		"lumen":
			# LU-2 (Yelp, Oct 2020): a dark feature wall in a red frame behind the desk (the mosaic on it is an
			# artwork: not modelled). LU-3: black parcel lockers with a small screen ("PACKAGE CONCIERGE").
			# Floor to ceiling, behind the desk (it read as a big screen floating over it when it stopped short).
			var fw := at(-4.1, 0.0, 3.15, 1, 0)
			K.box(fw, Vector3(-0.85, 0.02, 0.0), Vector3(0.85, yc, 0.06), 0xb0281e)
			K.box(fw, Vector3(-0.73, 0.14, 0.0), Vector3(0.73, yc - 0.12, 0.07), 0x1a1a1c)
			_lockers(at(3.6, 0.0, LOBBY_D, 0, -1), 0.9, 0x151517, "PACKAGE CONCIERGE")
		"edge":
			# ED-3 (the building's 2020 virtual tour video): an orange wood-veneer feature wall with a TV, and a bank
			# of charcoal parcel lockers.
			B(4.04, 4.08, 0.0, yc, 1.0, 3.4, 0xb5652e, false, Kit.FINISH.wood_panel)
			var tv := at(4.04, 0.0, 2.2, -1, 0)
			K.box(tv, Vector3(-0.6, 1.4, 0.0), Vector3(0.6, 2.1, 0.05), 0x101012)
			K.panel(tv, -0.56, 1.44, 0.56, 2.06, 0.052, 0x203048, 1.0, 0.4)
			_lockers(at(3.6, 0.0, LOBBY_D, 0, -1), 0.9, 0x2e3033, "PARCEL LOCKERS")


## A bank of parcel lockers on a wall frame (at: on the wall, +z into the room), w wide, with a small screen.
func _lockers(at_: Transform3D, w: float, col: int, title: String) -> void:
	K.box(at_, Vector3(-w / 2.0, 0.0, 0.0), Vector3(w / 2.0, 2.1, 0.45), col, 1.0, 0.0, true)
	for r in 6:
		for c in 2:
			var x0 := -w / 2.0 + 0.04 + c * (w - 0.08) / 2.0
			K.box(at_, Vector3(x0, 0.1 + r * 0.33, 0.45), Vector3(x0 + (w - 0.08) / 2.0 - 0.02, 0.4 + r * 0.33, 0.455), col + 0x0a0a0a)
	K.box(at_, Vector3(-0.12, 1.15, 0.455), Vector3(0.12, 1.32, 0.46), 0x2a4a6a, 1.0, 0.8)
	_label(at_, Vector3(0, 2.2, 0.0), title, 0.05)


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
		K.tread = true              # the treads' own collision (Kit.TREAD_LAYER): the feet land on them
		for i in 10:
			var a: float = ST.door + i * run / 10.0
			var col := 0xdedad0 if i % 2 else 0xd2cdc2
			B(ST.mid + 0.05, ST.u1, y0 + i * rise - 0.15, y0 + (i + 1) * rise, a, a + run / 10.0, col)
			var bb: float = ST.far - (i + 1) * run / 10.0
			B(ST.u0, ST.mid - 0.05, yh + i * rise - 0.15, yh + (i + 1) * rise, bb, bb + run / 10.0, col)
		K.k.collide = was
		K.tread = false
		# through the steps' noses (from a tread out at the floor), then level over the top tread to the landing
		var t1: float = run / 10.0
		_ramp(ST.mid + 0.05, ST.u1, ST.door - t1, y0, ST.far - t1, yh)
		_ramp(ST.mid + 0.05, ST.u1, ST.far - t1, yh, ST.far, yh)
		_ramp(ST.u0, ST.mid - 0.05, ST.far + t1, yh, ST.door + t1, y0 + H)
		_ramp(ST.u0, ST.mid - 0.05, ST.door + t1, y0 + H, ST.door, y0 + H)
		K.wall(P(ST.mid, ST.door + 0.3), P(ST.mid, ST.far), y0, y0 + H, 0xe9e2d2, [], true)
		B(ST.mid - 0.05, ST.mid + 0.05, y0 + H, y0 + H + 0.06, ST.door + 0.3, ST.far, WOOD)
		# the light over the stair: on the stairwell's ceiling (at 2.6 m it hung in the upper flight's headroom)
		B(ST.u0 + 0.6, ST.u0 + 1.2, top - 0.33, top - 0.3, 3.6, 4.2, 0xfff0cf, false, 1.0, 1.6)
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
	K.door(at(-4.1, y0, 1.4, 1, 0), {"frame_solid": false, "w": 1.3, "h": 2.2, "open": 100.0, "swing_in": true, "hinge": "right" if SD > 0.0 else "left", "leaf": WOOD, "vision": false})
	K.wall(P(4.1, 0.3), P(4.1, LOBBY_D), y0, yc, look.wall, [], true)
	K.notice_board(at(4.1, y0, 3.5, -1, 0), {"w": 1.0, "h": 0.7, "y": 1.15, "papers": 4, "seed": 7})
	_label(at(-4.1, y0, 1.4, 1, 0), Vector3(0, 2.36, 0.014), "Stairs to lobby", 0.09) # polish
	K.exit_sign(at(-4.1, y0, 1.4, 1, 0), {"y": 2.62})
	# Corridor: from photos where research/interiors-photos-2026-12-04.md has them (LOOK corr), else house style.
	var co: Dictionary = look.get("corr", {})
	var cw: int = co.get("wall", look.wall)
	var cf: float = co.get("fin", 1.0)
	K.flooring(rect(cu0, cu1, LOBBY_D, vu), y0, co.get("floor", "carpet"), co.get("col", Kit.CARPET_CHARCOAL))
	K.ceiling(rect(cu0, cu1, LOBBY_D, vu), yc, co.get("ceil", "plain"), 0xf1efe8)
	if cu0 < -4.1:
		K.wall(P(cu0 - 0.1, LOBBY_D), P(-4.1, LOBBY_D), y0, yc, cw, [], true, cf)
	if cu1 > 4.1:
		K.wall(P(4.1, LOBBY_D), P(cu1 + 0.1, LOBBY_D), y0, yc, cw, [], true, cf)
	K.wall(P(cu0, LOBBY_D - 0.1), P(cu0, vu + 0.1), y0, yc, cw, [], true, cf)
	K.wall(P(cu1, LOBBY_D - 0.1), P(cu1, vu + 0.1), y0, yc, cw, [], true, cf)
	var u := cu0 + 2.0
	while u < cu1:
		B(u - 0.15, u + 0.15, yc - 0.03, yc, LOBBY_D + 0.85, LOBBY_D + 1.15, 0xfff0cf, false, 1.0, 1.6)
		u += 5.0
	zone_poly(rect(-4.1, 4.1, 0.25, LOBBY_D), y0 - 0.5, yc, "%s, floor 2: the hall at the top of the stair. Approximate: no plan of the halls or corridors was found; built plain." % b.name)
	var corr_txt := "%s, floor 2 corridor to the model units. Approximate (house style: carpet, plain walls; no corridor photo found, %s)." % [b.name, RESEARCH]
	match b.id:
		"ec":
			corr_txt = "Euclid Commons, floor 2 corridor: beige upper walls over a grey-taupe lower wall with a wood chair rail, light oak-look plank, a tile ceiling with troffers, as in the Matterport lounge tour that opens onto a corridor (EC-2, undated; %s). The corridor's length and layout are approximate." % RESEARCH
		"fenn":
			corr_txt = "Fenn Tower, floor 2 corridor: warm grey floor, cream walls, a tile ceiling with downlights, from CSU's rendering of a floor lounge and the corridor beyond it (FT-2, Nov 2025: a rendering, not a photo; %s). Layout approximate." % RESEARCH
		"towerpress":
			corr_txt = "Tower Press, floor 2 corridor: exposed red brick and polished concrete (TP-1 photos of the common corridor, undated; %s). Layout approximate." % RESEARCH
	zone_poly(rect(cu0, cu1, LOBBY_D, vu), y0 - 0.5, yc, corr_txt)


# --- a unit ------------------------------------------------------------------------------------------------------------

## One model unit in the current unit frame S (x 0..w along the corridor, z 0..d away from it; floor Y0). The corridor
## wall (z 0) gets the entry door. Front strip z 0..front: entry, kitchen, living room, shared baths at the ends;
## bedrooms side by side behind it (ensuite baths in their front corners). Finishes and the kitchen layout come from
## LOOK (photos in research/interiors-photos-2026-12-04.md where there are any). Euclid Commons has its own plan,
## walked in its Matterport tour (_ec_unit).
func _unit(b: Dictionary, t: Dictionary, pl: Dictionary, look: Dictionary, key: String) -> void:
	LK = look
	if key == "ec:4bd2ba":
		_ec_unit(b, t, pl, look, key)
		return
	var w: float = pl.w
	var d: float = pl.d
	var fr: float = pl.front
	var yc := H - 0.3
	var rooms: Array = pl.rooms
	var n := rooms.size()
	var ens: bool = pl.ensuite
	var nb: int = pl.baths
	room_name("Living room" if pl.living else "Entry", 0, w, 0, fr if n else d) # polish
	var wall_c: int = look.wall
	var oc: int = look.get("outer", wall_c)
	var of: float = look.get("outer_fin", 1.0)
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
	WLL(0.0, 0.0, w, 0.0, 0.0, yc, oc, [[door_x - 0.5, door_x + 0.5, 0.0, 2.15]], of)
	var dt := atl(door_x, 0.0, 0.0, 0, -1)                # corridor side
	K.door(dt, {"frame_solid": false, "w": 1.0, "h": 2.15, "open": 95.0, "swing_in": true, "leaf": look.get("door", WOOD), "vision": false})
	WLL(0.0, d, w, d, 0.0, yc, oc, [], of)
	WLL(0.0, -0.05, 0.0, d + 0.05, 0.0, yc, oc, [], of)
	WLL(w, -0.05, w, d + 0.05, 0.0, yc, oc, [], of)
	var plate := atl(door_x + 0.75, 0.0, -0.01, 0, -1)
	K.box(plate, Vector3(-0.17, 1.42, 0.0), Vector3(0.17, 1.62, 0.012), 0x3c3f42)
	_label(plate, Vector3(0, 1.52, 0.016), "%d" % (int(t.units.floors[0]) * 100 + int(t.units.first)), 0.075) # polish
	var hp := atl(door_x, 0.0, 1.2, 0, 1)
	homes[key] = {"at": _a(hp.origin), "door": _a(atl(door_x, 0.0, -0.8, 0, -1).origin), "plate": _a(plate * Vector3(0, 1.52, 0.014)),
		"face": _a(plate.basis.z), "building": b.id, "type": t.id}
	_unit_doors.append(S.ou + door_x)
	# Shared baths.
	for bt in baths_front:
		var x0: float = bt[0]
		var x1: float = bt[1]
		var inner := x1 if x0 == 0.0 else x0
		var dir := 1.0 if x0 == 0.0 else -1.0
		WLL(inner, 0.0, inner, fr, 0.0, yc, wall_c, [[fr - 1.15, fr - 0.3, 0.0, 2.1]])
		_bath(x0, x1, 0.0, fr, dir)
	# Bedrooms (a window each on the far wall).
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
			_window((rx0 + rx1) / 2.0, d, minf(bw - 0.8, 2.2))
	else:
		# Studio: one room, the bed at the back, the closet on the side wall.
		_bed(w - 1.1, d - 2.1, false, 1.0)
		_desk(0.15, d - 1.5, 1, 0)
		if look.get("slide", false):
			_closet(0.02, fr + 0.2, fr + 2.0)
		else:
			_wardrobe(w - 1.15, fr + 0.1, 0, 1)
		_window(w / 2.0, d, w - 1.6)
	# Kitchen along the corridor wall (on the side of the door away from the living room), living room in front of
	# the bedrooms.
	if pl.kitchen:
		var kx0 := free0 + 0.15
		var kx1 := minf(door_x - 0.7, kx0 + 3.2)
		var sgn := 1.0
		if kx1 - kx0 < 1.6:
			kx0 = door_x + 0.7
			kx1 = minf(free1 - 0.15, kx0 + 3.2)
			sgn = -1.0
		_kitchen(kx0, kx1, sgn, w)
		if pl.living and n > 0:
			var tx := minf(door_x + 1.6, free1 - 1.0)
			K.place("table_round", Transform3D(F.basis, W3(L(tx, fr * 0.55).x, Y0, L(tx, fr * 0.55).y)))
	if pl.living and n > 0:
		var sx := (free0 + door_x) / 2.0 if not pl.kitchen else (door_x + free1) / 2.0 + 0.6
		sx = clampf(sx, free0 + 1.2, free1 - 1.2)
		_sofa(sx, fr - 0.55, look.get("sofa", 0x6a6660))
		BL(sx - 0.45, sx + 0.45, 0.0, 0.42, fr - 1.75, fr - 1.25, look.get("desk", WOOD), true)
		if not pl.kitchen:
			var cx := maxf(sx - 1.6, free0 + 0.5)                  # clear of the wall (Fenn: it stood 2 cm into it)
			K.place("chair_lounge", Transform3D(F.basis, W3(L(cx, fr - 1.5).x, Y0, L(cx, fr - 1.5).y)))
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
	if look.get("duct", false):
		_duct(0.3, w - 0.3, fr * 0.5, yc)
	if look.has("base"):
		# Tall white baseboards on the outer walls (University Studios, US-1); doorway left clear.
		var c := L(w / 2.0, d / 2.0)
		var cp := P(c.x, c.y)
		var e: Array = [[0.0, 0.01, w, 0.01, [[door_x - 0.55, door_x + 0.55]]], [0.0, d - 0.01, w, d - 0.01, []], [0.01, 0.0, 0.01, d, []], [w - 0.01, 0.0, w - 0.01, d, []]]
		for q in e:
			var a := L(q[0], q[1])
			var bb := L(q[2], q[3])
			K.wall_finish(P(a.x, a.y), P(bb.x, bb.y), Y0, cp, {"base": 0.15, "base_colour": look.base, "skip": q[4]})
	var plan_txt: String = t.plan
	var txt := "%s, the model unit: %s. Room count, beds, baths and kitchen from the published plan (%s, viewed 4 Dec 2026)." % [t.name, plan_txt, t.src]
	if look.has("seen"):
		txt += " From photos (%s, %s): %s. Still approximate: %s (%.1f x %.1f m, %s). Every unit of this listing is built as this one." % [look.src, RESEARCH, look.seen, look.approx, w, d, t.sqft_label]
	else:
		txt += " The sizes (%.1f x %.1f m, %s), finishes and furniture positions are approximate. Every unit of this listing is built as this one." % [w, d, t.sqft_label]
	zone_poly(rect_l(0.0, w, 0.0, d), Y0 - 0.5, Y0 + yc, txt)


## Euclid Commons 4-bedroom 2-bath, laid out as walked in its Matterport tour (EC-1): four bedrooms in a row on the
## window wall (two at each end) with the living room in the middle bay, a full-width hall in front of them, the
## kitchen (one straight run) and dining table in the centre of the corridor side by the entry door, and a bath at
## each end of the corridor side: a double-sink alcove open to the hall and a toilet/tub room behind it.
## Same outline, size and entry door position as before (x 0..13.6, z 0..7.0, door at the middle).
func _ec_unit(b: Dictionary, t: Dictionary, pl: Dictionary, look: Dictionary, key: String) -> void:
	var w: float = pl.w
	var d: float = pl.d
	var yc := H - 0.3
	var wall_c: int = look.wall
	var hz0 := 2.8                     # hall from here ...
	var hz1 := 4.0                     # ... to the bedroom wall
	var bw := 2.7                      # bedroom bay width; the living bay takes the middle
	var lv0 := 2.0 * bw
	var lv1 := w - 2.0 * bw
	var door_x := w / 2.0
	room_name("Living room", 0, w, 0, d) # polish
	K.flooring(rect_l(0.0, w, 0.0, d), Y0, look.apt_floor, look.apt_col)
	K.ceiling(rect_l(0.0, w, 0.0, d), Y0 + yc, "plain", 0xf3f1ea)
	for r in [[0.0, lv0], [lv1, w]]:
		K.flooring(rect_l(r[0] + 0.02, r[1] - 0.02, hz1 + 0.02, d - 0.02), Y0 + 0.006, look.bed_floor, look.bed_col, false)
	WLL(0.0, 0.0, w, 0.0, 0.0, yc, wall_c, [[door_x - 0.5, door_x + 0.5, 0.0, 2.15]])
	K.door(atl(door_x, 0.0, 0.0, 0, -1), {"frame_solid": false, "w": 1.0, "h": 2.15, "open": 95.0, "swing_in": true, "leaf": look.door, "vision": false})
	WLL(0.0, d, w, d, 0.0, yc, wall_c)
	WLL(0.0, -0.05, 0.0, d + 0.05, 0.0, yc, wall_c)
	WLL(w, -0.05, w, d + 0.05, 0.0, yc, wall_c)
	var plate := atl(door_x + 0.75, 0.0, -0.01, 0, -1)
	K.box(plate, Vector3(-0.17, 1.42, 0.0), Vector3(0.17, 1.62, 0.012), 0x3c3f42)
	_label(plate, Vector3(0, 1.52, 0.016), "%d" % (int(t.units.floors[0]) * 100 + int(t.units.first)), 0.075) # polish
	var hp := atl(door_x, 0.0, 1.2, 0, 1)
	homes[key] = {"at": _a(hp.origin), "door": _a(atl(door_x, 0.0, -0.8, 0, -1).origin), "plate": _a(plate * Vector3(0, 1.52, 0.014)),
		"face": _a(plate.basis.z), "building": b.id, "type": t.id}
	_unit_doors.append(S.ou + door_x)
	BL(door_x + 0.75, door_x + 1.15, 1.3, 1.9, 0.0, 0.08, 0xd8d6d0)       # electrical panel by the entry (EC-1)
	# Baths at both ends of the corridor side: toilet/tub room against the corridor wall, double-sink alcove in front.
	for side in [0, 1]:
		var xo := 0.0 if side == 0 else w
		var s := 1.0 if side == 0 else -1.0
		room_name("Bathroom", minf(xo, xo + s * bw), maxf(xo, xo + s * bw), 0, hz0) # polish
		var xi := xo + s * bw                         # the bath block's inner wall
		WLL(xi, 0.0, xi, hz0, 0.0, yc, wall_c)
		var t0 := 1.95 if side == 0 else 0.1
		WLL(minf(xo, xi), 1.7, maxf(xo, xi), 1.7, 0.0, yc, wall_c, [[t0, t0 + 0.65, 0.0, 2.05]])
		K.flooring(rect_l(minf(xo, xi) + 0.02, maxf(xo, xi) - 0.02, 0.02, hz0), Y0 + 0.012, "vct", TILE, false, 0.3)
		BL(xo + s * 0.05, xo + s * 0.8, 0.0, 0.55, 0.05, 1.65, WHITE, true)                # tub
		BL(xo + s * 0.12, xo + s * 0.73, 0.5, 0.56, 0.12, 1.58, 0xc8d4da)
		BL(xo + s * 1.0, xo + s * 1.45, 0.0, 0.42, 0.06, 0.7, WHITE, true)                 # toilet
		BL(xo + s * 1.02, xo + s * 1.43, 0.42, 0.8, 0.06, 0.24, WHITE)
		# Double vanity in the alcove (cherry, tan top, two basins), mirror above.
		BL(xo + s * 0.1, xo + s * 1.75, 0.0, 0.86, 1.72, 2.25, look.cab, true)
		BL(xo + s * 0.08, xo + s * 1.77, 0.86, 0.9, 1.7, 2.27, look.top)
		for sk in [0.5, 1.3]:
			BL(xo + s * (sk - 0.2), xo + s * (sk + 0.2), 0.9, 0.91, 1.8, 2.1, WHITE)
		BL(xo + s * 0.15, xo + s * 1.7, 1.15, 1.95, 1.702, 1.712, 0xc8d4da)                # mirror, on the wall (z 1.7)
	# Bedroom wall, partitions; the living bay is open to the hall. Each pair's doors sit either side of the
	# partition between them (0.75 m doors). [x0, x1, door start, door near x1]
	var rooms_x := [[0.0, bw, bw - 0.9, true], [bw, lv0, bw + 0.15, false], [lv1, w - bw, w - bw - 0.9, true], [w - bw, w, w - bw + 0.15, false]]
	WLL(0.0, hz1, lv0, hz1, 0.0, yc, wall_c, [[bw - 0.9, bw - 0.15, 0.0, 2.05], [bw + 0.15, bw + 0.9, 0.0, 2.05]])
	WLL(lv1, hz1, w, hz1, 0.0, yc, wall_c, [[bw - 0.9, bw - 0.15, 0.0, 2.05], [bw + 0.15, bw + 0.9, 0.0, 2.05]])
	for xp in [bw, lv0, lv1, w - bw]:
		WLL(xp, hz1, xp, d, 0.0, yc, wall_c)
	for r in rooms_x:
		var title := "Bedroom %d" % (rooms_x.find(r) + 1) # polish
		room_name(title, r[0], r[1], hz1, d)
		bedroom_door(r[2] + 0.375, hz1, 0.75, title)
		_ec_bedroom(r[0], r[1], hz1, d, not r[3], r[2])
		_window((r[0] + r[1]) / 2.0, d, 1.3)
	# Living room (middle bay): dark brown sofa and armchair, cherry coffee table and TV shelf on black steel frames.
	_window((lv0 + lv1) / 2.0, d, 1.5)
	BL(lv0 + 0.02, lv0 + 0.9, 0.05, 0.42, hz1 + 0.6, hz1 + 2.5, look.sofa, true)
	BL(lv0 + 0.02, lv0 + 0.22, 0.42, 0.85, hz1 + 0.6, hz1 + 2.5, look.sofa)
	BL(lv0 + 1.25, lv0 + 1.85, 0.38, 0.42, hz1 + 1.1, hz1 + 2.0, look.cab, true)
	BL(lv0 + 1.27, lv0 + 1.83, 0.0, 0.38, hz1 + 1.12, hz1 + 1.98, 0x1e1e20)
	BL(lv1 - 0.42, lv1 - 0.02, 0.0, 0.6, hz1 + 0.9, hz1 + 2.2, 0x1e1e20, true)
	BL(lv1 - 0.44, lv1 - 0.02, 0.6, 0.63, hz1 + 0.88, hz1 + 2.22, look.cab)
	BL(lv1 - 0.12, lv1 - 0.07, 0.75, 1.4, hz1 + 1.0, hz1 + 2.1, 0x101012)                  # a TV
	BL(lv0 + 1.9, lv1 - 0.1, 0.05, 0.42, d - 0.85, d - 0.02, look.sofa)                     # armchair by the window
	BL(lv0 + 1.9, lv1 - 0.1, 0.42, 0.8, d - 0.22, d - 0.02, look.sofa)
	# Kitchen: one straight run on the corridor wall west of the door (black fridge, range, dishwasher; cherry shaker
	# uppers and lowers; tan granite-look top). Dining east of the door: square cherry table, four chairs.
	_kitchen(bw + 0.15, door_x - 0.75, 1.0, w)
	var tx := door_x + 2.2
	BL(tx - 0.45, tx + 0.45, 0.72, 0.76, 1.15, 2.05, look.cab, true)
	for p in [[-0.4, 1.2], [0.37, 1.2], [-0.4, 1.97], [0.37, 1.97]]:
		BL(tx + p[0], tx + p[0] + 0.04, 0.0, 0.72, p[1], p[1] + 0.04, 0x1e1e20)
	for c in [[tx - 0.8, 1.6, 1, 0], [tx + 0.8, 1.6, -1, 0], [tx, 0.75, 0, 1], [tx, 2.45, 0, -1]]:
		_chair_ply(c[0], c[1], c[2], c[3])
	for lx in [door_x - 2.0, door_x, tx]:
		BL(lx - 0.16, lx + 0.16, yc - 0.03, yc, 1.4 - 0.16, 1.4 + 0.16, 0xfff3d6, false, 1.0, 1.4)
	for lx in [bw / 2.0, (lv0 + lv1) / 2.0, w - bw / 2.0]:
		BL(lx - 0.16, lx + 0.16, yc - 0.03, yc, (hz0 + hz1) / 2.0 - 0.16, (hz0 + hz1) / 2.0 + 0.16, 0xfff3d6, false, 1.0, 1.4)
	var txt := "%s, the model unit: %s (published plan: %s, viewed 4 Dec 2026). From the Matterport 3D tour (%s, %s): %s. Still approximate: %s; furniture positions. Every unit of this listing is built as this one." % [t.name, t.plan, t.src, look.src, RESEARCH, look.seen, look.approx]
	zone_poly(rect_l(0.0, w, 0.0, d), Y0 - 0.5, Y0 + yc, txt)


## A Euclid Commons bedroom (EC-1): the bed under the window, a cherry desk and chair, a cherry dresser, a closet by
## the door. mir: laid out from the x1 side. door0: the door's near edge on the bedroom wall (x).
func _ec_bedroom(x0: float, x1: float, z0: float, z1: float, mir: bool, door0: float) -> void:
	var X := func(t: float) -> float:
		return x1 - t if mir else x0 + t
	var yc := H - 0.3
	var bwid := x1 - x0
	# Bed along the window wall.
	var hue: int = BLANKETS[_bed_no % BLANKETS.size()]
	_bed_no += 1
	BL(X.call(0.08), X.call(2.08), 0.0, 0.32, z1 - 1.0, z1 - 0.02, 0x2a2a2c, true)
	BL(X.call(0.1), X.call(2.06), 0.32, 0.5, z1 - 0.98, z1 - 0.05, 0x1e2a4a)              # navy mattress
	BL(X.call(0.12), X.call(1.45), 0.5, 0.56, z1 - 0.97, z1 - 0.06, hue)
	BL(X.call(1.6), X.call(2.0), 0.5, 0.6, z1 - 0.85, z1 - 0.2, 0xfbfaf5)
	# Closet beside the door (against the bedroom wall), white doors.
	var c0 := door0 + 0.85 if mir else door0 - 1.4
	BL(c0, c0 + 1.3, 0.0, 2.05, z0 + 0.04, z0 + 0.62, 0xf2f0ea, true)
	BL(c0 + 0.645, c0 + 0.655, 0.1, 1.95, z0 + 0.62, z0 + 0.63, 0xc8c4bc)
	# Desk against the partition on the door side, dresser against the other side wall (abutting the closet).
	BL(X.call(bwid - 0.62), X.call(bwid - 0.02), 0.72, 0.76, z0 + 0.95, z0 + 2.0, LK.desk, true)
	BL(X.call(bwid - 0.6), X.call(bwid - 0.04), 0.0, 0.72, z0 + 0.97, z0 + 1.0, LK.desk)
	BL(X.call(bwid - 0.6), X.call(bwid - 0.04), 0.0, 0.72, z0 + 1.95, z0 + 1.98, LK.desk)
	var cpos := L(X.call(bwid - 0.95), z0 + 1.45)
	K.place("chair_class", Transform3D(F.basis.rotated(Vector3.UP, (PI / 2.0 if not mir else -PI / 2.0) * SD), W3(cpos.x, Y0, cpos.y)))
	BL(X.call(0.02), X.call(0.5), 0.0, 0.85, z0 + 0.62, z0 + 1.5, LK.desk, true)
	BL(X.call(0.5), X.call(0.51), 0.15, 0.8, z0 + 0.67, z0 + 1.45, 0x5a3020)
	BL((x0 + x1) / 2.0 - 0.18, (x0 + x1) / 2.0 + 0.18, yc - 0.03, yc, (z0 + z1) / 2.0 - 0.18, (z0 + z1) / 2.0 + 0.18, 0xfff3d6, false, 1.0, 1.4)


## A bent-plywood chair on black legs (EC-1 dining chairs), facing local (dx, dz). Not solid (as kit chairs).
func _chair_ply(x: float, z: float, dx: int, dz: int) -> void:
	BL(x - 0.21, x + 0.21, 0.44, 0.48, z - 0.21, z + 0.21, 0xb08a5a)
	for p in [[-0.18, -0.18], [0.16, -0.18], [-0.18, 0.16], [0.16, 0.16]]:
		BL(x + p[0], x + p[0] + 0.02, 0.0, 0.44, z + p[1], z + p[1] + 0.02, 0x1e1e20)
	if dx != 0:
		BL(x - dx * 0.21, x - dx * 0.19, 0.48, 0.85, z - 0.2, z + 0.2, 0xb08a5a)
	else:
		BL(x - 0.2, x + 0.2, 0.48, 0.85, z - dz * 0.21, z - dz * 0.19, 0xb08a5a)


func _bedroom(x0: float, x1: float, z0: float, z1: float, beds: int, ens: bool, i: int) -> void:
	var title := "Bedroom %d" % (i + 1) # polish
	room_name(title, x0, x1, z0, z1)
	bedroom_door(x1 - 0.7, z0, 0.9, title)
	var yc := H - 0.3 if _unit_yc <= 0.0 else _unit_yc
	if LK.has("bed_floor"):
		var bz0 := z0 + 2.0 if ens else z0
		K.flooring(rect_l(x0 + 0.02, x1 - 0.02, bz0 + 0.02, z1 - 0.02), Y0 + 0.006, LK.bed_floor, LK.bed_col, false)
		if ens:
			K.flooring(rect_l(x0 + 1.72, x1 - 0.02, z0 + 0.02, z0 + 2.0), Y0 + 0.006, LK.bed_floor, LK.bed_col, false)
	if ens:
		var bx1 := x0 + 1.7
		WLL(bx1, z0, bx1, z0 + 2.0, 0.0, yc, 0xe9e6de, [[0.95, 1.8, 0.0, 2.1]])
		WLL(x0, z0 + 2.0, bx1 + 0.05, z0 + 2.0, 0.0, yc, 0xe9e6de)
		_bath(x0, bx1, z0, z0 + 2.0, 1.0)
	if beds == 2:
		_bed(x0 + 0.12, z1 - 2.08, false, 1.0)
		_bed(x1 - 1.1, z1 - 2.08, false, 1.0)
		if LK.get("beds", "") == "raised":
			# Fenn Tower (CSU tour video frames, Oct 2026; FT-2 rendering): a half-height partition between the two
			# bed nooks of a double, from the far wall the length of a bed.
			BL((x0 + x1) / 2.0 - 0.06, (x0 + x1) / 2.0 + 0.06, 0.0, 1.35, z1 - 2.1, z1 - 0.02, LK.wall, true)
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


## A twin bed (head against the far wall): frame, mattress, pillow, blanket. Fenn Tower (FT-2 rendering): raised on a
## light-maple drawer base with grey metal end frames.
func _bed(x0: float, z0: float, _along_x: bool, _h: float) -> void:
	var hue: int = BLANKETS[_bed_no % BLANKETS.size()]
	_bed_no += 1
	var y := 0.32
	if LK.get("beds", "") == "raised":
		y = 0.72
		var dc: int = LK.get("drawer", 0xd2b483)
		BL(x0 + 0.04, x0 + 0.94, 0.0, y, z0 + 0.05, z0 + 1.95, dc, true)
		for dz in [0.3, 0.98, 1.66]:                                  # drawer fronts on the room side
			BL(x0 + 0.03, x0 + 0.04, 0.12, 0.6, z0 + dz - 0.3, z0 + dz + 0.3, Color.hex((dc << 8) | 0xff).darkened(0.12).to_rgba32() >> 8)
			BL(x0 + 0.94, x0 + 0.95, 0.12, 0.6, z0 + dz - 0.3, z0 + dz + 0.3, Color.hex((dc << 8) | 0xff).darkened(0.12).to_rgba32() >> 8)
		for ez in [z0, z0 + 1.96]:
			BL(x0, x0 + 0.98, 0.0, y + 0.35, ez, ez + 0.04, LK.get("bed_frame", 0x8a8c8e))
	else:
		BL(x0, x0 + 0.98, 0.0, y, z0, z0 + 2.0, WOOD, true)
	BL(x0 + 0.03, x0 + 0.95, y, y + 0.18, z0 + 0.03, z0 + 1.97, 0xeeeae0)
	BL(x0 + 0.18, x0 + 0.8, y + 0.18, y + 0.28, z0 + 1.5, z0 + 1.9, 0xfbfaf5)
	BL(x0 + 0.01, x0 + 0.97, y + 0.18, y + 0.24, z0 + 0.04, z0 + 1.42, hue)
	if LK.get("beds", "") != "raised":
		BL(x0, x0 + 0.98, 0.32, 0.85, z0 + 1.96, z0 + 2.0, WOOD)


func _desk(x0: float, z0: float, _dx: int, dz: int) -> void:
	BL(x0, x0 + 1.1, 0.72, 0.76, z0, z0 + 0.6, LK.get("desk", WOOD), true)
	for p in [[x0, z0], [x0 + 1.05, z0], [x0, z0 + 0.55], [x0 + 1.05, z0 + 0.55]]:
		BL(p[0], p[0] + 0.05, 0.0, 0.72, p[1], p[1] + 0.05, LK.get("desk_leg", 0x3a3a3a))
	var cz := z0 - 0.45 if dz < 0 else z0 + 1.05
	var c := L(x0 + 0.55, cz)
	K.place("chair_class", Transform3D(F.basis.rotated(Vector3.UP, 0.0 if (dz < 0) == (S.sz > 0) else PI), W3(c.x, Y0, c.y)))
	BL(x0 + 0.3, x0 + 0.75, 0.76, 0.78, z0 + 0.15, z0 + 0.45, 0x2a2c30)     # a laptop


func _wardrobe(x0: float, z0: float, _dx: int, _dz: int) -> void:
	var c: int = LK.get("desk", 0xc9b38f) if LK.get("beds", "") == "raised" else 0xc9b38f
	BL(x0, x0 + 0.65, 0.0, 2.0, z0, z0 + 0.6, c, true)
	BL(x0 + 0.32, x0 + 0.33, 0.1, 1.9, z0 + 0.6, z0 + 0.61, 0x6a5a40)


## A closet with white sliding doors along the side wall x = x0 (University Studios, US-1), from z0 to z1.
func _closet(x0: float, z0: float, z1: float) -> void:
	BL(x0, x0 + 0.6, 0.0, 2.1, z0, z1, 0xf4f3ef, true)
	BL(x0 + 0.6, x0 + 0.61, 0.05, 2.05, (z0 + z1) / 2.0 - 0.01, (z0 + z1) / 2.0 + 0.01, 0xc8c4bc)


## A sofa (box, solid) with its back towards +z at unit-local (x, z): its centre.
func _sofa(x: float, z: float, col: int) -> void:
	BL(x - 0.85, x + 0.85, 0.05, 0.42, z - 0.42, z + 0.42, col, true)
	BL(x - 0.85, x + 0.85, 0.42, 0.82, z + 0.26, z + 0.42, col)
	BL(x - 0.85, x - 0.72, 0.42, 0.6, z - 0.42, z + 0.26, col)
	BL(x + 0.72, x + 0.85, 0.42, 0.6, z - 0.42, z + 0.26, col)


## A window on the unit's far wall (z = zw), centred at x, w wide, in the building's style (LOOK win): a lit panel
## (no texture), a frame and, where the photos show them, blinds or roller shades.
func _window(x: float, zw: float, w: float) -> void:
	var st: String = LK.get("win", "")
	if st == "" or w < 0.6:
		return
	var yc := H - 0.3
	var y0 := 0.9
	var y1 := 2.3
	match st:
		"ftc":
			y0 = 0.1
			y1 = yc - 0.1
		"strip":
			y0 = 1.0
			y1 = 2.2
		"arched", "tall":
			y0 = 0.6
			y1 = yc - 0.15
	var fr: int = LK.get("frame", 0xf4f3ef if st != "ftc" else 0x2a2a2c)
	var at_w := atl(x, 0.0, zw, 0, -1)
	K.panel(at_w, -w / 2, y0, w / 2, y1, 0.006, SKY, 1.0, 0.7)
	preload("res://tools/polish/window_view.gd").paint(K, at_w, w, y0, y1) # polish
	K.box(at_w, Vector3(-w / 2 - 0.05, y0 - 0.05, 0.0), Vector3(w / 2 + 0.05, y0, 0.06 if st != "strip" else 0.25), fr)
	K.box(at_w, Vector3(-w / 2 - 0.05, y1, 0.0), Vector3(w / 2 + 0.05, y1 + 0.05, 0.06), fr)
	K.box(at_w, Vector3(-w / 2 - 0.05, y0, 0.0), Vector3(-w / 2, y1, 0.06), fr)
	K.box(at_w, Vector3(w / 2, y0, 0.0), Vector3(w / 2 + 0.05, y1, 0.06), fr)
	K.box(at_w, Vector3(-0.02, y0, 0.0), Vector3(0.02, y1, 0.05), fr)
	if st == "double":
		K.box(at_w, Vector3(-w / 2, (y0 + y1) / 2.0 - 0.025, 0.0), Vector3(w / 2, (y0 + y1) / 2.0 + 0.025, 0.05), fr)
	if LK.has("shade"):
		# Blinds or shades pulled a third of the way down.
		var sh := y1 - (y1 - y0) * (0.33 if st != "ftc" else 0.25)
		K.box(at_w, Vector3(-w / 2, sh, 0.02), Vector3(w / 2, y1, 0.04), LK.shade)
	if LK.get("heater", false):
		K.box(at_w, Vector3(-w / 2, 0.08, 0.0), Vector3(w / 2, 0.3, 0.1), 0xf0eee8)    # baseboard heater (US-1)


## An exposed spiral duct (Edge ED-1, Tower Press TP-1) along the unit at local z, under the ceiling yc: a box
## with seam bands (no round meshes: kit boxes only).
func _duct(x0: float, x1: float, z: float, yc: float) -> void:
	BL(x0, x1, yc - 0.5, yc - 0.12, z - 0.19, z + 0.19, 0xa8aaac)
	var x := x0 + 0.6
	while x < x1 - 0.3:
		BL(x - 0.03, x + 0.03, yc - 0.52, yc - 0.1, z - 0.21, z + 0.21, 0x8a8c8e)
		x += 1.5
	for hx in [x0 + 0.4, (x0 + x1) / 2.0, x1 - 0.4]:
		BL(hx - 0.01, hx + 0.01, yc - 0.12, yc, z - 0.01, z + 0.01, 0x5a5c5e)


## Kitchen along the corridor wall from x0 to x1. sgn +1: the entry door is past x1 (the fridge goes at x0, the far
## end); -1: the door is before x0. Layout from LOOK kit: run (one straight run), l_bar/bar (a return at the
## door-side end with a raised bar and stools on its outer side), island (a parallel island with stools), peninsula
## (a parallel counter from the side wall). Colours: cab, top, appl (fridge, range, dishwasher). unit_w: the unit's
## width (for a peninsula from the side wall).
func _kitchen(x0: float, x1: float, sgn := 1.0, unit_w := 0.0) -> void:
	room_name("Kitchen", x0, x1, 0, 2.2) # polish
	var cab: int = LK.get("cab", CAB)
	var top: int = LK.get("top", COUNTER)
	var appl: int = LK.get("appl", STEEL)
	var lk := x1 - x0
	var X := func(t: float) -> float:
		return x0 + t if sgn > 0.0 else x1 - t
	BL(X.call(0.05), X.call(0.8), 0.0, 1.85, 0.08, 0.78, appl, true)                       # fridge
	BL(X.call(0.8), X.call(lk), 0.0, 0.88, 0.08, 0.7, cab, true)
	BL(X.call(0.78), X.call(lk + 0.02), 0.88, 0.92, 0.06, 0.72, top)
	var hood: bool = LK.get("hood", false)
	if hood:
		BL(X.call(0.8), X.call(1.0), 1.45, 2.15, 0.08, 0.42, cab)
		BL(X.call(1.0), X.call(1.62), 1.75, 2.15, 0.08, 0.5, STEEL)                          # stainless hood
		BL(X.call(1.62), X.call(lk), 1.45, 2.15, 0.08, 0.42, cab)
	elif LK.get("shelves", false):
		BL(X.call(0.8), X.call(1.8), 1.45, 2.15, 0.08, 0.42, cab)
		for sy in [1.5, 1.85]:
			BL(X.call(1.9), X.call(lk), sy, sy + 0.04, 0.0, 0.36, 0x9a7a58)                   # open shelves (EG-1), on the wall
	else:
		BL(X.call(0.8), X.call(lk), 1.45, 2.15, 0.08, 0.42, cab)
	if LK.get("splash", false):
		BL(X.call(0.8), X.call(lk), 0.92, 1.45 if not hood else 1.75, 0.08, 0.09, top)        # full-height backsplash
	BL(X.call(1.0), X.call(1.6), 0.92, 0.94, 0.15, 0.6, 0x1c1c1e)                          # cooktop
	BL(X.call(1.0), X.call(1.6), 0.1, 0.86, 0.7, 0.72, appl)                                # range front
	BL(X.call(2.0), X.call(2.5), 0.9, 0.93, 0.15, 0.55, STEEL)                             # sink
	if lk > 3.1:
		BL(X.call(2.55), X.call(3.1), 0.1, 0.86, 0.7, 0.72, appl)                           # dishwasher
	# Shaker / slab doors read as a darker line between the door pairs.
	var t := 1.2
	while t < lk - 0.1:
		BL(X.call(t) - 0.005, X.call(t) + 0.005, 0.1, 0.84, 0.7, 0.71, _shade(cab, 0.7))
		t += 0.6
	var kind: String = LK.get("kit", "run")
	var stools: int = LK.get("stools", 0)
	var lamp := []
	match kind:
		"l_bar", "bar":
			var rl := 2.6 if kind == "l_bar" else 2.2
			BL(X.call(lk - 0.62), X.call(lk), 0.0, 0.88, 0.7, rl, cab, true)
			BL(X.call(lk - 0.64), X.call(lk + 0.02), 0.88, 0.92, 0.7, rl + 0.02, top)
			BL(X.call(lk), X.call(lk + 0.3), 1.04, 1.08, 0.75, rl, top)                  # the raised bar
			BL(X.call(lk - 0.02), X.call(lk), 0.92, 1.04, 0.75, rl, top)
			for i in stools:
				var sz := 0.75 + (rl - 0.75) * (i + 0.5) / stools
				_stool(X.call(lk + 0.6), sz, 0.78)
				lamp.append([X.call(lk + 0.1), sz])
		"island", "peninsula":
			var a0 := 0.6
			var a1 := lk - 0.1
			if kind == "peninsula" and unit_w > 0.0:
				# From the side wall at the kitchen's far end (no slot between them).
				a0 = (x1 - unit_w + 0.02) if sgn < 0.0 else (-x0 + 0.02)
				a1 = lk - 0.5
			BL(X.call(a0), X.call(a1), 0.0, 0.88, 1.75, 2.3, LK.get("pen_base", cab), true)
			BL(X.call(a0), X.call(a1), 0.88, 0.92, 1.73, 2.55, top)
			for i in stools:
				var sx: float = X.call(a0 + (a1 - a0) * (i + 0.5) / stools)
				_stool(sx, 2.85, 0.72)
				lamp.append([sx, 2.1])
	if LK.get("pend", false) or kind == "island":
		var yc := H - 0.3
		for q in lamp.slice(0, 2) if lamp.size() > 2 else lamp:
			BL(q[0] - 0.005, q[0] + 0.005, 2.0, yc, q[1] - 0.005, q[1] + 0.005, 0x1e1e20)
			BL(q[0] - 0.07, q[0] + 0.07, 1.75, 2.0, q[1] - 0.07, q[1] + 0.07, 0x2a2a2c if kind != "peninsula" else 0xd8e4ea)
			BL(q[0] - 0.05, q[0] + 0.05, 1.73, 1.75, q[1] - 0.05, q[1] + 0.05, 0xfff3d6, false, 1.0, 1.6)


## A bar stool: dark seat on metal legs (not solid, as kit chairs), seat height sh.
func _stool(x: float, z: float, sh: float) -> void:
	BL(x - 0.19, x + 0.19, sh - 0.05, sh, z - 0.19, z + 0.19, 0x1e1e20)
	BL(x - 0.02, x + 0.02, 0.0, sh - 0.05, z - 0.02, z + 0.02, 0x9a9c9e)
	BL(x - 0.16, x + 0.16, 0.25, 0.27, z - 0.16, z + 0.16, 0x9a9c9e)
	BL(x - 0.17, x + 0.17, 0.0, 0.02, z - 0.17, z + 0.17, 0x9a9c9e)


static func _shade(c: int, k: float) -> int:
	var r := int(((c >> 16) & 255) * k)
	var g := int(((c >> 8) & 255) * k)
	var b := int((c & 255) * k)
	return (r << 16) | (g << 8) | b


func _bath(x0: float, x1: float, z0: float, z1: float, _dir: float) -> void:
	room_name("Bathroom", x0, x1, z0, z1) # polish
	K.flooring(rect_l(x0 + 0.02, x1 - 0.02, z0 + 0.02, z1 - 0.02), Y0 + 0.012, "vct", TILE, false, 0.3)
	var far := z0 + 0.05 if z1 - z0 < 2.1 else z0 + 0.05
	BL(x0 + 0.05, x0 + 0.95, 0.0, 0.08, far, far + 0.9, WHITE, true)          # shower tray
	BL(x0 + 0.05, x0 + 0.95, 0.08, 2.0, far + 0.9, far + 0.92, 0xb9c9d0)     # screen
	BL(x1 - 0.55, x1 - 0.1, 0.0, 0.42, z1 - 0.75, z1 - 0.3, WHITE, true)     # toilet
	BL(x1 - 0.5, x1 - 0.1, 0.42, 0.8, z1 - 0.3, z1 - 0.12, WHITE)
	BL(x0 + 0.05, x0 + 0.6, 0.0, 0.85, z1 - 0.65, z1 - 0.1, WHITE, true)     # vanity
	BL(x0 + 0.002, x0 + 0.012, 1.1, 1.8, z1 - 0.6, z1 - 0.15, 0xc8d4da)        # mirror, on the wall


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
	LK = look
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


var _unit_yc := 0.0                # a unit's own ceiling height for _bedroom (the Lofts' storeys are taller)


func _lofts_unit(b: Dictionary, t: Dictionary, pl: Dictionary, look: Dictionary, num: int, LH: float) -> void:
	var w: float = pl.w
	var d: float = pl.d
	var fr: float = pl.front
	var yc := LH - 0.3
	_unit_yc = yc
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
	var nb: int = (pl.rooms as Array).size()
	for i in 3:
		var wx := 1.6 + i * 3.4
		if nb > 0:                        # one per bedroom, centred: they straddled the partitions (furniture check)
			if i >= nb:
				break
			wx = (i + 0.5) * w / nb - 0.7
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
	_unit_yc = 0.0
	_kitchen(2.4, 5.6, -1.0)
	room_name("Living room", 5.7, w, 0, fr) # polish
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
	root.set_meta("polish_rooms", room_names)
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
