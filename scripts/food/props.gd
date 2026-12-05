extends RefCounted
## Metre-scale props, centred on their base. All colours, rims, seeds and toppings are mesh geometry.
## Catalog kinds include plated meals, drinks, baked goods and takeaway packaging.
## meal_<dish> includes the plate; tray_<dish> includes the plate, tray and drink.

const Signatures = preload("res://scripts/food/signatures.gd")
const DISHES := ["burger", "pizza", "salad"]
const RETAIL_DISHES := ["chicken_sandwich", "nuggets", "croissant", "breakfast_sandwich"]
const MATERIAL := preload("res://world/materials/interior_kit.tres")
const CERAMIC := 0xf1e9d5
const PAPER := 0xf8ebd4
const STEEL := 0xb7babc
static var _cache := {}
static var _beverages := {}


static func drink_for(dish: String) -> String:
	var venue: String = Signatures.info(dish).get("venue", "")
	if not venue.is_empty():
		if not _beverages.has(venue):
			_beverages[venue] = "cup"
			for row in Signatures.items(venue):
				if row[4] in ["coffee", "drink", "cup"]:
					_beverages[venue] = row[2]
					break
		return _beverages[venue]
	if dish in ["chicken_sandwich", "nuggets"]:
		return "soda"
	if dish in ["croissant", "breakfast_sandwich"]:
		return "coffee"
	return "cup"


static func release_venue(venue: String) -> void:
	# A held serving owns its mesh directly; streaming out the counter can release our copies.
	for row in Signatures.items(venue):
		var id: String = row[2]
		_cache.erase(id)
		_cache.erase("meal_" + id)
		_cache.erase("tray_" + id)


static func mesh(kind: String) -> Mesh:
	if _cache.has(kind):
		return _cache[kind]
	if Signatures.signature(kind):
		if OS.has_feature("web"):
			var path := Signatures.mesh_path(kind)
			if not ResourceLoader.exists(path): return null
			_cache[kind] = load(path)
		else:
			var recipe: Script = load("res://scripts/food/dishes/group_%s.gd" % kind[0])
			var builder := Builder.new()
			builder.surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			if not recipe or not recipe.build(kind, builder): return null
			builder.surface.index()
			builder.surface.set_material(MATERIAL)
			_cache[kind] = builder.surface.commit()
		return _cache[kind]
	var b := Builder.new()
	b.surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	if kind.begins_with("meal_") or kind.begins_with("tray_"):
		var on_tray := kind.begins_with("tray_")
		var dish := kind.substr(kind.find("_") + 1)
		if Signatures.signature(dish):
			var full := mesh(dish)
			if not full: return null
			if not on_tray: return full
			b.tray()
			var drink := mesh(drink_for(dish))
			if not drink: return null
			b.surface.index()
			b.surface.append_from(drink, 0, Transform3D(Basis.IDENTITY, Vector3(0.15,0.012,-0.075)))
			b.surface.append_from(full, 0, Transform3D(Basis(), Vector3(-0.038,0.012,0.005)))
			b.surface.set_material(MATERIAL)
			_cache[kind] = b.surface.commit()
			return _cache[kind]
		if dish not in DISHES and dish not in RETAIL_DISHES:
			return null
		if on_tray:
			b.tray()
			b.cup(Vector3(0.145, 0.009, -0.07), drink_for(dish))
		var base := Vector3(-0.036, 0.009, 0) if on_tray else Vector3.ZERO
		b.plate(base)
		b.food(dish, base + Vector3.UP * 0.009)
	else:
		match kind:
			"empty_plate": b.plate(Vector3.ZERO)
			"plate":
				b.plate(Vector3.ZERO)
				b.portion(Vector3.UP * 0.009)
			"tray": b.tray()
			"coffee", "cup", "soda": b.cup(Vector3.ZERO, kind)
			"drink":
				b.cup(Vector3.ZERO)
				b.shell(Vector3.UP * 0.124, b.circle(10,0.041), [[1,0,PAPER],[1,0.004,PAPER]], PAPER)
				b.strip(Vector3(0.006,0.128,0), Vector2(0.0025,0.0025), 0.048, 0.3, 0xc9503c)
			"sandwich", "fruit", "bag", "box", "bowl", "chaat", "pastry": b.counter_food(kind)
			"fork", "bite": b.fork(kind == "bite")
			"burger", "pizza", "salad", "fries": b.food(kind, Vector3.ZERO)
			_: return null
	b.surface.index()
	b.surface.set_material(MATERIAL)
	var result := b.surface.commit()
	_cache[kind] = result
	return result


