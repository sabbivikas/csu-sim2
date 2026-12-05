extends Node
## Lake Erie at run time (downtown stage 3). The water, the quay walls and the cut ground are baked into the
## always-loaded chunk dt_lake (tools/downtown/build_lake.gd); this node does what a baked chunk cannot:
##   - when the chunk arrives: gives main.gd's endless ground plane the baked plane with the lake cut out of it (so
##     the water can lie below the ground), hides the campus build's flat lake (world/setting.scn "LakeErie"), and
##     hands the water shader its shore-distance picture;
##   - winter: sets how far the ice reaches out from the quay (`ice`, 0..1) from the month and the live temperature;
##   - the mirrored skyline: a second camera under the water, looking up, draws only a flat-coloured copy of the
##     distant city (one mesh, about ten thousand triangles) into a small picture that the water shader lays over
##     the lake, broken up by its waves. Off on phones.
## Nothing here runs on the campus side beyond one cheap check a frame.

## How much shore ice a normal winter has by date: [days since 1 December, 0..1]. From NOAA GLERL's mean ice cover
## of Lake Erie, 1973 to 2025 (research/downtown-2026-12-05-lake.md), as a share of its mid-February peak: under 2 %
## before 12 December, 15 % on 26 December, 37 % on 8 January, 60 % on 19 January, the peak on 15 February, 37 % on
## 21 March; the median last day of ice is 24 March. A real winter differs (2026-27: none by 4 December), so the
## live temperature thins it in a thaw.
const ICE_SEASON := [[0, 0.0], [11, 0.0], [25, 0.15], [38, 0.37], [49, 0.60], [76, 1.0], [96, 0.75], [110, 0.37], [114, 0.12], [125, 0.0]]

var main: Node
var chunk: Node3D
var water_mat: ShaderMaterial
var foam_mat: ShaderMaterial
var ice := -1.0                  # what the shaders were last given
var ice_force := -1.0            # --ice=0..1 (screenshots and tests)
var _tick := 0.0
var _sv: SubViewport
var _cam: Camera3D
var _city: MeshInstance3D
var _water_y := -1.2
var _no_mirror := false

const MIRROR_LAYER := 1 << 9         # render layer 10: nothing else in the game uses layers


func setup(m: Node) -> void:
	main = m
	var a: Dictionary = main.get("_args") if main.get("_args") is Dictionary else {}
	if a.has("ice"):
		ice_force = clampf(float(String(a.ice)), 0.0, 1.0)
	_no_mirror = a.has("nomirror") or a.has("phone") or main.call("_is_phone")


func _process(dt: float) -> void:
	if chunk == null:
		var n: Node = main.streamer.get_node_or_null("dt_lake")
		if n == null:
			return
		_adopt(n)
	_mirror()
	_harbour_lights()
	_tick -= dt
	if _tick <= 0.0:
		_tick = 2.0
		_set_ice()


func _adopt(n: Node3D) -> void:
	chunk = n
	var land: MeshInstance3D = n.get_node_or_null("Land")
	if land and main.ground is MeshInstance3D:
		main.ground.mesh = land.mesh
	for s in main.get_children():
		if s.name == "Setting":
			var old := s.get_node_or_null("LakeErie")
			if old:
				old.visible = false
	var water: MeshInstance3D = n.get_node_or_null("Water")
	if water:
		water_mat = water.material_override
	var foam: MeshInstance3D = n.get_node_or_null("Foam")
	if foam:
		foam_mat = foam.material_override
	_water_y = n.get_meta("water_y", _water_y)
	if water_mat and n.has_meta("shore"):
		var img := Image.new()
		if img.load_png_from_buffer(n.get_meta("shore")) == OK:
			water_mat.set_shader_parameter("shore", ImageTexture.create_from_image(img))
			water_mat.set_shader_parameter("shore_box", n.get_meta("shore_box"))


