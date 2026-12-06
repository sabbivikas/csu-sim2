extends Node3D
## Massed people for crowds, diners, classrooms and distant players: MultiMeshes skinned in the vertex shader
## (shaders/people_crowd.gdshader) from bone matrices baked once at start from the same poses as person.gd
## (anim.gd BAKED: 20 animations x 32 frames, then the emote rows EMOTE_SEGS). One MultiMesh per body shape and
## level of detail, so the draw calls grow with the number of shapes in view, not the number of people; colours
## vary per instance for free.
##   crowd.set_emote(id, "dance1")   # dance1-3, wave, yawn, sad, warm_up: plays once over (loops: until stopped
##                                   # or the dur given), then back to its animation; stops when it walks off
## Standing idle crowd people now and then sigh (Sad Idle), stretch (Warming Up) or yawn by themselves (variety).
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
const Rig := preload("res://scripts/people/rig.gd")

const FRAMES := 32
const SHAPES := 24
const STRIDE := 16          # floats per instance: 12 transform + 4 custom
## Emote rows after the BAKED ones: [name, frames, loops]. A row covers the clip's length (Clips.emote_seconds), so
## dances are ~15 frames a second and the slow idles ~10. 488 rows of 33 RGBA float texels = 258 KB of texture
## (the base rows are 338 KB); the shader's row index stays under 2048, exact in the half floats some renderers
## keep INSTANCE_CUSTOM in.
const EMOTE_SEGS := [["dance1", 112, true], ["dance2", 128, true], ["dance3", 32, true], ["wave", 40, false],
	["yawn", 80, false], ["sad", 32, true], ["warm_up", 64, true]]
## What a standing idle crowd person does now and then by itself (seconds it plays: 0 = the clip's length).
const VARIETY := [["sad", 5.6], ["warm_up", 0.0], ["yawn", 0.0], ["sad", 8.4]]
## Standing idle people do VARIETY now and then (every 25-70 s each).
var variety := true

var view_distance := 150.0
var lod_distance := 18.0 # wardrobe2: use the silhouette mesh beyond close outfit-viewing distance.
var shadow_distance := 14.0 # wardrobe2: reserve skinned shadow passes for nearby crowd groups.
# codex/food: street crowds seen through windows may also decimate nearby poses.
# Physics/avoidance always read live _people transforms, independent of these render lists.
const BACKGROUND_INTERVAL := 0.10
var pose_interval := 0.0
var _pose_elapsed := 0.0
var _background_elapsed := 0.0
var _camera_id := 0
var _last_camera := Transform3D.IDENTITY
var indoor := false:
	set(v):
		indoor = v
		if _mat:
			_mat.set_shader_parameter("indoor", v)
var styles_weather := "":
	set(value):
		if styles_weather != value:
			styles_weather = value
			for id in _people:
				_assign(id)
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
var _vrng := RandomNumberGenerator.new()
var _clock := 0.0            # seconds this crowd has run (emote start/end and variety times are on it)

static var _bone_tex: ImageTexture


func _styles_refresh() -> void: # styles: replace both mesh levels after the kit arrives
	for shape in _shapes.values():
		shape.near.multimesh.mesh = BodyMesh.crowd_mesh(shape.look,0)
		shape.far.multimesh.mesh = BodyMesh.crowd_mesh(shape.look,1)


func _init() -> void:
	add_to_group("styles_meshes") # styles
	add_to_group("crowd_mm")         # scripts/crowds/bodies.gd: everyone in it is solid near the player
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/people_crowd.gdshader")
	_mat.set_shader_parameter("styles_fabric",preload("res://scripts/wardrobe/pieces.gd").fabric()) # styles
	_mat.set_shader_parameter("wardrobe2_weave",BodyMesh.Clothing.textile()) # wardrobe2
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
	for c in BodyMesh.palette(Look.defaults()).slice(0,16): # styles: shader has 16 base slots
		fixed.append(Vector3(c.r, c.g, c.b))
	_mat.set_shader_parameter("fixed_pal", fixed)


static func release() -> void:
	_bone_tex = null
	_clips_baked = false


## The baked bone matrices: one row per (animation, frame), three RGBA float texels (a 3x4 matrix) per bone of
## the 22-bone rig (rig.gd): 66 texels a row.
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


## Per EMOTE_SEGS entry: first texture row, seconds covered (set by _bake, so they match the texture), and name -> index.
static var _seg_base := PackedInt32Array()
static var _seg_len := PackedFloat32Array()
static var _seg_index := {}


