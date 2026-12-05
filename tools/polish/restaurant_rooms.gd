extends RefCounted
## polish: nine public dining rooms behind the established street pickup counters.
## All dimensions and fixture locations are representative. Source images and limitations:
## research/polish-restaurants-2026-12-05.md. No external image is an export dependency.
const Parts := preload("res://tools/interiors/lg_parts.gd")
const Kit := preload("res://tools/interiors/kit.gd")
const Places := preload("res://tools/outdoor/places.gd")
const H := 3.30
const DEPTH := 7.6
const DARK := 0x353431
const WOOD := 0x855f43
const STEEL := 0xb3b6b4
# id, facade, wall, floor, wood/table top, upholstery, ceiling.
const FINISHES := {
	"Viking Public House": ["vikingpub", 0x393a36, 0xe0dbcc, 0x93795d, 0x74553a, 0x443e3a, 0x363532],
	"Hofbräuhaus Cleveland": ["hof", 0xecdfbf, 0xf1e7ce, 0xad926a, 0xb67f38, 0x593e29, 0xd3be91],
	"Moe's Tavern & Brewing": ["moes", 0x842c33, 0xa77459, 0x725c4a, 0x815a37, 0x393634, 0x302e29],
	"Corbo's Bakery": ["corbo", 0x46433a, 0xf2dfac, 0x9c7c59, 0x5e4b3b, 0x3e3630, 0x32312d],
	"Bin 216": ["bin216", 0x564f41, 0xb29877, 0x937a62, 0x66503e, 0x7d5840, 0x9e8667],
	"Sushi En": ["sushien", 0x3f3e39, 0xf0e8d5, 0x8b8177, 0x4b3a2c, 0x39302a, 0x35363a],
	"Republic Food and Drink": ["republic", 0x363739, 0x996b55, 0x806f5c, 0x866647, 0x332f2e, 0x48423d],
	"Gochujang": ["gochu", 0x34363a, 0xdfdad2, 0xb0a8a2, 0x845c41, 0x279c9d, 0x3b3b3b],
	"Brel's": ["brels", 0x484743, 0xe5d5b7, 0xb1a795, 0x7c5a3f, 0xbf9161, 0xe6dfd1],
}

