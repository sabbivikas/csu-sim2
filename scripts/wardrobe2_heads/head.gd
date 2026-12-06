extends RefCounted
## wardrobe2: append Blender head meshes in the same rest frame and palette as the wardrobe.
const Kit := preload("res://scripts/wardrobe2_heads/kit.gd")
const Library := preload("res://scripts/wardrobe2/library.gd")
const Models := preload("res://scripts/wardrobe2_heads/models.gd")
const Anim := preload("res://scripts/people/anim.gd")
const NAMES := ["oval", "round", "angular", "narrow", "square", "heart"]
const LENGTH := [1.0, .945, 1.02, 1.07, .99, 1.0]
const BLENDS := ["blink", "look_left", "look_right", "smile", "focus", "tired", "laugh", "grip"]
# Vertex classification for the skinned and instanced renderers.
const HEAD_SKIN := 1
const EYE := 2
const IRIS := 3
const LIP := 4
const BROW := 5
const HAND := 6
const DARK := 7

static var _parts := {}


static func _parts_for(face: int) -> Array:
	var key := face
	if _parts.has(key):
		return _parts[key]
	var source: Array = Models.DATA[face]
	var parts := []
	for slot in [0, 1, 7, 8, 10, 12]:
		var ids := {}
		var pos := PackedVector3Array()
		var normals := PackedVector3Array()
		var indices := PackedInt32Array()
		for t in source[1]:
			if t[3] != slot:
				continue
			for i in 3:
				var index: int = t[i]
				if not ids.has(index):
					var p: Array = source[0][index]
					ids[index] = pos.size()
					pos.append(Vector3(-p[0], p[1], -p[2]) / 10000.0)
					normals.append(Vector3.ZERO)
				indices.append(ids[index])
		for i in range(0, indices.size(), 3):
			var a := indices[i]
			var b := indices[i + 1]
			var c := indices[i + 2]
			var n := (pos[b] - pos[a]).cross(pos[c] - pos[a])
			normals[a] += n
			normals[b] += n
			normals[c] += n
		for i in normals.size():
			normals[i] = normals[i].normalized()
		if not pos.is_empty():
			parts.append([slot, pos, normals, indices])
	_parts[key] = parts
	return parts


static func draw(b, look: Dictionary) -> void:
	var face := maxi(0, NAMES.find(look.face))
	var lod := 2 if b.lod > 0 else (1 if b.instanced else 0)
	# The neck stays in the torso blend band. The modelled skull follows the head.
	b.oval(Anim.TORSO, 0, 0.0, 1.511, 0.006, .053, .071, .052)
	b.face_length = LENGTH[face]
	var file := "face-%s.wface" % look.face
	if lod < 2:
		if not Kit.levels.has(file):
			if OS.has_feature("web"):
				Library.needed[file] = true
			else:
				Kit.install(file, FileAccess.get_file_as_bytes("res://assets/wardrobe2/" + file))
		if Kit.levels.has(file):
			_draw_kit(b, look, Kit.levels[file][lod])
			return
	for part in _parts_for(face):
		var base: int = b.pos.size()
		var slot: int = part[0]
		var pos: PackedVector3Array = part[1]
		var nrm: PackedVector3Array = part[2]
		b.detail_kind = _kind(slot)
		if slot == 10 and look.get("makeup", "none") != "none":
			slot = 37 if look.makeup == "rose" else 38
		var features := int(look.get("features", 0))
		for i in pos.size():
			var vertex := pos[i]
			var y: float = 1.54 + (vertex.y - 1.54) / b.face_length
			if vertex.z < -.055:
				var tip := exp(-pow(vertex.x / .025, 2.0) - pow((y - 1.625) / .019, 2.0))
				vertex.z -= .0026 * ((features % 4) - 1.5) * tip
				if b.detail_kind in [EYE, IRIS, BROW] or (b.detail_kind == DARK and y > 1.63):
					vertex.y += (features / 4.0 - .8) * .002
			b._vert(vertex, nrm[i], {Anim.HEAD: 1.0}, slot)
		var index: PackedInt32Array = part[3]
		for i in range(0, index.size(), 3):
			b.idx.append_array([base + index[i], base + index[i + 2], base + index[i + 1]])
	b.detail_kind = 0
	# Small conchae taper smoothly into the skull and disappear at distance.
	if lod == 0:
		for side in [-1.0, 1.0]:
			b.oval(Anim.HEAD, 0, .103 * side, 1.628, -.008, .0135, .027, .014, 8, 5)
			b.oval(Anim.HEAD, 10, .114 * side, 1.629, -.002, .0025, .011, .005, 5, 3)


