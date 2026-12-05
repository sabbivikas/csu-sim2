extends SceneTree
## Bake the West Garage and East Garage decks: the two garages on the Innerlink, with the walk-in Innerlink access
## doors (West Garage level 2 into the Business Building, East Garage level 3 into the Recreation Center).
##     godot --headless --path . --script res://tools/interiors/garages.gd
## Writes world/chunks/in_G_WG.scn, world/chunks/in_G_EG.scn and world/manifest_parts/garages.json (kind "interior";
## scripts/world/streamer.gd loads them near, scripts/world/interiors.gd shows them inside). Runtime parts (door
## locks by the hours, the shell hidden while you are on a deck): scripts/features/library.gd.
##
## Sources and labels: research/library-garages-2026-12-03.md (all viewed 3 Dec 2026).
##   verified: posted clearances WG 7 ft, EG 8.2 ft (G1, CSU parking facilities table); 4 levels each (G2 East Garage
##     page: "four levels with 600 parking spaces"; WG 4 levels per data/height_refs.json, CSU parking); the access
##     points and their hours, 6 am to midnight with a Viking Card, locked overnight (G3, CSU access page).
##   EG height (3 Dec 2026): levels 0 / 3 / 6 / 9 m, roof deck 9.0 m, and the outdoor shell (models/campus-buildings.glb,
##     data/height_refs.json "120933098") now uses the same 9.0 m (it was a 14 m guess). Sources G2, G5, G8: approximate.
##   approximate: level heights (WG level 2 and EG level 3 meet the Innerlink's 4.6 m; EG's level 3 is 6.0 m here and a
##     short stair joins the 4.6 m bridge); the WG level 1 column bands "LEVEL n / ROW x" and pale concrete beams
##     (G4, one photo of WG level 1); EG's red brick end blocks and glass stair tower (G5, two exterior photos).
##   no reference / placed by rule: deck layout (two aisles, a straight stacked ramp), stall count and lines,
##     where the stairs and elevators are, lights, the clearance bar's look. Parked cars: meta "stalls" for traffic.
const Parts := preload("res://tools/interiors/lg_parts.gd")
const Kit := preload("res://tools/interiors/kit.gd")

const DECK := 0x9c9a95          # G4: grey concrete deck (photo, level 1)
const SOFFIT := 0xc9c6bf        # G4: pale concrete beams and soffit
const SPANDREL := 0xc4beb2      # G4/G5 pale precast spandrel
const COLUMN := 0xcac7c0
const TEAL := 0x3aa59a          # G4: teal column band (sampled, approximate)
const LINE := 0xe8e6dc
const STALL_W := 2.7
const STALL_D := 5.2

const GARAGES := {
	"WG": {
		"name": "West Garage", "osm": 116620435, "clear": "7 ft", "clear_m": 2.13,
		"origin": Vector2(-395.275, -27.45), "angle": 0.1536,
		"levels": [0.0, 4.6, 7.8, 11.0], "access": 1,
		"x": [-17.15, 17.15], "z": [-46.5, 46.5],
		# x bands: west stalls | aisle A | stalls | ramp strip | aisle B | east stalls
		"bands": [-17.15, -11.95, -5.75, -0.55, 5.25, 11.2, 17.15],
		"mouth": Vector2(-17.95, 0.0), "mouth_out": Vector2(-1, 0), "mouth_h": 4.2,
		"ped": Vector2(17.95, 37.55), "ped_out": Vector2(1, 0),
		"core": [11.2, 33.0, 17.15, 46.5], "stair": [13.0, 38.5, 16.9, 46.3], "lift": [14.4, 34.0, 16.9, 36.6],
		"stub": Vector2(5.36, 45.2), "link_into": "Business (BU)", "brick": 0xc4ad84, "top_rail": 0x7a3038,
	},
	"EG": {
		"name": "East Garage", "osm": 120933098, "clear": "8.2 ft", "clear_m": 2.50,
		"origin": Vector2(373.0167 + 4.95 * 0.9866 + 6.8 * 0.1595, -142.5333 - 4.95 * 0.1595 + 6.8 * 0.9866), "angle": 0.1602,
		"levels": [0.0, 3.0, 6.0, 9.0], "access": 2,
		"x": [-17.75, 17.75], "z": [-34.7, 34.7],
		"bands": [-17.75, -12.55, -6.35, -1.15, 4.65, 10.85, 16.05],
		"mouth": Vector2(1.78, -35.4), "mouth_out": Vector2(0, -1), "mouth_h": 3.0,
		"ped": Vector2(12.2, -35.4), "ped_out": Vector2(0, -1),
		"core": [10.85, -34.7, 17.75, -20.0], "stair": [13.6, -34.4, 17.5, -26.6], "lift": [15.0, -24.4, 17.5, -21.8],
		"stub": Vector2(-16.48, 29.51), "link_into": "Recreation Center (RC)", "brick": 0x8a3c2e, "top_rail": 0xd8d6d0,
	},
}