static func bake() -> void:
	var inputs := {}
	for key in ["world", "places"]:
		inputs[key] = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % key))
	var chunks := []
	var views := {}
	var counters := {}
	for place in Places.new().layout(inputs):
		if FINISHES.has(place.n):
			chunks.append(_room(place, views, counters))
	assert(chunks.size() == FINISHES.size())
	var file := FileAccess.open("res://world/manifest_parts/polish_restaurants.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"chunks": chunks, "views": views, "counters": counters}, "\t") + "\n")

static func _room(place: Dictionary, views: Dictionary, counters: Dictionary) -> Dictionary:
	var style: Array = FINISHES[place.n]
	var id: String = style[0]
	var normal: Vector2 = place.spot.n
	# Orient +Z into the building; keep the longstanding pickup at its existing street-side coordinate.
	var p := Parts.new(place.spot.o, atan2(-normal.x, -normal.y))
	var half := 3.4
	var depth := DEPTH
	var footprint: PackedVector2Array = place.spot.B.pts
	while depth > 3.9 and not _fits(p, footprint, half, depth):
		depth -= 0.4
	while half > 2.1 and not _fits(p, footprint, half, depth):
		half -= 0.2
	p.begin("DiningRoom")
	var poly := Parts.rect(-half, 0.03, half, depth)
	p.K.flooring(poly, 0.007, "vct" if id in ["gochu", "brels"] else "wood", style[3])
	p.K.ceiling(poly, H, "plain", style[6])
	var wall_finish: float = Kit.FINISH.block if id in ["moes", "republic"] else 1.0
	for i in range(1, 4):
		p.K.wall(poly[i], poly[(i + 1) % 4], 0, H, style[2], [], true, wall_finish)
	# Offset the door and glass to either side of the old checkout's centreline.
	var dx := -half + 1.1
	var win_x := (dx + 0.91 + half - 0.17) * 0.5
	var win_w := half - 0.17 - (dx + 0.91)
	var front_a := poly[0]
	var front_b := poly[1]
	var openings := [Kit.opening(dx + half, 1.5, 0, 2.38), Kit.opening(win_x + half, win_w, 0.22, 2.36)]
	p.K.wall(front_a, front_b, 0, H, style[1], openings)
	var door_frame := Kit.on_wall(front_a, front_b, dx + half, 0, Vector2(0, depth))
	p.K.door(door_frame, {"w": 1.5, "h": 2.38, "open": 94, "frame_solid": false, "glass_door": true})
	p.K.window(Kit.on_wall(front_a, front_b, win_x + half, 0, Vector2(0, depth)), win_w,
		{"sill": 0.22, "h": 2.36, "frame": DARK, "mullions": 2, "transom": 1.77, "ledge": false})
	p.box(Vector3(dx - 0.72, 0.009, 0.03), Vector3(dx + 0.72, 0.016, 0.80), 0x454441)
	_seating(p, style, half, depth)
	_service(p, style, half, depth)
	preload("res://tools/polish/bar_back.gd").decorate(p, style, half, depth)
	_lighting(p, style, depth)
	if id == "vikingpub":
		_window_bar(p, style, half)
	_detail(p, style, half, depth)
	var key := "food:" + str(place.n)
	p.zone(poly, -0.3, H + 0.5, place.n, true, {"hours": key})
	p.entrance(place.n, Vector2(dx, 0.03), Vector2(0, -1), 0.75, 2.38, key)
	var eye := p.w3(Vector3(dx + 0.05, 1.56, 0.86))
	var target := p.w3(Vector3(0.6, 1.28, depth - 1.2))
	views[id] = [eye.x, eye.y, eye.z, target.x, target.y, target.z]
	var till := p.w3(Vector3(-0.60, 1.06, depth - 1.53))
	var face := p.w3(Vector3.FORWARD) - p.w3(Vector3.ZERO)
	counters[place.n] = {"counter":[till.x,till.y,till.z], "normal":[face.x,0,face.z]}
	var name := "in_R_" + id
	var built := p.save(name, "res://world/chunks/%s.scn" % name, {"food_venue": place.n,
		"polish_staff": {
			"cashier": [Vector3(0.44, 0.015, depth - 0.96), Vector3.FORWARD],
			"prep": [Vector3(-1.30, 0.015, depth - 0.94), Vector3.BACK],
			"drinks": [Vector3(half - 1.12, 0.015, depth - 0.97), Vector3.BACK],
			"clean": [Vector3(0.45 if id != "corbo" else -0.7, 0.015, 1.55 if id != "corbo" else depth - 2.18),
				Vector3.RIGHT if id != "corbo" else Vector3.BACK],
		}}, 12)
	p.K.k.on_round = Callable() # polish: release the furniture recorder after saving this room.
	print("polish dining ", name, " ", 2 * half, " x ", depth, " tile t_", floori(place.spot.B.cx / 200), "_", floori(place.spot.B.cz / 200))
	return built

static func _fits(p: RefCounted, outline: PackedVector2Array, half: float, depth: float) -> bool:
	for x in [-half, 0.0, half]:
		for z in [0.10, depth * 0.5, depth]:
			if not Geometry2D.is_point_in_polygon(p.w2(Vector2(x, z)), outline):
				return false
	return true

static func _box(p: RefCounted, centre: Vector3, size: Vector3, tint: int, solid := false) -> void:
	p.box(centre - size * 0.5, centre + size * 0.5, tint, solid)

static func _seat(p: RefCounted, x: float, z: float, width: float, tint: int, back: float) -> void:
	_box(p, Vector3(x, 0.23, z), Vector3(width - 0.1, 0.42, 0.45), DARK)
	_box(p, Vector3(x, 0.47, z), Vector3(width, 0.10, 0.55), tint)
	_box(p, Vector3(x, 0.71, z + back * 0.24), Vector3(width, 0.48, 0.085), tint)

static func _table(p: RefCounted, x: float, z: float, width: float, tint: int, round_top := false) -> void:
	_box(p, Vector3(x, 0.38, z), Vector3(0.12, 0.75, 0.12), DARK)
	_box(p, Vector3(x, 0.04, z), Vector3(0.57, 0.07, 0.46), DARK)
	if round_top:
		p.K.k.add_cyl(Vector3(x, 0.74, z), Vector3(x, 0.80, z), 0.46, 0.46, tint, 16)
	else:
		_box(p, Vector3(x, 0.77, z), Vector3(width, 0.07, 0.72), tint, true)

static func _seating(p: RefCounted, s: Array, half: float, depth: float) -> void:
	var id: String = s[0]
	if id == "corbo":
		return
	var length := 1.95 if id in ["hof", "vikingpub"] else 1.10
	var count := 2 if depth > 6.5 else 1
	for row in count:
		var z := (2.13 if id == "vikingpub" else 1.55) + row * 2.1
		var x := half - length * 0.5 - 0.37
		_table(p, x, z, length, s[4], id == "bin216")
		if id == "hof":
			for dir in [-1.0, 1.0]:
				_box(p, Vector3(x, 0.47, z + dir * 0.7), Vector3(length, 0.10, 0.32), s[4])
				for leg in [-0.64, 0.64]:
					_box(p, Vector3(x + leg, 0.21, z + dir * 0.7), Vector3(0.12, 0.43, 0.22), s[5])
		elif id in ["republic", "gochu", "bin216", "brels"]:
			for dir in [-1.0, 1.0]:
				_seat(p, x, z + dir * 0.64, length * 0.96, s[5], dir)
				if id in ["gochu", "republic"]:
					# Upholstered seat-back channels face the tabletop.
					for seam in 6:
						_box(p, Vector3(x - 0.43 + seam * 0.17, 0.72, z + dir * 0.836),
							Vector3(0.015, 0.43, 0.012), 0x227878 if id == "gochu" else 0x514c47)
		else:
			for dir in [-1.0, 1.0]:
				for offset in ([-0.52, 0.52] if length > 1.5 else [0.0]):
					_seat(p, x + offset, z + dir * 0.65, 0.44, s[5], dir)

static func _window_bar(p: RefCounted, s: Array, half: float) -> void:
	var x := half * 0.42
	_box(p, Vector3(x, 1.00, 0.27), Vector3(half * 0.92, 0.08, 0.41), s[4])
	for side in [-1.0, 1.0]:
		_box(p, Vector3(x + half * 0.32 * side, 0.50, 0.21), Vector3(0.12, 1.0, 0.16), s[4])
		var seat := Vector3(x + half * 0.31 * side, 0.71, 0.74)
		p.K.k.add_cyl(seat, seat + Vector3.UP * 0.07, 0.21, 0.21, s[5], 12)
		p.K.k.add_cyl(seat - Vector3.UP * 0.71, seat, 0.045, 0.045, STEEL, 8)

static func _service(p: RefCounted, s: Array, half: float, depth: float) -> void:
	var z := depth - 1.53
	_box(p, Vector3(-0.6, 0.49, z), Vector3(2.85, 0.98, 0.64), s[4], true)
	_box(p, Vector3(-0.6, 1.01, z), Vector3(2.96, 0.07, 0.73), STEEL if s[0] == "corbo" else DARK)
	_box(p, Vector3(0.42, 1.13, z), Vector3(0.27, 0.18, 0.22), DARK)
	_box(p, Vector3(0.42, 1.26, z + 0.07), Vector3(0.29, 0.15, 0.034), 0x495556)
	_box(p, Vector3(0, 0.45, depth - 0.31), Vector3(half * 1.64, 0.9, 0.55), STEEL)
	if s[0] == "corbo":
		var glass := Kit.on_wall(Vector2(-1.9, z - 0.33), Vector2(0, z - 0.33), 0.95, 0, Vector2(0, depth))
		p.K.window(glass, 1.85, {"sill": 1.05, "h": 0.52, "mullions": 1, "ledge": false, "frame": STEEL})
		for shelf in [1.07, 1.30]:
			_box(p, Vector3(-0.98, shelf, z), Vector3(1.81, 0.025, 0.5), CREAM)
			for i in 5:
				p.K.k.add_cyl(Vector3(-1.63 + i * 0.31, shelf + 0.02, z),
					Vector3(-1.63 + i * 0.31, shelf + 0.12, z), 0.08, 0.12, 0xc99a69, 10)

const CREAM := 0xf2e8d3

static func _lighting(p: RefCounted, s: Array, depth: float) -> void:
	for i in 3:
		var x := -0.35 if i == 0 else 1.35
		var z := 1.28 + (depth - 2.55) * i / 2.0
		var pos := Vector3(x, 2.35, z)
		p.K.k.add_cyl(pos + Vector3.UP * 0.16, pos + Vector3.UP * (H - pos.y), 0.012, 0.012, DARK, 6)
		if s[0] == "sushien":
			var bulb := pos + Vector3.UP * 0.025
			for band in 8:
				var lo_y := -0.23 + band * 0.0575
				var hi_y := lo_y + 0.0575
				var r0 := sqrt(maxf(0.002, 0.235 * 0.235 - lo_y * lo_y))
				var r1 := sqrt(maxf(0.002, 0.235 * 0.235 - hi_y * hi_y))
				p.K.k.add_cyl(bulb + Vector3.UP * lo_y, bulb + Vector3.UP * hi_y, r0, r1,
					0xffe1a7 if band % 2 == 0 else 0xe9c791, 16, 0.4)
			continue
		var shade := 0xd3af6a if s[0] == "republic" else CREAM
		var rim := 0.23 if s[0] in ["republic", "bin216", "brels"] else 0.13
		p.K.k.add_cyl(pos, pos + Vector3.UP * 0.20, rim, 0.08, shade, 12)
		p.K.k.add_cyl(pos - Vector3.UP * 0.015, pos, rim * 0.74, rim * 0.74, 0xffe9b2, 12, 0.9)

static func _detail(p: RefCounted, s: Array, half: float, depth: float) -> void:
	match s[0]:
		"gochu":
			# An original flower arrangement in the palette of the operator's large floral wall.
			for i in 5:
				var z := 1.1 + i * (depth - 2.0) / 5.0
				var h := 1.9 + 0.19 * sin(i * 1.8)
				for petal in 7:
					var a := TAU * petal / 7.0
					var at := Vector3(half - 0.002, h + cos(a) * 0.32, z + sin(a) * 0.32)
					p.K.k.add_cyl(at, at + Vector3.LEFT * 0.013, 0.26, 0.26, [0xce6f67, 0xdab176, 0xd28f9d][i % 3], 10)
				var mid := Vector3(half - 0.02, h, z)
				p.K.k.add_cyl(mid, mid + Vector3.LEFT * 0.015, 0.13, 0.13, 0x6c4e43, 12)
		"bin216":
			# Ribs rise across the room above the seating. Each segment follows the arc.
			for i in 3:
				var z := 1.4 + i * (depth - 2.8) * 0.5
				for x in [-half + 0.06, half - 0.06]:
					_box(p, Vector3(x, 1.08, z), Vector3(0.095, 2.16, 0.14), 0x765436)
				for j in 12:
					var a := PI * j / 12.0
					var b := PI * (j + 1) / 12.0
					p.K.k.add_cyl(Vector3((half - 0.06) * cos(a), 2.15 + 1.05 * sin(a), z),
						Vector3((half - 0.06) * cos(b), 2.15 + 1.05 * sin(b), z), 0.055, 0.055, 0x765436, 6)
		"vikingpub", "hof":
			for z in [1.35, depth - 2.05]:
				_box(p, Vector3(0, 3.14, z), Vector3(2 * half, 0.22, 0.18), s[4])
			if s[0] == "hof":
				var centre := Vector3(0.15, 2.37, depth * 0.5)
				for i in 12:
					var angle := TAU * i / 12.0
					var next := angle + TAU / 12.0
					var a := centre + Vector3(cos(angle), 0, sin(angle)) * 0.58
					var b := centre + Vector3(cos(next), 0, sin(next)) * 0.58
					p.K.k.add_cyl(a, b, 0.027, 0.027, DARK, 6)
					p.K.k.add_cyl(a, a + Vector3.UP * 0.11, 0.032, 0.035, 0xffdfaa, 8, 0.7)
					if i % 4 == 0:
						p.K.k.add_cyl(a, centre + Vector3.UP * (H - centre.y), 0.01, 0.01, DARK, 6)
		"moes", "sushien", "republic":
			for i in 3:
				_box(p, Vector3(-half + 0.025, 1.75, 1.45 + i * (depth - 2.6) / 3),
					Vector3(0.04, 0.65, 0.54), s[4])
		"brels":
			# Low lounge seating and the central timber bar in the hotel's public dining room.
			_box(p, Vector3(-half + 0.4, 0.48, depth * 0.51), Vector3(0.68, 0.88, 1.85), s[4], true)
