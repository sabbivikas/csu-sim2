extends Node3D
## Massed people for crowds, diners, classrooms and distant players: MultiMeshes skinned in the vertex shader
## (shaders/people_crowd.gdshader) from bone matrices baked once at start from the same poses as person.gd
## (anim.gd BAKED: 16 animations x 32 frames). One MultiMesh per body shape and level of detail, so the draw calls
## grow with the number of shapes in view, not the number of people; colours vary per instance for free.
##
##   var crowd = preload("res://scripts/people/crowd_mm.gd").new(); add_child(crowd)
##   var id = crowd.add(CrowdMM.wardrobe_look(seed), Transform3D(Basis(), pos), "walk", 1.4)
##   crowd.set_xform(id, xf); crowd.set_anim(id, "carry_tray"); crowd.set_speed(id, 1.1); crowd.remove(id)
##   crowd.winter = true    # coats, scarves, boots, beanies
##   crowd.indoor = true    # lit like the rooms (one crowd node per indoor space)
## Looks from wardrobe_look() share 24 shapes, so 200 people are at most 48 draw calls (24 near + 24 far) and
## typically far fewer; arbitrary looks (other players) each add a shape.

const Look := preload("res://scripts/people/look.gd")
const Anim := preload("res://scripts/people/anim.gd")
const BodyMesh := preload("res://scripts/people/body_mesh.gd")
const Clips := preload("res://scripts/people/clips.gd")

const FRAMES := 32
const SHAPES := 24
const STRIDE := 16          # floats per instance: 12 transform + 4 custom

var view_distance := 150.0
var lod_distance := 25.0
var shadow_distance := 45.0
var indoor := false:
	set(v):
		indoor = v
		if _mat:
			_mat.set_shader_parameter("indoor", v)
var winter := false:
	set(v):
		if v != winter:
			winter = v
			for id in _people:
				_assign(id)

var _people := {}            # id -> {look, xf, anim, speed, phase, t, shape, row, prop, pal_g, pal_b, pal_a, scale}
var _shapes := {}            # shape key -> {look, near: MultiMeshInstance3D, far: MultiMeshInstance3D, members: Array, buf_n, buf_f}
var _next := 1
var _mat: ShaderMaterial

static var _bone_tex: ImageTexture


func _init() -> void:
	add_to_group("crowd_mm")         # scripts/crowds/bodies.gd: everyone in it is solid near the player
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/people_crowd.gdshader")
	_mat.set_shader_parameter("bones", bone_texture())
	_mat.set_shader_parameter("indoor", indoor)
	var p := func(key: String) -> PackedVector3Array:
		var out := PackedVector3Array()
		for hex in (Look.EYES if key == "eyes" else Look.OPTIONS[key]):
			var c := Look.rgb(hex).srgb_to_linear()
			out.append(Vector3(c.r, c.g, c.b))
		return out
	_mat.set_shader_parameter("skin_pal", p.call("skin"))
	_mat.set_shader_parameter("hair_pal", p.call("hairColor"))
	_mat.set_shader_parameter("top_pal", p.call("topColor"))
	_mat.set_shader_parameter("pants_pal", p.call("pants"))
	_mat.set_shader_parameter("shoe_pal", p.call("shoeColor"))
	_mat.set_shader_parameter("hat_pal", p.call("hatColor"))
	_mat.set_shader_parameter("eye_pal", p.call("eyes"))
	var fixed := PackedVector3Array()
	for c in BodyMesh.palette(Look.defaults()):
		fixed.append(Vector3(c.r, c.g, c.b))
	_mat.set_shader_parameter("fixed_pal", fixed)


static func release() -> void:
	_bone_tex = null
	_clips_baked = false


## The baked bone matrices: one row per (animation, frame), three RGBA float texels (a 3x4 matrix) per bone.
## Procedural poses at first; when the motion-capture clips arrive (clips.gd) the same texture is re-baked from
## them in place, so every crowd material picks them up.
static func bone_texture() -> ImageTexture:
	if _bone_tex:
		return _bone_tex
	_bone_tex = ImageTexture.create_from_image(_bake())
	if Clips.ready():
		_clips_baked = true
	else:
		Clips.on_ready.append(func(): _rebake())
	return _bone_tex