static func _draw_kit(b, look: Dictionary, level: Array) -> void:
	var base: int = b.pos.size()
	var feature := int(look.get("features", 0))
	b.face_shade.resize(base)
	b.face_shade.append_array(level[4])
	for i in level[0].size():
		var p: Vector3 = level[0][i]
		var slot: int = level[2][i]
		b.detail_kind = _kind(slot)
		if slot == 10 and look.get("makeup", "none") != "none":
			slot = 37 if look.makeup == "rose" else 38
		if p.z < -.05:
			p.z -= .005 * ((feature % 4) - 1.5) * exp(-pow(p.x / .022, 2) - pow((p.y - 1.623) / .023, 2))
		p.y = 1.54 + (p.y - 1.54) * b.face_length
		b._vert(p, level[1][i], {Anim.HEAD: 1.0}, slot)
	for i in level[3]:
		b.idx.append(i + base)
	b.detail_kind = 0


# MPFB joint spans normalized by stature, from tools/wardrobe2_heads/body_profiles.py.
const BUILD_BREADTH := [
	Vector2(-0.03653, -0.03252),
	Vector2(-0.02453, 0.00638),
	Vector2(-0.01049, 0.00281),
	Vector2(0.02695, 0.00653),
	Vector2(-0.02449, -0.02536),
	Vector2(-0.01531, -0.01830),
	Vector2(-0.02490, 0.02978),
	Vector2(-0.01710, 0.00527),
]


## Short growth follows the actual cheek and chin vertices, including expressions.
static func stubble(b) -> void:
	for i in b.pos.size():
		if b.slot[i] != 0 or b.detail[i] != HEAD_SKIN:
			continue
		var p: Vector3 = b.pos[i]
		var y: float = 1.54+(p.y-1.54)/b.face_length
		var cheek := smoothstep(.022,.094,absf(p.x))
		var front := 1.0-smoothstep(-.043,.008,p.z)
		# hair3d: lips span y 1.572..1.595; the upper lip up to the nose is stubble too.
		var upper := 1.0-smoothstep(.024,.044,absf(p.x))
		var top := lerpf(1.566+.059*cheek, 1.603, upper)
		var cover := front*smoothstep(1.51,1.538,y)*(1.0-smoothstep(top,top+.012,y))
		if cover>.04:
			b.slot[i] = 44+clampi(roundi(cover*11.0),0,11)


static func proportions(b, look: Dictionary) -> void:
	var shoulder := 0.0
	var hip := 0.0
	match look.body:
		"broad": shoulder = .046; hip = .018
		"slim": shoulder = -.026; hip = -.025
		"f": shoulder = -.028; hip = .043
	var breadth: Vector2 = BUILD_BREADTH[int(look.get("features", 0)) % BUILD_BREADTH.size()]
	shoulder += breadth.x
	hip += breadth.y
	for i in b.pos.size():
		if b.props[i] != 0 or b.region[i] < 0:
			continue
		var p: Vector3 = b.pos[i]
		if p.y < .80 or p.y > 1.53:
			continue
		var width := 1.0 + shoulder * exp(-pow((p.y - 1.42) / .077, 2.0))
		width += hip * exp(-pow((p.y - .94) / .15, 2.0))
		p.x *= width
		b.pos[i] = p
		var normal: Vector3 = b.nrm[i]
		normal.x /= width
		b.nrm[i] = normal.normalized()


