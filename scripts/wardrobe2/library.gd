extends RefCounted
## Immutable Blender meshes in bind space. Each request contains both LODs of one item.
const Catalog := preload("res://scripts/wardrobe2/inventory.gd")
const Weights := preload("res://scripts/people/body_weights.gd")
const Fit := preload("res://scripts/wardrobe/fit.gd")
const HEMS := {
	"sari": .149,
	"slip": .54,
	"thobe": .159,
	"aodai": .34,
	"gown": .234,
	"kameez": .62,
	"kurta": .71,
	"puffer": 1.00,
	"jeogori": 1.14,
	"longpuffer": .51,
	"longcoat": .58,
	"coat": .78,
	"flannel": .85,
	"shirt": .89,
	"blazer": .86,
	"chorecoat": .82,
	"denimjacket": .93
}
const SCULPTED_FACIAL_HAIR := ["pencil", "moustache", "chevron", "goatee"]
# wardrobe2: the adapted CC0 cuts use the saved catalogue IDs and the same animation channels.
# hair3d: every saved hair ID now streams from its grown card-and-clump cut (tools/hair3d).
const KIT_CUTS := ["short", "crop", "long", "pony", "buzz", "designbuzz", "wavy", "curly", "coily", "fade", "bob", "bun", "braids", "locs", "afro", "boxbraids", "cornrows", "twists", "taper", "waves", "undercut", "pixie", "topknot", "curtain", "wolf", "mullet", "flow", "space", "butterfly", "knotless", "tips"]
static var meshes := {}
static var sections := {}
static var needed := {}
static var atlas: ImageTexture
static var thumbs: ImageTexture
static var icons := {}
static var editor_open := false


static func textile() -> ImageTexture:
	if atlas == null:
		var img := Image.create_empty(224, 32, false, Image.FORMAT_RGB8)
		img.fill(Color.WHITE)
		atlas = ImageTexture.create_from_image(img)
		if not OS.has_feature("web"):
			native_image("textiles.png")
	return atlas


static func native_image(file: String) -> void:
	var path := "res://assets/wardrobe2/" + file
	if FileAccess.file_exists(path):
		install(file, FileAccess.get_file_as_bytes(path))
	elif ResourceLoader.exists(path):
		var tex: Texture2D = load(path)
		var img := tex.get_image()
		if img.is_compressed():
			img.decompress()
		if file == "textiles.png":
			atlas.set_image(img)
		else:
			thumbs.set_image(img)


static func thumbnail(key: String) -> Texture2D:
	if not Catalog.INDEX.has(key):
		return null
	if thumbs == null:
		var img := Image.create_empty(
			768, 64 * ceili(Catalog.INDEX.size() / 12.0), false, Image.FORMAT_RGBA8
		)
		img.fill(Color.TRANSPARENT)
		thumbs = ImageTexture.create_from_image(img)
		if not OS.has_feature("web"):
			native_image("thumbnails.png")
	if not icons.has(key):
		var icon := AtlasTexture.new()
		icon.atlas = thumbs
		var i: int = Catalog.INDEX[key]
		icon.region = Rect2(i % 12 * 64, floori(i / 12.0) * 64, 64, 64)
		icons[key] = icon
	return icons[key]