static var _clips_baked := false


static func _rebake() -> void:
	if _bone_tex and not _clips_baked:
		_clips_baked = true
		_bone_tex.update(_bake())


static func _bake() -> Image:
	var rows := Anim.BAKED.size() * FRAMES
	var data := PackedFloat32Array()
	data.resize(Anim.N * 3 * 4 * rows)
	var pose := Clips.new_pose()
	var i := 0
	for a in Anim.BAKED.size():
		for f in FRAMES:
			Clips.baked_pose(a, f, FRAMES, pose)
			var mats: Array = Clips.skin_matrices(pose)
			for b in Anim.N:
				var t: Transform3D = mats[b]
				for r in 3:
					data[i] = t.basis.x[r]
					data[i + 1] = t.basis.y[r]
					data[i + 2] = t.basis.z[r]
					data[i + 3] = t.origin[r]
					i += 4
	return Image.create_from_data(Anim.N * 3, rows, false, Image.FORMAT_RGBAF, data.to_byte_array())


## A random look whose shape is one of SHAPES shared shapes (so a crowd batches well), with free colours.
## Shapes cover every hair style, head covering, top, bottom and shoe (shape i is random_look(7000 + i)).
## Crowd-only fields: pattern (0 plain, 1 stripes, 2 check), wcoat / wcoatColor (the coat worn outdoors in
## winter, "none" for none) and indoorCoat (keeps it on indoors in the cold months). wcoat and indoorCoat go with
## the shape, so dressing for winter keeps the crowd at SHAPES shapes. Shape i's top cycles through the top
## styles; its coat is one of puffer, parka (coat), long coat, or none (i % 6 == 5: a warm top and a scarf), so about 5 in 6 wear a coat in winter.
static func wardrobe_look(seed_value: int) -> Dictionary:
	var l := Look.random_look(seed_value)
	var i: int = (hash(seed_value * 31 + 5) & 0x7fffffff) % SHAPES
	var s := Look.random_look(7000 + i)
	for k in ["body", "bottom", "hat", "shoes", "bag", "glasses", "hair", "face", "facialHair", "lanyard", "scarf", "features"]:
		l[k] = s[k]
	l.top = WARDROBE_TOPS[i % WARDROBE_TOPS.size()]
	l.wcoat = ["puffer", "coat", "longcoat", "puffer", "longcoat", "none"][i % 6]
	l.indoorCoat = (i * 7) % 4 == 1
	var r := RandomNumberGenerator.new()
	r.seed = hash(seed_value) ^ 0x5eed
	var pr := r.randf()
	l.pattern = 2 if l.top == "shirt" and pr < 0.5 else (1 if l.top in ["tee", "sweater"] and pr < 0.2 else 0)
	l.wcoatColor = Look.pick(Look.COAT_W, r.randf())
	return l


const WARDROBE_TOPS := ["hoodie", "tee", "sweater", "jacket", "shirt", "hoodie", "sweater"]
## Look fields kept beside the csu.look ones (Look.clean drops them): crowd-only clothing details.
const EXTRA := ["pattern", "wcoat", "wcoatColor", "indoorCoat"]


static func _clean(look: Dictionary) -> Dictionary:
	var c := Look.clean(look)
	for k in EXTRA:
		if look.has(k):
			c[k] = look[k]
	return c


func add(look: Dictionary, xf: Transform3D, anim := "walk", speed := 0.0) -> int:
	var id := _next
	_next += 1
	var r := RandomNumberGenerator.new()
	r.seed = id * 7919
	_people[id] = {"look": _clean(look), "xf": xf, "anim": anim, "speed": speed, "phase": r.randf() * TAU,
		"t": r.randf() * Anim.LOOP, "shape": "", "scale": Vector3.ONE}
	_assign(id)
	_cache_row(_people[id])
	return id


