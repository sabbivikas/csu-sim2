extends RefCounted
const Anim := preload("res://scripts/people/anim.gd")
const Styles := preload("res://scripts/wardrobe/catalog.gd")


static func covered_bottom(look: Dictionary) -> bool:
	return (
		look.get("innerTop", look.top) in ["sari", "thobe", "gown"]
		or look.bottom in ["wide", "salwar", "chima", "skirt"]
	)


static func legs(b, look: Dictionary) -> void:
	# Omit underlying surfaces inside opaque garments. Only the short exposed
	# section between shoe and hem is needed, and moves with the same knee.
	var hem: float = {"sari": 0.149, "thobe": 0.159, "gown": 0.234}.get(look.get("innerTop", look.top), 0.0)
	if hem == 0.0 and look.bottom == "chima":
		hem = 0.148
	if hem == 0.0 and look.bottom == "skirt":
		var slot := 4 if look.get("tights", "no") == "yes" else 0
		for side in [-1, 1]:
			var x: float = side * 0.094
			var shin := Anim.KNEE_R if side < 0 else Anim.KNEE_L
			var thigh := Anim.LEG_R if side < 0 else Anim.LEG_L
			b.rings(
				shin,
				slot,
				[
					[x, 0.108, 0, 0.041, 0.045],
					[x, 0.361, -0.014, 0.062, 0.07],
					[x, 0.505, 0, 0.06, 0.062],
					[x, 0.535, 0, 0.061, 0.062, {shin: 0.45, thigh: 0.55}]
				],
				8
			)
			b.rings(thigh, slot, [[x, 0.506, 0, 0.06, 0.062], [x, 0.626, 0, 0.067, 0.073]], 8)
	if hem == 0.0:
		return
	for side in [-1, 1]:
		var x: float = side * 0.094
		var bone := Anim.KNEE_R if side < 0 else Anim.KNEE_L
		b.rings(bone, 4, [[x, 0.10, 0, 0.042, 0.044], [x, hem + 0.002, 0, 0.049, 0.053]], 8)


static func dye(b, first: int, look: Dictionary, key: String, swatches: Array, original: Array) -> void:
	var swatch := swatches.find(look.get(key + "Color", -1))
	if swatch < 0:
		return
	for i in range(first, b.slot.size()):
		if b.slot[i] in original:
			b.slot[i] = 16 + swatch


static func finish_hair(b, start: int, look: Dictionary) -> void:
	if look.hat in Styles.COVERS:
		return
	var texture: String = look.get("texture", "natural")
	var fitted: bool = look.hat in ["cap", "beanie", "gradcap"] or look.get("ceremony") == "gradcap"
	if texture == "natural" and not fitted:
		return
	for i in range(start, b.pos.size()):
		var p: Vector3 = b.pos[i]
		var crown := smoothstep(1.625, 1.72, p.y)
		match texture:
			"straight":
				p.x *= 1.0 - 0.035 * crown
			"wavy":
				p.x += 0.006 * sin(p.y * 64.0 + p.z * 9.0)
			"curly", "coily":
				var rate := 92.0 if texture == "curly" else 153.0
				p += b.nrm[i] * (0.005 + 0.005 * sin(p.y * rate + p.x * rate) * cos(p.z * rate))
		# Keep fitted caps seated without deleting braids or hair below the brim.
		if fitted and p.y > 1.688:
			p.x = clampf(p.x, -0.106, 0.106)
			p.z = clampf(p.z, -0.09, 0.105)
			p.y = minf(p.y, 1.745)
		b.pos[i] = p


static func crown_lift(look: Dictionary) -> float:
	if look.hat != "kippah":
		return 0.0
	return {"afro": 0.088, "topknot": 0.052, "coily": 0.035, "curly": 0.039, "bun": 0.025}.get(look.hair, 0.0)


static func silhouette(b, look: Dictionary) -> void:
	var cut: String = look.get("cut", "regular")
	if cut == "regular":
		return
	for i in b.pos.size():
		if b.ba[i] != Anim.TORSO or b.slot[i] == 0:
			continue
		var p: Vector3 = b.pos[i]
		var waist := 1.0 - smoothstep(0.02, 0.34, absf(p.y - 1.10))
		var factor := 1.0
		match cut:
			"boxed":
				factor += 0.13 * waist
			"waisted":
				factor -= 0.09 * waist
			"relaxed":
				factor += 0.09
		p.x *= factor
		p.z *= sqrt(factor)
		b.pos[i] = p


## Find the front of cloth under the rectangular ID, including diagonal
## sari panels, raised zips and selected neckwear. Relative torso-space
## ordering is preserved by the shared skeleton and silhouette transform.
static func chest_depth(b) -> float:
	var depth := 0.125
	for t in range(0, b.idx.size(), 3):
		var i: int = b.idx[t]
		if b.ba[i] != Anim.TORSO:
			continue
		var a: Vector3 = b.pos[i]
		var c: Vector3 = b.pos[b.idx[t + 1]]
		var d: Vector3 = b.pos[b.idx[t + 2]]
		var low := a.min(c).min(d)
		var high := a.max(c).max(d)
		if high.x >= -0.027 and low.x <= 0.027 and high.y >= 1.246 and low.y <= 1.314:
			depth = maxf(depth, -low.z)
	return depth


## Six vertices keep small worn objects represented in the distant mesh.
static func small_detail(b, bone: int, slot: int, center: Vector3, radii: Vector3) -> void:
	var start: int = b.pos.size()
	for n in [Vector3.UP, Vector3.DOWN, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]:
		var point: Vector3 = center + radii * n
		b._vert(b.flip(point.x, point.y, point.z), b.flip(n.x, n.y, n.z), {bone: 1.0}, slot)
	for j in 4:
		var a := start + 2 + j
		var c := start + 2 + (j + 1) % 4
		b._tri(start, a, c, b.nrm[start] + b.nrm[a] + b.nrm[c])
		b._tri(start + 1, c, a, b.nrm[start + 1] + b.nrm[a] + b.nrm[c])


static func hoop(b, bone: int, slot: int, center: Vector3, radius: Vector2, wire: float) -> void:
	if b.lod > 0 and radius.x < 0.02:
		small_detail(b, bone, slot, center, Vector3(radius.x, radius.y, wire))
		return
	var sides := 10 if b.lod == 0 else 6
	var base: int = b.pos.size()
	for i in sides:
		var a := TAU * i / sides
		for j in 4:
			var t := TAU * j / 4
			var n := Vector3(cos(a) * cos(t), sin(a) * cos(t), sin(t))
			var point := center + Vector3(radius.x * cos(a), radius.y * sin(a), 0) + n * wire
			b._vert(b.flip(point.x, point.y, point.z), b.flip(n.x, n.y, n.z), {bone: 1.0}, slot)
	for i in sides:
		for j in 4:
			var a := base + i * 4 + j
			var c := base + ((i + 1) % sides) * 4 + j
			var d := base + ((i + 1) % sides) * 4 + (j + 1) % 4
			var e := base + i * 4 + (j + 1) % 4
			b._tri(a, c, d, b.nrm[a])
			b._tri(a, d, e, b.nrm[a])
