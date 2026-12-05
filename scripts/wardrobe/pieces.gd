extends RefCounted
const Fit := preload("res://scripts/wardrobe/fit.gd")
const Anim := preload("res://scripts/people/anim.gd")
const BONES := {
	"HEAD": Anim.HEAD,
	"TORSO": Anim.TORSO,
	"PELVIS": Anim.PELVIS,
	"LEG_L": Anim.LEG_L,
	"LEG_R": Anim.LEG_R,
	"KNEE_L": Anim.KNEE_L,
	"KNEE_R": Anim.KNEE_R,
	"ELBOW_L": Anim.ELBOW_L,
	"ELBOW_R": Anim.ELBOW_R
}
const FILE := "res://assets/wardrobe/pieces.json"
const SLOTS := {
	"skin": 0,
	"hair": 1,
	"top": 2,
	"trim": 3,
	"pants": 4,
	"shoes": 5,
	"hat": 6,
	"dark": 7,
	"white": 8,
	"bag": 9,
	"badge": 11
}
const KEYS := [
	"top",
	"bottom",
	"textile",
	"hair",
	"facialHair",
	"hat",
	"ceremony",
	"neckwear",
	"audio",
	"hearing",
	"bag",
	"gloves",
	"wrist",
	"earring",
	"nose",
	"forehead"
]
static var pieces := {}
static var atlas: ImageTexture


static func fabric() -> ImageTexture:
	if atlas == null:
		var placeholder := Image.create_empty(64, 16, false, Image.FORMAT_L8)
		placeholder.fill(Color.WHITE)
		atlas = ImageTexture.create_from_image(placeholder)
	return atlas


static func install(bytes: PackedByteArray) -> bool:
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(bytes)
	if digest.finish().hex_encode() != preload("res://scripts/wardrobe/kit_digest.gd").SHA256:
		return false
	var parsed = JSON.parse_string(bytes.get_string_from_utf8())
	if not parsed is Dictionary or not parsed.has("hat/niqab"):
		return false
	var pixels := Marshalls.base64_to_raw(str(parsed.get("fabric", "")))
	if pixels.size() != 64 * 16:
		return false
	fabric().update(Image.create_from_data(64, 16, false, Image.FORMAT_L8, pixels))
	pieces = parsed
	return true


static func placeholder(look: Dictionary) -> bool:
	return look.hat == "facecover" or (look.hat == "niqab" and not pieces.has("hat/niqab"))


static func prepare() -> void:
	if pieces.is_empty() and not OS.has_feature("web"):
		install(FileAccess.get_file_as_bytes(FILE))