func remove(id: int) -> void:
	if not _people.has(id):
		return
	var p: Dictionary = _people[id]
	if _shapes.has(p.shape):
		_shapes[p.shape].members.erase(id)
	_people.erase(id)
	_changed = true


func set_xform(id: int, xf: Transform3D) -> void:
	_people[id].xf = xf


func set_anim(id: int, anim: String) -> void:
	var p: Dictionary = _people[id]
	if p.anim != anim:
		p.anim = anim
		_cache_row(p)


func set_speed(id: int, speed: float) -> void:
	var p: Dictionary = _people[id]
	var was: float = p.speed
	p.speed = speed
	if (was > 0.2) != (speed > 0.2) or (was > 4.0) != (speed > 4.0):
		_cache_row(p)


## The baked row, the prop it holds and whether it loops over the stride, worked out when the animation or the
## speed band changes rather than every frame.
func _cache_row(p: Dictionary) -> void:
	var row := _row(p)
	p.row = row
	p.stride = row in [1, 2, 5]
	var g: String = Anim.ANIMS.get(Anim.BAKED[row].trim_suffix("_walk"), ["", ""])[1]
	p.prop = maxi(BodyMesh.PROPS.find(Anim.PROP.get(g, "x")), 0)


func set_look(id: int, look: Dictionary) -> void:
	_people[id].look = _clean(look)
	_assign(id)


func count() -> int:
	return _people.size()


## Draw calls this crowd made last frame (shapes with someone in view, near + far).
var draw_calls := 0
var drawn := 0


var _tick := 0
var _changed := true       # someone joined, left or changed shape: write every entry this frame


func _assign(id: int) -> void:
	_changed = true
	var p: Dictionary = _people[id]
	var l: Dictionary = p.look
	if winter:
		l = Look.winter_dress(l)
	elif indoor and l.get("indoorCoat", false) and Look.cold_month(_month()):
		l = Look.coat_on(l)           # some keep their coat on indoors in the cold months
	var key := Look.shape_key(l)
	if p.shape != key:
		if _shapes.has(p.shape):
			_shapes[p.shape].members.erase(id)
		if not _shapes.has(key):
			_shapes[key] = _new_shape(l)
		_shapes[key].members.append(id)
		p.shape = key
	var o := Look.OPTIONS
	p.pal_g = float(maxi(0, o.skin.find(l.skin)) * 128 + maxi(0, o.hairColor.find(l.hairColor)) * 8 + maxi(0, o.pants.find(l.pants)))
	p.pal_b = float(maxi(0, o.topColor.find(l.topColor)) * 128 + maxi(0, o.shoeColor.find(l.shoeColor)) * 16 + maxi(0, o.hatColor.find(l.hatColor)) * 2)
	# eye colour + 8 * pattern (0 plain, 1 stripes, 2 check, 3 a puffer's quilted bands): the shader reads
	# INSTANCE_CUSTOM.a = prop + 8 * eye + 64 * pattern (prop < 8, eye < 8)
	var pattern := 3 if l.top == "puffer" else (0 if l.top in Look.COATS else int(l.get("pattern", 0)))
	p.eye = int(l.get("eyes", 0)) + 8 * pattern
	var w := 1.0
	var d := 0.99
	match l.body:
		"broad": w = 1.16; d = 1.1
		"f": w = 0.91
		"slim": w = 0.84
	p.scale = Vector3(w, 1.075 if l.height == "tall" else (0.92 if l.height == "short" else 1.0), d)


static var _month_cache := 0
static var _month_at := -1000000


## The game month (Clock), read at most once a minute.
static func _month() -> int:
	var now := Time.get_ticks_msec()
	if now - _month_at > 60000:
		_month_at = now
		_month_cache = int(Clock.local_dict().month)
	return _month_cache


