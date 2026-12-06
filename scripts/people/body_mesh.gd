extends RefCounted
## Builds a person's low-poly skinned mesh from a look, procedurally, after the old game's Blender script
## (three.js tools/blender/campus_people.py): bodies are stacks of rings and small ovals. Shapes and sizes are the
## old ones (metres), turned to face -Z; segment counts are lower so a whole person is about 1.2k-3k triangles
## (lod 0) or 0.4k-0.9k (lod 1).
##
## Skinning (4 Dec 2026): the 22-bone Mixamo skeleton of rig.gd, up to 4 weights per vertex. Each part is built
## for a body region (named by the old eleven-bone index in anim.gd: pelvis, torso, head, upper arm, forearm,
## thigh, shin with the shoe) and weigh() turns region + rest position into weights: along each limb and up the
## spine the weight passes from one bone to the next over a blend zone round each joint, the shoulders and hips
## blend sideways into the arms and thighs, the shoe splits into foot and toes at the ball. The zone widths (W) are
## fitted to Blender's automatic (bone heat) weights on reference bodies (tools/people/weights_blender.py,
## tools/people/test_weights.gd).
##
## Each vertex carries a colour slot (SLOT_*), filled from the look's colours: baked into COLOR for a Person
## (person_mesh), or looked up per instance in the crowd shader (crowd_mesh). Props held in the right hand are
## built at their gesture's pose and carried back to the rest pose, so they sit in the hand when that pose plays.

const Look := preload("res://scripts/people/look.gd")
const Anim := preload("res://scripts/people/anim.gd")
const Rig := preload("res://scripts/people/rig.gd")
const BodyWeights := preload("res://scripts/people/body_weights.gd")

enum { SLOT_SKIN, SLOT_HAIR, SLOT_TOP, SLOT_TRIM, SLOT_PANTS, SLOT_SHOES, SLOT_HAT, SLOT_DARK, SLOT_WHITE,
	SLOT_BAG, SLOT_LIP, SLOT_BADGE, SLOT_IRIS, SLOT_SOLE, SLOT_TRAY, SLOT_FOOD }
const N_SLOTS := 56 # styles: eight individually dyed accessory slots
const Pieces := preload("res://scripts/wardrobe/pieces.gd") # styles
const HeadDetail := preload("res://scripts/wardrobe2_heads/head.gd") # wardrobe2
const Clothing := preload("res://scripts/wardrobe2/library.gd") # wardrobe2
const Fit := preload("res://scripts/wardrobe/fit.gd")
## Crowd props: drawn only on instances whose prop id matches (crowd_mm.gd).
const PROPS := ["", "tray", "phone", "book", "cup", "pencil", "laptop", "fork"]     # at most 8 (3 bits)

static var _cache := {}       # shape key|lod -> raw arrays


## Raw geometry for a look: {pos, nrm, bi, bw (4 bones and weights per vertex), region, slot, prop, idx}. Cached by shape (colours do not matter).
static func raw(look: Dictionary, lod: int, with_props := false) -> Dictionary:
	var key := Look.shape_key(look) + "|%d|%s" % [lod, with_props]
	if _cache.has(key):
		return _cache[key]
	var b := Builder.new()
	b.lod = lod
	b.instanced = with_props # wardrobe2
	Pieces.prepare() # styles
	_body(b, look)
	if with_props:
		for i in range(1, PROPS.size()):
			_prop(b, PROPS[i], i)
	Fit.silhouette(b,look) # styles
	HeadDetail.proportions(b, look) # wardrobe2
	var tile := ["plain","stripe","plaid","print"].find(look.get("textile","plain")) # styles
	if tile > 0:
		for i in b.slot.size():
			if b.slot[i] == SLOT_TOP:
				b.slot[i] = 24 + tile
	var r := b.result()
	if _cache.size() > 256:
		_cache.clear()
	_cache[key] = r
	return r


## Linear colours for each slot of a look.
static func palette(look: Dictionary) -> PackedColorArray:
	if look.has("dyes2"): # wardrobe2
		look = preload("res://scripts/wardrobe2/colour.gd").dressed(look)
	var p := PackedColorArray()
	p.resize(N_SLOTS)
	var skin := Look.rgb(look.skin)
	var top := Look.rgb(look.topColor)
	p[SLOT_SKIN] = skin
	p[SLOT_HAIR] = Look.rgb(look.hairColor)
	for band in 4: # wardrobe2: feather facial hair into the selected skin tone.
		p[39+band] = skin.lerp(p[SLOT_HAIR], [.25,.49,.73,.93][band])
	p[43] = p[SLOT_HAIR].lerp(Color("#d4ad72"),.66)
	p[SLOT_TOP] = top
	p[SLOT_TRIM] = top * 0.71
	p[SLOT_PANTS] = Look.rgb(look.pants)
	p[SLOT_SHOES] = Look.rgb(look.shoeColor)
	p[SLOT_HAT] = Look.rgb(look.hatColor)
	p[SLOT_DARK] = Color("#292421")
	p[SLOT_WHITE] = Color("#e1dbce")
	p[SLOT_BAG] = Color("#3a4855")
	p[SLOT_LIP] = Color(skin.r * .89, skin.g * .73, skin.b * .74) # wardrobe2
	p[37] = skin.lerp(Color("#aa515d"), .55)
	p[38] = skin.lerp(Color("#792c47"), .64)
	p[SLOT_BADGE] = Color("#c3c9a5")
	p[SLOT_IRIS] = Look.rgb(Look.EYES[int(look.get("eyes", 0))])
	p[SLOT_SOLE] = Color("#f0ede6")
	p[SLOT_TRAY] = Color("#6c9c96")
	p[SLOT_FOOD] = Color("#cb955a")
	for i in 8: # styles
		p[16+i] = Look.rgb(Look.OPTIONS.hatColor[i])
	p[24] = Look.rgb(look.get("innerColor",look.topColor)) # styles
	for i in range(25,28): # styles: dye under textile atlas
		p[i] = top
	p[28] = Color("#e1dbce")
	for i in 8: # styles: dyed scarf weave
		p[29+i] = Look.rgb(Look.OPTIONS.hatColor[i])
	for i in N_SLOTS:
		p[i] = p[i].srgb_to_linear()
	# hair3d: stubble is a shadow of hair over skin, strong enough to read at game distance
	# on every skin tone. Pale and custom dyes still darken the skin they cover.
	var hair_l := p[SLOT_HAIR]
	var skin_l := p[SLOT_SKIN]
	# A cool, matte cast keeps it readable on the darkest skin where pure darkening vanishes.
	var deep := clampf(1.0 - skin_l.get_luminance() / .12, 0.0, 1.0)
	var shadow := Color(hair_l.r * .5 + skin_l.r * .22 + .004 + .010 * deep, hair_l.g * .5 + skin_l.g * .22 + .006 + .012 * deep, hair_l.b * .5 + skin_l.b * .22 + .010 + .017 * deep)
	for band in 12:
		p[44 + band] = skin_l.lerp(shadow, .85 * sqrt((band + 1) / 12.0))
	return p


