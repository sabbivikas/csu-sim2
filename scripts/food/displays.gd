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
const FULL_DETAIL_END := 4.0
const SILHOUETTE_END := 12.0

static func make(parent: Node3D, venue: String, anchor: Array, period := "") -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = anchor[0]
	root.global_basis = Basis.looking_at(-Vector3(anchor[1]), Vector3.UP)
	preload("res://scripts/polish/food_decor.gd").attach(root, venue) # polish: finishes follow the streamed counter.
	var style: Style = STYLES.get(venue, Style.COUNTER)
	var menu := [] if period == "closed" else Catalog.items(venue)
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
	if rows.is_empty() and not menu.is_empty():
		style = Style.COUNTER
		rows = menu.slice(0, 3)

	# Anchors and menus are static. Reuse the baked fixture when the venue streams back in.
	if not _fixtures.has(venue) or _fixtures[venue].period != period or _fixtures[venue].streetfront != anchor[3]: # polish
		_fixtures[venue] = _bake(rows, style, anchor[3], venue if period == "closed" else "")
		_fixtures[venue].period = period
		_fixtures[venue].streetfront = anchor[3]
	var fixture: Dictionary = _fixtures[venue]
	root.set_meta("stock", fixture.stock)
	if fixture.stock.is_empty():
		_instance(root, "Frame", fixture.frame)
		return root

	# Identical bounds keep the three mutually exclusive ranges centred on the same point.
	var lod_bounds: AABB = fixture.detail.get_aabb().merge(fixture.frame.get_aabb())
	var near_mesh := _instance(root, "StockedCounter", fixture.detail)
	near_mesh.custom_aabb = lod_bounds
	near_mesh.visibility_range_end = FULL_DETAIL_END
	var silhouettes := _instance(root, "CounterSilhouettes", fixture.silhouettes)
	silhouettes.custom_aabb = lod_bounds
	silhouettes.visibility_range_begin = FULL_DETAIL_END
	silhouettes.visibility_range_end = SILHOUETTE_END
	var frame := _instance(root, "Frame", fixture.frame)
	frame.custom_aabb = lod_bounds
	frame.visibility_range_begin = SILHOUETTE_END

	var lines := PackedStringArray([Catalog.title(venue)])
	for row in rows:
		lines.append("%s   %s%s" % [row[0], "~" if row[3] else "", Catalog.dollars(row[1])])
	var label := Label3D.new()
	label.text = "\n".join(lines)
	label.visibility_range_end = FULL_DETAIL_END
	label.outline_size = 0
	label.font_size = 40
	var bounds := ThemeDB.fallback_font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size)
	label.pixel_size = minf(0.00125, minf(1.48 / bounds.x, 0.185 / bounds.y))
	label.position = Vector3(0, _sign_height(style), -0.215)
	root.add_child(label)
	return root

static func _instance(root: Node3D, node_name: String, mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	return node

static func _sign_height(style: Style) -> float:
	return 0.57 if style != Style.COUNTER else 0.22

static func _bake(rows: Array, style: Style, streetfront: bool, closed_venue: String) -> Dictionary:
	var b := Fixture.new()
	b.surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	if streetfront:
		b.block(Vector3(0, -0.92, 0), Vector3(1.65, 0.92, 0.55), 0x675449)
	b.block(Vector3.ZERO, Vector3(1.65, 0.026, 0.55), STEEL)
	# These wells are permanent geometry in tools/interiors/restaurants.gd. Coordinates
	# are in the counter anchor's frame, including the Subway guard above the wells.
	if closed_venue == "Subway":
		for i in 5:
			b.pan_lid(Vector3(-0.421 + i * 0.45, -0.396, -0.181), Vector2(0.39, 0.42), 0.021)
	elif closed_venue == "Pizza Hut":
		for i in 8:
			b.pan_lid(Vector3(-3.348 + i * 0.675, -0.151, -1.746), Vector2(0.28, 0.33), 0.061)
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
	var frame := b.surface.commit()
	var stock := {}
	var distant := Props.Builder.new()
	distant.surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for prop in props:
		var id: String = prop[0]
		var position: Vector3 = prop[1]
		var dish := Props.mesh(id)
		if dish == null: continue
		b.surface.append_from(dish, 0, Transform3D(Basis.IDENTITY, position))
		if stock.has(id):
			stock[id].append(position)
			continue
		stock[id] = [position]
		# Only the first serving of each kind remains at middle distance.
		var bounds := dish.get_aabb()
		var outline := distant.circle(6, 1.0)
		for i in outline.size():
			outline[i] *= Vector2(bounds.size.x, bounds.size.z) * 0.46
		var top: Color = dish.surface_get_arrays(0)[Mesh.ARRAY_COLOR][-1]
		var color := top.linear_to_srgb().to_rgba32() >> 8
		distant.shell(position + Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z),
			outline, [[0.88,0,0xcab799],[1,bounds.size.y,color]], color)
	if stock.is_empty():
		return {"frame":frame, "stock":stock}
	distant.surface.index()
	distant.surface.append_from(frame, 0, Transform3D.IDENTITY)
	distant.surface.set_material(Props.MATERIAL)
	return {"frame":frame, "detail":b.surface.commit(), "silhouettes":distant.surface.commit(), "stock":stock}

class Fixture extends Props.Builder:
	# All origins are at the base of the part, in countertop coordinates.
	func block(base: Vector3, size: Vector3, color: int) -> void:
		strip(base, Vector2(size.x, size.z) * 0.5, size.y, 0, color)

	# A skirt encloses all four sides. The rolled edge turns up to a flat stainless
	# top, with a raised bridge handle clear of the lid for a gloved hand.
	func pan_lid(base: Vector3, size: Vector2, height: float) -> void:
		var half := size * 0.5
		var x := half.x
		var z := half.y
		var r := 0.012
		var outline := PackedVector2Array([
			Vector2(-x, -z+r), Vector2(-x+r, -z), Vector2(x-r, -z), Vector2(x, -z+r),
			Vector2(x, z-r), Vector2(x-r, z), Vector2(-x+r, z), Vector2(-x, z-r)])
		shell(base, outline, [[1, 0, STEEL], [1, height - 0.004, 0x949e9f],
				[0.97, height, 0xc6ccca]], STEEL)
		for foot_x in [-0.047, 0.047]:
			block(base + Vector3(foot_x, height, 0), Vector3(0.012, 0.022, 0.018), 0x8d9798)
		block(base + Vector3(0, height + 0.022, 0), Vector3(0.106, 0.008, 0.018), 0x9ba6a7)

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
		# Slim front corner rails describe the glass case without a transparent draw.
		for x in [-0.76, 0.76]:
			block(Vector3(x, 0.074, 0.16), Vector3(0.013, 0.35, 0.013), trim)
		if rows.is_empty(): return
		for i in 3:
			var row: Array = rows[i % rows.size()]
			var x := (i - 1) * 0.46
			for base in [Vector3(x, 0.074, 0.10), Vector3(x, 0.189, -0.105)]:
				props.append([row[2], base])
