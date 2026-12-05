extends RefCounted
## polish: customer-facing restaurant fixtures, baked into the room mesh. Source views are in
## research/polish-restaurants-2026-12-05.md. Arrangement and dimensions fit the simulated room.

const WALNUT := 0x513828
const IRON := 0x353537
const BRASS := 0xb49257
const STEEL := 0xb9bfba
const GLASS := 0x647d7e
const BOTTLES := [0x4e6141, 0xa2703c, 0x74604d, 0x657c75, 0x944e32]

static func decorate(p: RefCounted, style: Array, half: float, depth: float) -> void:
	var z := depth - 0.09
	# Full-height fixing panel behind the shelves, seated on the counter and against the room wall.
	# Keep the finish continuous with the wall for venues without timber millwork.
	var backing: int = 0x79563c if style[0] in ["brels", "bin216", "hof"] else style[2]
	_block(p, 0, 1.73, depth - 0.033, 2.0 * half - 0.14, 1.68, 0.056, backing)
	match style[0]:
		"vikingpub":
			# Two barrel ends in a pale stone surround, plus the warm timber bottle shelf.
			_block(p, 0, 1.83, z, 2.85, 1.62, 0.08, 0xb5a891)
			for x in [-0.67, 0.67]:
				_round(p, Vector3(x, 1.85, z - 0.04), Vector3(x, 1.85, z - 0.14), 0.51, 0.51, IRON, 18)
				_round(p, Vector3(x, 1.85, z - 0.14), Vector3(x, 1.85, z - 0.16), 0.45, 0.45, WALNUT, 18)
				for dx in [-0.21, 0.0, 0.21]:
					_block(p, x + dx, 1.85, z - 0.17, 0.014, 0.73, 0.012, 0x805e3d)
				_spout(p, x, 1.62, z - 0.18)
			_bottle_shelf(p, -half * 0.71, 1.47, z, half * 0.44, 5)
		"hof":
			# Dark timber lower walls and a row of beer taps beneath the hall's pale plaster.
			_block(p, 0, 0.99, z, half * 1.94, 0.31, 0.09, WALNUT)
			_block(p, 0, 1.17, z - 0.05, half * 1.94, 0.065, 0.11, 0x90663c)
			_block(p, 0, 1.36, z - 0.26, 1.50, 0.17, 0.19, BRASS)
			for x in [-0.58, 0.58]:
				_round(p, Vector3(x, 0.89, z - 0.26), Vector3(x, 1.36, z - 0.26), 0.054, 0.054, BRASS)
			for x in [-0.55, -0.28, 0.0, 0.28, 0.55]:
				_spout(p, x, 1.37, z - 0.36)
				_round(p, Vector3(x, 1.40, z - 0.40), Vector3(x, 1.60, z - 0.44), 0.017, 0.037, WALNUT)
			for x in [-half * 0.72, half * 0.72]:
				_block(p, x, 1.82, z, 0.91, 1.16, 0.11, WALNUT)
				_block(p, x, 1.82, z - 0.065, 0.78, 1.02, 0.021, 0xb7b59b)
				_block(p, x, 1.83, z - 0.088, 0.036, 1.02, 0.024, WALNUT)
				_block(p, x, 1.83, z - 0.089, 0.78, 0.04, 0.025, WALNUT)
		"moes":
			_bottle_shelf(p, -0.72, 1.38, z, 2.05, 9)
			_bottle_shelf(p, -0.72, 1.88, z, 2.05, 8)
			_block(p, 1.11, 2.07, z, 1.37, 0.79, 0.09, IRON)
			_block(p, 1.11, 2.07, z - 0.055, 1.26, 0.68, 0.025, 0x3c4a57)
			_round(p, Vector3(0.23, 0.89, z - 0.22), Vector3(0.23, 1.27, z - 0.22), 0.046, 0.046, BRASS)
			_spout(p, 0.23, 1.23, z - 0.24)
		"corbo":
			_boards(p, half, z, ["CANNOLI", "COOKIES", "PASTRIES"])
			for i in 2:
				var y := 1.15 + 0.35 * i
				_block(p, -0.65, y, z - 0.12, 2.85, 0.045, 0.34, STEEL)
				for j in 7:
					var x := -1.75 + j * 0.35
					_block(p, x, y + 0.10, z - 0.10, 0.28, 0.14, 0.19, 0xe2ca9f if (i+j)%3 == 0 else 0xf0e8d8)
					_block(p, x, y + 0.135, z - 0.20, 0.28, 0.014, 0.015, 0xb5916c)
		"bin216":
			# Bottle alcoves, brass edging and the softly lit upholstered wall panels.
			for x in [-half * 0.67, half * 0.67]:
				_block(p, x, 1.89, z, 1.14, 1.54, 0.07, BRASS)
				_block(p, x, 1.89, z - 0.05, 1.04, 1.45, 0.035, 0x8f7761)
				for j in 3:
					for i in 3:
						_block(p, x + (i - 1) * 0.31, 1.43 + j * 0.43, z - 0.074, 0.027, 0.027, 0.015, WALNUT)
			_bottle_shelf(p, 0, 1.38, z, 2.0, 8)
			_bottle_shelf(p, 0, 1.92, z, 2.0, 7)
		"sushien":
			# A table-setting shelf and compact chilled showcase with ceramic serving stacks.
			_block(p, 0.28, 1.77, z - 0.12, half * 1.42, 0.07, 0.32, WALNUT)
			for i in 6:
				var x := -1.0 + i * 0.43
				for j in 3:
					_round(p, Vector3(x, 1.82 + 0.037*j, z - 0.10), Vector3(x, 1.85 + 0.037*j, z - 0.10), 0.095, 0.138, 0xe4e3d4)
			_block(p, -0.53, 1.00, z - 0.27, 1.95, 0.21, 0.46, IRON)
			_block(p, -0.53, 1.23, z - 0.15, 1.95, 0.24, 0.085, GLASS)
			_block(p, -0.53, 1.37, z - 0.29, 1.95, 0.04, 0.35, STEEL)
			for i in 4:
				_block(p, -1.18 + i * 0.41, 1.15, z - 0.31, 0.29, 0.068, 0.16, [0xdd936f, 0xe6c6a3, 0xbc715e, 0xf1dcc1][i])
		"republic":
			_block(p, 0, 1.91, z, half * 1.36, 1.53, 0.09, BRASS)
			_block(p, 0, 1.91, z - 0.062, half * 1.30, 1.42, 0.04, 0x5f7071)
			_bottle_shelf(p, 0, 1.28, z - 0.10, half * 1.36, 12)
			_bottle_shelf(p, 0, 1.85, z - 0.10, half * 1.36, 10)
		"gochu":
			# Stainless kitchen pass under a light hood and drinks cooler by the counter.
			_block(p, -0.42, 1.72, z, 2.72, 1.36, 0.09, IRON)
			_block(p, -0.42, 1.72, z - 0.063, 2.56, 1.20, 0.035, 0x777b75)
			_block(p, -0.42, 2.28, z - 0.13, 2.75, 0.23, 0.36, STEEL)
			_block(p, -0.42, 1.16, z - 0.15, 2.68, 0.07, 0.40, STEEL)
			for i in 3:
				var x := -1.18 + i * 0.73
				_round(p, Vector3(x, 1.21, z - 0.16), Vector3(x, 1.37, z - 0.16), 0.14, 0.16, IRON)
			_block(p, half * 0.65, 1.41, z - 0.13, 0.73, 1.02, 0.40, IRON)
			_block(p, half * 0.65, 1.42, z - 0.35, 0.61, 0.81, 0.03, GLASS)
		"brels":
			# The central timber backbar is flanked by cream columns with brass collars.
			_block(p, 0, 1.85, z, 2.42, 1.42, 0.10, WALNUT)
			_block(p, 0, 1.88, z - 0.07, 2.26, 1.24, 0.04, 0x5e7774)
			_bottle_shelf(p, 0, 1.43, z - 0.12, 2.27, 9)
			for x in [-half * 0.73, half * 0.73]:
				_round(p, Vector3(x, 0.92, z - 0.20), Vector3(x, 3.18, z - 0.20), 0.20, 0.20, 0xdfd2bc, 12)
				_round(p, Vector3(x, 2.60, z - 0.20), Vector3(x, 2.95, z - 0.20), 0.21, 0.21, BRASS, 12)