## A skinned ArrayMesh with the look's colours in COLOR (linear), bones and weights for Skeleton3D.
static func person_mesh(look: Dictionary, lod := 0) -> ArrayMesh:
	return _skinned(raw(look, lod), palette(look), lod == 0) # wardrobe2


## A held prop ("tray", "phone", "book", "cup", "pencil", "fork", "laptop") as a skinned mesh on the same skeleton.
## pose: the quat pose it is held in (a clip frame: the tray in Box Idle, the laptop under Typing's hands); empty for
## anim.gd's procedural pose (PROP_POSE).
static func prop_mesh(kind: String, pose := PackedFloat32Array()) -> ArrayMesh:
	var b := Builder.new()
	_prop(b, kind, 0, pose)
	var pal := palette(Look.defaults())
	return _skinned(b.result(), pal)


static func _skinned(r: Dictionary, pal: PackedColorArray, animate := false) -> ArrayMesh: # wardrobe2
	var n: int = r.pos.size()
	var col := PackedColorArray()
	col.resize(n)
	var fabric := PackedVector2Array()
	fabric.resize(n)
	for i in n:
		col[i] = pal[r.slot[i]]
		if r.slot[i] == SLOT_HAIR and r.detail[i] == HeadDetail.HEAD_SKIN:
			var coverage: float = r.face_shade[i] / 255.0
			col[i] = pal[SLOT_SKIN].lerp(pal[SLOT_HAIR] * Color(.80, .80, .80), coverage)
		elif i < r.face_shade.size() and r.face_shade[i] > 0: # wardrobe2: linear-light CC0 skin detail
			var shade: float = r.face_shade[i] / 160.0
			col[i] = Color(col[i].r * shade, col[i].g * shade, col[i].b * shade, 1.0)
		var skin_surface: bool = r.slot[i] == SLOT_SKIN or r.slot[i] >= 44
		var tile: float = 0.0 if r.slot[i] >= 39 else clampi(r.slot[i] - 24, 0, 4)
		if r.slot[i] >= 44:
			tile = -(r.slot[i] - 43) / 12.0 # hair3d: stubble coverage for the shader's fine grain
		var strands: float = -r.fabric[i] if r.fabric[i] < 0 and r.fabric[i] > -16 else 0.0 # hair3d
		fabric[i] = Vector2(tile, -1.0 if skin_surface else (-2.0 - strands if r.slot[i] == SLOT_HAIR else maxf(r.fabric[i], 0.0)))
		if r.fabric[i] <= -16:
			var uv_code := -int(r.fabric[i]) - 16
			fabric[i] = Vector2(8.0 + (uv_code % 16)/15.0, (uv_code / 16)/14.0)
	var swing := PackedVector2Array() # wardrobe2
	swing.resize(n)
	for i in n:
		var chain: int = r.spring[i]
		if chain > 0:
			swing[i] = Vector2(chain, preload("res://scripts/wardrobe2/motion.gd").influence(chain, r.pos[i]))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_TEX_UV2] = swing
	a[Mesh.ARRAY_VERTEX] = r.pos
	a[Mesh.ARRAY_NORMAL] = r.nrm
	a[Mesh.ARRAY_COLOR] = col
	a[Mesh.ARRAY_TEX_UV] = fabric
	a[Mesh.ARRAY_BONES] = r.bi
	a[Mesh.ARRAY_WEIGHTS] = r.bw
	a[Mesh.ARRAY_INDEX] = r.idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, HeadDetail.build_blends(m, r) if animate else [])
	m.set_meta("wardrobe2_flexible",r.spring.count(0) < n) # wardrobe2
	return m


## Bones per vertex in the crowd's far meshes (lod 1): the two largest weights, renormalised. Near crowd meshes
## (lod 0) keep all four (DESIGN.md "Mixamo rig": the shader skips zero weights).
const CROWD_FAR_WEIGHTS := 2


## Crowd attributes (wardrobe2). UV holds two joint pairs. UV2.y holds slot and prop.
## CUSTOM0 holds three uncompressed linear weights and the facial vertex kind.
static func crowd_mesh(look: Dictionary, lod := 0) -> ArrayMesh:
	var r := raw(look, lod, lod == 0)
	var n: int = r.pos.size()
	var uv := PackedVector2Array()
	uv.resize(n)
	var uv2 := PackedVector2Array()
	uv2.resize(n)
	var custom := PackedFloat32Array()
	custom.resize(n * 4)
	var bi: PackedInt32Array = r.bi
	var bw: PackedFloat32Array = r.bw
	var keep := 4 if lod == 0 else CROWD_FAR_WEIGHTS
	for i in n:
		var o := i * 4
		uv[i] = Vector2(bi[o] + 32 * bi[o + 1], bi[o + 2] + 32 * bi[o + 3])
		var w := [bw[o], bw[o + 1], bw[o + 2], bw[o + 3]]
		var sum := 0.0
		for k in 4:                       # weights come sorted, largest first
			if k >= keep:
				w[k] = 0.0
			sum += w[k]
		var shade: float = r.face_shade[i] / 160.0 if i < r.face_shade.size() and r.face_shade[i] else 1.0
		if r.slot[i] == SLOT_HAIR and r.detail[i] == HeadDetail.HEAD_SKIN:
			shade = r.face_shade[i] / 255.0
		uv2[i] = Vector2(shade, r.slot[i] + 64 * r.prop[i] + 512 * r.fabric[i])
		for k in range(1, 4):
			custom[o + k - 1] = w[k] / sum
		custom[o + 3] = r.detail[i]
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = r.pos
	a[Mesh.ARRAY_NORMAL] = r.nrm
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_CUSTOM0] = custom
	a[Mesh.ARRAY_INDEX] = r.idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	m.custom_aabb = AABB(Vector3(-0.8, -0.2, -0.8), Vector3(1.6, 2.4, 1.6))    # bones move the verts in the shader
	return m


static func triangles(look: Dictionary, lod := 0) -> int:
	return raw(look, lod).idx.size() / 3


# ---------------------------------------------------------------------------------------------------------------
# The parts. Numbers are the old script's (three.js space: +z forward, old "L" = -x). Builder.flip() turns them
# to face -Z, so the old "L" side becomes this rig's R side.

