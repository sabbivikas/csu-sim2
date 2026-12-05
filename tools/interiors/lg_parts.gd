extends RefCounted
## Shared pieces for the library and garage bakes (tools/interiors/library.gd, tools/interiors/garages.gd): a local
## frame (u along the building, v across it, turned to the OSM outline), stairs, elevators, doors whose lock follows
## the hours (scripts/features/library.gd), zones, rooms and the chunk save. Everything is built in the local frame
## and put under a "Frame" node turned and placed on the map; the meta written on the chunk root (zones, rooms,
## entrances, stalls) is converted to world coordinates, as tools/build_interiors.gd _save() writes it.
##
##   const Parts := preload("res://tools/interiors/lg_parts.gd")
##   var P := Parts.new(Vector2(cx, cz), angle)          # local (x, z) -> world: rotate by angle about +y, then move
##   P.begin("F1")                                       # a part (Node3D) with its own Kit: floors are hidden apart
##   P.K.wall(...)                                       # Kit calls take local coordinates
##   P.stair(...); P.lift(...); P.zone(...); P.room(...)
##   P.save("in_LB_MSL", "res://world/chunks/in_LB_MSL.scn", {...meta})
const Kit := preload("res://tools/interiors/kit.gd")
const PropKit := preload("res://tools/outdoor/prop_kit.gd")
const ELEVATOR := preload("res://scripts/world/elevator.gd")
const LAYER := 4

var origin := Vector2.ZERO        # world x, z of the local origin
var angle := 0.0                  # radians about +y (Godot: local +x = (cos a, -sin a) in world x, z)
var frame: Transform3D
var K                             # the Kit of the current part
var parts := {}                   # name -> Kit
var order: Array = []
var nodes: Array = []             # extra nodes under Frame (elevators, doors)
var zones: Array = []
var rooms: Array = []
var entrances: Array = []
var stalls: Array = []
var lifts := 0


func _init(o: Vector2, a: float) -> void:
	origin = o
	angle = a
	frame = Transform3D(Basis(Vector3.UP, a), Vector3(o.x, 0, o.y))


func begin(name: String) -> void:
	if not parts.has(name):
		parts[name] = Kit.new()
		order.append(name)
	K = parts[name]


## Local (x, z) to world (x, z).
func w2(p: Vector2) -> Vector2:
	var q := frame * Vector3(p.x, 0, p.y)
	return Vector2(q.x, q.z)


func w3(p: Vector3) -> Vector3:
	return frame * p


func wpoly(poly: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in poly:
		out.append(w2(p))
	return out


## World (x, z) to local.
func l2(p: Vector2) -> Vector2:
	var q := frame.affine_inverse() * Vector3(p.x, 0, p.y)
	return Vector2(q.x, q.z)


## The solid pieces of a Geometry2D clip / intersect result: drops holes (a piece inside another piece). A hole
## left in a solid would need splitting; callers cut their decks so that none happens (asserted here).
static func solids(res: Array) -> Array:
	var out := []
	for i in res.size():
		var hole := false
		for j in res.size():
			if i != j and Geometry2D.is_point_in_polygon(res[i][0], res[j]) and absf(_area(res[j])) > absf(_area(res[i])):
				hole = true
		if hole:
			push_warning("lg_parts: a hole in a clipped deck was dropped (its solid is kept whole)")
		else:
			out.append(res[i])
	return out


static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size():
		a += p[i].x * p[(i + 1) % p.size()].y - p[(i + 1) % p.size()].x * p[i].y
	return a / 2.0


static func rect(x0: float, z0: float, x1: float, z1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)])


func zone(poly: PackedVector2Array, y0: float, y1: float, text: String, open := true, extra := {}) -> void:
	var z := {"poly": wpoly(poly), "y0": y0, "y1": y1, "text": text, "open": open}
	z.merge(extra)
	zones.append(z)


func room(num: String, building: String, poly: PackedVector2Array, y0: float, y1: float, seats: int, kind: String) -> void:
	rooms.append({"num": num, "building": building, "poly": wpoly(poly), "y0": y0, "y1": y1, "seats": seats, "kind": kind})


## A box from p0 to p1 in local space (axis-aligned), colour, Kit finish, glow, collision.
func box(p0: Vector3, p1: Vector3, colour, collide := false, glow := 0.0, finish := 1.0) -> void:
	K.box(Transform3D(), p0, p1, colour, finish, glow, collide)