static func emote_rows() -> int:
	var n := 0
	for s in EMOTE_SEGS:
		n += int(s[1])
	return n


static func _bake() -> Image:
	var rows := Anim.BAKED.size() * FRAMES + emote_rows()
	var data := PackedFloat32Array()
	data.resize(Rig.N * 3 * 4 * rows)
	var pose := Clips.new_pose()
	var i := 0
	for a in Anim.BAKED.size():
		for f in FRAMES:
			Clips.baked_pose(a, f, FRAMES, pose)
			i = _put_row(data, i, pose)
	_seg_base.resize(EMOTE_SEGS.size())
	_seg_len.resize(EMOTE_SEGS.size())
	var row := Anim.BAKED.size() * FRAMES
	for s in EMOTE_SEGS.size():
		var name: String = EMOTE_SEGS[s][0]
		var n: int = EMOTE_SEGS[s][1]
		var L := Clips.emote_seconds(name)
		_seg_base[s] = row
		_seg_len[s] = L
		_seg_index[name] = s
		for f in n:
			# loops: n frames over the length (the last one runs into the first); once: first to last frame
			Clips.emote_frame(name, L * f / (n if EMOTE_SEGS[s][2] else n - 1), pose)
			i = _put_row(data, i, pose)
		row += n
	return Image.create_from_data(Rig.N * 3, rows, false, Image.FORMAT_RGBAF, data.to_byte_array())


static func _put_row(data: PackedFloat32Array, i: int, pose: PackedFloat32Array) -> int:
	var mats: Array = Rig.skin_matrices(pose)
	for b in Rig.N:
		var t: Transform3D = mats[b]
		for r in 3:
			data[i] = t.basis.x[r]
			data[i + 1] = t.basis.y[r]
			data[i + 2] = t.basis.z[r]
			data[i + 3] = t.origin[r]
			i += 4
	return i


## A random look whose shape is one of SHAPES shared shapes (so a crowd batches well), with free colours.
## Shapes cover every hair style, head covering, top, bottom and shoe (shape i is random_look(7000 + i)).
## Crowd-only fields: pattern (0 plain, 1 stripes, 2 check), wcoat / wcoatColor (the coat worn outdoors in
## winter, "none" for none) and indoorCoat (keeps it on indoors in the cold months). wcoat and indoorCoat go with
## the shape, so dressing for winter keeps the crowd at SHAPES shapes. Shape i's top cycles through the top
## styles; its coat is one of puffer, parka (coat), long coat, or none (i % 6 == 5: a warm top and a scarf), so about 5 in 6 wear a coat in winter.
static func wardrobe_look(seed_value: int, place := "") -> Dictionary:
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
	# wardrobe2: repeatable outfit dyes shared by the full rig and both crowd tiers.
	# Alternate coordinated seasonal layers with the full existing palette.
	if seed_value % 2 == 0:
		var colours: Array = CAMPUS_DYES[r.randi_range(0, CAMPUS_DYES.size()-1)]
		l.topColor = colours[0]
		l.pants = colours[1]
		l.wcoatColor = colours[2]
		l.outerColor = colours[2]
	return Look.Styles.campus(l, i, place) # styles


## wardrobe2: persistent residents have individual faces and hair on every client.
## Background visitors retain their shared mesh batches.
static var resident_designs: Dictionary = preload("res://data/npc/appearance.json").data

static func resident_look(resident: Dictionary, place := "") -> Dictionary:
	var look := wardrobe_look(resident.look_seed, place)
	var design: Dictionary = resident_designs[resident.id].look
	look.merge(design, true)
	return look


const CAMPUS_DYES := [
	[0xf2efe7, 0x3b5a80, 0x6b1f2e], # cream, denim, oxblood
	[0x4a6a8f, 0x1c1d21, 0xb08a5e], # slate, charcoal, camel
	[0x6a4c8c, 0x6d88a8, 0x27406b], # violet, pale denim, navy
	[0xe0a3b6, 0x2c3646, 0x70757d], # rose, indigo, grey
	[0xc7673c, 0x3d4f3a, 0xf2efe7], # clay, olive, ecru
	[0x70757d, 0xb9a582, 0x5d6237], # grey, sand, moss
	[0xd7a739, 0x1c1d21, 0x4a6a8f], # ochre, charcoal, washed blue
	[0x1e2024, 0x6b6f76, 0x6a4c8c], # black, stone, plum
]
const WARDROBE_TOPS := ["hoodie", "tee", "sweater", "jacket", "shirt", "hoodie", "sweater"]
## Look fields kept beside the csu.look ones (Look.clean drops them): crowd-only clothing details.
const EXTRA := ["innerTop","innerColor","tights","pattern", "wcoat", "wcoatColor", "indoorCoat"]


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
		"t": r.randf() * Anim.LOOP, "last_pose": _clock, "shape": "", "scale": Vector3.ONE, "em": -1, "brow": 0, "row": 0, "e0": 0.0, "eend": 0.0,
		"vt": _clock + r.randf_range(8.0, 60.0)}
	_assign(id)
	_cache_row(_people[id])
	return id