static func hands(b, region: int, x: float, slot: int) -> void:
	if b.lod > 0 or b.instanced:
		b.oval(region, slot, x, .877, .009, .041, .065, .035, 6)
		return
	b.oval(region, slot, x, .900, .007, .032, .038, .020, 7, 3)
	b.detail_kind = HAND
	for i in 4:
		var dx := float(i) * .013 - .020
		var h: float = [.021, .026, .027, .022][i]
		b.oval(region, slot, x + dx, .859 - h * .2, .006, .0068, h, .008, 5, 3)
	b.oval(region, slot, x - signf(x) * .033, .884, .016, .009, .021, .010, 5, 3)
	b.detail_kind = 0


static func _kind(slot: int) -> int:
	match slot:
		0: return HEAD_SKIN
		1: return BROW
		7: return DARK
		8: return EYE
		10: return LIP
		12: return IRIS
	return 0


static func build_blends(mesh: ArrayMesh, raw: Dictionary) -> Array[Array]:
	var arrays: Array[Array] = []
	if not raw.detail.has(HEAD_SKIN) and not raw.detail.has(HAND):
		return arrays
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_RELATIVE
	for shape in BLENDS:
		mesh.add_blend_shape(shape)
		var positions := PackedVector3Array()
		var normals := PackedVector3Array()
		positions.resize(raw.pos.size())
		normals.resize(raw.pos.size())
		for i in raw.pos.size():
			var p: Vector3 = raw.pos[i]
			var kind: int = raw.detail[i]
			if kind > 0:
				positions[i] = _deform(shape, p, kind, raw.face_length)
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = positions
		data[Mesh.ARRAY_NORMAL] = normals
		arrays.append(data)
	return arrays


static func _deform(shape: String, p: Vector3, kind: int, length: float) -> Vector3:
	if kind == HAND:
		if shape != "grip":
			return Vector3.ZERO
		var tip := clampf((.895 - p.y) / .045, 0, 1)
		return Vector3(-signf(p.x) * .008 * tip, .014 * tip, -.025 * tip)
	var y := (p.y - 1.54) / length + 1.54
	if kind == HEAD_SKIN and p.z < -.055:
		# Close the skin rim around the eyes along with the globe, and raise the cheek on smiles.
		var eye_distance := absf(absf(p.x) - .041)
		var lid := exp(-pow(eye_distance / .026, 4) - pow((y - 1.656) / .010, 2))
		if shape == "blink" or shape == "tired":
			return Vector3(0, (1.651 - y) * lid * length * (.96 if shape == "blink" else .48), -.001 * lid)
		if shape == "smile" or shape == "laugh":
			var cheek := exp(-pow((absf(p.x) - .040) / .026, 2) - pow((y - 1.597) / .029, 2))
			return Vector3(signf(p.x) * cheek * .002, cheek * .004, -.001 * cheek)
	var eye := kind in [EYE, IRIS] or (kind == DARK and y > 1.63)
	var iris := kind == IRIS or (kind == DARK and y > 1.63)
	if eye:
		match shape:
			"blink": return Vector3(0, (1.653 - y) * length * .94, .002)
			"tired": return Vector3(0, (1.651 - y) * length * .46, .001)
			"look_left": return Vector3(-.007, .001, .0) if iris else Vector3.ZERO
			"look_right": return Vector3(.007, .001, .0) if iris else Vector3.ZERO
	if kind == BROW and shape == "focus":
		return Vector3(0, -.004 + .005 * smoothstep(.024, .066, absf(p.x)), .0)
	if kind == LIP or (kind == DARK and y < 1.61):
		var edges := smoothstep(.0, .031, absf(p.x))
		if shape == "smile":
			return Vector3(p.x * .12, edges * .008, -.001)
		if shape == "laugh":
			return Vector3(p.x * .16, edges * .010 + (y - 1.585) * .45, -.003)
	return Vector3.ZERO