## A ramp surface along z from (z0, y0) to (z1, y1), x0..x1, drawn and walkable. stair: the invisible ramp under a
## drawn flight instead (not drawn; collision on Kit.RAMP_LAYER).
func ramp(x0: float, x1: float, z0: float, y0: float, z1: float, y1: float, colour, finish := 1.0, collide := true, stair := false) -> void:
	var p := [Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1)]
	if stair:
		K.ramp(p[0], p[1], p[2], p[3])
		return
	var up: Vector3 = (p[1] - p[0]).cross(p[3] - p[0]).normalized()
	if up.y < 0.0:
		up = -up
	K.k.add_quad(p[0], p[1], p[2], p[3], colour, 0.0, finish, up)
	K.k.add_quad(p[0], p[1], p[2], p[3], colour, 0.0, finish, -up)
	if collide:
		K.faces.append_array(PackedVector3Array([p[0], p[1], p[2], p[0], p[2], p[3]]))


## The same along x: from (x0, y0) to (x1, y1), z0..z1.
func ramp_x(z0: float, z1: float, x0: float, y0: float, x1: float, y1: float, colour, finish := 1.0, collide := true, stair := false) -> void:
	var p := [Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0)]
	if stair:
		K.ramp(p[0], p[1], p[2], p[3])
		return
	K.k.add_quad(p[0], p[1], p[2], p[3], colour, 0.0, finish, Vector3.UP)
	K.k.add_quad(p[0], p[1], p[2], p[3], colour, 0.0, finish, Vector3.DOWN)
	if collide:
		K.faces.append_array(PackedVector3Array([p[0], p[1], p[2], p[0], p[2], p[3]]))