class Builder:
	var surface := SurfaceTool.new()

	func triangle(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
		# Clockwise winding as seen from outside.
		var normal := (c - a).cross(b - a).normalized()
		surface.set_color(color)
		surface.set_normal(normal)
		surface.add_vertex(a)
		surface.add_vertex(b)
		surface.add_vertex(c)

	func circle(n: int, radius: float) -> PackedVector2Array:
		var points := PackedVector2Array()
		for i in n:
			points.append(Vector2.from_angle(i * TAU / n) * radius)
		return points

	## Sweep a convex footprint through [scale, height, side colour] rings, in bottom-to-top order.
	func shell(at: Vector3, outline: PackedVector2Array, rings: Array, cap: int) -> void:
		var previous := PackedVector3Array()
		for ring in rings:
			var row := PackedVector3Array()
			for p in outline:
				row.append(at + Vector3(p.x * ring[0], ring[1], p.y * ring[0]))
			var color := Color.hex((int(ring[2]) << 8) | 255).srgb_to_linear()
			for i in row.size():
				var j := (i + 1) % row.size()
				if previous.is_empty():
					triangle(at + Vector3.UP * float(ring[1]), row[j], row[i], color)
				else:
					triangle(previous[i], previous[j], row[j], color)
					triangle(previous[i], row[j], row[i], color)
			previous = row
		var top := Color.hex((cap << 8) | 255).srgb_to_linear()
		for i in previous.size():
			triangle(at + Vector3.UP * float(rings.back()[1]), previous[i], previous[(i + 1) % previous.size()], top)

	func strip(at: Vector3, half: Vector2, h: float, angle: float, color: int) -> void:
		var rect := PackedVector2Array()
		for corner in [Vector2(-1,-1), Vector2(1,-1), Vector2(1,1), Vector2(-1,1)]:
			rect.append((corner * half).rotated(angle))
		shell(at, rect, [[1, 0, color], [1, h, color]], color)

	func plate(at: Vector3) -> void:
		shell(at, circle(14, 0.125), [[0.72, 0, CERAMIC], [1, 0.017, 0xc8c4b6],
				[0.94, 0.018, CERAMIC], [0.71, 0.009, 0xe3decd]], CERAMIC)

	func tray() -> void:
		var rim := PackedVector2Array([Vector2(-0.20,-0.143), Vector2(0.20,-0.143),
			Vector2(0.218,-0.125), Vector2(0.218,0.125), Vector2(0.20,0.143),
			Vector2(-0.20,0.143), Vector2(-0.218,0.125), Vector2(-0.218,-0.125)])
		shell(Vector3.ZERO, rim, [[0.94, 0, 0x613c2d], [1, 0.019, 0x98634b],
			[0.97, 0.020, 0xb58361], [0.93, 0.009, 0x81543f]], 0x875943)

	func cup(at: Vector3, kind := "cup") -> void:
		var band := 0xc85148 if kind == "soda" else (0xb18c63 if kind == "coffee" else 0x35776f)
		shell(at, circle(10, 0.04), [[0.72, 0, PAPER], [0.82, 0.032, PAPER],
			[0.94, 0.089, band], [1, 0.121, PAPER], [1.04, 0.124, PAPER],
			[0.92, 0.125, 0xfff6e0], [0.90, 0.116, 0xd6bb93]], 0x58352a)

	func food(kind: String, at: Vector3) -> void:
		match kind:
			"burger":
				var bun := at + Vector3(-0.025, 0, 0)
				shell(bun, circle(10, 0.062), [[0.85, 0, 0xc08043], [1, 0.015, 0xe0a250],
					[0.96, 0.031, 0x62402c], [1.05, 0.037, 0x76a648], [0.93, 0.044, 0xcb5137],
					[1, 0.049, 0xe9b469], [0.88, 0.065, 0xd99a52], [0.56, 0.074, 0xe6ad63]], 0xe8b570)
				for i in 7:
					var seed := Vector2.from_angle(i * 2.40) * sqrt(float(i)) * 0.011
					strip(bun + Vector3(seed.x, 0.074, seed.y), Vector2(0.005, 0.0017), 0.0015, i, PAPER)
				fries(at + Vector3(0.061, 0, 0.004))
			"chicken_sandwich":
				var bun := at + Vector3(-0.035, 0, 0)
				shell(bun, circle(10, 0.057), [[0.88,0,0xca965c],[1,0.016,0xe3b16a],
					[0.86,0.021,0x7d873e],[1.06,0.033,0xa25f31],[0.94,0.047,0xc28645],
					[1,0.05,0xf2cb80],[0.85,0.064,0xda9f5d],[0.52,0.071,0xe0aa69]], 0xe5b274)
				waffle_fries(at + Vector3(0.061,0,0.005))
			"nuggets":
				for i in 8:
					var offset := Vector2.from_angle(i * 2.4) * sqrt(float(i)) * 0.017
					var nugget := at + Vector3(-0.032 + offset.x,0,offset.y)
					shell(nugget, circle(7,0.023), [[0.76,0,0xad753c],[1,0.013,0xc38a48],
						[0.67,0.024,0xd89d55]], 0xdca763)
				waffle_fries(at + Vector3(0.061,0,0.005))
			"croissant": croissant(at)
			"breakfast_sandwich":
				shell(at, circle(10,0.065), [[0.88,0,0xebc58b],[1,0.014,0xd7a366],
					[0.94,0.031,0xf8d773],[1.02,0.036,0xe6ac50],[0.97,0.042,0xa8583b],
					[1,0.049,0xeac28b],[0.84,0.059,0xd4a36e]], 0xdbaf78)
			"fries": fries(at)
			"pizza":
				var slice := PackedVector2Array([Vector2(-0.08,-0.075), Vector2(0.08,-0.075), Vector2(0,0.10)])
				shell(at, slice, [[1, 0, 0xbb8044], [1, 0.011, 0xc0834a], [0.98, 0.016, 0xc45638]], 0xf2c46a)
				strip(at + Vector3(0,0.015,-0.069), Vector2(0.077,0.008), 0.014, 0, 0xd99850)
				for p in [Vector2(-0.035,-0.04), Vector2(0.026,-0.021), Vector2(-0.006,0.033)]:
					shell(at + Vector3(p.x,0.016,p.y), circle(7,0.017), [[1,0,0x974733],[1,0.003,0xab4836]], 0xc45238)
			"salad":
				for i in 15:
					var p := Vector2.from_angle(i * 2.4) * sqrt(float(i)) * 0.018
					var leaf: int = [0x659040, 0x8cb34e, 0x4d813e, 0xbe5139, 0xe7c070][i % 5]
					shell(at + Vector3(p.x,0,p.y), circle(5,0.026),
						[[0.5,0,leaf], [1,0.018,leaf], [0.54,0.032 + 0.006 * (i % 3),leaf]], leaf)

	func counter_food(kind: String) -> void:
		var rect := PackedVector2Array([Vector2(-0.09,-0.056), Vector2(0.09,-0.056),
			Vector2(0.09,0.056), Vector2(-0.09,0.056)])
		match kind:
			"sandwich":
				shell(Vector3.ZERO, rect, [[0.92,0,0xa56732],[1,0.018,0xe6b26d],[0.95,0.031,0xbe735d],
					[1.04,0.037,0x83a843],[0.96,0.043,0xefc755],[1,0.059,0xe8bd7c],[0.88,0.066,0xd39a5d]], 0xdba25d)
			"box":
				shell(Vector3.ZERO, rect, [[0.87,0,0xdbcca7],[1,0.044,0xe6d7b3],[1.04,0.049,0xbfae8c],
					[1,0.054,0xf1e8cf],[0.88,0.071,0xe2d1af]], 0xeee1c4)
				strip(Vector3(0,0.071,0), Vector2(0.024,0.051), 0.001, 0, 0x679082)
			"bag":
				shell(Vector3.ZERO, rect, [[0.58,0,0xb58a52],[0.84,0.105,0xd6ad73],
					[0.73,0.124,0xc79b61],[0.62,0.131,0xe2c190]], 0xceab76)
				strip(Vector3(0,0.130,0), Vector2(0.056,0.004), 0.003, 0, 0xa27b4b)
			"pastry": croissant(Vector3.ZERO)
			"fruit", "chaat", "bowl":
				shell(Vector3.ZERO, circle(12,0.095), [[0.54,0,0xb5c3b4],[1,0.055,0xdde3ce],
					[0.94,0.058,0xf5eed6],[0.87,0.046,0xc6cfb4]], 0xb77c48 if kind != "fruit" else 0xd7b169)
				if kind == "bowl":
					portion(Vector3.UP * 0.046)
				else:
					var colors := [0x973f5b,0xe7a044,0xaac367] if kind == "fruit" else [0xc6934d,0xe7b667,0xa3763a]
					for i in 11:
						var p := Vector2.from_angle(i * 2.4) * sqrt(float(i)) * 0.019
						var color: int = colors[i % colors.size()]
						shell(Vector3(p.x,0.047,p.y), circle(7,0.022), [[0.84,0,color],[1,0.013,color],
							[0.57,0.029,color]], color)

	func croissant(origin: Vector3) -> void:
		# Tapered laminated folds curve round the two ends of a crescent.
		for i in range(-3,4):
			var size := 1.0 - absf(i) * 0.18
			var at := origin + Vector3(i * 0.021,0,0.005 * i * i)
			shell(at, circle(8,0.045 * size), [[0.75,0,0xbb7945],[1,0.019 * size,0xdf9e53],
				[0.74,0.039 * size,0xf0bc71],[0.3,0.051 * size,0xd69550]], 0xde9a52)

	func waffle_fries(at: Vector3) -> void:
		# Crossed ridges leave openings through each waffle slice.
		for i in 3:
			var center := at + Vector3(0.01 * cos(i * 2), 0.004 * i, (i - 1) * 0.027)
			for j in range(-2,3):
				var half_length := sqrt(0.024 * 0.024 - pow(j * 0.009, 2))
				strip(center + Vector3(j * 0.009,0,0), Vector2(0.0027,half_length), 0.004, 0, 0xe8af53)
				strip(center + Vector3(0,0.003,j * 0.009), Vector2(half_length,0.0027), 0.003, 0, 0xf0bc64)

	func portion(at: Vector3) -> void:
		for i in 9:
			var p := Vector2.from_angle(i * 2.4) * sqrt(float(i)) * 0.022
			var color: int = [0xc28547,0xf0d7a5,0x79954e][i % 3]
			shell(at + Vector3(p.x,0,p.y), circle(6,0.026), [[0.88,0,color],[1,0.015,color],[0.65,0.029,color]], color)

	func fries(at: Vector3) -> void:
		for i in 6:
			strip(at + Vector3((i % 3 - 1) * 0.012, (i / 3) * 0.009, sin(i) * 0.008),
				Vector2(0.006, 0.036 - 0.002 * (i % 3)), 0.010, 0.3 * cos(i), 0xf1b955 + i * 0x010100)

	func fork(loaded: bool) -> void:
		strip(Vector3(0,0,-0.019), Vector2(0.004,0.057), 0.004, 0, STEEL)
		strip(Vector3(0,0,-0.078), Vector2(0.011,0.009), 0.004, 0, STEEL)
		for i in [-1,0,1]:
			strip(Vector3(i * 0.008,0,-0.096), Vector2(0.0025,0.010), 0.004, 0, STEEL)
		if loaded:
			shell(Vector3(0,0.004,-0.096), circle(5,0.013), [[1,0,0xd89645],[0.75,0.015,0xda9f51]], 0xedb469)