static func install(file: String, data: PackedByteArray) -> bool:
	if file.ends_with(".png"):
		var img := Image.new()
		if img.load_png_from_buffer(data) != OK:
			return false
		if file == "textiles.png":
			textile().set_image(img)
		else:
			thumbs.set_image(img)
		return true
	if data.size() < 6 or data.decode_u32(0) > 2000000:
		return false
	var bytes := data.slice(4).decompress(data.decode_u32(0), FileAccess.COMPRESSION_DEFLATE)
	var levels := []
	var p := 0
	for lod in 2:
		if p + 8 > bytes.size():
			return false
		var n := bytes.decode_u32(p)
		var count := bytes.decode_u32(p + 4)
		p += 8
		if n < 1 or n > 20000 or count % 3 != 0 or p + n * 48 + count * 4 > bytes.size():
			return false
		var pos := bytes.slice(p, p + 12 * n).to_vector3_array()
		p += 12 * n
		var normals := bytes.slice(p, p + 12 * n).to_vector3_array()
		p += 12 * n
		var codes := bytes.slice(p, p + 4 * n)
		p += 4 * n
		var joints := PackedInt32Array(Array(bytes.slice(p, p + 4 * n)))
		p += 4 * n
		var weights := bytes.slice(p, p + 16 * n).to_float32_array()
		p += 16 * n
		var idx := bytes.slice(p, p + 4 * count).to_int32_array()
		p += 4 * count
		var slots := PackedInt32Array()
		var regions := PackedInt32Array()
		var fabric := PackedFloat32Array()
		var spring := PackedByteArray()
		for i in n:
			slots.append(codes[4 * i])
			regions.append(codes[4 * i + 1])
			var grain := int(codes[4*i+2])
			# A negative value preserves the close hair card UV until mesh assembly.
			if codes[4*i] in [1, 8] and grain >= 1:
				# hair3d: 16+ carries a card coordinate, 1..15 a strand texture (plait, twist, loc, row).
				fabric.append(-grain)
			else:
				fabric.append(grain + 1 if codes[4*i] not in [0, 1] else 0)
			spring.append(codes[4 * i + 3])
		levels.append(
			{
				"pos": pos,
				"nrm": normals,
				"slot": slots,
				"reg": regions,
				"fabric": fabric,
				"spring": spring,
				"bi": joints,
				"bw": weights,
				"idx": idx
			}
		)
	if p != bytes.size():
		return false
	meshes[file.get_basename().replace("kit-", "hair-")] = levels
	return true


static func fetch(key: String) -> bool:
	if meshes.has(key):
		return true
	if not Catalog.INDEX.has(key):
		return false
	var file := key + ".wmesh"
	if key.begins_with("hair-") and key.trim_prefix("hair-") in KIT_CUTS:
		file = "kit-" + key.trim_prefix("hair-") + ".wmesh"
	if OS.has_feature("web"):
		needed[file] = true
		return false
	return install(file, FileAccess.get_file_as_bytes("res://assets/wardrobe2/" + file))


static var jaw_tables := {}