## A switchback stair in rect x0..x1, z0..z1 (local), between the floor heights ys. Floor landings along z1 (depth
## land), a mid landing along z0 (depth mid); flight 1 climbs towards -z on the +x half, flight 2 back on the -x half.
## Doors: one per floor in the -x wall (door_side "w") or the +z wall ("s"), centred on the landing; closed: floor
## indexes whose door is locked shut (a plain wall with a notice). Walked on ramps under drawn steps
## (tools/build_interiors.gd _bh_stair, same rule). Returns [the landing door points (local Vector2) per floor].
func stair(x0: float, z0: float, x1: float, z1: float, ys: Array, label: String, opts := {}) -> Array:
	var land: float = opts.get("land", 1.7)
	var midl: float = opts.get("mid", 1.4)
	var col = opts.get("colour", 0xbdb8ae)
	var wallc = opts.get("wall", Kit.WALL_BLOCK)
	var door_side: String = opts.get("door_side", "w")
	var closed: Array = opts.get("closed", [])
	var xm := (x0 + x1) / 2.0
	var zs := z1 - land
	var ze := z0 + midl
	var nr := 12
	var top: float = ys[ys.size() - 1] + 3.0
	var out := []
	for i in ys.size():
		var fy: float = ys[i]
		K.flooring(rect(x0, zs, x1, z1), fy + 0.004, "rubber", 0x55585c)
		box(Vector3(x0, fy - 0.25, zs), Vector3(x1, fy, z1), col)
		var dp := Vector2(x0, z1 - land / 2.0) if door_side == "w" else Vector2(xm, z1)
		out.append(dp)
		var lbl: Label3D = K.text(Transform3D(Basis(Vector3.UP, PI / 2.0 if door_side == "s" else -PI / 2.0), Vector3.ZERO),
			Vector3.ZERO, "Floor %d" % (i + 1) if not opts.has("names") else String(opts.names[i]), 0.12, Color(0.15, 0.15, 0.15))
		lbl.position = Vector3(x1 - 0.02, fy + 1.8, z1 - land / 2.0) if door_side == "w" else Vector3(xm + 0.9, fy + 1.8, z1 - 0.02)
		lbl.rotation.y = -PI / 2.0 if door_side == "w" else PI
		if i == ys.size() - 1:
			break
		var h: float = ys[i + 1] - fy
		var rise := h / 2.0 / nr
		var tread := (zs - ze) / (nr - 1)
		K.tread = true
		for j in nr - 1:
			var ty := fy + (j + 1) * rise
			box(Vector3(xm + 0.02, ty - rise - 0.12, zs - (j + 1) * tread), Vector3(x1, ty, zs - j * tread), col)
		K.tread = false
		ramp(xm, x1, zs + tread, fy, ze, fy + h / 2.0, col, 1.0, true, true)     # through the noses
		var my := fy + h / 2.0
		K.flooring(rect(x0, z0, x1, ze), my + 0.004, "rubber", 0x55585c)
		box(Vector3(x0, my - 0.25, z0), Vector3(x1, my, ze), col)
		K.tread = true
		for j in nr - 1:
			var ty := my + (j + 1) * rise
			box(Vector3(x0, ty - rise - 0.12, ze + j * tread), Vector3(xm - 0.02, ty, ze + (j + 1) * tread), col)
		K.tread = false
		ramp(x0, xm, ze - tread, my, zs, my + h / 2.0, col, 1.0, true, true)
		for s: float in [-1.0, 1.0]:
			var xr := xm + s * 0.07
			var ya := fy + 0.9 if s > 0 else my + 0.9
			var yb: float = my + 0.9 if s > 0 else ys[i + 1] + 0.9
			K.k.add_cyl(Vector3(xr, ya, zs if s > 0 else ze), Vector3(xr, yb, ze if s > 0 else zs), 0.025, 0.025, 0x6a6a66, 6)
	K.wall(Vector2(xm, ze), Vector2(xm, zs), ys[0], top, 0xd8d4cc)
	var opens := []
	for i in ys.size():
		if i in closed:
			continue
		var fy: float = ys[i]
		if door_side == "w":
			var c := z1 - land / 2.0 - z0
			opens.append(Kit.opening(c, 1.0, fy, 2.13))
		else:
			opens.append(Kit.opening(xm - x0, 1.0, fy, 2.13))
	K.wall(Vector2(x0, z0), Vector2(x0, z1), ys[0], top, wallc, opens if door_side == "w" else [], true, Kit.FINISH.get("block", 1.0))
	K.wall(Vector2(x1, z0), Vector2(x1, z1), ys[0], top, wallc, [], true, Kit.FINISH.get("block", 1.0))
	K.wall(Vector2(x0, z0), Vector2(x1, z0), ys[0], top, wallc, [], true, Kit.FINISH.get("block", 1.0))
	K.wall(Vector2(x0, z1), Vector2(x1, z1), ys[0], top, wallc, opens if door_side == "s" else [], true, Kit.FINISH.get("block", 1.0))
	K.ceiling(rect(x0, z0, x1, z1), top, "plain")
	for i in ys.size():
		var ly: float = ys[i] + 2.9
		box(Vector3(xm - 0.3, ly, z1 - 0.6), Vector3(xm + 0.3, ly + 0.02, z1), 0xffffff, false, 2.0)   # on the landing's wall (it hung in the air)
		# Stair doors: steel, with a narrow vision panel, held open (magnetic hold-open, house style), exit sign.
		if i in closed:
			continue
		var at := Kit.on_wall(Vector2(x0, z0), Vector2(x0, z1), z1 - land / 2.0 - z0, ys[i], -1) if door_side == "w" \
			else Kit.on_wall(Vector2(x0, z1), Vector2(x1, z1), xm - x0, ys[i], 1)
		K.door(at, {"w": 1.0, "open": 85, "leaf": 0x8a8e92, "hinge": "right"})
		K.exit_sign(at, {"y": 2.3})
	zone(rect(x0, z0, x1, z1), ys[0] - 0.5, top, label, false)
	return out