static func _body(b: Builder, l: Dictionary) -> void:
	if not Clothing.append(b,l,"top"): # wardrobe2
		_top(b, l)
	elif l.get("gloves","none") != "mittens": # wardrobe2
		for side in _sides():
			HeadDetail.hands(b,side[1],.209*float(side[4]),SLOT_SKIN)
	if l.has("innerTop") and Clothing.HEMS.get(l.innerTop,.94) < Clothing.HEMS.get(l.top,.94): # wardrobe2
		Clothing.append(b,l,"top",l.innerTop)
	if Clothing.append(b,l,"bottom"):
		pass
	elif Fit.covered_bottom(l): # styles: replace covered body surfaces
		Fit.legs(b,l)
	else:
		_bottom(b, l)
	if not Clothing.append(b,l,"shoes"): # wardrobe2
		_shoes(b, l)
	var masked := Pieces.placeholder(l)
	if not masked:
		if l.hat == "niqab": # wardrobe2: also protects the interval between the two downloads.
			# The aperture has its own eye band. A facial likeness is never built beneath it.
			b.oval(Anim.HEAD,SLOT_SKIN,0,1.655,.062,.084,.020,.047,10)
			for sign_x in [-1,1]:
				b.oval(Anim.HEAD,SLOT_WHITE,.04*sign_x,1.652,.104,.019,.008,.005,8)
				b.oval(Anim.HEAD,SLOT_IRIS,.04*sign_x,1.652,.110,.008,.007,.003,8)
		else:
			HeadDetail.draw(b, l)
	var hair_start := b.pos.size() # styles
	if l.hat not in Fit.Styles.COVERS and not Clothing.append(b,l,"hair"): # wardrobe2
		_hair(b, l)
	Fit.finish_hair(b,hair_start,l)
	if not Clothing.append(b,l,"hat") and l.hat in ["cap","beanie","hijab","turban"]: # styles: other hats come from the kit
		_hat(b, l)
	if not masked and l.facialHair == "stubble" and l.hat != "niqab":
		HeadDetail.stubble(b)
		b.modeled["facialHair-stubble"] = true
	elif not masked and l.facialHair != "none" and l.hat != "niqab" and not Clothing.append(b,l,"facialHair"): # styles
		_facial_hair(b, l)
	if not masked and l.facialHair in ["beard", "fullbeard"] and l.hat != "niqab":
		HeadDetail.stubble(b) # hair3d: the cheeks above a beard carry a shadow of growth
	if not masked and l.glasses != "none" and not Clothing.append(b,l,"glasses"):
		var first := b.pos.size() # styles
		_glasses(b, l)
		Fit.dye(b,first,l,"glasses",Look.OPTIONS.hatColor,[SLOT_DARK])
	if not Clothing.append(b,l,"bag") and l.bag == "backpack":
		var first := b.pos.size() # styles
		_backpack(b, l)
		Fit.dye(b,first,l,"bag",Look.OPTIONS.hatColor,[SLOT_BAG])
	if l.get("scarf", "no") == "yes" and not Clothing.append(b,l,"scarf"):
		var first := b.pos.size() # styles
		_scarf(b)
		Fit.dye(b,first,l,"scarf",Look.OPTIONS.hatColor,[SLOT_HAT])
	for group in ["neckwear","audio","wrist","hatclip","earring","nose","forehead","hearing","gloves"]: # wardrobe2
		if group in ["nose","forehead"] and (masked or l.hat == "niqab") or group in ["hearing","earring"] and l.hat in Fit.Styles.COVERS:
			continue
		if group == "hatclip" and l.hat != "none" or group == "audio" and (masked or l.hat in Fit.Styles.COVERS and l.audio == "earbuds"):
			continue
		Clothing.append(b,l,group)
	Pieces.draw(b,l,Look.OPTIONS.hatColor) # styles
	if l.lanyard == "yes" and not Clothing.append(b,l,"lanyard"):
		var first := b.pos.size() # styles
		_lanyard(b)
		Fit.dye(b,first,l,"lanyard",Look.OPTIONS.hatColor,[SLOT_TRIM])


static func _robe(b: Builder, bone: int, slot: int, spec: Array, n := 12, all_rows := false) -> void:
	var rows := []
	for r in spec:
		rows.append([0.0, r[0], 0.0, r[1], r[2]])
	b.rings(bone, slot, rows, n, all_rows)


static func _sides() -> Array:
	return [[Anim.ARM_R, Anim.ELBOW_R, Anim.LEG_R, Anim.KNEE_R, -1.0], [Anim.ARM_L, Anim.ELBOW_L, Anim.LEG_L, Anim.KNEE_L, 1.0]]


