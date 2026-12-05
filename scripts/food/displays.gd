extends RefCounted

const Catalog = preload("res://scripts/food/catalog.gd")
const Props = preload("res://scripts/food/props.gd")

enum Style { COUNTER, HOT_BAR, PASTRY, CHILLED }

# Approximate fixtures. Stock and prices come from the venue's actual catalog rows.
const STYLES := {
	"market_0": Style.HOT_BAR, "market_1": Style.HOT_BAR, "market_2": Style.HOT_BAR,
	"YumVillage": Style.HOT_BAR,
	"Corbo's Bakery": Style.PASTRY, "Café Ah-Roma": Style.PASTRY,
	"Dunkin'": Style.PASTRY, "starbucks": Style.PASTRY,
	"viking_express": Style.CHILLED, "Gochujang": Style.CHILLED,
}
const STOCK := {
	Style.HOT_BAR: ["plate", "burger", "bowl", "pizza"],
	Style.PASTRY: ["pastry"],
	Style.CHILLED: ["cup", "drink"],
}
const STEEL := 0xc3c9c5
const CHARCOAL := 0x34413f
const BOARD := 0x203531
static var _fixtures := {}
static var _glass: Mesh

static func make(parent: Node3D, venue: String, anchor: Array) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = anchor[0]
	root.global_basis = Basis.looking_at(-Vector3(anchor[1]), Vector3.UP)
	var style: Style = STYLES.get(venue, Style.COUNTER)
	var menu := Catalog.items(venue)
	var rows := menu.slice(0, 3)
	if style != Style.COUNTER:
		rows = menu.filter(func(row): return row[2] in STOCK[style]).slice(0, 3)
	if rows.is_empty():
		style = Style.COUNTER
		rows = menu.slice(0, 3)

	# Anchors and menus are static. Reuse the baked fixture when the venue streams back in.
	if not _fixtures.has(venue):
		_fixtures[venue] = _bake(rows, style, anchor[3])
	_instance(root, _fixtures[venue])
	if rows.is_empty():
		return root
	if style in [Style.PASTRY, Style.CHILLED]:
		if _glass == null:
			_glass = _case_glass()
		_instance(root, _glass)

	var lines := PackedStringArray()
	for row in rows:
		lines.append("%s   %s%s" % [row[0], "~" if row[3] else "", Catalog.dollars(row[1])])
	var label := Label3D.new()
	label.text = "\n".join(lines)
	label.outline_size = 0
	label.font_size = 40
	var bounds := ThemeDB.fallback_font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size)
	label.pixel_size = minf(0.00125, minf(1.48 / bounds.x, 0.185 / bounds.y))
	label.position = Vector3(0, _sign_height(style), -0.215)
	root.add_child(label)
	return root

static func _instance(root: Node3D, mesh: Mesh) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)

static func _sign_height(style: Style) -> float:
	return 0.57 if style != Style.COUNTER else 0.22

static func _bake(rows: Array, style: Style, streetfront: bool) -> Mesh:
	var b := Fixture.new()
	b.surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	if streetfront:
		b.block(Vector3(0, -0.92, 0), Vector3(1.65, 0.92, 0.55), 0x675449)
	b.block(Vector3.ZERO, Vector3(1.65, 0.026, 0.55), STEEL)
	if not rows.is_empty():
		var sign_y := _sign_height(style)
		b.block(Vector3(0, sign_y - 0.11, -0.237), Vector3(1.59, 0.22, 0.035), BOARD)
		for x in [-0.74, 0.74]:
			b.block(Vector3(x, 0.026, -0.237), Vector3(0.024, sign_y - 0.12, 0.024), CHARCOAL)

	var props := []
	match style:
		Style.HOT_BAR:
			b.hot_bar(rows, props)
		Style.PASTRY, Style.CHILLED:
			b.showcase(rows, style, props)
		_:
			for i in rows.size():
				props.append([rows[i][2], Vector3((i - 1) * 0.44, 0.026, 0.06)])
	# The frame, pans, food and outdoor counter share one opaque surface.
	b.surface.index()
	for prop in props:
		b.surface.append_from(Props.mesh(prop[0]), 0, Transform3D(Basis(), prop[1]))
	b.surface.set_material(Props.MATERIAL)
	return b.surface.commit()