## Play an emote (EMOTE_SEGS name; "dance" = dance1) from t seconds in, until dur seconds from its start (0: once
## through a one-shot; a loop until stop_emote or walking off). "" stops. Unknown names play the wave, as person.gd.
func set_emote(id: int, e: String, t := 0.0, dur := 0.0) -> void:
	if not _people.has(id):
		return
	var p: Dictionary = _people[id]
	_changed = true
	if e == "":
		p.em = -1
		p.row = p.brow
		return
	if e == "dance":
		e = "dance1"
	if _seg_base.is_empty():
		bone_texture()
	var s: int = _seg_index.get(e, _seg_index["wave"])
	p.em = s
	p.row = -1 - s
	p.e0 = _clock - t                        # start and end on the crowd's clock: nothing written per frame
	p.eend = p.e0 + (dur if dur > 0.0 else (_seg_len[s] if not EMOTE_SEGS[s][2] else 1e9))


func stop_emote(id: int) -> void:
	set_emote(id, "")


## The emote a person is showing ("" none).
func emote(id: int) -> String:
	var s: int = _people[id].em if _people.has(id) else -1
	return EMOTE_SEGS[s][0] if s >= 0 else ""


func remove(id: int) -> void:
	if not _people.has(id):
		return
	var p: Dictionary = _people[id]
	if _shapes.has(p.shape):
		_shapes[p.shape].members.erase(id)
	_people.erase(id)
	_changed = true


## wardrobe2: keep the shared transform for collision and interaction when a close rig draws the resident.
func set_drawn(id: int, drawn: bool) -> void:
	var person: Dictionary = _people[id]
	if person.get("draw_actor", true) != drawn:
		person.draw_actor = drawn
		_changed = true


func set_xform(id: int, xf: Transform3D) -> void:
	var person: Dictionary = _people[id]
	if person.xf != xf:
		person.xf = xf
		_transform_revision += 1
		person.transform_revision = _transform_revision


func set_anim(id: int, anim: String) -> void:
	var p: Dictionary = _people[id]
	if p.anim != anim:
		p.anim = anim
		_cache_row(p)


func set_speed(id: int, speed: float) -> void:
	var p: Dictionary = _people[id]
	var was: float = p.speed
	if was == speed:
		return
	_advance_pose(p)
	p.speed = speed
	if p.em >= 0 and was <= 0.6 and speed > 0.6:
		_changed = true
	if (was > 0.2) != (speed > 0.2) or (was > 4.0) != (speed > 4.0):
		_cache_row(p)


## The baked row, the prop it holds and whether it loops over the stride, worked out when the animation or the
## speed band changes rather than every frame.
func _cache_row(p: Dictionary) -> void:
	var row := _row(p)
	p.brow = row
	if p.em < 0:
		p.row = row                # while emoting, row stays -1 - the emote's index (see _process)
	p.stride = Anim.BAKED[row] in ["walk", "run", "carry_tray_walk", "ride", "skate"]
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


var _last_projection := Projection()
var _last_ranges := Vector3.ZERO
var _visibility_revision := -1
var _transform_revision := 0 # wardrobe2: unique across members and both LOD buffers.
var _near_batches: Array[Dictionary] = [] # wardrobe2: only these batches need a foreground pose upload.
var _changed := true       # someone joined, left or changed shape: write every entry this frame