## Tops: hoodie, tee, jacket, sweater (ribbed hem, cuffs and crew neck), shirt (collar, button placket, rolled
## cuffs), and the coats: coat (a parka to the hip), puffer (bulkier, quilted bands drawn by the crowd shader),
## long coat (to the knee: the lower part hangs round each thigh, so it follows the legs when walking or sitting).
static func _top(b: Builder, l: Dictionary) -> void:
	var style: String = l.top
	var short_sleeves := style in ["tee","sari","dashiki","polo"] # styles
	var coat: bool = style in Look.COATS
	var j := 1.1 if coat else 1.0
	if style == "puffer":
		j = 1.2
	var narrow := 0.94 if l.body == "f" else 1.0
	var hem := 0.94
	if coat:
		hem = 0.79 if style != "puffer" else 0.84
	b.tag = "top"
	# Coats get a ring at the hips between the hem and the waist, and every top keeps all its rings far away too: the
	# hem moves with the thighs, and a straight panel from it up to the chest would cut through what is under it.
	var spec := [[hem, 0.165 * j, 0.109 * (1.08 if style == "puffer" else 1.0)]]
	if coat:
		spec.append([0.92, lerpf(0.165 * j, 0.159 * j * narrow, 0.5), 0.112 * (1.04 if style == "puffer" else 1.0)])
	spec.append_array([[1.06, 0.159 * j * narrow, 0.107], [1.27, 0.176 * j * narrow, 0.119], [1.42, 0.204 * j * narrow, 0.121],
		[1.48, 0.158, 0.098], [1.50, 0.071, 0.063]])
	_robe(b, Anim.TORSO, SLOT_TOP, spec, 12, true)
	b.tag = ""
	for s in _sides():
		var armx: float = 0.209 * s[4]
		var sb: int = s[0]
		var eb: int = s[1]
		b.rings(sb, SLOT_TOP, [[armx, 1.29 if short_sleeves else 1.15, 0.0, 0.056 * j, 0.057 * j], [armx, 1.36, 0.0, 0.064 * j, 0.07 * j],
			[armx * 0.96, 1.44, 0.0, 0.065, 0.07], [armx * 0.9, 1.475, 0.0, 0.038, 0.043]], 8)
		b.rings(eb, SLOT_SKIN if short_sleeves else SLOT_TOP, [[armx, 0.91, 0.004, 0.038, 0.038], [armx, 1.08, 0.0, 0.052, 0.053],
			[armx, 1.165, 0.0, 0.055, 0.055], [armx, 1.325 if short_sleeves else 1.22, 0.0, 0.052, 0.053, {sb: 1.0}]], 7)
		HeadDetail.hands(b, eb, armx, SLOT_TRIM if coat else SLOT_SKIN) # wardrobe2
		if style in ["sweater", "puffer"]:          # ribbed cuff
			b.rings(eb, SLOT_TRIM, [[armx, 0.905, 0.003, 0.043 * j, 0.044 * j], [armx, 0.945, 0.002, 0.045 * j, 0.046 * j]], 7)
		if style == "shirt":                          # rolled sleeve
			b.rings(eb, SLOT_TOP, [[armx, 1.0, 0.002, 0.052, 0.053], [armx, 1.04, 0.001, 0.054, 0.055]], 7)
		if style == "longcoat":                       # the skirt of the coat round each thigh
			var lb: int = s[2]
			var lx: float = 0.094 * s[4]
			b.tag = "coat_leg"
			b.rings(lb, SLOT_TOP, [[lx * 1.15, 0.52, 0.0, 0.1, 0.105], [lx * 1.1, 0.66, 0.0, 0.103, 0.108],
				[lx, 0.84, 0.0, 0.104, 0.11]], 8)
			b.tag = ""
			b.rings(lb, SLOT_TRIM, [[lx * 1.15, 0.515, 0.0, 0.101, 0.106], [lx * 1.15, 0.53, 0.0, 0.102, 0.107]], 8)
	if style == "hoodie":
		b.oval(Anim.TORSO, SLOT_TRIM, 0.0, 1.442, -0.073, 0.133, 0.089, 0.095)
		b.oval(Anim.TORSO, SLOT_TRIM, 0.0, 1.08, 0.105, 0.09, 0.05, 0.012, 6)       # front pocket
	if style in ["jacket", "coat", "puffer", "longcoat"]:      # zip / front edge
		b.rings(Anim.TORSO, SLOT_TRIM, [[0.0, 1.0 if style == "jacket" else hem + 0.01, 0.108 * j * (1.08 if style == "puffer" else 1.0), 0.008, 0.006],
			[0.0, 1.31, 0.12 * j, 0.009, 0.008], [0.0, 1.46, 0.09, 0.03, 0.012]], 6)
	if coat:
		b.rings(Anim.TORSO, SLOT_TRIM, [[0.0, 1.47, -0.01, 0.13 * (j / 1.1), 0.1 * (j / 1.1)], [0.0, 1.53, -0.015, 0.11 * (j / 1.1), 0.09 * (j / 1.1)]], 10)   # collar
	if style == "longcoat":                          # belt
		b.rings(Anim.TORSO, SLOT_TRIM, [[0.0, 1.02, 0.0, 0.172, 0.116], [0.0, 1.05, 0.0, 0.172, 0.116]], 10)
	if style == "sweater":                           # ribbed hem and crew neck
		b.rings(Anim.TORSO, SLOT_TRIM, [[0.0, 0.93, 0.0, 0.174, 0.117], [0.0, 0.98, 0.0, 0.172, 0.116]], 12)
		b.rings(Anim.TORSO, SLOT_TRIM, [[0.0, 1.47, 0.005, 0.085, 0.07], [0.0, 1.5, 0.008, 0.075, 0.065]], 10)
	if style == "shirt":                             # collar points and button placket
		for k in [-1.0, 1.0]:
			b.oval(Anim.TORSO, SLOT_TOP, 0.04 * k, 1.475, 0.075, 0.04, 0.03, 0.022, 6, 3)
		b.oval(Anim.TORSO, SLOT_SKIN, 0.0, 1.47, 0.085, 0.03, 0.03, 0.02, 4, 3)
		b.oval(Anim.TORSO, SLOT_TRIM, 0.0, 1.2, 0.112, 0.012, 0.25, 0.008, 4, 3)
	if style == "tee":
		b.oval(Anim.TORSO, SLOT_SKIN, 0.0, 1.475, 0.05, 0.05, 0.025, 0.04, 6)     # the neckline


## Under a coat (hem at 0.79 / 0.84) or a skirt the hips and the tops of the thighs are hidden: there they are
## built smaller (or not at all), so no inner layer shows through the outer one when the legs swing or sit
## (tools/people/test_skin.gd checks every top x bottom).
static func _bottom(b: Builder, l: Dictionary) -> void:
	var kind: String = l.bottom
	var leg_slot := SLOT_PANTS if l.get("tights", "no") == "yes" else SLOT_SKIN
	var hip := 1.04 if l.body == "f" else 1.0
	var coat: bool = l.top in Look.COATS
	var skirt := kind == "skirt"
	var hidden_skirt: bool = skirt and l.top == "longcoat"      # the long coat's legs cover it to below the hem
	if not coat and not skirt:
		b.tag = "hips"
		_robe(b, Anim.PELVIS, SLOT_PANTS, [[0.84, 0.147 * hip, 0.10], [0.93, 0.158 * hip, 0.108], [0.965, 0.142, 0.092]])
	elif not skirt:              # under the coat: only the waist above the thighs, well inside it
		b.tag = "hips"
		_robe(b, Anim.PELVIS, SLOT_PANTS, [[0.9, 0.12, 0.085], [0.96, 0.115, 0.08]])
	if skirt and not hidden_skirt:
		b.tag = "skirt"
		if coat:
			_robe(b, BodyWeights.SKIRT, SLOT_PANTS, [[0.62, 0.22, 0.145], [0.76, 0.18, 0.112], [0.88, 0.125, 0.085]], 12, true)
		else:
			_robe(b, BodyWeights.SKIRT, SLOT_PANTS, [[0.62, 0.22, 0.145], [0.80, 0.181, 0.116], [0.965, 0.128, 0.084]], 12, true)
	for s in _sides():
		var x: float = 0.094 * s[4]
		var lb: int = s[2]
		var kb: int = s[3]
		b.tag = "thigh"
		var thigh := [[x, 0.505, 0.0, 0.061, 0.062], [x, 0.62, 0.0, 0.069, 0.073]]
		if skirt:                # hidden above the hem: slimmer, ending inside the hips
			thigh.append_array([[x * 1.12, 0.76, -0.008, 0.062, 0.058], [x * 0.75, 0.88, 0.0, 0.055, 0.06]])
		elif coat:               # visible to the hem, then inside the coat
			thigh.append_array([[x, 0.8, 0.0, 0.086, 0.092], [x * 0.75, 0.88, 0.0, 0.05, 0.055]])
		else:
			thigh.append_array([[x, 0.8, 0.0, 0.086, 0.092], [x, 0.925, 0.0, 0.085, 0.091]])
		b.rings(lb, SLOT_PANTS if kind != "skirt" else leg_slot, thigh, 8)
		b.tag = "shin"
		# Under the long coat the knee's top ring is slimmer: the sprint's deep knee bend swings it out through the coat's legs.
		var kt := 0.7 if l.top == "longcoat" else 1.0
		b.rings(kb, SLOT_PANTS if kind == "trousers" else leg_slot, [[x, 0.115, -0.006, 0.042, 0.043], [x, 0.22, -0.005, 0.047, 0.05],
			[x, 0.37, -0.017, 0.066, 0.072], [x, 0.5, 0.0, 0.062, 0.064], [x, 0.55, 0.0, 0.058 * kt, 0.06 * kt, {kb: 0.55, lb: 0.45}]], 8)
		if kind == "shorts":
			b.tag = "shorts"
			b.rings(lb, SLOT_PANTS, [[x, 0.62, 0.001, 0.074, 0.078], [x, 0.80, 0.0, 0.089, 0.095]] if not coat else
				[[x, 0.62, 0.001, 0.074, 0.078], [x, 0.80, 0.0, 0.089, 0.095], [x * 0.82, 0.88, 0.0, 0.058, 0.062]], 8)
		b.tag = ""