static func fit_beard(b, start: int, look: Dictionary) -> void:
	var face: String = look.face
	if not jaw_tables.has(face):
		jaw_tables[face] = Marshalls.base64_to_raw(preload("res://scripts/wardrobe2_heads/jaws.gd").RADII[face])
	var radii: PackedByteArray = jaw_tables[face]
	var sculpted: bool = look.facialHair in SCULPTED_FACIAL_HAIR
	var full_coverage := .0039 if look.facialHair == "pencil" else .0058
	var lip_offset := -.005 if sculpted and face in ["round", "square"] else 0.0
	if sculpted:
		b.face_shade.resize(b.pos.size())
		b.bi.resize(start * 4)
		b.bw.resize(start * 4)
	for i in range(start, b.pos.size()):
		var p: Vector3 = b.pos[i]
		var angle := atan2(p.x, -p.z)
		p.y += lip_offset * smoothstep(1.565, 1.590, p.y)
		var u := clampf((angle / 3.36 + .5) * 40.0, 0.0, 39.999)
		var v := clampf((p.y - 1.528) / .004, 0.0, 24.999)
		var k := floori(v) * 41 + floori(u)
		var lo := lerpf(radii[k], radii[k+1], fmod(u,1.0))
		var hi := lerpf(radii[k+41], radii[k+42], fmod(u,1.0))
		var radius := lerpf(lo, hi, fmod(v,1.0)) / 1800.0
		if sculpted:
			var radial := Vector3(sin(angle), 0, -cos(angle))
			var relief := p.dot(radial) - .100
			# A close shave at the perimeter reveals the skin between the fibres.
			# The raised centre carries the full hair dye. See BodyMesh._skinned.
			b.face_shade[i] = roundi(255.0 * smoothstep(.0002, full_coverage, relief))
			b.pos[i] = radial * (radius + relief) + Vector3.UP * (1.54 + (p.y - 1.54) * b.face_length)
			# Bind to the same neck/head blend and expressions as the skin underneath.
			Weights.top4(Weights.weigh(Weights.HEAD, b.pos[i]), b.bi, b.bw)
			b.detail[i] = 1 # HeadDetail.HEAD_SKIN
			# Inverse-transpose of the radial fit keeps tapered ends softly shaded.
			var dr_dy := (hi - lo) / (1800.0 * .004)
			var dr_da := lerpf(radii[k + 1] - radii[k], radii[k + 42] - radii[k + 41], fmod(v, 1.0)) / (1800.0 * .084)
			var tangent := Vector3(cos(angle), 0, sin(angle))
			var n: Vector3 = b.nrm[i]
			var nr := n.dot(radial)
			var nt := (p.dot(radial) * n.dot(tangent) - nr * dr_da) / (radius + relief)
			b.nrm[i] = (nr * radial + nt * tangent + Vector3.UP * ((n.y - nr * dr_dy) / b.face_length)).normalized()
			continue
		var cheek := absf(sin(angle))
		var lower := 1.539 + .050*cheek*cheek
		if look.facialHair == "fullbeard":
			lower -= .020*(1.0-.5*cheek)
		var upper := 1.574+.060*cheek*cheek
		var edge := minf(upper-p.y,p.y-lower)
		var strength := smoothstep(0.0,.011,edge)
		if absf(angle)<.45 and p.y>1.588:
			strength = .7
		b.slot[i] = 39 + roundi(strength * (1.0 if look.facialHair=="stubble" else 3.0))
		var depth := .0025 if look.facialHair == "stubble" else (.014 if look.facialHair == "fullbeard" else .006)
		# Cling to the selected model's cheeks; preserve relief round the lip.
		if absf(angle) < .45 and p.y > 1.588:
			depth = .004 + .002*b.nrm[i].dot(Vector3(sin(angle),0,-cos(angle)))
		b.pos[i] = Vector3(sin(angle)*(radius+depth),1.54+(p.y-1.54)*b.face_length,-cos(angle)*(radius+depth))