func _assign(id: int) -> void:
	_changed = true
	var p: Dictionary = _people[id]
	var l: Dictionary = p.look
	if winter:
		l = Look.winter_dress(l)
	elif not indoor and styles_weather != "": # styles
		l = Look.Styles.for_weather(l,styles_weather)
	elif indoor and l.get("indoorCoat", false) and Look.cold_month(_month()):
		l = Look.coat_on(l)           # some keep their coat on indoors in the cold months
	l = Look.outer_layer(l) # styles
	var key := Look.shape_key(l)
	if l.has("dyes2"): # wardrobe2
		key += JSON.stringify(l.dyes2) + str([l.topColor,l.hatColor,l.shoeColor,l.pants,l.hairColor,l.outerColor])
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
	var inner := maxi(0,o.topColor.find(l.get("innerColor",l.topColor))) # styles
	p.pal_b += inner / 8
	p.eye = int(l.get("eyes", 0)) + 8 * pattern + 32 * (inner % 8)
	var w := 1.0
	var d := 0.99
	match l.body:
		"broad": w = 1.16; d = 1.1
		"f": w = 0.91
		"slim": w = 0.84
	_transform_revision += 1
	p.transform_revision = _transform_revision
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
	var s := {"look": l, "members": [], "near_ids": [], "far_ids": [], "buf_n": PackedFloat32Array(), "buf_f": PackedFloat32Array()}
	var dyed := preload("res://scripts/wardrobe2/colour.gd").crowd_material(_mat,l) # wardrobe2
	for which in ["near", "far"]:
		s["buf_" + ("n" if which == "near" else "f") + "_revisions"] = []
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = BodyMesh.crowd_mesh(l, 0 if which == "near" else 1)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = dyed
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


# codex/food: keep idle clocks and stride phase continuous between pose samples.
func _advance_pose(p: Dictionary) -> void:
	var elapsed: float = _clock - p.last_pose
	if elapsed > 0.0:
		var speed: float = p.speed
		if speed != 0.0:
			var rate := 2.2 if p.anim == "ride" else Anim.stride_rate(speed)
			p.phase = fmod(p.phase + speed * elapsed * rate, TAU)
		p.t = fmod(p.t + elapsed, Anim.LOOP)
		p.last_pose = _clock


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_changed = true
		if not is_visible_in_tree():
			draw_calls = 0
			drawn = 0


func _process(dt: float) -> void:
	if not is_visible_in_tree() or (_people.is_empty() and not _changed):
		return
	_clock += dt
	_pose_elapsed += dt
	_background_elapsed += dt
	if not _changed and _pose_elapsed < pose_interval:
		return
	_pose_elapsed = 0.0
	if not _clips_baked:
		Clips.request()
		Clips.ready()
	var cam := get_viewport().get_camera_3d()
	var camera_id := cam.get_instance_id() if cam else 0
	var xf := cam.global_transform if cam else Transform3D.IDENTITY
	# Reclassify both tiers together so a person can never occupy both draws.
	var refresh := _changed or _background_elapsed + 0.000001 >= BACKGROUND_INTERVAL or camera_id != _camera_id
	if not refresh:
		refresh = xf.origin.distance_squared_to(_last_camera.origin) > 4.0 or xf.basis.z.dot(_last_camera.basis.z) < 0.996
	if not refresh: # wardrobe2: distant buffers and their visibility counts are still current.
		for batch in _near_batches:
			_upload_people(batch.near, batch, "buf_n", batch.near_ids)
		return
	var classify := _changed or camera_id != _camera_id or xf != _last_camera or _visibility_revision != _transform_revision
	var projection := cam.get_camera_projection() if cam else Projection()
	var ranges := Vector3(lod_distance, view_distance, shadow_distance)
	classify = classify or projection != _last_projection or ranges != _last_ranges
	_last_projection = projection
	_last_ranges = ranges
	var planes: Array[Plane] = []
	if classify and cam:
		planes = cam.get_frustum()
	_last_camera = xf
	_camera_id = camera_id
	_visibility_revision = _transform_revision
	_background_elapsed = 0.0
	_changed = false
	_near_batches.clear()
	draw_calls = 0
	drawn = 0
	for key in _shapes:
		var s: Dictionary = _shapes[key]
		if classify:
			_classify(s, xf.origin, planes)
		_upload_people(s.far, s, "buf_f", s.far_ids)
		_upload_people(s.near, s, "buf_n", s.near_ids)
		if not s.near_ids.is_empty():
			_near_batches.append(s)
		drawn += s.far_ids.size() + s.near_ids.size()
		draw_calls += int(not s.far_ids.is_empty()) + int(not s.near_ids.is_empty())