static func _shoes(b: Builder, l: Dictionary) -> void:
	var style: String = l.shoes
	for s in _sides():
		var x: float = 0.094 * s[4]
		var kb: int = s[3]
		b.oval(kb, SLOT_SHOES, x, 0.078, 0.048, 0.059, 0.061, 0.122)
		if style == "loafers": # styles
			b.oval(kb, SLOT_TRIM, x, 0.113, 0.062, 0.053, 0.018, 0.04, 6)
		b.oval(kb, SLOT_SOLE if style not in ["boots","loafers"] else SLOT_DARK, x, 0.03, 0.047, 0.061, 0.022, 0.125, 6)
		if style in ["boots","hightops"]: # styles: loafers have a low leather vamp

			b.oval(kb, SLOT_SHOES, x, 0.125 if style == "hightops" else 0.15, -0.005, 0.05, 0.047 if style == "hightops" else 0.08, 0.052, 6)


const FACES := {"oval": [0.079, 1.0, 0.111], "round": [0.095, 0.95, 0.113], "angular": [0.096, 1.04, 0.108],
	"narrow": [0.071, 1.06, 0.104], "square": [0.1, 1.0, 0.112], "heart": [0.066, 1.02, 0.116]}


static func _hair(b: Builder, l: Dictionary) -> void:
	var hair := Look.hair_shown(l)
	if hair == "bald":
		return
	var thin := hair in ["buzz", "fade"]
	var g := 0.004 if thin else 0.0
	b.rings(Anim.HEAD, SLOT_HAIR, [[0.0, 1.667, -0.011, 0.11 - g, 0.104 - g], [0.0, 1.715, -0.008, 0.115 - g, 0.109 - g],
		[0.0, 1.75, -0.009, 0.099 - g, 0.1 - g], [0.0, 1.77, -0.009, 0.061, 0.065], [0.0, 1.778 - g * 2.0, -0.009, 0.025, 0.03]], 14)
	if hair in ["short", "wavy", "fade"]:
		for i in 5:
			b.oval(Anim.HEAD, SLOT_HAIR, (i - 2) * 0.033, 1.732 + 0.004 * i, 0.052, 0.04, 0.025 if hair == "fade" else 0.041, 0.052, 6, 3)
	if hair in ["curly", "coily", "wavy"]:
		var lumps := [[0, 11, 0.098, 1.69], [1, 9, 0.093, 1.742], [2, 6, 0.059, 1.775]] if b.lod == 0 else []
		if b.lod > 0:      # far: one fuller cap stands in for the curls
			b.rings(Anim.HEAD, SLOT_HAIR, [[0.0, 1.66, -0.012, 0.13, 0.125], [0.0, 1.73, -0.01, 0.135, 0.13], [0.0, 1.79, -0.01, 0.08, 0.08]], 8)
		for ring in lumps:
			for i in int(ring[1]):
				var a: float = (i + 0.4 * ring[0]) * TAU / ring[1]
				var r: float = ring[2]
				b.oval(Anim.HEAD, SLOT_HAIR, r * cos(a), ring[3], -0.012 + r * sin(a), 0.036, 0.034 if hair == "coily" else 0.045, 0.035, 4, 3)
	if hair in ["bob", "long", "pony", "bun"]:
		b.oval(Anim.HEAD, SLOT_HAIR, 0.0, 1.65, -0.069, 0.108, 0.092, 0.055)
		if hair in ["bob", "long"]:
			for k in [-1.0, 1.0]:
				b.oval(Anim.HEAD, SLOT_HAIR, k * 0.092, 1.63 if hair == "bob" else 1.55, -0.027, 0.038, 0.099 if hair == "bob" else 0.18, 0.082)
			if hair == "long":
				b.oval(Anim.HEAD, SLOT_HAIR, 0.0, 1.52, -0.075, 0.1, 0.15, 0.05)
		if hair == "bun":
			b.oval(Anim.HEAD, SLOT_HAIR, 0.0, 1.759, -0.10, 0.072, 0.061, 0.073)
		if hair == "pony":
			b.oval(Anim.HEAD, SLOT_HAIR, 0.0, 1.59, -0.126, 0.049, 0.139, 0.051)
	if hair in ["braids", "locs"]:
		var strands := 11 if b.lod == 0 else 5
		var seg := 4 if b.lod == 0 else 2
		for i in strands:
			var a := PI * (0.91 + 1.18 * i / float(strands - 1))
			var x := 0.105 * cos(a)
			var z := 0.101 * sin(a) - 0.013
			if b.lod == 0:
				for j in seg:
					b.oval(Anim.HEAD, SLOT_HAIR, x + 0.003 * pow(-1, j), 1.67 - 0.036 * j, z, 0.014 if hair == "braids" else 0.02, 0.031, 0.017, 4, 3)
			else:
				b.oval(Anim.HEAD, SLOT_HAIR, x, 1.62, z, 0.02, 0.08, 0.02, 4, 3)