static func _block(p: RefCounted, x: float, y: float, z: float, w: float, h: float, d: float, tint: int) -> void:
	var centre := Vector3(x, y, z)
	var size := Vector3(w, h, d)
	p.box(centre - size / 2, centre + size / 2, tint)

static func _round(p: RefCounted, start: Vector3, end: Vector3, r0: float, r1: float, tint: int, sides := 8) -> void:
	p.K.k.add_cyl(start, end, r0, r1, tint, sides)

static func _spout(p: RefCounted, x: float, y: float, z: float) -> void:
	_round(p, Vector3(x, y, z), Vector3(x, y, z - 0.115), 0.035, 0.035, BRASS)
	_round(p, Vector3(x, y, z - 0.115), Vector3(x, y - 0.083, z - 0.115), 0.036, 0.025, BRASS)

static func _bottle_shelf(p: RefCounted, x: float, y: float, z: float, width: float, count: int) -> void:
	_block(p, x, y, z - 0.125, width, 0.06, 0.30, WALNUT)
	for i in count:
		var bx := x + (float(i) + 0.5) * width / count - width * 0.5
		var bz := z - 0.17
		var body_top := y + 0.19 + (i % 3) * 0.033
		var tint: int = BOTTLES[i % BOTTLES.size()]
		_round(p, Vector3(bx, y + 0.03, bz), Vector3(bx, body_top, bz), 0.057, 0.054, tint)
		_round(p, Vector3(bx, body_top, bz), Vector3(bx, body_top+0.05, bz), 0.054, 0.024, tint)
		_round(p, Vector3(bx, body_top+0.05, bz), Vector3(bx, body_top+0.12, bz), 0.024, 0.024, tint)
		_block(p, bx, y + 0.115, bz - 0.053, 0.072, 0.074, 0.008, 0xe0cfad)

static func _boards(p: RefCounted, half: float, z: float, words: Array) -> void:
	var wall := Transform3D(Basis(Vector3.UP, PI), Vector3(0,0,z-0.08))
	var spacing := minf(1.12, half*0.43)
	for i in words.size():
		var x := (i - 1) * spacing
		_block(p, x, 2.31, z, spacing - 0.08, 0.49, 0.09, WALNUT)
		_block(p, x, 2.31, z-0.06, spacing - 0.14, 0.43, 0.04, IRON)
		p.K.text(wall, Vector3(-x, 2.32, 0.02), words[i], 0.071, Color("#efe7ce"))