func _classify(s: Dictionary, eye: Vector3, planes: Array[Plane]) -> void:
	s.near_ids.clear()
	s.far_ids.clear()
	var closest := INF
	var near_sq := lod_distance * lod_distance
	var max_sq := view_distance * view_distance
	for id in s.members:
		var person: Dictionary = _people[id]
		if not person.get("draw_actor", true):
			continue
		var origin: Vector3 = person.xf.origin
		var distance_sq := origin.distance_squared_to(eye)
		if distance_sq > max_sq:
			continue
		# Keep a margin for the body, movement between samples and shadows near
		# a screen edge. The closest bodies also stay visible on a quick turn.
		if distance_sq > 36.0 and _outside_view(origin + Vector3.UP, planes):
			continue
		if distance_sq < near_sq:
			s.near_ids.append(id)
			closest = minf(closest, distance_sq)
		else:
			s.far_ids.append(id)
	var mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if closest < shadow_distance * shadow_distance else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if s.near.cast_shadow != mode:
		s.near.cast_shadow = mode


func _outside_view(center: Vector3, planes: Array[Plane]) -> bool:
	for plane in planes:
		if plane.distance_to(center) > 5.0:
			return true
	return false


func _texture_row(p: Dictionary) -> int:
	var row: int = p.row
	var em := -1
	if row < 0:
		em = -1 - row
		if _clock >= p.eend or p.speed > 0.6:
			p.em = -1
			row = p.brow
			p.row = row
			em = -1
	elif variety and row == 0 and _clock > p.vt:   # standing idle: now and then something else (VARIETY)
		var v: Array = VARIETY[_vrng.randi() % VARIETY.size()]
		em = _seg_index.get(v[0], -1)
		if em >= 0:
			p.em = em
			p.row = -1 - em
			p.e0 = _clock
			p.eend = _clock + (v[1] if v[1] > 0.0 else _seg_len[em])
		p.vt = _clock + _vrng.randf_range(25.0, 70.0)
	var tex_row: int
	if em >= 0:
		var sn: int = EMOTE_SEGS[em][1]
		var L: float = _seg_len[em]
		var et: float = _clock - p.e0
		var f: int
		if EMOTE_SEGS[em][2]:
			f = int(fposmod(et, L) / L * sn) % sn
		else:
			f = mini(int(et / L * (sn - 1) + 0.5), sn - 1)
		tex_row = _seg_base[em] + f
	else:
		var cyc: float = p.phase / TAU if p.stride else p.t / Anim.LOOP
		tex_row = row * FRAMES + int(cyc * FRAMES) % FRAMES
	return tex_row


func _upload_people(mi: MultiMeshInstance3D, s: Dictionary, key: String, ids: Array) -> void:
	var count := ids.size()
	if count == 0:
		if mi.visible:
			mi.hide()
		return
	var mm := mi.multimesh
	var buf: PackedFloat32Array = s[key]
	var revisions: Array = s[key + "_revisions"]
	s[key] = PackedFloat32Array()
	if mm.instance_count < count:
		mm.instance_count = nearest_po2(count)
		buf.resize(mm.instance_count * STRIDE)
		revisions.resize(mm.instance_count)
	for i in count:
		var person: Dictionary = _people[ids[i]]
		_advance_pose(person)
		var offset := i * STRIDE
		# wardrobe2: a stationary member retains its twelve affine values. A moved
		# actor, a new occupant of this slot, or a changed build has a new revision.
		if revisions[i] != person.transform_revision:
			revisions[i] = person.transform_revision
			var xf: Transform3D = person.xf
			var basis := xf.basis.scaled_local(person.scale)
			buf[offset] = basis.x.x
			buf[offset + 1] = basis.y.x
			buf[offset + 2] = basis.z.x
			buf[offset + 3] = xf.origin.x
			buf[offset + 4] = basis.x.y
			buf[offset + 5] = basis.y.y
			buf[offset + 6] = basis.z.y
			buf[offset + 7] = xf.origin.y
			buf[offset + 8] = basis.x.z
			buf[offset + 9] = basis.y.z
			buf[offset + 10] = basis.z.z
			buf[offset + 11] = xf.origin.z
		buf[offset + 12] = _texture_row(person)
		buf[offset + 13] = person.pal_g
		buf[offset + 14] = person.pal_b
		buf[offset + 15] = float((0 if person.row < 0 else person.prop) + 8 * int(person.eye))
	s[key] = buf
	if mm.visible_instance_count != count:
		mm.visible_instance_count = count
	RenderingServer.multimesh_set_buffer(mm.get_rid(), buf)
	if not mi.visible:
		mi.show()