static func _hat(b: Builder, l: Dictionary) -> void:
	var style: String = l.hat
	if style == "hijab":
		# A scarf framing the face: over the crown and back of the head, down both sides past the jaw, and
		# around the neck onto the shoulders and chest (approximate: shape from written styling guides, see
		# research/people-2026-12-03.md).
		b.oval(Anim.HEAD, SLOT_HAT, 0.0, 1.70, -0.022, 0.127, 0.105, 0.122)
		for k in [-1.0, 1.0]:
			b.oval(Anim.HEAD, SLOT_HAT, 0.097 * k, 1.62, -0.03, 0.045, 0.125, 0.09)
		b.rings(Anim.TORSO, SLOT_HAT, [[0.0, 1.38, 0.0, 0.17, 0.125], [0.0, 1.46, -0.005, 0.15, 0.115], [0.0, 1.53, -0.02, 0.1, 0.095],
			[0.0, 1.58, -0.035, 0.085, 0.08, {Anim.HEAD: 1.0}]], 12)
		b.oval(Anim.TORSO, SLOT_HAT, 0.0, 1.36, 0.06, 0.13, 0.08, 0.07)
		return
	if style == "turban":
		# A wrapped turban: layered wraps rising to a point above the forehead, ears covered (approximate:
		# shape from written descriptions of the dastar, see research/people-2026-12-03.md).
		for j in 3:
			b.oval(Anim.HEAD, SLOT_HAT, 0.0, 1.70 + 0.03 * j, -0.012 - 0.004 * j, 0.124 - 0.008 * j, 0.05, 0.122 - 0.006 * j)
		b.oval(Anim.HEAD, SLOT_HAT, 0.0, 1.765, 0.035, 0.085, 0.055, 0.07, 6)
		b.oval(Anim.HEAD, SLOT_HAT, 0.0, 1.66, 0.096, 0.02, 0.02, 0.008, 4, 3)
		return
	b.oval(Anim.HEAD, SLOT_HAT, 0.0, 1.725, -0.012, 0.122, 0.083, 0.119)
	if style == "cap":
		b.oval(Anim.HEAD, SLOT_HAT, 0.0, 1.705, 0.1, 0.115, 0.012, 0.09)
	if style == "beanie":
		b.rings(Anim.HEAD, SLOT_HAT, [[0.0, 1.66, -0.012, 0.124, 0.121], [0.0, 1.70, -0.012, 0.125, 0.122]], 12)    # folded band
		b.oval(Anim.HEAD, SLOT_HAT, 0.0, 1.81, -0.02, 0.06, 0.035, 0.06, 6)


static func _facial_hair(b: Builder, l: Dictionary) -> void:
	var kind: String = l.facialHair
	var f: Array = FACES.get(l.face, FACES.oval)
	var jaw: float = f[0]
	if kind == "beard":
		b.rings(Anim.HEAD, SLOT_HAIR, [[0.0, 1.535, 0.029, 0.053, 0.063], [0.0, 1.553, 0.028, jaw, 0.072], [0.0, 1.578, 0.014, jaw + 0.012, 0.087],
			[0.0, 1.63, 0.0, 0.106, 0.098]], 12)
	if kind == "goatee":
		b.oval(Anim.HEAD, SLOT_HAIR, 0.0, 1.55, 0.075, 0.03, 0.025, 0.02, 6)
	if kind == "stubble":
		b.rings(Anim.HEAD, SLOT_HAIR, [[0.0, 1.545, 0.022, 0.05, 0.066], [0.0, 1.565, 0.018, jaw + 0.002, 0.086], [0.0, 1.6, 0.004, jaw + 0.012, 0.094]], 12)
	if kind in ["beard", "moustache", "goatee", "pencil", "chevron"]:
		var thickness := .0038 if kind == "pencil" else .006
		for k in [-1.0, 1.0]:
			b.oval(Anim.HEAD, SLOT_HAIR, k * .019, 1.602, .099, .024, thickness, .007, 8, 4)


static func _glasses(b: Builder, l: Dictionary) -> void:
	for k in [-1.0, 1.0]:
		if l.glasses == "frames": # styles: open lenses keep the eyes visible
			Fit.hoop(b,Anim.HEAD,SLOT_DARK,Vector3(k*0.047,1.654,0.11),Vector2(0.038,0.022),0.0035)
		else:
			b.oval(Anim.HEAD, SLOT_DARK, k * 0.047, 1.654, 0.106, 0.039, 0.022, 0.006, 8, 3)
		b.oval(Anim.HEAD, SLOT_DARK, k * 0.108, 1.66, 0.05, 0.004, 0.004, 0.055, 4, 3)     # arms to the ears
	b.oval(Anim.HEAD, SLOT_DARK, 0.0, 1.658, 0.105, 0.019, 0.004, 0.004, 4, 3)


static func _backpack(b: Builder, l: Dictionary) -> void:
	var j := (1.12 if l.top == "puffer" else 1.08) if l.top in Look.COATS else 1.0
	b.oval(Anim.TORSO, SLOT_BAG, 0.0, 1.23, -0.134 * j, 0.144, 0.202, 0.088)
	for k in [-1.0, 1.0]:
		b.oval(Anim.TORSO, SLOT_BAG, k * 0.115, 1.32, 0.085 * j, 0.015, 0.132, 0.02, 6)


static func _lanyard(b: Builder) -> void:
	var depth := Fit.chest_depth(b) # styles: account for raised plackets and coat zips
	for k in [-1.0, 1.0]:
		b.oval(Anim.TORSO, SLOT_TRIM, k * 0.033, 1.369, depth, 0.008, 0.087, 0.008, 4, 3)
	# styles: a plain ID card stays present at both mesh levels.
	b.box(Vector3(0, 1.28, -depth-0.008), Vector3(0.054, 0.068, 0.008), SLOT_BADGE, BodyWeights.TORSO)


static func _scarf(b: Builder) -> void:
	b.rings(Anim.TORSO, SLOT_HAT, [[0.0, 1.44, 0.0, 0.125, 0.105], [0.0, 1.49, 0.0, 0.1, 0.09], [0.0, 1.53, 0.005, 0.078, 0.074],
		[0.0, 1.555, 0.01, 0.07, 0.07, {Anim.HEAD: 0.5, Anim.TORSO: 0.5}]], 10)
	b.oval(Anim.TORSO, SLOT_HAT, 0.045, 1.3, 0.125, 0.038, 0.13, 0.016, 6)


# Props, built at the hand of their gesture and carried back to the rest pose.
const PROP_POSE := {"tray": "carry_tray", "phone": "phone", "book": "read", "cup": "drink", "pencil": "sit_write", "fork": "sit_eat",
	"laptop": "sit_type"}