## An elevator (scripts/world/elevator.gd) with its shaft walls, landing sills and floor numbers: shaft rect x0..x1,
## z0..z1 (local); landing doors in the -x wall (elevator.gd's door_x), one a stop. stops: floor heights; names: the
## button / display names. The node goes under Frame, turned with it.
func lift(id: String, x0: float, z0: float, x1: float, z1: float, stops: Array, names: Array, label: String, wallc = 0xb8b6b0) -> Node3D:
	var cx := (x0 + x1) / 2.0
	var cz := (z0 + z1) / 2.0
	var top: float = stops[stops.size() - 1] + 3.4
	var opens := []
	for i in stops.size():
		var fy: float = stops[i]
		opens.append([cz - z0 - 0.55, cz - z0 + 0.55, fy, fy + 2.2])
		K.flooring(rect(x0 - 0.2, cz - 0.6, x0 + 0.1, cz + 0.6), fy + 0.006, "plain", 0x9a9a98)
		# A surround the wall's depth (0.2 m) round the landing door: a head and two piers, set 5 mm behind the face
		# of a lobby wall where there is one; the floor display and the call button are on it (with no lobby wall
		# they hung in the air: furniture check, 4 Dec 2026).
		box(Vector3(x0 - 0.195, fy + 2.2, cz - 0.95), Vector3(x0, fy + 2.6, cz + 0.95), wallc)
		for sz in [-1.0, 1.0]:
			box(Vector3(x0 - 0.195, fy, cz + sz * 0.6 - (0.35 if sz < 0 else 0.0)), Vector3(x0, fy + 2.2, cz + sz * 0.6 + (0.35 if sz > 0 else 0.0)), wallc)
		box(Vector3(x0 - 0.22, fy + 2.3, cz - 0.4), Vector3(x0 - 0.2, fy + 2.5, cz + 0.4), 0x2a2d30)
		var t: Label3D = K.text(Transform3D(), Vector3.ZERO, String(names[i]), 0.11)
		t.position = Vector3(x0 - 0.225, fy + 2.4, cz)
		t.rotation.y = -PI / 2.0
		box(Vector3(x0 - 0.24, fy + 1.0, cz + 0.75), Vector3(x0 - 0.2, fy + 1.25, cz + 0.85), 0x8a8c8e)      # call button
		box(Vector3(x0 - 0.245, fy + 1.1, cz + 0.78), Vector3(x0 - 0.24, fy + 1.15, cz + 0.82), 0xf0e0a0, false, 1.2)
	K.wall(Vector2(x0, z0), Vector2(x0, z1), stops[0], top, wallc, opens)
	K.wall(Vector2(x1, z0), Vector2(x1, z1), stops[0], top, wallc)
	K.wall(Vector2(x0, z0), Vector2(x1, z0), stops[0], top, wallc)
	K.wall(Vector2(x0, z1), Vector2(x1, z1), stops[0], top, wallc)
	K.flooring(rect(x0, z0, x1, z1), stops[0] - 0.05, "plain", 0x3a3a3a)
	var node := Node3D.new()
	node.name = "Lift_" + id
	node.set_script(ELEVATOR)
	node.position = Vector3(cx, 0.0, cz)
	node.set("stops", PackedFloat32Array(stops))
	node.set("names", PackedStringArray(names))
	node.set("door_x", x0 - cx)
	node.add_to_group("lift", true)
	var car := AnimatableBody3D.new()
	car.name = "Car"
	car.collision_layer = LAYER
	car.collision_mask = 0
	node.add_child(car)
	var ck := PropKit.new()
	var hw := (x1 - x0) / 2.0 - 0.1
	var hd := (z1 - z0) / 2.0 - 0.1
	ck.add_aabb(Vector3(-hw, -0.12, -hd), Vector3(hw, 0.0, hd), 0x5a5652)
	ck.add_aabb(Vector3(hw - 0.05, 0.0, -hd), Vector3(hw, 2.5, hd), 0xb9b6ae)
	ck.add_aabb(Vector3(-hw, 0.0, -hd), Vector3(hw, 2.5, -hd + 0.05), 0xb9b6ae)
	ck.add_aabb(Vector3(-hw, 0.0, hd - 0.05), Vector3(hw, 2.5, hd), 0xb9b6ae)
	ck.add_aabb(Vector3(-hw, 2.5, -hd), Vector3(hw, 2.56, hd), 0xd8d4cc)
	ck.add_aabb(Vector3(-0.35, 2.47, -0.35), Vector3(0.35, 2.5, 0.35), 0xffffff, 1.9)
	ck.add_aabb(Vector3(hw - 0.08, 0.9, -hd + 0.05), Vector3(hw - 0.05, 0.95, hd - 0.05), Kit.METAL)        # handrail
	ck.add_aabb(Vector3(-hw + 0.1, 1.0, hd - 0.07), Vector3(-hw + 0.4, 1.5, hd - 0.05), 0x2a2d30)          # button panel
	var cm := MeshInstance3D.new()
	cm.name = "Mesh"
	cm.mesh = ck.mesh(Kit.material())
	cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	car.add_child(cm)
	for b in [[Vector3(0, -0.06, 0), Vector3(hw, 0.06, hd)], [Vector3(hw - 0.025, 1.25, 0), Vector3(0.025, 1.25, hd)],
			[Vector3(0, 1.25, -hd + 0.025), Vector3(hw, 1.25, 0.025)], [Vector3(0, 1.25, hd - 0.025), Vector3(hw, 1.25, 0.025)],
			[Vector3(0, 2.53, 0), Vector3(hw, 0.03, hd)]]:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = b[1] * 2.0
		cs.shape = sh
		cs.position = b[0]
		car.add_child(cs)
	for i in stops.size():
		var fy: float = stops[i]
		var d := StaticBody3D.new()
		d.name = "Door%d" % i
		d.collision_layer = LAYER
		d.collision_mask = 0
		d.position = Vector3(x0 - cx + 0.04, fy, 0.0)
		var dk := PropKit.new()
		dk.add_aabb(Vector3(-0.03, 0.0, -0.55), Vector3(0.03, 2.2, 0.55), 0x9ea3a6)
		dk.add_aabb(Vector3(-0.035, 0.0, -0.005), Vector3(0.035, 2.2, 0.005), 0x6e7376)
		var dm := MeshInstance3D.new()
		dm.name = "Mesh"
		dm.mesh = dk.mesh(Kit.material())
		dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.add_child(dm)
		var dcs := CollisionShape3D.new()
		dcs.name = "Shape"
		var dsh := BoxShape3D.new()
		dsh.size = Vector3(0.06, 2.2, 1.1)
		dcs.shape = dsh
		dcs.position = Vector3(0, 1.1, 0)
		d.add_child(dcs)
		node.add_child(d)
	nodes.append(node)
	lifts += 1
	zone(rect(x0 - 0.2, z0, x1, z1), stops[0] - 0.5, top, label, false)
	return node