static func draw(b, look: Dictionary, swatches: Array) -> void:
	if (
		look.bottom == "skirt"
		and look.get("innerTop", look.top) not in ["gown", "thobe", "sari"]
		and look.top != "longcoat"
	):
		_drape(b, 4, 0.615, 0.215, 0.142, false)
	if pieces.is_empty():
		var pending: String = look.get("innerTop", look.top)
		if pending in ["sari", "gown", "thobe"] or look.bottom == "chima":
			_drape(b, 2 if pending in ["sari", "gown", "thobe"] else 4, 0.15, 0.23, 0.153, false)
		elif look.bottom in ["wide", "salwar"]:
			for sign_x in [-1, 1]:
				var x: float = 0.094 * sign_x
				var upper := Anim.LEG_R if sign_x < 0 else Anim.LEG_L
				var lower := Anim.KNEE_R if sign_x < 0 else Anim.KNEE_L
				b.rings(upper, 4, [[x, 0.5, 0, 0.074, 0.079], [x, 0.95, 0, 0.09, 0.094]], 8)
				b.rings(lower, 4, [[x, 0.11, 0, 0.064, 0.063], [x, 0.52, 0, 0.074, 0.079]], 8)
	if look.has("innerTop"):
		var coat_hem: float = {"jacket": 0.94, "puffer": 0.84, "coat": 0.79, "longcoat": 0.52}.get(look.top, 0.94)
		for op in pieces.get("top/" + str(look.innerTop), []):
			if op[0] == "drape" and op[2] < coat_hem:
				_drape(b, 24, op[2], op[3], op[4], op[5], coat_hem + 0.012)
	# Closed coverings also protect hair and face during the first web request.
	if placeholder(look):
		b.oval(Anim.HEAD, 6, 0, 1.655, -0.008, 0.142, 0.162, 0.15, 12)
		b.oval(Anim.TORSO, 6, 0, 1.495, 0, 0.14, 0.105, 0.13)
	if pieces.is_empty() and look.hat in ["sporthijab", "hijabwrap", "patka", "headscarf"]:
		b.oval(Anim.HEAD, 6, 0, 1.7, -0.025, 0.127, 0.106, 0.125)
		if look.hat in ["sporthijab", "hijabwrap"]:
			for side in [-1, 1]:
				b.oval(Anim.HEAD, 6, side * 0.101, 1.605, -0.026, 0.047, 0.143, 0.095)
			b.oval(Anim.TORSO, 6, 0, 1.477, -0.013, 0.14, 0.095, 0.105)
	for key in KEYS:
		var id: String = look.get(key, "none")
		if key == "hair" and look.hat in Fit.Styles.COVERS:
			continue
		if (
			placeholder(look)
			and key in ["hat", "hair", "facialHair", "nose", "forehead", "earring", "audio", "hearing"]
		):
			continue
		if key == "facialHair" and look.hat == "niqab":
			continue
		# Small devices and jewellery sit underneath full ear coverings.
		# Keep them in the saved look for when the covering comes off.
		if (
			look.hat in Fit.Styles.COVERS
			and (key in ["hearing", "earring"] or (key == "audio" and id == "earbuds"))
		):
			continue
		if key in ["nose", "forehead"] and look.hat == "niqab":
			continue
		if key == "bottom" and look.get("innerTop", look.top) in ["sari", "thobe", "gown"]:
			continue
		var first: int = b.pos.size()
		if key == "ceremony" and (id == "none" or look.hat == "gradcap"):
			continue
		var group: String = "hat" if key == "ceremony" else key
		for op in pieces.get(group + "/" + id, []):
			match op[0]:
				"oval":
					var radii := Vector3(op[6], op[7], op[8])
					if (
						b.lod > 0
						and key in ["hearing", "earring", "forehead", "audio"]
						and radii[radii.max_axis_index()] < 0.035
					):
						Fit.small_detail(b, BONES[op[1]], SLOTS[op[2]], Vector3(op[3], op[4], op[5]), radii)
					else:
						b.oval(BONES[op[1]], SLOTS[op[2]], op[3], op[4], op[5], op[6], op[7], op[8], 8)
				"hoop":
					Fit.hoop(
						b, BONES[op[1]], SLOTS[op[2]], Vector3(op[3], op[4], op[5]), Vector2(op[6], op[7]), op[8]
					)
				"rings":
					b.rings(BONES[op[1]], SLOTS[op[2]], op[3], int(op[4]))
				"border":
					_drape(b, SLOTS[op[1]], op[2], op[3] + 0.003, op[4] + 0.003, op[5], op[2] + 0.028)
				"drape":
					_drape(b, SLOTS[op[1]], op[2], op[3], op[4], op[5])

		if key == "ceremony":
			var lift := 0.0
			# Place the board above the chosen covering, including a high kippah
			# or the pom of a beanie. The cap and covering share one head joint.
			for i in first:
				if b.slot[i] == 6 and b.ba[i] == Anim.HEAD:
					lift = maxf(lift, b.pos[i].y + 0.004 - 1.78)
			for i in range(first, b.pos.size()):
				b.pos[i].y += lift
				if b.slot[i] == 6:
					b.slot[i] = 7
		if key == "hair":
			Fit.finish_hair(b, first, look)
		if key == "hat" and id == "kippah":
			for i in range(first, b.pos.size()):
				b.pos[i].y += Fit.crown_lift(look)
		if key == "neckwear" and id == "keffiyeh":
			var dye := swatches.find(look.get("neckwearColor", -1))
			for i in range(first, b.slot.size()):
				if b.slot[i] == 8:
					b.slot[i] = 28 if dye < 0 else 29 + dye
		if key in Fit.Styles.DYES:
			Fit.dye(b, first, look, key, swatches, [6, 7, 8, 9, 11])


## Panels use the same rest frame as the thighs. At the side slits each edge is
## independent. The tied waist follows the pelvis when the wearer sits.
static func _drape(b, slot: int, hem: float, width: float, depth: float, split: bool, waist := 1.005) -> void:
	var sides := 16 if b.lod == 0 else 8
	var levels: Array = [hem]
	for y in [0.34, 0.51, 0.70, 0.84, 0.94]:
		if y > hem + 0.02 and y < waist - 0.01:
			levels.append(y)
	levels.append(waist)
	var base: int = b.pos.size()
	for y: float in levels:
		var t := inverse_lerp(hem, 1.005, y)
		var rx := lerpf(width, 0.17, t)
		var rz := lerpf(depth, 0.112, t)
		for j in sides:
			var a := j * TAU / sides
			var x := rx * cos(a)
			var z := rz * sin(a)
			var leg := Anim.LEG_R if x < 0.0 else Anim.LEG_L
			var knee := Anim.KNEE_R if x < 0.0 else Anim.KNEE_L
			var parent := Anim.PELVIS if y >= 0.69 else knee
			var influence := smoothstep(0.69, 0.975, y) if y >= 0.69 else 1.0 - smoothstep(0.46, 0.575, y)
			b._vert(
				b.flip(x, y, z),
				b.flip(cos(a), 0.12, sin(a)).normalized(),
				{leg: 1.0 - influence, parent: influence},
				slot
			)
	for row in levels.size() - 1:
		for j in sides:
			if split and levels[row] < 0.82 and j % (sides / 2) == 0:
				continue
			var a := base + row * sides + j
			var c := base + row * sides + (j + 1) % sides
			var normal: Vector3 = b.nrm[a] + b.nrm[c]
			b._tri(a, a + sides, c + sides, normal)
			b._tri(a, c + sides, c, normal)