static func append(b, look: Dictionary, group: String, override_id := "") -> bool:
	var id: String = look.get(group, "none") if override_id.is_empty() else override_id
	var key := group + "-" + id
	if not fetch(key):
		return false
	# wardrobe2: the instanced middle tier keeps its sculpted face and upper
	# garment. Its hair, shoes and carried accessories use the silhouette mesh.
	var level: int = b.lod
	if b.instanced and (group in ["hair", "bag", "shoes", "audio", "wrist", "neckwear", "glasses"]
		or (group == "facialHair" and id in SCULPTED_FACIAL_HAIR)):
		level = 1
	var r: Dictionary = meshes[key][level]
	b.modeled[key] = true
	var hem: float = HEMS.get(look.top, .94)
	var inner: String = look.get("innerTop", "")
	if group == "bottom" or not override_id.is_empty():
		var limit := minf(hem, HEMS.get(inner, .94)) if group == "bottom" and inner != "" else hem
		var section_key := "%s/%d/%.3f/%s" % [key, b.lod, limit, override_id]
		if not sections.has(section_key):
			sections[section_key] = section(r, limit, not override_id.is_empty())
		r = sections[section_key]
	var base: int = b.pos.size()
	b.pos.append_array(r.pos)
	b.nrm.append_array(r.nrm)
	b.slot.append_array(r.slot)
	b.region.append_array(r.reg)
	b.bi.append_array(r.bi)
	b.bw.append_array(r.bw)
	b.props.resize(b.pos.size())
	b.detail.resize(b.pos.size())
	b.fabric.resize(base)
	b.fabric.append_array(r.fabric)
	b.spring.resize(base)
	b.spring.append_array(r.spring)
	var indices: PackedInt32Array = r.idx.duplicate()
	for i in indices.size():
		indices[i] += base
	b.idx.append_array(indices)
	if group == "hair" and b.face_length != 1.0:
		# hair3d: the crown follows the selected head's length, like the face beneath it.
		for i in range(base, b.pos.size()):
			var lift := smoothstep(1.50, 1.62, b.pos[i].y)
			b.pos[i].y += (b.pos[i].y - 1.54) * (b.face_length - 1.0) * lift
	if group == "hair" and id == "tips":
		for i in range(base, b.slot.size()):
			if b.slot[i] == 8:
				b.slot[i] = 43
	if group == "facialHair":
		fit_beard(b, base, look)
	if group == "top" and id == "flannel" and look.get("textile", "plain") == "plain":
		for i in range(base, b.slot.size()):
			if b.slot[i] == 2:
				b.slot[i] = 26
	if group == "neckwear" and id == "keffiyeh":
		var dye: int = (
			[0x1e2024, 0x006747, 0xf2efe7, 0x9c2b2b, 0x27406b, 0xd7a739, 0x70757d, 0xb08a5e]
			. find(look.get("neckwearColor", -1))
		)
		for i in range(base, b.slot.size()):
			if i % 6 < 3:
				b.slot[i] = 28 if dye < 0 else 29 + dye
	if (
		group
		in [
			"audio",
			"bag",
			"neckwear",
			"wrist",
			"gloves",
			"glasses",
			"earring",
			"hearing",
			"nose",
			"forehead",
			"scarf",
			"lanyard"
		]
	):
		Fit.dye(
			b,
			base,
			look,
			group,
			[0x1e2024, 0x006747, 0xf2efe7, 0x9c2b2b, 0x27406b, 0xd7a739, 0x70757d, 0xb08a5e],
			[3, 6, 7, 8, 9]
		)
	if group == "bottom" and look.get("tights") == "yes":
		for i in range(base, b.slot.size()):
			if b.slot[i] == 0:
				b.slot[i] = 4
	if group == "hat" and id == "kippah":
		var lift := Fit.crown_lift(look)
		for i in range(base, b.pos.size()):
			b.pos[i].y += lift
	return true


## Clip the lower layer to the visible hem. Reuse the same indexed section on every
## wearer. The seam ends inside the outer shell and follows the pose at its new height.
static func section(r: Dictionary, hem: float, undercoat: bool) -> Dictionary:
	var cropped := {}
	for attr in r:
		cropped[attr] = r[attr].slice(0, 0)
	var remap := {}
	for k in range(0, r.idx.size(), 3):
		var a: int = r.idx[k]
		var b: int = r.idx[k + 1]
		var c: int = r.idx[k + 2]
		if undercoat and r.reg[a] != 11: # wardrobe2: retain contrasting front panels below a coat.
			continue
		# Keep the narrow trouser seat inside hip-length layers when thighs lift.
		var waistband: bool = not undercoat and r.reg[a] == 0 and hem > .70
		if not waistband and minf(r.pos[a].y, minf(r.pos[b].y, r.pos[c].y)) >= hem + .008:
			continue
		for i in [a, b, c]:
			if not remap.has(i):
				remap[i] = cropped.pos.size()
				var p: Vector3 = r.pos[i]
				if not waistband:
					p.y = minf(p.y, hem + .01)
				var tuck := smoothstep(hem - .04, hem + .01, p.y)
				p.x *= 1.0 - .30 * tuck
				p.z *= 1.0 - .33 * tuck
				cropped.pos.append(p)
				cropped.slot.append(24 if undercoat and r.slot[i] == 2 else r.slot[i])
				for attr in ["reg", "fabric", "spring", "nrm"]:
					cropped[attr].append(r[attr][i])
				if p.y < r.pos[i].y - .001:
					var joints := PackedInt32Array()
					var weights := PackedFloat32Array()
					Fit.Weights.top4(Fit.Weights.weigh(r.reg[i], p), joints, weights)
					cropped.bi.append_array(joints)
					cropped.bw.append_array(weights)
				else:
					for j in range(i * 4, i * 4 + 4):
						cropped.bi.append(r.bi[j])
						cropped.bw.append(r.bw[j])
			cropped.idx.append(remap[i])
	return cropped