var P
var g: Dictionary
var ys: Array
var outline: PackedVector2Array      # local, inset 0.7 from the OSM outline
var stall_count := 0


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var entries := []
	for code in ["WG", "EG"]:
		g = GARAGES[code].duplicate(true)
		for b in world.buildings:
			if int(b.id) == int(g.osm):
				g["poly"] = Geo.ring2d(b.r)
		entries.append(_build(code))
	var f := FileAccess.open("res://world/manifest_parts/garages.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"about": "West and East Garage decks with the Innerlink access doors (tools/interiors/garages.gd)", "chunks": entries}, "\t"))
	f.close()
	print("garages: %d chunks in %d ms" % [entries.size(), Time.get_ticks_msec() - t0])
	quit()


func _build(code: String) -> Dictionary:
	P = Parts.new(g.origin, g.angle)
	ys = g.levels
	stall_count = 0
	var loc := PackedVector2Array()
	for p in g.poly:
		loc.append(P.l2(p))
	var ins := Geometry2D.offset_polygon(loc, -0.7, Geometry2D.JOIN_MITER)
	outline = ins[0] if not ins.is_empty() else loc
	for i in ys.size():
		P.begin("L%d" % (i + 1))
		_level(code, i)
	P.begin("Core")
	var c: Array = g.core
	var st: Array = g.stair
	P.stair(st[0], st[1], st[2], st[3], ys, "%s: stairs, levels 1 to 4. Where they are and their form: no reference (a plain switchback stair; %s)." % [g.name,
		"the E 18th side has a pale grey stair/elevator tower at its south end in a 2024 street photo (G4b)" if code == "WG" else "the photos show glass stair towers at the corners (G5)"],
		{"names": ["Level 1", "Level 2", "Level 3", "Level 4 (roof)"], "wall": 0xd6d2c8 if code == "WG" else 0xc8d4da})
	var lf: Array = g.lift
	P.lift(code, lf[0], lf[1], lf[2], lf[3], ys, ["1", "2", "3", "4"], "%s: elevator, levels 1 to 4. Where it is and the car: no reference, built plain." % g.name)
	# The core lobby: floors at each level, a ceiling, lights, signs; open to the deck on its aisle side.
	for i in ys.size():
		var y: float = ys[i]
		for r in _core_floor():
			P.K.flooring(r, y + 0.006, "vct", 0xbdb9ae)
			if i < ys.size() - 1:
				P.K.ceiling(r, ys[i + 1] - 0.36, "plain", SOFFIT)
		var lc := Vector2((c[0] + lf[0]) / 2.0, (lf[1] + lf[3]) / 2.0)
		if i < ys.size() - 1:          # on the core's ceiling (it hung under it); none on the roof level
			var cy: float = ys[i + 1] - 0.36
			P.box(Vector3(lc.x - 0.3, cy - 0.02, lc.y - 0.3), Vector3(lc.x + 0.3, cy, lc.y + 0.3), 0xffffff, false, 1.8)
		var at := Kit.on_wall(Vector2(lf[0], lf[1]), Vector2(lf[0], lf[3]), (lf[3] - lf[1]) / 2.0, y, -1)
		P.K.wall_sign(at * Transform3D(Basis(), Vector3(0, 0, 0.0)), ["Level %d%s" % [i + 1, " · Innerlink" if i == g.access else ""]],
			{"y": 2.62, "w": 0.9})
	P.zone(PackedVector2Array([Vector2(c[0], c[1]), Vector2(c[2], c[1]), Vector2(c[2], c[3]), Vector2(c[0], c[3])]), -0.5, ys[3] + 3.0,
		"%s: elevator and stair lobby. Where it is: no reference (placed by rule)." % g.name, true)
	# Street doors (walked through: scripts/world/interiors.gd entrances).
	P.entrance("%s vehicle entrance" % g.name, g.mouth, g.mouth_out, 3.0, g.mouth_h, "", 0.0)
	P.entrance("%s stair and elevator door" % g.name, g.ped, g.ped_out, 0.9, 2.4, "", 0.0)
	_ped_door()
	_access(code)
	var hb := _hide_box()
	var entry: Dictionary = P.save("in_G_" + code, "res://world/chunks/in_G_%s.scn" % code,
		{"hours_key": "garage_west" if code == "WG" else "garage_east", "garage": code, "lg_kind": "garage",
		 "shell_box": hb, "clearance": g.clear, "levels": ys,
		 "stall_note": "stalls: [{p: world Vector3 (stall centre on the deck), yaw (radians, the way a parked car faces: towards the aisle), level (1-based)}]; layout placed by rule"})
	print("  %s: %d stalls (placed by rule)" % [code, stall_count])
	return entry


## The core's floor area (local rects), less the stair and the lift shaft.
func _core_floor() -> Array:
	var c: Array = g.core
	var xs := [c[0], c[2]]
	var zs := [c[1], c[3]]
	for cut in [g.stair, g.lift]:
		xs.append_array([cut[0], cut[2]])
		zs.append_array([cut[1], cut[3]])
	xs.sort()
	zs.sort()
	var out := []
	for i in xs.size() - 1:
		for j in zs.size() - 1:
			if xs[i + 1] - xs[i] < 0.01 or zs[j + 1] - zs[j] < 0.01:
				continue
			var m := Vector2((xs[i] + xs[i + 1]) / 2.0, (zs[j] + zs[j + 1]) / 2.0)
			var hit := false
			for cut in [g.stair, g.lift]:
				if m.x > cut[0] and m.x < cut[2] and m.y > cut[1] and m.y < cut[3]:
					hit = true
			if not hit:
				out.append(Parts.rect(xs[i], zs[j], xs[i + 1], zs[j + 1]))
	return out


## While the player is on a deck, scripts/features/library.gd discards the modelled shell (its solid deck bands
## would cross the levels) inside this box, through the street-door portal (look_portal_c): centre, axis, y.
func _hide_box() -> Dictionary:
	var c: Vector2 = P.w2(Vector2(0, 0))
	var zax: Vector2 = P.w2(Vector2(0, float(g.z[1]) + 1.6)) - c
	var hw := float(g.x[1]) + 3.8         # the modelled stair tower stands 3.5 m out from the E 18th face
	return {"portal": Vector4(c.x, c.y, zax.x, zax.y), "portal_y": Vector3(0.25, float(ys[3]) + 9.0, hw)}


func _level(code: String, i: int) -> void:
	var y: float = ys[i]
	var top := i == ys.size() - 1
	var b: Array = g.bands
	var x0: float = g.x[0]
	var x1: float = g.x[1]
	var z0: float = g.z[0]
	var z1: float = g.z[1]
	var rz0 := -3.0                   # the ramp: low end at rz1 (south), high end at rz0 (north)
	var rz1 := 30.0 if code == "WG" else 20.0
	if code == "EG":
		rz0 = -13.0
	var cz0 := z0 + 8.0               # crossovers: z0..cz0 and cz1..z1
	var cz1 := z1 - 8.0
	# Deck: the outline cut into the parts around the ramp strip (no holes, so triangulation works).
	var holes := [Parts.rect(b[3], rz0, b[4], rz1), Parts.rect(g.core[0], g.core[1], g.core[2], g.core[3])]
	var stub: Vector2 = g.stub
	if code == "WG" and i == 1:
		holes.append(Parts.rect(stub.x - 1.85, stub.y - 0.05, stub.x + 1.85, z1 + 2.0))
	if code == "EG" and i == 2:
		holes.append(Parts.rect(x0 - 2.0, stub.y - 1.85, b[1], stub.y + 1.85))
	var pieces := [Parts.rect(x0 - 3, z0 - 3, b[3], z1 + 3), Parts.rect(b[4], z0 - 3, x1 + 3, z1 + 3),
		Parts.rect(b[3], z0 - 3, b[4], rz0), Parts.rect(b[3], rz1, b[4], z1 + 3)]
	var deck := []
	for pc in pieces:
		for q in Parts.solids(Geometry2D.intersect_polygons(outline, pc)):
			var cur := [q]
			for hole in holes:
				var nxt := []
				for poly in cur:
					nxt.append_array(Parts.solids(Geometry2D.clip_polygons(poly, hole)))
				cur = nxt
			deck.append_array(cur)
	for poly in deck:
		P.K.flooring(poly, y, "plain", DECK)
		if i > 0:
			P.K.ceiling(poly, y - 0.42, "plain", SOFFIT)
	# Double-tee stems and girders under the deck above (G4: pale concrete beams), ceiling lights along the aisles.
	if not top:
		var yc: float = ys[i + 1] - 0.42
		var z := z0 + 1.2
		# Stems and girders stop at the core's and the access vestibule's walls (they ran on through them into the
		# stair and the vestibule: furniture check, 4 Dec 2026).
		var obst := _beam_obstacles(code, i)
		while z < z1:
			for span in [[x0, b[3]], [b[4], x1]]:
				for seg in _clip(span[0], span[1], obst, func(r: Rect2) -> bool: return z + 0.1 > r.position.y and z - 0.1 < r.end.y, true):
					for sg in _in_outline(Vector2(seg[0], z), Vector2(seg[1], z), 0.25):
						P.box(Vector3(sg[0].x, yc - 0.5, z - 0.1), Vector3(sg[1].x, yc, z + 0.1), SOFFIT)
			z += 2.4
		for xg in [b[2], b[5]]:
			for seg in _clip(z0, z1, obst, func(r: Rect2) -> bool: return xg + 0.3 > r.position.x and xg - 0.3 < r.end.x, false):
				for sg in _in_outline(Vector2(xg, seg[0]), Vector2(xg, seg[1]), 0.45):
					P.box(Vector3(xg - 0.3, yc - 0.75, sg[0].y), Vector3(xg + 0.3, yc, sg[1].y), SOFFIT)
		for xa in [(b[1] + b[2]) / 2.0, (b[4] + b[5]) / 2.0]:
			var zl := z0 + 4.0
			while zl < z1 - 2.0:
				# On the soffit between the tees (they hung in the air 0.55 m under it).
				P.box(Vector3(xa - 0.12, yc - 0.07, zl - 0.6), Vector3(xa + 0.12, yc, zl + 0.6), 0xfff8ea, false, 1.9)
				zl += 8.1
	# The ramp up to the next level, walled from the aisles (rule: a straight ramp in the middle strip).
	if not top:
		var y1: float = ys[i + 1]
		P.ramp(b[3], b[4], rz1, y, rz0, y1, DECK)
		P.ramp(b[3], b[4], rz1 - 0.001, y - 0.42 + 0.0, rz0 - 0.001, y1 - 0.42, SOFFIT, 1.0, false)
		for xw in [b[3], b[4]]:
			P.K.wall(Vector2(xw, rz0), Vector2(xw, rz1), y, y1 - 0.42, SPANDREL, [], true)
		# An arrow painted on the deck at the ramp's foot (they were flat boxes over the sloping ramp, in the air at one
		# end: furniture check, 4 Dec 2026).
		for zz in [rz1 + 2.2]:
			var yy: float = y + 0.01
			var xm: float = (b[3] + b[4]) / 2.0
			P.box(Vector3(xm - 0.12, yy - 0.01, zz - 1.2), Vector3(xm + 0.12, yy, zz + 0.4), LINE)
			P.K.k.add_tri(Vector3(xm - 0.45, yy, zz - 1.2), Vector3(xm + 0.45, yy, zz - 1.2), Vector3(xm, yy, zz - 2.0), LINE, 0.0, 1.0, Vector3.UP)
	else:
		# Roof: guard walls round the ramp opening from the level below; lamp poles (G5 shows them on the roof).
		for xw in [b[3], b[4]]:
			P.K.wall(Vector2(xw, rz0 + 1.5), Vector2(xw, rz1), y, y + 1.07, SPANDREL)
		P.K.wall(Vector2(b[3], rz1), Vector2(b[4], rz1), y, y + 1.07, SPANDREL)
		P.K.note = " [roof lamp]"       # 7.5 m poles in the open air over the roof (the roof zone is lower)
		for zp in [z0 + 10.0, 0.0, z1 - 10.0]:
			for xp in [b[1] + 0.4, b[5] - 0.4]:
				P.K.k.add_cyl(Vector3(xp, y, zp), Vector3(xp, y + 7.5, zp), 0.09, 0.07, 0x7a7c7e, 6)
				P.box(Vector3(xp - 0.35, y + 7.5, zp - 0.2), Vector3(xp + 0.35, y + 7.7, zp + 0.2), 0x55585a)
				P.box(Vector3(xp - 0.3, y + 7.48, zp - 0.15), Vector3(xp + 0.3, y + 7.5, zp + 0.15), 0xfff4dc, false, 1.9)
		P.K.note = ""
	# Perimeter: spandrel wall 1.07 m on every level, brick piers at the corners, the top rail on the roof.
	var gaps := []
	if i == 0:
		gaps.append([g.mouth, 3.1])
		gaps.append([g.ped, 1.7])      # the brick door wall (_ped_door) is 3.2 m wide: the cap ran into it
	if i == g.access and code == "WG":
		gaps.append([stub + Vector2(0, 1.3), 1.85])
	if code == "EG" and i == 2:
		gaps.append([Vector2(x0 - 0.7, stub.y), 1.9])
	for j in outline.size():
		var a: Vector2 = outline[j]
		var c: Vector2 = outline[(j + 1) % outline.size()]
		var L := a.distance_to(c)
		if L < 0.2:
			continue
		var opens := []
		for gp in gaps:
			var q: Vector2 = Geometry2D.get_closest_point_to_segment(gp[0], a, c)
			if q.distance_to(gp[0]) < 1.5:
				var t := a.distance_to(q)
				opens.append([t - gp[1], t + gp[1], y - 1.0, y + 9.0])
		P.K.wall(a, c, y, y + 1.07, SPANDREL, opens, true)
		# The cap along the wall, broken at its openings. (It was one axis-aligned box over the wall's ends: on a garage
		# set at an angle that drew a 5 cm sheet over the whole level at 1.07 m, across the vehicle mouth too, which
		# the collision bake then made solid, 3 Dec 2026.)
		var dir := (c - a) / L
		var cap_at := Transform3D(Basis(Vector3(dir.x, 0, dir.y), Vector3.UP, Vector3(-dir.y, 0, dir.x)), Vector3(a.x, y, a.y))
		var spans := [[-0.02, L + 0.02]]
		for op in opens:
			var nxt := []
			for sp in spans:
				if op[1] <= sp[0] or op[0] >= sp[1]:
					nxt.append(sp)
					continue
				if op[0] > sp[0]:
					nxt.append([sp[0], op[0]])
				if op[1] < sp[1]:
					nxt.append([op[1], sp[1]])
			spans = nxt
		for sp in spans:
			if sp[1] - sp[0] > 0.01:
				P.K.box(cap_at, Vector3(sp[0], 1.07, -0.12), Vector3(sp[1], 1.12, 0.12), g.top_rail if top else SPANDREL)
			if top and sp[1] - sp[0] > 0.3:
				# The roof: a metal pipe rail on the parapet (G5-2 shows a thin rail above the roof band; its height,
				# 0.4 m over the cap, is by eye: approximate). Its collision is a plain sheet 1.1-1.55 m: the 1.12 m cap
				# alone was jumped onto and walked off (fuzz, East Garage roof by the Innerlink stub, 4 Dec 2026).
				var ta: float = maxf(sp[0], 0.0)
				var tb: float = minf(sp[1], L)
				var yr := y + 1.52
				var n_post := maxi(1, int(ceil((tb - ta) / 1.8)))
				for k in n_post + 1:
					var pp: Vector2 = a + dir * lerpf(ta + 0.05, tb - 0.05, float(k) / n_post)
					P.K.k.add_cyl(Vector3(pp.x, y + 1.12, pp.y), Vector3(pp.x, yr, pp.y), 0.025, 0.025, Kit.METAL, 6)
				var q0: Vector2 = a + dir * ta
				var q1: Vector2 = a + dir * tb
				for yy in [yr, y + 1.33]:
					P.K.k.add_cyl(Vector3(q0.x, yy, q0.y), Vector3(q1.x, yy, q1.y), 0.024, 0.024, Kit.METAL, 6)
				P.K.faces.append_array(PackedVector3Array([Vector3(q0.x, y + 1.1, q0.y), Vector3(q1.x, y + 1.1, q1.y), Vector3(q1.x, y + 1.55, q1.y),
					Vector3(q0.x, y + 1.1, q0.y), Vector3(q1.x, y + 1.55, q1.y), Vector3(q0.x, y + 1.55, q0.y)]))
				# Above it, to 3.6 m, a sheet for the player only (layer 64, Kit.RAMP_LAYER: not the camera's or the
				# ledge rays' 1|4): a double jump (0.97 + 0.82 m) or a hop off the 1.4 m corner block landed on the
				# 1.55 m sheet's top edge and walked off the roof (fuzz, East Garage roof, 4 Dec 2026, night).
				P.K.ramp_faces.append_array(PackedVector3Array([Vector3(q0.x, y + 1.55, q0.y), Vector3(q1.x, y + 1.55, q1.y), Vector3(q1.x, y + 3.6, q1.y),
					Vector3(q0.x, y + 1.55, q0.y), Vector3(q1.x, y + 3.6, q1.y), Vector3(q0.x, y + 3.6, q0.y)]))
		if i == 0 and opens.is_empty():
			# Level 1: grey ribbed panels part way up between the columns (G4), open above.
			var n := int(L / 8.1)
			for k in n:
				if k % 2 == 1:
					continue
				var ta := (k + 0.15) * L / maxf(n, 1)
				var tb := (k + 0.85) * L / maxf(n, 1)
				var pa := a.lerp(c, ta / L)
				var pb := a.lerp(c, tb / L)
				P.K.wall(pa, pb, y + 1.12, y + 2.6, 0x8e9092, [], true, 1.0)      # on the cap
	var cen := Vector2((x0 + x1) / 2.0, (z0 + z1) / 2.0)
	for a in [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]:
		var q: Vector2 = a + (cen - a).sign() * 1.1      # 10 cm in: the outline's corners are not square
		if _in_core(q) or not Geometry2D.is_point_in_polygon(q, outline):
			continue
		var h: float = (ys[i + 1] - y) if not top else 1.4
		P.box(Vector3(q.x - 1.0, y, q.y - 1.0), Vector3(q.x + 1.0, y + h, q.y + 1.0), g.brick, true, 0.0, Kit.FINISH.block)
	# Columns on a 8.1 m grid along the stall fronts and the perimeter, a teal band with the level and row (G4).
	var rows := ["A", "B", "C", "D"]
	var col_x := [b[0] + 0.35, b[2], b[5], x1 - 0.35]
	if not top:
		var hcol: float = ys[i + 1] - y - 0.42
		for ci in col_x.size():
			var cx: float = col_x[ci]
			var zc := z0 + 8.5
			var n := 0
			while zc < z1 - 7.5:
				var inside := true             # the whole column with its band inside the outline (one stood 4 cm out)
				for dq in [Vector2(-0.4, -0.4), Vector2(0.4, -0.4), Vector2(0.4, 0.4), Vector2(-0.4, 0.4)]:
					inside = inside and Geometry2D.is_point_in_polygon(Vector2(cx, zc) + dq, outline)
				if not _in_core(Vector2(cx, zc)) and inside:
					P.box(Vector3(cx - 0.3, y, zc - 0.3), Vector3(cx + 0.3, y + hcol, zc + 0.3), COLUMN, true)
					P.box(Vector3(cx - 0.31, y + 1.55, zc - 0.31), Vector3(cx + 0.31, y + 2.25, zc + 0.31), TEAL)
					if n % 4 == 1 and ci in [1, 2]:
						var face := 1.0 if ci == 1 else -1.0       # the band faces the aisle
						var l: Label3D = P.K.text(Transform3D(), Vector3.ZERO, "LEVEL\n%d\nROW %s" % [i + 1, rows[ci]], 0.075)
						l.position = Vector3(cx - face * 0.315, y + 1.9, zc)
						l.rotation.y = -PI / 2.0 * face
					n += 1
				zc += 8.1
	# Stalls: lines and the stall list (placed by rule). Rows: west (face east), centre (face west), east (face west).
	var srows := [[b[0], b[0] + STALL_D, 1.0], [b[2] - 0.0, b[2] + STALL_D, -1.0], [b[5], b[5] + STALL_D, -1.0]]
	for r in srows:
		var zs := cz0 + 0.3
		var nline := 0
		while zs + STALL_W < cz1:
			var cxz := Vector2((r[0] + r[1]) / 2.0, zs + STALL_W / 2.0)
			var ok := not _in_core(cxz) and Geometry2D.is_point_in_polygon(cxz, outline)
			if i == 0 and r[2] > 0 and absf(cxz.y - g.mouth.y) < 4.0 and code == "WG":
				ok = false
			if code == "EG" and r[2] > 0 and i in [1, 2] and absf(cxz.y - stub.y) < 2.5:
				ok = false
			if ok:
				var line_x0: float = r[0]
				var line_x1: float = r[1]
				for zl in [zs, zs + STALL_W]:
					P.box(Vector3(line_x0, y + 0.004, zl - 0.05), Vector3(line_x1, y + 0.01, zl + 0.05), LINE)
				var wp: Vector3 = P.w3(Vector3(cxz.x, y, cxz.y))
				var yaw: float = g.angle + (-PI / 2.0 if r[2] > 0 else PI / 2.0)
				P.stalls.append({"p": wp, "yaw": wrapf(yaw, -PI, PI), "level": i + 1})
				stall_count += 1
				nline += 1
			zs += STALL_W
	# Level zone.
	var lvl_txt := "%s (%s), level %d of 4%s. Posted clearance %s: verified (CSU parking facilities table, G1). Four levels: %s. Level height %.1f m: approximate%s. Deck, the straight ramp and the stall lines: placed by rule (no plan found). Columns, teal 'LEVEL / ROW' bands and pale concrete beams: %s." % [
		g.name, code, i + 1, " (roof)" if top else "", g.clear,
		"verified (CSU East Garage page, G2)" if code == "EG" else "CSU (data/height_refs.json)", y,
		(" (level 2 meets the Innerlink at 4.6 m; the tall ground storey follows the 4.2 m canopy over the E 17th entrance)" if code == "WG" else " (3.0 m a level, roof deck 9.0 m, the same as the outdoor shell (data/height_refs.json); the photos show four levels, G5/G8; the Innerlink bridge at 4.6 m meets level 3 by a short stair, a guess)"),
		"from a photo of WG level 1 (G4)" if code == "WG" and i == 0 else "approximate (WG level 1 photo, G4, used as the house style)"]
	P.zone(outline, y - 0.5, (ys[i + 1] - 0.45) if not top else y + 6.0, lvl_txt, true, {"garage": code, "level": i + 1})
	if not top:
		P.zone(Parts.rect(b[3], rz0, b[4], rz1), y - 0.5, ys[i + 1] + 0.3, "%s: ramp from level %d to %d. Placed by rule (no plan found)." % [g.name, i + 1, i + 2], true, {"garage": code, "level": i + 1})
	# The clearance bar at the vehicle entrance (text as CSU lists it; the bar's look is house style).
	if i == 0:
		var m: Vector2 = g.mouth
		var o: Vector2 = g.mouth_out
		var side := Vector2(-o.y, o.x)
		var pc := m - o * 2.2
		var yb: float = g.clear_m
		var a3 := Vector3(pc.x - side.x * 3.0, yb, pc.y - side.y * 3.0)
		var b3 := Vector3(pc.x + side.x * 3.0, yb, pc.y + side.y * 3.0)
		var bas := Basis(Vector3(side.x, 0, side.y), Vector3.UP, Vector3(o.x, 0, o.y))
		# The bar hangs from the deck over level 1 (its soffit, ys[1] - 0.42): as deep as the room under it allows (East
		# Garage: 8 cm; it ran up into the slab, and a second plate hung in the air: furniture check, 4 Dec 2026).
		var ceil_y: float = ys[1] - 0.42
		var bh := clampf(ceil_y - yb, 0.06, 0.2)
		var n := 8
		for k in n:
			var pa := a3.lerp(b3, float(k) / n)
			var pb := a3.lerp(b3, float(k + 1) / n)
			var hw := 6.0 / n / 2.0
			P.K.box(Transform3D(bas, (pa + pb) / 2.0), Vector3(-hw, 0.0, -0.05), Vector3(hw, bh, 0.05), 0xe8c020 if k % 2 == 0 else 0x1e1e1e)
		if ceil_y - yb - bh > 0.02:
			for s in [-2.6, 2.6]:
				var pp := Vector3(pc.x + side.x * s, 0, pc.y + side.y * s)
				P.K.k.add_cyl(pp + Vector3(0, yb + bh, 0), pp + Vector3(0, ceil_y, 0), 0.012, 0.012, 0x555555, 4)
		for f in [1.0, -1.0]:
			var l: Label3D = P.K.text(Transform3D(), Vector3.ZERO, "CLEARANCE %s" % g.clear.to_upper(), minf(0.13, bh * 0.8), Color(0.05, 0.05, 0.05))
			l.position = Vector3(pc.x, yb + bh / 2.0, pc.y) + Vector3(o.x, 0, o.y) * 0.055 * f
			l.rotation.y = atan2(o.x * f, o.y * f)
		P.zone(Parts.rect(minf(m.x, pc.x) - 3.2, minf(m.y, pc.y) - 3.2, maxf(m.x, pc.x) + 3.2, maxf(m.y, pc.y) + 3.2), -0.5, 3.5,
			"%s vehicle entrance. Posted clearance %s: verified (CSU parking facilities table, G1). Where the entrance is: %s. The bar and sign: house style (no photo of the real sign)." % [
			g.name, g.clear, "the E 17th St entrance under the canopy (G4b photo); its place along the face approximate" if code == "WG" else "the Chester Ave entrance (CSU East Garage page: permit holders only, G2); its place along the face approximate"], true, {"garage": code, "level": 1})


## The parts of the segment p..q inside the garage's outline, each end pulled in by `inset` (a beam's half-width:
## the outline's walls are not square to the beams). Endpoints as Vector2 pairs.
func _in_outline(p: Vector2, q: Vector2, inset: float) -> Array:
	var out := []
	for pl in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([p, q]), outline):
		var a: Vector2 = pl[0]
		var b: Vector2 = pl[pl.size() - 1]
		if (b - a).dot(q - p) < 0.0:
			var t := a
			a = b
			b = t
		var L := a.distance_to(b)
		if L <= 2.0 * inset + 0.1:
			continue
		var u := (b - a) / L
		# only pull in where the end is on the outline (not where the span itself ended inside)
		if a.distance_to(p) > 0.01:
			a += u * inset
		if b.distance_to(q) > 0.01:
			b -= u * inset
		out.append([a, b])
	return out