func _new_shape(l: Dictionary) -> Dictionary:
	var s := {"look": l, "members": [], "buf_n": PackedFloat32Array(), "buf_f": PackedFloat32Array()}
	for which in ["near", "far"]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = BodyMesh.crowd_mesh(l, 0 if which == "near" else 1)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if which == "near" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		s[which] = mi
	return s


func _row(p: Dictionary) -> int:
	var a: String = p.anim
	var moving: bool = p.speed > 0.2
	if a in ["walk", "run", "idle"]:
		a = ("run" if p.speed > 4.0 else "walk") if moving else "idle"
	elif a == "carry_tray" and moving:
		a = "carry_tray_walk"
	var row := Anim.BAKED.find(a)
	return row if row >= 0 else 0


func _process(dt: float) -> void:
	Clips.request()
	Clips.ready()                      # polls the background load; re-bakes the bone texture when it lands
	var cam := get_viewport().get_camera_3d()
	var cp := cam.global_position if cam else Vector3.ZERO
	var vd2 := view_distance * view_distance
	var ld2 := lod_distance * lod_distance
	draw_calls = 0
	drawn = 0
	_tick += 1
	var skip_far := _tick % 2 == 1 and not _changed
	_changed = false
	for key in _shapes:
		var s: Dictionary = _shapes[key]
		var members: Array = s.members
		var n := members.size()
		var bn: PackedFloat32Array = s.buf_n
		var bf: PackedFloat32Array = s.buf_f
		s.buf_n = PackedFloat32Array()      # drop the dictionary's reference, so writing does not copy the array
		s.buf_f = PackedFloat32Array()
		if bn.size() != n * STRIDE:
			bn.resize(n * STRIDE)
			bf.resize(n * STRIDE)
		var nn := 0
		var nf := 0
		for id in members:
			var p: Dictionary = _people[id]
			var spd: float = p.speed
			p.phase = fmod(p.phase + spd * dt * Anim.stride_rate(spd), TAU)
			p.t = fmod(p.t + dt, Anim.LOOP)
			var xf: Transform3D = p.xf
			var d2 := xf.origin.distance_squared_to(cp)
			if d2 > vd2:
				continue
			var near := d2 < ld2
			if not near and skip_far:
				continue         # far people are redrawn from last frame's upload: they update at half rate
			var row: int = p.row
			var cyc: float = p.phase / TAU if p.stride else p.t / Anim.LOOP
			var frame := int(cyc * FRAMES) % FRAMES
			var buf := bn if near else bf
			var o := (nn if near else nf) * STRIDE
			var b := xf.basis.scaled_local(p.scale) if p.scale != Vector3.ONE else xf.basis
			buf[o] = b.x.x; buf[o + 1] = b.y.x; buf[o + 2] = b.z.x; buf[o + 3] = xf.origin.x
			buf[o + 4] = b.x.y; buf[o + 5] = b.y.y; buf[o + 6] = b.z.y; buf[o + 7] = xf.origin.y
			buf[o + 8] = b.x.z; buf[o + 9] = b.y.z; buf[o + 10] = b.z.z; buf[o + 11] = xf.origin.z
			buf[o + 12] = float(row * FRAMES + frame)
			buf[o + 13] = p.pal_g
			buf[o + 14] = p.pal_b
			buf[o + 15] = float(p.prop + 8 * int(p.eye))
			if near:
				nn += 1
			else:
				nf += 1
		s.buf_n = bn
		s.buf_f = bf
		_upload(s.near, bn, n, nn)
		if not skip_far:
			_upload(s.far, bf, n, nf)
			s.far_count = nf
		elif s.far.visible:
			draw_calls += 1
		drawn += nn + int(s.get("far_count", 0))


func _upload(mi: MultiMeshInstance3D, buf: PackedFloat32Array, cap: int, count: int) -> void:
	mi.visible = count > 0
	if count == 0:
		return
	draw_calls += 1
	var mm := mi.multimesh
	if mm.instance_count != cap:
		mm.instance_count = cap
	mm.visible_instance_count = count
	RenderingServer.multimesh_set_buffer(mm.get_rid(), buf)