static func _case_glass() -> Mesh:
	# One open-backed shell. Use single quads so the contents stay visible through the front.
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var left := -0.76
	var right := 0.76
	var a := Vector3(left, 0.07, 0.24)
	var b := Vector3(left, 0.42, 0.16)
	var c := Vector3(left, 0.42, -0.19)
	var d := Vector3(left, 0.07, -0.19)
	var width := Vector3(right - left, 0, 0)
	for face in [[a,b,b+width,a+width], [b,c,c+width,b+width], [a,d,c,b], [a+width,b+width,c+width,d+width]]:
		for i in [0, 1, 2, 0, 2, 3]:
			s.add_vertex(face[i])
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.albedo_color = Color(0.72, 0.90, 0.94, 0.14)
	s.set_material(glass)
	return s.commit()

class Fixture extends Props.Builder:
	# All origins are at the base of the part, in countertop coordinates.
	func block(base: Vector3, size: Vector3, color: int) -> void:
		strip(base, Vector2(size.x, size.z) * 0.5, size.y, 0, color)

	func hot_bar(rows: Array, props: Array) -> void:
		block(Vector3(0, 0.026, 0), Vector3(1.55, 0.07, 0.49), CHARCOAL)
		for i in rows.size():
			var x := (i - (rows.size() - 1) * 0.5) * 0.49
			var pan := Vector3(x, 0.096, 0.015)
			var rim := PackedVector2Array([Vector2(-0.20,-0.18), Vector2(0.20,-0.18),
				Vector2(0.23,-0.15), Vector2(0.23,0.15), Vector2(0.20,0.18),
				Vector2(-0.20,0.18), Vector2(-0.23,0.15), Vector2(-0.23,-0.15)])
			shell(pan, rim, [[0.99,0,STEEL],[1,0.024,0xe0e4e2],[0.94,0.026,STEEL],
				[0.88,0.009,0x858c89]], 0x737975)
			var label: String = rows[i][0]
			if rows[i][2] == "bowl":
				var broth := 0xa56236
				if label.contains("chili") or label.contains("Bean"):
					broth = 0x893e2a
				elif label.contains("noodle") or label.contains("Curry"):
					broth = 0xdca248
				shell(pan + Vector3.UP * 0.01, rim, [[0.87,0,broth],[0.89,0.006,broth]], broth)
				for j in 15:
					var spread := Vector2.from_angle(j * 2.4) * sqrt((j + 0.5) / 15.0)
					var at := pan + Vector3(spread.x * 0.158, 0.017, spread.y * 0.117)
					if label.contains("noodle"):
						strip(at, Vector2(0.023,0.004), 0.004, j * 1.4, 0xf2d99c)
					elif label.contains("chili") or label.contains("Bean"):
						shell(at, circle(7,0.011), [[0.8,0,0x803f2b],[1,0.005,0x9f533b],
							[0.6,0.011,0xb46348]], 0xac614a)
					elif j % 3 == 0:
						portion(at)
			elif label.contains("pancake"):
				for layer in 3:
					shell(pan + Vector3.UP * (0.009 + layer * 0.009), circle(14,0.085),
						[[0.95,0,0xc38a49],[1,0.005,0xe8bf78],[0.92,0.009,0xd7a461]], 0xd7a461)
				for j in 5:
					var berry := Vector2.from_angle(j * 2.4) * sqrt(float(j)) * 0.02
					shell(pan + Vector3(berry.x,0.036,berry.y), circle(6,0.009),
						[[1,0,0x555369],[0.72,0.009,0x48465e]], 0x48465e)
			else:
				props.append([rows[i][2], pan + Vector3.UP * 0.009])
			block(Vector3(x, 0.044, 0.246), Vector3(0.045, 0.025, 0.012), STEEL)
		# Heat lamps and the amber strip underneath are part of the same mesh.
		block(Vector3(0, 0.365, -0.046), Vector3(1.52, 0.041, 0.20), STEEL)
		block(Vector3(0, 0.356, -0.046), Vector3(1.43, 0.009, 0.14), 0xffcc76)
		for x in [-0.735, 0.735]:
			block(Vector3(x, 0.096, -0.12), Vector3(0.025, 0.27, 0.025), STEEL)

	func showcase(rows: Array, style: Style, props: Array) -> void:
		var chilled := style == Style.CHILLED
		var trim := 0x527977 if chilled else 0x986a43
		block(Vector3(0, 0.026, 0), Vector3(1.55, 0.048, 0.50), trim)
		block(Vector3(0, 0.074, -0.105), Vector3(1.48, 0.115, 0.17), STEEL)
		for x in [-0.76, 0.76]:
			block(Vector3(x, 0.074, -0.19), Vector3(0.021, 0.35, 0.021), CHARCOAL)
		for z in [-0.19, 0.16]:
			block(Vector3(0, 0.42, z), Vector3(1.54, 0.013, 0.015), trim)
		if chilled:
			for i in 8:
				block(Vector3(-0.65 + i * 0.047, 0.041, 0.251), Vector3(0.029, 0.014, 0.003), CHARCOAL)
		for i in 3:
			var row: Array = rows[i % rows.size()]
			var x := (i - 1) * 0.46
			for base in [Vector3(x, 0.074, 0.10), Vector3(x, 0.189, -0.105)]:
				if chilled:
					cold_drink(base, row[0])
				else:
					block(base, Vector3(0.28, 0.005, 0.17), 0xf4e5c6)
					pastry(base + Vector3.UP * 0.005, row[0], props)

	func cold_drink(base: Vector3, label: String) -> void:
		if label == "Sikhye Rice Punch":
			shell(base, circle(12, 0.035), [[0.9,0,STEEL],[1,0.006,STEEL],[1,0.10,0xe8d6aa],
				[0.9,0.111,STEEL]], STEEL)
			return
		var tea := label.contains("boba")
		var color := 0xcc9869 if tea else 0xf2ad4c
		shell(base, circle(12, 0.047), [[0.72,0,0xe9eeee],[0.78,0.018,color],[1,0.117,color],
			[1.06,0.12,0xe9eeee],[0.94,0.128,0xedebe0]], 0xf3f0e0)
		strip(base + Vector3(0.005,0.128,0), Vector2(0.003,0.003), 0.042, 0, 0x478782)
		if tea:
			for i in 7:
				var p := Vector2.from_angle(i * TAU / 7) * 0.035
				shell(base + Vector3(p.x,0.014,p.y), circle(5,0.005), [[1,0,0x503728],[1,0.006,0x503728]], 0x503728)

	func pastry(base: Vector3, label: String, props: Array) -> void:
		if label.contains("Cookie"):
			shell(base, circle(12,0.07), [[0.94,0,0xb9783d],[1,0.008,0xe3ad68],[0.87,0.015,0xecc186]], 0xe3ad68)
			for i in 6:
				var p := Vector2.from_angle(i * 2.4) * sqrt(float(i)) * 0.022
				shell(base + Vector3(p.x,0.014,p.y), circle(5,0.005), [[1,0,0x684937],[0.85,0.003,0x684937]], 0x684937)
		elif label.contains("Cassata"):
			var wedge := PackedVector2Array([Vector2(-0.076,-0.05), Vector2(0.076,-0.05), Vector2(0.025,0.078)])
			shell(base, wedge, [[1,0,0xd99e63],[1,0.021,0xe3af75],[1,0.033,0xc76855],
				[1,0.052,0xe3af75],[1,0.072,0xffecce]], 0xffecce)
		elif label.contains("Donut"):
			# Open centre with a glazed upper ring.
			for i in 12:
				var a := Vector2.from_angle(-i * TAU / 12)
				var b := Vector2.from_angle(-(i + 1) * TAU / 12)
				var segment := PackedVector2Array([a*0.025, b*0.025, b*0.067, a*0.067])
				var middle := (segment[0] + segment[1] + segment[2] + segment[3]) * 0.25
				for j in 4:
					segment[j] -= middle
				shell(base + Vector3(middle.x,0,middle.y), segment, [[1,0,0xc8874c],[1,0.023,0xe6a66e],
					[1,0.030,0xf1c58e]], 0xf1c58e)
		else:
			props.append(["pastry", base])