## A door whose lock follows the hours (scripts/features/library.gd): a frame and leaves drawn in the current part,
## plus a node "Door_<id>" in group "lg_door" holding the leaves (they swing open as you come up to it) and a blocker
## that is on only while the place is closed and you are on the outside (inside you can always leave: egress).
## at: an on_wall() frame in local space whose +z faces OUT (the side that is locked out). hours: data/hours.json key.
func timed_door(id: String, at: Transform3D, w: float, h: float, hours: String, name: String, glass := true) -> void:
	var f := 0.06
	var d := 0.1
	var fr := 0x3a3632 if glass else Kit.DOOR_FRAME
	K.box(at, Vector3(-w / 2 - f, 0, -d), Vector3(-w / 2, h, d), fr)
	K.box(at, Vector3(w / 2, 0, -d), Vector3(w / 2 + f, h, d), fr)
	K.box(at, Vector3(-w / 2 - f, h, -d), Vector3(w / 2 + f, h + f, d), fr)
	var node := Node3D.new()
	node.name = "Door_" + id
	node.transform = at
	node.add_to_group("lg_door", true)
	node.set_meta("hours", hours)
	node.set_meta("name", name)
	node.set_meta("w", w)
	for s in [-1, 1]:
		var hinge := Node3D.new()
		hinge.name = "Leaf%s" % ("L" if s < 0 else "R")
		hinge.position = Vector3(s * w / 2.0, 0, 0)
		var lk := PropKit.new()
		var lw := w / 2.0
		var x0 := 0.0 if s < 0 else -lw
		var x1 := lw if s < 0 else 0.0
		lk.add_aabb(Vector3(x0, 0, -0.025), Vector3(x1, 0.12, 0.025), fr)
		lk.add_aabb(Vector3(x0, h - 0.1, -0.025), Vector3(x1, h, 0.025), fr)
		lk.add_aabb(Vector3(x0, 0, -0.025), Vector3(x0 + 0.06, h, 0.025), fr)
		lk.add_aabb(Vector3(x1 - 0.06, 0, -0.025), Vector3(x1, h, 0.025), fr)
		lk.add_aabb(Vector3(x0 + 0.06, 1.0, 0.025), Vector3(x1 - 0.06, 1.04, 0.045), Kit.METAL)    # push bar
		var gk := PropKit.new()
		if glass:
			gk.add_quad(Vector3(x0 + 0.06, 0.12, 0), Vector3(x1 - 0.06, 0.12, 0), Vector3(x1 - 0.06, h - 0.1, 0), Vector3(x0 + 0.06, h - 0.1, 0),
				Kit.GLASS, 0.0, 0.0, Vector3.BACK)
		else:
			lk.add_aabb(Vector3(x0 + 0.06, 0.12, -0.02), Vector3(x1 - 0.06, h - 0.1, 0.02), Kit.DOOR_WOOD)
		var lm := MeshInstance3D.new()
		lm.name = "Frame"
		lm.mesh = lk.mesh(Kit.material())
		lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hinge.add_child(lm)
		if glass:
			var gmi := MeshInstance3D.new()
			gmi.name = "Glass"
			gmi.mesh = gk.mesh(Kit.glass_material())
			gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			hinge.add_child(gmi)
		node.add_child(hinge)
	var body := StaticBody3D.new()
	body.name = "Block"
	body.collision_layer = LAYER
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.name = "Shape"
	var sh := BoxShape3D.new()
	sh.size = Vector3(w, h, 0.08)
	cs.shape = sh
	cs.position = Vector3(0, h / 2.0, 0)
	cs.disabled = true
	body.add_child(cs)
	node.add_child(body)
	nodes.append(node)


