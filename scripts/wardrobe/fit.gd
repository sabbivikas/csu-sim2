extends RefCounted
const Anim := preload("res://scripts/people/anim.gd")
const Weights := preload("res://scripts/people/body_weights.gd")
const Styles := preload("res://scripts/wardrobe/catalog.gd")


static func covered_bottom(look: Dictionary) -> bool:
	return (
		look.get("innerTop", look.top) in ["sari", "thobe", "gown"]
		or look.bottom in ["wide", "salwar", "chima"]
	)


static func legs(b, look: Dictionary) -> void:
	# Omit underlying surfaces inside opaque garments. Only the short exposed
	# section between shoe and hem is needed, and moves with the same knee.
	var hem: float = {"sari": 0.149, "thobe": 0.159, "gown": 0.234}.get(look.get("innerTop", look.top), 0.0)
	if hem == 0.0 and look.bottom == "chima":
		hem = 0.148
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
	var fitted: bool = look.hat in ["cap", "beanie", "bucket", "gradcap"] or look.get("ceremony") == "gradcap"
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
		# Short curls need an outline of neighbouring locks, not a uniformly inflated cap.
		# These broad, shallow lobes sit under the fine strand noise above; alternating
		# their height and depth opens small valleys without changing the source mesh,
		# its palette slots, or any saved haircut identifier.
		if look.hair in ["curly", "coily", "afro", "taper", "crop", "tips"] and p.y > 1.57:
			var angle := atan2(p.z + 0.006, p.x)
			var locks := sin(angle * 9.0 + p.y * 23.0)
			var cross := sin(angle * 5.0 - p.y * 37.0 + p.x * 31.0)
			var amplitude := 0.007 if look.hair in ["afro", "coily"] else 0.010
			p += b.nrm[i] * amplitude * (locks * 0.72 + cross * 0.28)
			p.y += crown * amplitude * 0.65 * sin(angle * 7.0 + 0.8)
			# A slightly off-centre crown keeps the top from reading as a helmet.
			p.x += crown * 0.0035 * sin(p.z * 46.0 + p.y * 17.0)
		# Keep fitted caps seated without deleting braids or hair below the brim.
		if fitted and p.y > 1.688:
			p.x = clampf(p.x, -0.106, 0.106)
			p.z = clampf(p.z, -0.09, 0.105)
			p.y = minf(p.y, 1.740)
			# wardrobe2: keep the diagonal corners inside the curved crown as well.
			var radius := Vector2(p.x, p.z - .006)
			radius = radius.limit_length(.105)
			p.x = radius.x
			p.z = radius.y + .006
		b.pos[i] = p
		# The crown moves with the skull. Hair resting on the shoulders shares
		# the upper torso's weights, with a smooth transition at the nape.
		if p.y < 1.565:
			var weights := Weights.weigh(Weights.HEAD, p)
			var torso := Weights.weigh(Weights.TORSO, p)
			var drape := 1.0 - smoothstep(1.395, 1.565, p.y)
			for joint in weights:
				weights[joint] *= 1.0 - drape
			for joint in torso:
				weights[joint] = weights.get(joint, 0.0) + drape * torso[joint]
			var joints := PackedInt32Array()
			var values := PackedFloat32Array()
			Weights.top4(weights, joints, values)
			for k in 4:
				b.bi[4 * i + k] = joints[k]
				b.bw[4 * i + k] = values[k]


static func crown_lift(look: Dictionary) -> float:
	if look.hat != "kippah":
		return 0.0
	return {"afro": 0.088, "topknot": 0.052, "coily": 0.035, "curly": 0.039, "bun": 0.025}.get(look.hair, 0.0)


static func silhouette(b, look: Dictionary) -> void:
	var cut: String = look.get("cut", "regular")
	if cut == "regular":
		return
	for i in b.pos.size():
		if b.region[i] != Anim.TORSO or b.slot[i] == 0:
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
		if b.region[i] != Anim.TORSO:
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