## What the beams under the deck over level i stop at: the core, and the Innerlink access vestibule's walls (x/z
## rectangles).
func _beam_obstacles(code: String, i: int) -> Array:
	var c: Array = g.core
	var out := [Rect2(c[0], c[1], c[2] - c[0], c[3] - c[1])]
	var s: Vector2 = g.stub
	if code == "WG" and i == g.access:
		out.append(Rect2(s.x - 1.8, s.y - 0.3, 3.6, 50.0))
	if code == "EG" and i in [g.access - 1, g.access]:
		var xa: float = minf(s.x, g.x[0]) - 0.1
		out.append(Rect2(xa, s.y - 1.8, float(g.bands[1]) - xa, 3.6))
	return out


## The parts of [a, b] (along x if along_x, else z) outside every obstacle the filter says the beam meets.
func _clip(a: float, b: float, obst: Array, meets: Callable, along_x: bool) -> Array:
	var segs := [[a, b]]
	for r: Rect2 in obst:
		if not meets.call(r):
			continue
		var lo: float = (r.position.x if along_x else r.position.y) - 0.02
		var hi: float = (r.end.x if along_x else r.end.y) + 0.02
		var nx := []
		for sg in segs:
			if hi <= sg[0] or lo >= sg[1]:
				nx.append(sg)
				continue
			if lo > sg[0] + 0.05:
				nx.append([sg[0], lo])
			if hi < sg[1] - 0.05:
				nx.append([hi, sg[1]])
		segs = nx
	return segs