static func _prop(b: Builder, kind: String, prop_id: int, held := PackedFloat32Array()) -> void:
	var qp := held
	if qp.is_empty():
		var pose := PackedFloat32Array()
		pose.resize(Anim.N * 3 + 3)
		Anim.pose(PROP_POSE.get(kind, "idle"), 0.0, 0.0, 0.0, pose)
		qp = Rig.new_pose()
		Rig.from_legacy_euler(pose, qp)
	var mats: Array = Rig.skin_matrices(qp)
	var s: Transform3D = mats[Rig.R_HAND]
	var hand: Vector3 = s * Vector3(0.209, 0.86, -0.01)
	var hand_l: Vector3 = (mats[Rig.L_HAND] as Transform3D) * Vector3(-0.209, 0.86, -0.01)
	# The laptop rests on the desk: carried by the Hips (still while seated), not by a typing hand.
	var bone := Rig.HIPS if kind == "laptop" else Rig.R_HAND
	var inv := (mats[bone] as Transform3D).affine_inverse()
	b.prop = prop_id
	b.xform = inv
	b.weight_bone = bone
	if not held.is_empty() and kind in ["tray", "laptop"]:     # a clip's pose: centred between both hands
		var mid := (hand + hand_l) * 0.5
		if kind == "tray":
			var c := Vector3(mid.x, mid.y + 0.03, mid.z - 0.02)
			b.box(c, Vector3(0.40, 0.024, 0.30), SLOT_TRAY)
			b.box(c + Vector3(0.05, 0.02, 0.0), Vector3(0.2, 0.014, 0.16), SLOT_WHITE)
			b.box(c + Vector3(0.05, 0.04, 0.0), Vector3(0.1, 0.03, 0.08), SLOT_FOOD)
			b.cyl(c + Vector3(-0.12, 0.06, 0.06), 0.034, 0.09, SLOT_WHITE)
		else:
			var lo := minf(hand.y, hand_l.y)
			var c3 := Vector3(mid.x, lo - 0.03, mid.z - 0.04)
			b.box(c3, Vector3(0.33, 0.018, 0.23), SLOT_DARK)
			b.box(c3 + Vector3(0.0, 0.11, -0.12), Vector3(0.33, 0.22, 0.012), SLOT_DARK)
			b.box(c3 + Vector3(0.0, 0.11, -0.112), Vector3(0.3, 0.19, 0.004), SLOT_TRAY)
		b.prop = 0
		b.xform = Transform3D()
		b.weight_bone = -1
		return
	match kind:
		"tray":
			var c := Vector3(0.0, hand.y + 0.03, hand.z - 0.05)
			b.box(c, Vector3(0.40, 0.024, 0.30), SLOT_TRAY)
			b.box(c + Vector3(0.05, 0.02, 0.0), Vector3(0.2, 0.014, 0.16), SLOT_WHITE)
			b.box(c + Vector3(0.05, 0.04, 0.0), Vector3(0.1, 0.03, 0.08), SLOT_FOOD)
			b.cyl(c + Vector3(-0.12, 0.06, 0.06), 0.034, 0.09, SLOT_WHITE)
		"phone":
			# Place the lower right edge against the palm in the texting clip.
			var centre := hand + Vector3(-0.024, 0.079, -0.039)
			b.xform = inv * Transform3D(Basis(Vector3.RIGHT, -0.12), centre)
			b.box(Vector3.ZERO, Vector3(0.077, 0.154, 0.010), SLOT_WHITE)
			b.box(Vector3(0,0,0.005), Vector3(0.069, 0.142, 0.003), SLOT_DARK)
			b.box(Vector3(0,0,-0.005), Vector3(0.069, 0.142, 0.003), SLOT_TRAY)
			b.box(Vector3(0.020,0.050,-0.009), Vector3(0.020,0.028,0.004), SLOT_DARK)
		"book":
			var c2 := Vector3(0.0, hand.y + 0.02, hand.z - 0.02)
			b.box(c2, Vector3(0.205, 0.025, 0.144), SLOT_TRAY)
			b.box(c2 + Vector3(0, 0.016, 0), Vector3(0.199, 0.013, 0.138), SLOT_WHITE)
		"cup":
			b.cyl(hand + Vector3(-0.02, 0.03, 0.0), 0.036, 0.086, SLOT_WHITE)
		"laptop":        # on the desk under both hands (the right forearm carries it; typing keeps the arms still)
			var c3 := Vector3(hand.x - 0.2, hand.y - 0.035, hand.z - 0.06)
			b.box(c3, Vector3(0.33, 0.018, 0.23), SLOT_DARK)
			b.box(c3 + Vector3(0.0, 0.11, -0.12), Vector3(0.33, 0.22, 0.012), SLOT_DARK)
			b.box(c3 + Vector3(0.0, 0.11, -0.112), Vector3(0.3, 0.19, 0.004), SLOT_TRAY)
		"pencil", "fork":
			b.box(hand + Vector3(0, 0, -0.05), Vector3(0.011, 0.011, 0.116), SLOT_FOOD if kind == "pencil" else SLOT_WHITE)
	b.prop = 0
	b.xform = Transform3D()
	b.weight_bone = -1


# ---------------------------------------------------------------------------------------------------------------