## Save: root "id" (hidden; interiors.gd shows it) with a "Frame" child holding one Node3D per part (each part's Kit
## attached under it) and the extra nodes. meta: merged into the root's meta (zones, entrances, rooms, stalls are
## added from this object). Returns the manifest entry.
func save(id: String, path: String, meta := {}, radius_pad := 30.0) -> Dictionary:
	var root := Node3D.new()
	root.name = id
	root.visible = false
	var fr := Node3D.new()
	fr.name = "Frame"
	fr.transform = frame
	root.add_child(fr)
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	var tris := 0
	for name in order:
		var part := Node3D.new()
		part.name = name
		fr.add_child(part)
		var kit = parts[name]
		kit.attach(part)
		tris += kit.tris()
		for v in kit.k.v:
			lo = lo.min(v)
			hi = hi.max(v)
	for n in nodes:
		fr.add_child(n)
	Kit._own(fr, root)
	fr.owner = root
	root.set_meta("zones", zones)
	root.set_meta("entrances", entrances)
	root.set_meta("rooms", rooms)
	root.set_meta("doors", [])
	if not stalls.is_empty():
		root.set_meta("stalls", stalls)
	for k in meta:
		root.set_meta(k, meta[k])
	var ps := PackedScene.new()
	ps.pack(root)
	var err := ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		push_error("lg_parts: cannot save " + path)
	var c := w2(Vector2((lo.x + hi.x) / 2.0, (lo.z + hi.z) / 2.0))
	var r := Vector2(hi.x - lo.x, hi.z - lo.z).length() / 2.0
	print("  %s: %d tris (MultiMesh copies included), %d zones, %d rooms, %d entrances, %d lifts, %d stalls, %d bytes" % [
		id, tris, zones.size(), rooms.size(), entrances.size(), lifts, stalls.size(), FileAccess.get_file_as_bytes(path).size()])
	root.free()
	return {"id": id, "path": path, "kind": "interior", "cx": snappedf(c.x, 0.01), "cz": snappedf(c.y, 0.01), "r": snappedf(r + radius_pad, 0.1), "top": snappedf(hi.y, 0.1)}


## A street entrance for scripts/world/interiors.gd: a near band just inside the shell (local rect), a far band out
## on the pavement, the doorway cut through the shell (look_portal_c) while near. Local coordinates in; world out.
## out: the local direction pointing out of the building (unit, along x or z). half: half the doorway width.
func entrance(name: String, door: Vector2, out: Vector2, half: float, height: float, hours: String, y := 0.0) -> void:
	var side := Vector2(-out.y, out.x)
	var near := PackedVector2Array([door - out * 2.2 - side * half, door - out * 2.2 + side * half, door + out * 0.05 + side * half, door + out * 0.05 - side * half])
	var far := PackedVector2Array([door + out * 1.3 - side * (half + 1.0), door + out * 1.3 + side * (half + 1.0), door + out * 3.2 + side * (half + 1.0), door + out * 3.2 - side * (half + 1.0)])
	# The apron: interior collision from just inside the shell out past the far band (the outdoor ground is at the
	# same height but on another layer), as tools/build_interiors.gd _entrance() does.
	var ap := [door - out * 1.2 - side * (half + 1.2), door - out * 1.2 + side * (half + 1.2), door + out * 3.6 + side * (half + 1.2), door + out * 3.6 - side * (half + 1.2)]
	var a3: Array = ap.map(func(q): return Vector3(q.x, y, q.y))
	K.faces.append_array(PackedVector3Array([a3[0], a3[1], a3[2], a3[0], a3[2], a3[3]]))
	var c := w2(door)
	var ax := (w2(door + out) - c) * 1.6
	entrances.append({"name": name, "near": wpoly(near), "far": wpoly(far), "hours": hours,
		"at": Vector3(w2(door + out * 1.6).x, y + 0.05, w2(door + out * 1.6).y),
		"portal": Vector4(c.x, c.y, ax.x, ax.y), "portal_y": Vector3(y - 0.3, y + height, half)})
