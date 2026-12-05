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

static func make(parent: Node3D, venue: String, anchor: Array, period := "") -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = anchor[0]
	root.global_basis = Basis.looking_at(-Vector3(anchor[1]), Vector3.UP)
	var style: Style = STYLES.get(venue, Style.COUNTER)
	var menu := Catalog.items(venue)
	if venue.begins_with("market_") and period != "":
		menu = menu.filter(func(row): return not str(row[0]).ends_with("entry") or str(row[0]).to_lower().contains(period))
	root.set_meta("serving_period", period)
	var rows := menu.slice(0, 3)
	if style != Style.COUNTER:
		rows = menu.filter(func(row): return Catalog.Signatures.category(row[2]) in STOCK[style]).slice(0, 3)
	if style == Style.PASTRY and not rows.is_empty() and rows.size() < 3:
		for row in menu:
			if row not in rows and Catalog.Signatures.category(row[2]) in ["sandwich", "coffee", "cup"]:
				rows.append(row)
				if rows.size() == 3: break
	if rows.is_empty():
		style = Style.COUNTER
		rows = menu.slice(0, 3)

	# Anchors and menus are static. Reuse the baked fixture when the venue streams back in.
	if not _fixtures.has(venue) or _fixtures[venue].period != period:
		_fixtures[venue] = _bake(rows, style, anchor[3])
		_fixtures[venue].period = period
	var fixture: Dictionary = _fixtures[venue]
	_instance(root, fixture.frame)
	for id in fixture.stock:
		var positions: Array = fixture.stock[id]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = Props.mesh(id)
		batch.instance_count = positions.size()
		for i in positions.size():
			batch.set_instance_transform(i, Transform3D(Basis(), positions[i]))
		var servings := MultiMeshInstance3D.new()
		servings.multimesh = batch
		servings.visibility_range_end = 14
		servings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(servings)
	if fixture.far != null:
		_instance(root, fixture.far).visibility_range_begin = 14
	if rows.is_empty():
		return root
	if style in [Style.PASTRY, Style.CHILLED]:
		if _glass == null:
			_glass = _case_glass()
		_instance(root, _glass)

	var lines := PackedStringArray([Catalog.title(venue)])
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

static func _instance(root: Node3D, mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	return node

static func _sign_height(style: Style) -> float:
	return 0.57 if style != Style.COUNTER else 0.22

static func _bake(rows: Array, style: Style, streetfront: bool) -> Dictionary:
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
	b.surface.index()
	b.surface.set_material(Props.MATERIAL)
	var stock := {}
	var distant := Props.Builder.new()
	distant.surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for prop in props:
		var id: String = prop[0]
		if not stock.has(id): stock[id] = []
		stock[id].append(prop[1])
		var mesh := Props.mesh(id)
		if mesh == null: continue
		var bounds := mesh.get_aabb()
		var outline := distant.circle(6, 1.0)
		for i in outline.size():
			outline[i] *= Vector2(bounds.size.x, bounds.size.z) * 0.46
		var top: Color = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR][-1]
		var color := top.linear_to_srgb().to_rgba32() >> 8
		distant.shell(prop[1], outline, [[0.78,0,0xcab799],[1,bounds.size.y * 0.72,color],
			[0.8,bounds.size.y,color]], color)
	var low: Mesh
	if not props.is_empty():
		distant.surface.index()
		distant.surface.set_material(Props.MATERIAL)
		low = distant.surface.commit()
	return {"frame":b.surface.commit(), "far":low, "stock":stock}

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
			props.append([rows[i][2], pan + Vector3.UP * 0.027])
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
				props.append([row[2], base])