class Builder:
	var lod := 0
	var prop := 0
	var xform := Transform3D()
	var weight_bone := -1          # a rig bone: props are rigid in the hand
	var pos := PackedVector3Array()
	var nrm := PackedVector3Array()
	var bi := PackedInt32Array()
	var bw := PackedFloat32Array()
	var region := PackedInt32Array()
	var slot := PackedInt32Array()
	var props := PackedInt32Array()
	var fabric := PackedFloat32Array() # wardrobe2
	var spring := PackedByteArray()
	var modeled := {}
	var idx := PackedInt32Array()
	## Garment layers (for the clipping check, tools/people/test_skin.gd): each rings() call is a part; `tag` names
	## what it is ("thigh", "shin", "hips", "shorts", "skirt", "top", "coat_leg"; "" for details).
	var instanced := false # wardrobe2
	var detail_kind := 0
	var face_shade := PackedByteArray() # wardrobe2
	var face_length := 1.0
	var detail := PackedInt32Array()
	var tag := ""
	var part := PackedInt32Array()
	var ring := PackedInt32Array()        # ring row of each vertex within its part (caps join one row)
	var tags: Array = []

	static func flip(x: float, y: float, z: float) -> Vector3:
		return Vector3(-x, y, -z)

	## w: {region: share} (old eleven-bone indices, see weigh()); props pass {-1: 1} and use weight_bone.
	func _vert(p: Vector3, n: Vector3, w: Dictionary, s: int) -> void:
		pos.append(p)
		nrm.append(n)
		var acc := {}
		if weight_bone >= 0:
			acc[weight_bone] = 1.0
			region.append(-1)
		else:
			region.append(w.keys()[0])
			for reg in w:
				var share: float = w[reg]
				var ww := BodyWeights.weigh(reg, p)
				for bone in ww:
					acc[bone] = acc.get(bone, 0.0) + ww[bone] * share
		BodyWeights.top4(acc, bi, bw)
		slot.append(s)
		props.append(prop)
		detail.append(detail_kind) # wardrobe2

	## Godot's front faces wind clockwise: orient each triangle so its normal agrees with `out`.
	func _tri(a: int, b2: int, c: int, out: Vector3) -> void:
		var fn := (pos[b2] - pos[a]).cross(pos[c] - pos[a])
		if fn.dot(out) > 0.0:
			idx.append_array([a, c, b2])
		else:
			idx.append_array([a, b2, c])

	## Stacked rings (old Part.rings): rows of [x, y, z, rx, rz, (weights)], n points round each, capped.
	func rings(bone: int, s: int, rows: Array, n: int, all_rows := false) -> void:
		if lod > 0:
			n = maxi(4, n / 2)
			if rows.size() > 3 and not all_rows:        # far: every other inner ring
				var kept := [rows[0]]
				for i in range(2, rows.size() - 1, 2):
					kept.append(rows[i])
				kept.append(rows[rows.size() - 1])
				rows = kept
		var base := pos.size()
		while part.size() < base:
			part.append(-1)
		var pid := tags.size()
		tags.append(tag)
		var centres: Array = []
		for r in rows:
			while ring.size() < pos.size():
				ring.append(maxi(0, centres.size() - 1) if ring.size() >= base else -1)
			var c := flip(r[0], r[1], r[2])
			centres.append(c)
			var w: Dictionary = r[5] if r.size() > 5 else {bone: 1.0}
			for j in n:
				var a := j * TAU / n
				var p := flip(r[0] + r[3] * cos(a), r[1], r[2] + r[4] * sin(a))
				_vert(p, (p - c).normalized() if (p - c).length() > 1e-5 else Vector3.UP, w, s)
		while part.size() < pos.size():
			part.append(pid)
		while ring.size() < pos.size():
			ring.append(centres.size() - 1)
		var rn := rows.size()
		for i in rn - 1:
			for j in n:
				var a := base + i * n + j
				var b2 := base + i * n + (j + 1) % n
				var mid: Vector3 = (pos[a] + pos[b2] + pos[a + n] + pos[b2 + n]) * 0.25
				var out: Vector3 = mid - (centres[i] + centres[i + 1]) * 0.5
				_tri(a, a + n, b2 + n, out)
				_tri(a, b2 + n, b2, out)
		var down: Vector3 = centres[0] - centres[1]
		var up: Vector3 = centres[rn - 1] - centres[rn - 2]
		for j in range(1, n - 1):
			_tri(base, base + j, base + j + 1, down)
			var t := base + (rn - 1) * n
			_tri(t, t + j, t + j + 1, up)
		_smooth(base, rows, n, centres)

	## Normals: radial, tilted by how the radius changes between rings, so tapers shade right.
	func _smooth(base: int, rows: Array, n: int, centres: Array) -> void:
		var rn := rows.size()
		for i in rn:
			var i0 := maxi(0, i - 1)
			var i1 := mini(rn - 1, i + 1)
			for j in n:
				var v := base + i * n + j
				var radial := nrm[v]
				var dy: float = (centres[i1] as Vector3).y - (centres[i0] as Vector3).y
				var r0: float = (pos[base + i0 * n + j] - centres[i0]).length()
				var r1: float = (pos[base + i1 * n + j] - centres[i1]).length()
				var slope := -(r1 - r0) / dy if absf(dy) > 1e-5 else 0.0
				var nn := (radial + Vector3.UP * slope).normalized()
				if i == 0 and r0 < 0.02:
					nn = (nn + Vector3.DOWN).normalized()
				if i == rn - 1 and r1 < 0.03:
					nn = (nn + Vector3.UP).normalized()
				nrm[v] = nn

	## An ellipsoid (old Part.oval): rows from bottom tip to top tip.
	func oval(bone: int, s: int, x: float, y: float, z: float, w: float, h: float, d: float, n := 6, rows := 5) -> void:
		if lod > 0:
			if maxf(w, maxf(h, d)) < 0.035:     # far: details under 3.5 cm (eyes, brows, lips, ears) are not drawn
				return
			rows = 3
		var spec := [[-1.0, 0.13], [-0.62, 0.78], [0.0, 1.0], [0.62, 0.78], [1.0, 0.13]] if rows == 5 else [[-1.0, 0.3], [0.0, 1.0], [1.0, 0.3]]
		var r := []
		for t in spec:
			r.append([x, y + h * t[0], z, w * t[1], d * t[1]])
		rings(bone, s, r, n)

	## Props: a box or a cylinder in model space at the gesture pose, carried back by `xform`.
	func box(c: Vector3, size: Vector3, s: int, worn_region := -1) -> void:
		var h := size * 0.5
		for f in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD],
				[Vector3.UP, Vector3.RIGHT, Vector3.FORWARD], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK],
				[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.LEFT, Vector3.UP]]:
			var nv: Vector3 = f[0]
			var u: Vector3 = f[1]
			var v: Vector3 = f[2]
			var base := pos.size()
			for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var p: Vector3 = c + Vector3(nv.x * h.x, nv.y * h.y, nv.z * h.z) + Vector3(u.x * h.x, u.y * h.y, u.z * h.z) * q[0] + Vector3(v.x * h.x, v.y * h.y, v.z * h.z) * q[1]
				_vert(xform * p, (xform.basis * nv).normalized(), {worn_region: 1.0}, s)
			var out := xform.basis * nv
			_tri(base, base + 1, base + 2, out)
			_tri(base, base + 2, base + 3, out)

	func cyl(c: Vector3, r: float, h: float, s: int) -> void:
		var base := pos.size()
		var n := 8
		for k in 2:
			for j in n:
				var a := j * TAU / n
				var p := c + Vector3(r * cos(a), (k - 0.5) * h, r * sin(a))
				_vert(xform * p, (xform.basis * Vector3(cos(a), 0, sin(a))).normalized(), {weight_bone: 1.0}, s)
		for j in n:
			var a := base + j
			var b2 := base + (j + 1) % n
			var out := xform.basis * Vector3(cos(j * TAU / n), 0, sin(j * TAU / n))
			_tri(a, a + n, b2 + n, out)
			_tri(a, b2 + n, b2, out)
		for j in range(1, n - 1):
			_tri(base, base + j, base + j + 1, xform.basis * Vector3.DOWN)
			_tri(base + n, base + n + j, base + n + j + 1, xform.basis * Vector3.UP)

	func result() -> Dictionary:
		while part.size() < pos.size():
			part.append(-1)
		while ring.size() < pos.size():
			ring.append(-1)
		fabric.resize(pos.size()) # wardrobe2
		spring.resize(pos.size())
		return {"fabric":fabric,"spring":spring,"pos": pos, "nrm": nrm, "bi": bi, "bw": bw, "region": region, "slot": slot, "prop": props, "idx": idx,
			"part": part, "ring": ring, "tags": tags, "detail":detail, "face_length":face_length,"face_shade":face_shade}