## Shore ice: only in the weeks Lake Erie's edge normally freezes, and less of it in a thaw (the live temperature).
## With no live weather the date alone decides.
func _set_ice() -> void:
	var v := ice_force
	if v < 0.0:
		var d: Dictionary = Clock.local_dict()
		var day := -1.0
		if d.month == 12:
			day = d.day - 1.0
		elif d.month <= 4:
			day = [31.0, 62.0, 90.0, 121.0][d.month - 1] + d.day - 1.0
		v = 0.0
		for i in ICE_SEASON.size() - 1:
			if day >= ICE_SEASON[i][0] and day <= ICE_SEASON[i + 1][0]:
				v = lerpf(ICE_SEASON[i][1], ICE_SEASON[i + 1][1], (day - ICE_SEASON[i][0]) / float(ICE_SEASON[i + 1][0] - ICE_SEASON[i][0]))
		var w = main.features.get("weather")
		var t = w.current.get("temp_f") if (w != null and w.get("current") is Dictionary) else null
		if v > 0.0 and (t is float or t is int):
			v *= 1.0 - smoothstep(27.0, 41.0, float(t))
	if is_equal_approx(v, ice):
		return
	ice = v
	if water_mat:
		water_mat.set_shader_parameter("ice", ice)
	if foam_mat:
		foam_mat.set_shader_parameter("ice", ice)


## The mirror: set up once the distant city has arrived, then kept in step with whichever camera is drawing.
func _mirror() -> void:
	if water_mat == null or _no_mirror:
		return
	if _sv == null:
		var far: Node = main.streamer.get_node_or_null("dt_far_city")
		var src: MeshInstance3D = far.get_node_or_null("Buildings") if far else null
		if src == null:
			return
		_city = MeshInstance3D.new()
		_city.name = "MirrorCity"
		_city.mesh = src.mesh
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/downtown/lake_mirror.gdshader")
		m.set_shader_parameter("water_y", _water_y)
		_city.material_override = m
		_city.layers = MIRROR_LAYER
		_city.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_city.custom_aabb = src.mesh.get_aabb()
		chunk.add_child(_city)
		_sv = SubViewport.new()
		_sv.transparent_bg = true
		_sv.msaa_3d = Viewport.MSAA_DISABLED
		_sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(_sv)
		_cam = Camera3D.new()
		_cam.cull_mask = MIRROR_LAYER
		var env := Environment.new()             # nothing behind the city: the water shader draws the sky itself
		env.background_mode = Environment.BG_CLEAR_COLOR
		_cam.environment = env
		_sv.add_child(_cam)
		_cam.current = true
		water_mat.set_shader_parameter("mirror", _sv.get_texture())
	var c := get_viewport().get_camera_3d()
	var on := c != null and chunk.is_visible_in_tree()
	if on:
		var p := c.global_position
		var f := -c.global_basis.z
		on = p.y > _water_y + 0.05 and absf(f.y) < 0.985
		if on:
			var size := Vector2i((Vector2(get_viewport().size) / 2.5).round())
			if _sv.size != size:
				_sv.size = size
			_cam.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, -f.y, f.z), Vector3.UP), Vector3(p.x, 2.0 * _water_y - p.y, p.z))
			_cam.fov = c.fov
			_cam.near = 1.0
			_cam.far = 9000.0
	_sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	water_mat.set_shader_parameter("mirror_on", 1.0 if on else 0.0)


## The harbour entrance lights flash at night as the real ones do (Light List: the main entrance light flashes red
## every 6 s; the east pierhead light is green, 3 s on and 3 s off).
func _harbour_lights() -> void:
	var dark: bool = main.sky != null and main.sky.night > 0.35
	var t := fmod(Clock.unix(), 6.0)
	var w: Node3D = chunk.get_node_or_null("LightWest")
	if w:
		w.visible = dark and t < 0.8
	var e: Node3D = chunk.get_node_or_null("LightEast")
	if e:
		e.visible = dark and t >= 3.0