func _in_core(p: Vector2) -> bool:
	var c: Array = g.core
	return p.x > c[0] - 0.3 and p.x < c[2] + 0.3 and p.y > c[1] - 0.3 and p.y < c[3] + 0.3


## The pedestrian street door into the core: a glass door in a brick frame.
func _ped_door() -> void:
	P.begin("Core")
	var d: Vector2 = g.ped
	var o: Vector2 = g.ped_out
	var side := Vector2(-o.y, o.x)
	var wl := d - o * 0.75
	var a := wl - side * 1.6
	var b := wl + side * 1.6
	P.K.wall(a, b, 0.0, 3.0, g.brick, [Kit.opening(1.6, 1.8, 0.0, 2.3)], true, Kit.FINISH.block)
	var at := Kit.on_wall(a, b, 1.6, 0.0, wl + o)
	var rt := Kit.on_wall(a, b, 1.6, 0.0, wl - o)
	P.K.door(rt, {"w": 1.8, "double": true, "glass_door": true, "open": 0})
	P.K.exit_sign(rt, {"y": 2.45})
	P.K.wall_sign(at, ["%s · %s" % [g.name, "Stair · Elevator"]], {"y": 2.5, "w": 1.6})
	# Shut glass leaves would block: the door is drawn shut but has no collision (kit: shut leaves collide), so
	# cut those faces out by drawing it open instead.
	P.K.faces = _drop_faces_near(P.K.faces, Vector3(wl.x, 1.1, wl.y), 1.2)


## Remove collision triangles whose centre lies within r of p (an opening drawn with a shut leaf).
func _drop_faces_near(f: PackedVector3Array, p: Vector3, r: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in range(0, f.size(), 3):
		var c := (f[i] + f[i + 1] + f[i + 2]) / 3.0
		if Vector2(c.x - p.x, c.z - p.z).length() < r and c.y < 2.4 and c.y > 0.0 and absf(f[i].y - f[i + 1].y) + absf(f[i].y - f[i + 2].y) > 0.01:
			continue
		out.append(f[i]); out.append(f[i + 1]); out.append(f[i + 2])
	return out


## The Innerlink access door: WG level 2 into the Business Building, EG level 3 into the Recreation Center. A walk-in
## glass door (locked from the garage side outside 6 am-midnight), its signs, and for EG a short stair down to the
## bridge's 4.6 m.
func _access(code: String) -> void:
	P.begin("Access")
	var s: Vector2 = g.stub
	var yl := 4.6
	var y: float = ys[g.access]
	var lbl := "%s level %d: Innerlink access point into the %s. That it is here and its hours (6 am to midnight with a Viking Card; locked overnight): verified (CSU access page, G3). Its exact place on the level and the door's look: approximate (the route's link point; glass doors as on the bridges, P1)." % [g.name, g.access + 1, g.link_into]
	if code == "WG":
		var zd := s.y - 0.3
		var a := Vector2(s.x - 1.8, zd)
		var b := Vector2(s.x + 1.8, zd)
		var top: float = ys[g.access + 1] - 0.43 - y
		P.K.wall(a, b, y, y + top, Kit.WALL_PAINT, [Kit.opening(1.8, 1.8, y, 2.3)])
		P.K.wall(Vector2(a.x, zd), Vector2(a.x, s.y + 0.1), y, y + top, Kit.WALL_PAINT)
		P.K.wall(Vector2(b.x, zd), Vector2(b.x, s.y + 0.1), y, y + top, Kit.WALL_PAINT)
		P.K.flooring(Parts.rect(a.x, zd - 0.05, b.x, s.y + 0.05), y + 0.003, "rubber", Kit.RUBBER_FLOOR)
		P.K.ceiling(Parts.rect(a.x, zd, b.x, s.y + 0.1), y + top, "plain")
		var at := Kit.on_wall(a, b, 1.8, y, Vector2(s.x, zd - 5.0))
		P.timed_door("WG_IL", at, 1.8, 2.3, "innerlink", "Innerlink access (West Garage level 2)")
		_access_signs(at)
		P.zone(Parts.rect(a.x - 1.5, zd - 4.0, b.x + 1.5, s.y + 0.1), y - 0.5, y + 3.0, lbl, true, {"garage": code, "level": g.access + 1, "access": "WG"})
	else:
		# Vestibule from the bridge stub (x = s.x, floor 4.6) east to the level 3 deck (6.0): landing, 9 risers, landing.
		var z0 := s.y - 1.8
		var z1 := s.y + 1.8
		var xa := s.x
		var xs := xa + 0.9
		var nr := 9
		var tread := 0.28
		var xe := xs + nr * tread
		var xd: float = g.bands[1]                          # the door, on aisle A's edge
		P.K.flooring(Parts.rect(xa - 0.05, z0, xs, z1), yl + 0.003, "rubber", Kit.RUBBER_FLOOR)
		P.box(Vector3(xa - 0.05, yl - 0.3, z0), Vector3(xs, yl, z1), SOFFIT)
		var rise := (y - yl) / nr
		P.K.tread = true
		for k in nr:
			P.box(Vector3(xs + k * tread, yl, z0), Vector3(xs + (k + 1) * tread, yl + (k + 1) * rise, z1), 0x6a6c70)
		P.K.tread = false
		P.ramp_x(z0, z1, xs - tread, yl, xs + (nr - 1) * tread, y, 0x6a6c70, 1.0, true, true)     # through the noses,
		P.ramp_x(z0, z1, xs + (nr - 1) * tread, y, xe, y, 0x6a6c70, 1.0, true, true)                   # then level over the top step
		P.K.flooring(Parts.rect(xe, z0, xd, z1), y + 0.003, "rubber", Kit.RUBBER_FLOOR)
		P.box(Vector3(xe, yl - 0.3, z0), Vector3(xd, y, z1), SOFFIT)
		for zz in [z0, z1]:
			P.K.wall(Vector2(xa, zz), Vector2(xd, zz), yl - 0.3, y + 2.7, Kit.WALL_PAINT)
			P.K.k.add_cyl(Vector3(xs, yl + 0.9, zz + signf(s.y - zz) * 0.08), Vector3(xe, y + 0.9, zz + signf(s.y - zz) * 0.08), 0.025, 0.025, Kit.METAL, 6)
		P.K.ceiling(Parts.rect(xa, z0, xd, z1), y + 2.7, "plain")
		P.box(Vector3((xa + xd) / 2.0 - 0.3, y + 2.67, s.y - 0.3), Vector3((xa + xd) / 2.0 + 0.3, y + 2.69, s.y + 0.3), 0xffffff, false, 1.9)
		# above the bridge's ceiling (the Innerlink corridors are 3.0 m high: tools/build_interiors.gd CEIL). It
		# started at the deck's 6.0 m, 1.4 m over the bridge's floor, and closed the way in from the bridge.
		P.K.wall(Vector2(xa, z0), Vector2(xa, z1), yl + 3.0, y + 2.7, Kit.WALL_PAINT)
		var a := Vector2(xd, z0)
		var b := Vector2(xd, z1)
		P.K.wall(a, b, y, y + 2.7, Kit.WALL_PAINT, [Kit.opening(1.8, 1.8, y, 2.3)])
		var at := Kit.on_wall(a, b, 1.8, y, Vector2(xd + 5.0, s.y))
		P.timed_door("EG_IL", at, 1.8, 2.3, "innerlink", "Innerlink access (East Garage level 3)")
		_access_signs(at)
		# Level 2 under the vestibule: closed off (a block wall), nothing to walk under.
		var y2: float = ys[1]
		P.K.wall(Vector2(xd, z0), Vector2(xd, z1), y2, yl - 0.3, Kit.WALL_BLOCK, [], true, Kit.FINISH.block)
		P.K.wall(Vector2(g.x[0], z0), Vector2(xd, z0), y2, yl - 0.3, Kit.WALL_BLOCK, [], true, Kit.FINISH.block)
		P.K.wall(Vector2(g.x[0], z1), Vector2(xd, z1), y2, yl - 0.3, Kit.WALL_BLOCK, [], true, Kit.FINISH.block)
		P.zone(Parts.rect(xa, z0, xd + 4.0, z1), yl - 0.5, y + 2.8, lbl + " The 1.4 m stair from the bridge's 4.6 m up to level 3: no reference (the game's Innerlink level is approximate).", true, {"garage": code, "level": g.access + 1, "access": "EG"})


func _access_signs(at: Transform3D) -> void:
	# at's +z faces the garage. Green sign over the door, the hours plate and a card reader beside it.
	P.K.wall_sign(at, ["Innerlink · %s" % g.link_into], {"y": 2.42, "w": 2.3, "h": 0.2, "arrow": "up"})
	P.K.box(at, Vector3(1.05, 0.95, 0), Vector3(1.17, 1.15, 0.04), 0x2a2c2e)
	P.K.box(at, Vector3(1.08, 1.08, 0.04), Vector3(1.14, 1.1, 0.045), 0x30c060, 1.0, 1.4)
	P.K.box(at, Vector3(-1.76, 1.25, 0), Vector3(-1.02, 1.8, 0.012), 0xf2f0e8)
	P.K.text(at, Vector3(-1.39, 1.66, 0.014), "Innerlink", 0.07, Color(0.1, 0.1, 0.1))
	P.K.text(at, Vector3(-1.39, 1.5, 0.014), "Viking Card access", 0.045, Color(0.1, 0.1, 0.1))
	P.K.text(at, Vector3(-1.39, 1.38, 0.014), "6 am – midnight", 0.045, Color(0.1, 0.1, 0.1))
