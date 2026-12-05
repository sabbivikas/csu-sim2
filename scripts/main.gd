extends Node3D
## Outdoor campus: ground, sky (real Cleveland time), streamed chunks, the player, HUD.
##
## Command line (desktop) after `--`:
##   --bench [--bench-seconds=10] [--shot=shots/x.png]   frame times, then a screenshot, then quit
##   --cam=x,y,z,tx,ty,tz      fixed camera at (x,y,z) looking at (tx,ty,tz), world metres (for screenshots)
##   --at=x,z                  start the player here instead of the spawn
##   --time=YYYY-MM-DDTHH:MM   Cleveland local time (see Clock)
##   --yaw=RAD                 start facing this way (benches);  --framelog  one FRAMES line a second
## Web: the same as URL parameters: ?time=..&report&noshadow&cam=..&at=..&phone&labels
##   --inside / ?inside        show the interiors (step 3) with a fixed --cam; --enter=BH  go in through in_BH's door
##   --phone / ?phone          phone detail on a desktop (to test it); --labels / ?labels  tint buildings by label

const CREDITS := "Created by Vikas Sabbi  ·  Map data © OpenStreetMap contributors  ·  Weather: Open-Meteo  ·  Character bases by Quaternius and MakeHuman (CC0)" # wardrobe2

var sky: Node3D
var ground: Node3D
var streamer: Node3D
var player: CharacterBody3D
var hud_stats: Label
var interiors: Node
var features := {}        # name -> Node: every scripts/features/<name>.gd, set up by _load_features()
var _hud_layer: CanvasLayer
var _hud_scale := 1.0
var hud_place: Label
var hud_time: Label
var loading: Label
var _frames: PackedFloat32Array = []
var _first_frame_ms := -1.0
var _playable_ms := -1.0
var _load_max_ms := 0.0
var _load_long := 0
var _spawn_ids: Array = []
var _last_us := 0
var _fixed_cam: Camera3D
var _args := {}
const MobileQuality := preload("res://scripts/life/mobile_quality.gd") # downtown-life
var _stats_visible := true
var _names: Array = []
var _name_position := Vector2.INF
var _name_at_position := ""


func _ready() -> void:
	print("ready start %d ms" % Time.get_ticks_msec())
	_args = _parse_args()
	_touch_web = int(MobileQuality.touch_browser()) # downtown-life: detect desktop-mode iPad before setting up the renderer.
	# polish: use CSS points on mobile. A square base follows the short side
	# in either orientation, keeping the same control scale after rotation.
	if _is_phone():
		var pixels := DisplayServer.window_get_size()
		var short_side := mini(pixels.x, pixels.y)
		if OS.has_feature("web"):
			short_side = maxi(320, int(JavaScriptBridge.eval("Math.min(innerWidth, innerHeight)", true)))
		get_window().content_scale_size = Vector2i(short_side, short_side)
	Prof.on = _args.has("prof")
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), not _is_phone() or Prof.on) # downtown-life: avoid synchronous GPU timer readback in mobile play.
	Clock.init_from_args(OS.get_cmdline_user_args())
	if _args.has("time") and String(_args.time).contains(":"):   # preset names (morning, night...) go to weather
		Clock.set_local(_args.time)

	# Phones (or ?phone) get the old game's phone detail: shaders read look_phone (flora: nearer tree detail, less grass).
	RenderingServer.global_shader_parameter_set("look_phone", 1.0 if (_is_phone() or _args.has("phone")) else 0.0)
	# ?labels: tint buildings by reference label (verified / approximate / no reference); see DESIGN.md.
	RenderingServer.global_shader_parameter_set("look_labels", 1.0 if _args.has("labels") else 0.0)
	sky = preload("res://scripts/world/sky.gd").new()
	add_child(sky)
	sky.setup(_shadows_ok(), _is_phone() or _args.has("phone"))
	if _args.has("shadow"):    # A/B: --shadow=SPLITS,MAX_DISTANCE (step 3 performance work)
		var sp := String(_args.shadow).split(",")
		sky.sun.directional_shadow_mode = {"1": DirectionalLight3D.SHADOW_ORTHOGONAL, "2": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS}.get(sp[0], DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS)
		if sp.size() > 1:
			sky.sun.directional_shadow_max_distance = float(sp[1])
		if sp.size() > 2:      # atlas size
			RenderingServer.directional_shadow_atlas_set_size(int(sp[2]), true)
		if sp.size() > 3:      # soft filter quality 0 hard .. 5 ultra
			RenderingServer.directional_soft_shadow_filter_set_quality(int(sp[3]))
		if sp.size() > 4:
			sky.sun.directional_shadow_blend_splits = sp[4] == "1"
	if _args.has("extra"):     # try out one outdoor module (tools/outdoor/try.gd) in the real world
		add_child(load(String(_args.extra)).instantiate())
	if _args.has("snow"):     # snow lying, as in the three.js game's parity shot
		sky.set_weather({"snow_cover": float(_args.snow), "snowfall": 0.0, "overcast": 0.5, "cover": 0.85})
	_build_ground()
	add_child(load("res://world/setting.scn").instantiate())
	print("sky+setting %d ms" % Time.get_ticks_msec())

	streamer = preload("res://scripts/world/streamer.gd").new()
	if _is_phone() or _args.has("phone"): # downtown-life: switch sooner to the baked distant stadium shells.
		streamer.load_radius = MobileQuality.STREAM_METRES
		streamer.landmark_bonus = MobileQuality.LANDMARK_BONUS
		streamer.interior_radius = MobileQuality.INTERIOR_METRES
	streamer.timing = _args.has("timing")
	streamer.phone = _is_phone() or _args.has("phone")
	if _args.has("noproxy"):    # A/B: no merged sun-shadow casters (scripts/world/shadow_proxy.gd)
		streamer.shadow_proxies = false
	if _args.has("nolabelfix"):  # A/B: signs keep the opaque prepass (first-sight stalls on the desktop)
		streamer.label_fix = false
	if _args.has("hide"):
		streamer.hide_prefixes = String(_args.hide).split(",")
	if _args.has("skip"):
		streamer.skip_kinds = String(_args.skip).split(",")
	add_child(streamer)
	print("streamer %d ms" % Time.get_ticks_msec())

	player = preload("res://scripts/player.gd").new()
	var sp: Array = streamer.manifest.spawn
	var start := Geo.to_world(sp[0], sp[1], Geo.Unit.M)
	if _args.has("at"):
		var a: PackedFloat64Array = _args.at
		start = Geo.to_world(a[0], a[1], Geo.Unit.M)
	player.position = start + Vector3(0, 0.1, 0)
	player.yaw = PI      # face north, towards the Student Center
	if _args.has("yaw"):     # benches: face another way at the start (radians; 0 = south)
		player.yaw = float(_args.yaw)
	if _args.has("inside-at"):     # tests and benches: start indoors at world x,y,z (and yaw), e.g. Berkman floor 3
		var ia: PackedFloat64Array = _args["inside-at"]
		start = Vector3(ia[0], ia[1], ia[2])
		player.position = start + Vector3(0, 0.1, 0)
		player.yaw = ia[3] if ia.size() > 3 else 0.0
	add_child(player)
	streamer.target = player
	_spawn_ids = streamer.ids_near(start, minf(150.0, streamer.load_radius)) # downtown-life: wait only for planned tiles.

	if _args.has("cam") and _args.cam.size() < 6:
		push_warning("--cam needs x,y,z,tx,ty,tz: ignored")
		_args.erase("cam")
	if _args.has("cam"):
		var c: PackedFloat64Array = _args.cam
		_fixed_cam = Camera3D.new()
		_fixed_cam.far = 16000.0
		_fixed_cam.near = 0.25
		_fixed_cam.fov = float(_args.get("fov", "55"))     # 55: the three.js game's camera, for parity shots
		add_child(_fixed_cam)
		_fixed_cam.look_at_from_position(Vector3(c[0], c[1], c[2]), Vector3(c[3], c[4], c[5]))
		_fixed_cam.current = true
		streamer.target = _fixed_cam
		# Wait for what is near the look-at point, but only chunks the streamer will load around the camera.
		var planned: Array = streamer.ids_near(Vector3(c[0], 0, c[2]), streamer.load_radius)
		_spawn_ids = streamer.ids_near(Vector3(c[3], 0, c[5]), 400.0).filter(func(id): return id in planned)

	_prepare_names(streamer.manifest.names)
	_build_hud()
	interiors = preload("res://scripts/world/interiors.gd").new()
	add_child(interiors)
	interiors.setup(streamer, player, _hud_layer, _hud_scale)
	interiors.ground = ground
	interiors.sun = sky.sun
	if _args.has("inside"):    # screenshots inside with --cam: show the interiors and wait for those near the camera
		interiors.show_all = true
		var cp: Vector3 = (_fixed_cam.global_position if _fixed_cam else player.position)
		for c in streamer.manifest.chunks:
			if c.kind == "interior" and Vector2(c.cx - cp.x, c.cz - cp.z).length() - c.r < streamer.interior_radius:
				_spawn_ids.append(c.id)
	interiors.labels = _args.has("labels")
	_load_features()
	if OS.has_feature("web") and _args.has("polish-qa") and _args.get("server") == "off": # polish
		add_child(preload("res://scripts/polish/mobile_probe.gd").new())
	if _args.has("census"):
		var cz = load("res://tools/perf/census.gd").new()
		cz.main = self
		add_child(cz)
	if _args.has("tour"):      # scripted walk for tests and screenshots (tools/test/tour.gd)
		var tour = load(String(_args.get("tour-script", "res://tools/test/tour.gd"))).new()
		tour.main = self
		tour.which = String(_args.tour)
		tour.out_dir = String(_args.get("tour-out", "shots/tour"))
		add_child(tour)
		_spawn_ids.append("in_BH")
	if _args.has("inside-at"):     # wait for every interior whose circle holds the start, not only Berkman's
		var ia: PackedFloat64Array = _args["inside-at"]
		for c in streamer.manifest.chunks:
			if c.kind == "interior" and Vector2(c.cx - ia[0], c.cz - ia[2]).length() < c.r and not c.id in _spawn_ids:
				_spawn_ids.append(c.id)
	streamer.must = _spawn_ids


## Feature modules (parity steps 4-11): each res://scripts/features/<name>.gd extends Node and has
## setup(main: Node). They are added in name order, after the streamer, player, HUD and interiors exist; one can
## reach another through main.features["<name>"]. ?nofeature=a,b skips some (A/B and debugging).
func _load_features() -> void:
	var skip := String(_args.get("nofeature", "")).split(",", false)
	var names := []
	for f in ResourceLoader.list_directory("res://scripts/features/"):
		if f.ends_with(".gd"):
			names.append(f.get_basename())
	names.sort()
	for n in names:
		if n in skip:
			continue
		var scr = load("res://scripts/features/%s.gd" % n)
		if scr == null or not scr.can_instantiate():   # one broken module must not stop the others
			push_error("feature %s failed to load; skipped" % n)
			continue
		var node: Node = scr.new()
		node.name = "feature_" + n
		features[n] = node
		add_child(node)
	for n in features:
		if features[n].has_method("setup"):
			features[n].setup(self)
	if features.has("ui"):      # the place banner and the time button replace these (hud_place.text still feeds the banner)
		hud_place.visible = false
		hud_time.visible = false
	if features.has("settings") and not (_args.has("bench") or _args.has("tour")):
		_stats_visible = false     # Settings > Show FPS has its own readout; F1 still toggles
		hud_stats.visible = false


func _parse_args() -> Dictionary:
	var out := {}
	var kv := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var k := a.substr(2).get_slice("=", 0)
			kv[k] = a.get_slice("=", 1) if a.contains("=") else ""
	if OS.has_feature("web"):
		var q: String = str(JavaScriptBridge.eval("location.search", true))
		for part in q.trim_prefix("?").split("&", false):
			kv[part.get_slice("=", 0)] = part.get_slice("=", 1).uri_decode() if part.contains("=") else ""
	for k in kv:
		if k in ["cam", "at", "inside-at"]:
			var nums := PackedFloat64Array()
			for s in String(kv[k]).split(","):
				nums.append(s.to_float())
			out[k] = nums
		else:
			out[k] = kv[k]
	return out


func _is_web_webkit() -> bool:
	if not OS.has_feature("web"):
		return false
	var ua := str(JavaScriptBridge.eval("navigator.userAgent", true))
	return ua.contains("AppleWebKit") and not ua.contains("Chrome") and not ua.contains("Chromium")


var _touch_web := -1

func _is_phone() -> bool:
	# polish + downtown-life: iPad Safari can request the desktop site and identify as a Mac.
	if OS.has_feature("web") and _touch_web == -1:
		_touch_web = int(MobileQuality.touch_browser())
	return _args.has("touch") or _args.has("phone") or _touch_web == 1 or OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.has_feature("mobile")


## Dynamic sun shadows: off in Safari/WebKit, where Godot 4.7.2's Compatibility renderer draws the whole
## shadow-map area dark (step 1 finding, DESIGN.md). Off with ?noshadow too.
func _shadows_ok() -> bool:
	return not (_is_phone() or _args.has("phone") or _args.has("noshadow") or _is_web_webkit()) # downtown-life


func _build_ground() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ground.gdshader")
	mat.set_shader_parameter("layer", 0.0)
	var gl := Palette.GROUND.srgb_to_linear()
	mat.set_shader_parameter("albedo", Vector4(gl.r, gl.g, gl.b, 1.0))
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30000, 30000)
	pm.subdivide_width = 59       # 500 m cells: depth interpolation across one 30 km triangle is too coarse
	pm.subdivide_depth = 59
	g.mesh = pm
	g.position.y = -0.4           # a real gap below the street layers, so the plane never covers them
	g.material_override = mat
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	ground = g
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	body.add_child(cs)
	# The ground is baked per tile now (tools/bake_collision.gd: basements need holes in it); this endless plane only
	# stops a fall far below everything, under the player's safety net (scripts/player.gd).
	body.position.y = -60.0
	add_child(body)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	_hud_layer = layer
	layer.visible = not _args.has("nohud")     # parity screenshots: picture only, like the old game's
	add_child(layer)
	# The canvas is stretched from a 1280x720 base, so on a portrait phone (402 pt wide) one canvas pixel is
	# about a third of a point: scale the text up to stay readable.
	var vp := get_viewport().get_visible_rect().size
	var portrait := vp.y > vp.x
	var scale := 2.6 if portrait and not _is_phone() else 1.0 # polish
	_hud_scale = scale
	hud_stats = _label(layer, 12, Vector2(12, 8), 14 * scale)
	hud_place = _label(layer, 0, Vector2(12, 8), 18 * scale)
	hud_place.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hud_place.position.y = 40 * scale
	hud_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_time = _label(layer, 0, Vector2.ZERO, 15 * scale)
	hud_time.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	hud_time.size.x = 248 * scale
	hud_time.position = Vector2(vp.x - hud_time.size.x - 12, 8)
	hud_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var credits := _label(layer, 0, Vector2.ZERO, 12 * scale)
	credits.text = CREDITS
	credits.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credits.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	credits.offset_left = 12
	credits.offset_top = -40 * scale if portrait else -28.0
	if _args.has("labels"):    # legend for the ?labels debug view (tints in shaders/look_common.gdshaderinc)
		var legend := RichTextLabel.new()
		legend.bbcode_enabled = true
		legend.fit_content = true
		legend.scroll_active = false
		legend.add_theme_font_size_override("normal_font_size", int(15 * scale))
		legend.text = "Buildings by reference:  [color=#2e9e4f]■ verified[/color]   [color=#e0a626]■ approximate[/color]   [color=#c24038]■ no reference[/color]"
		legend.position = Vector2(12, 34 * scale)
		legend.size = Vector2(760 * scale, 30 * scale)
		layer.add_child(legend)
	loading = _label(layer, 0, Vector2.ZERO, 20 * scale)
	loading.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	loading.text = "Loading campus…"


func _label(layer: CanvasLayer, _pad: int, pos: Vector2, size: float) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", int(size))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 4)
	layer.add_child(l)
	return l


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode == KEY_F1:
		_stats_visible = not _stats_visible
		hud_stats.visible = _stats_visible


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		RenderingServer.global_shader_parameter_set("look_focus", cam.global_position)
	if _first_frame_ms < 0:
		_first_frame_ms = Time.get_ticks_msec()
		_js("window.csuFirstFrameAt = performance.now();")
	if _playable_ms < 0 and (streamer.is_ready(_spawn_ids) or (_args.has("bench") and Time.get_ticks_msec() > 20000)):
		_playable_ms = Time.get_ticks_msec()
		_frames.clear()        # the HUD's avg and p95 cover play, not the loading screen
		streamer.starting = false
		var ui = features.get("ui")
		player.frozen = ui != null and ui.has_method("on_title") and ui.on_title()
		if _args.has("inside-at"):
			interiors.set_inside(true)
		loading.visible = false
		print("playable at %d ms after engine start (%d chunks)" % [_playable_ms, streamer.loaded.size()])
		_js("window.csuPlayableAt = performance.now();")
		if _args.has("report"):
			_js("fetch('/__report?playable_ms=' + Math.round(performance.now()) + '&ua=' + encodeURIComponent(navigator.userAgent));")
		if _args.has("bench"):
			_bench()
	var now_us := Time.get_ticks_usec()
	# Frame time by the clock: delta is smoothed (snapped to the display's refresh) and capped near 150 ms.
	_frames.append((now_us - _last_us) / 1000.0 if _last_us > 0 else delta * 1000.0)
	if _playable_ms < 0 and _first_frame_ms >= 0 and _last_us > 0:    # long frames while loading, measured by the
		var gap := (now_us - _last_us) / 1000.0                            # clock: delta is capped near 150 ms
		_load_max_ms = maxf(_load_max_ms, gap)
		if gap > 250.0:
			_load_long += 1
	_last_us = now_us
	if _args.has("framelog"):
		_framelog(now_us)
	if _frames.size() > 600:
		_frames = _frames.slice(_frames.size() - 600)
	if Engine.get_process_frames() % 20 == 0:
		var t := Time.get_ticks_usec()
		_update_hud()
		Prof.add("hud", Time.get_ticks_usec() - t)
	if Prof.on and Engine.get_process_frames() % 300 == 0:
		var line: String = "PROF " + Prof.report(300)
		print(line)
		_js("window.csuProf = %s;" % JSON.stringify(line))


func _update_hud() -> void:
	var s := stats()
	hud_stats.text = "%d fps · %.1f ms avg · %.1f ms p95 · %d chunks" % [s.fps, s.avg_ms, s.p95_ms, s.chunks]
	hud_time.text = features.weather.hud_text() if features.has("weather") and features.weather.has_method("hud_text") else Clock.local_string()
	hud_place.text = _nearest_name()
	if OS.has_feature("web"):
		if features.has("net") and features.net.has_method("stats"):
			s["net"] = features.net.stats()      # overnight: the two-browser relay test reads peers from here
		_js("window.csuStats = %s;" % JSON.stringify(s))
		if _playable_ms < 0:      # what play is still waiting for, and in what state (stalled-start diagnosis)
			var wait := {}
			for id in _spawn_ids:
				if not streamer.loaded.has(id):
					wait[id] = streamer._pending.get(id, "queued" if streamer._queue.any(func(c): return c.id == id) else "not planned")
			_js("window.csuWaiting = %s;" % JSON.stringify(wait))
		if _args.has("report") and Engine.get_process_frames() % 600 == 0:
			_js("fetch('/__report?stats=' + encodeURIComponent(JSON.stringify(window.csuStats)));")


func _prepare_names(names: Array) -> void:
	_names.clear()
	_name_position = Vector2.INF
	for n in names:
		var polygon := PackedVector2Array()
		for point in n.ring:
			polygon.append(Vector2(point[0], point[1]))
		_names.append({"center": Vector2(n.x, n.z), "polygon": polygon, "name": n.n})


## Name of the named building whose wall is within 12 m of the player (OSM name), else "".
func _nearest_name() -> String:
	if _fixed_cam:
		return ""
	var p := Vector2(player.global_position.x, player.global_position.z)
	if p == _name_position:
		return _name_at_position
	var best := ""
	var best_d := 12.0
	for n in _names:
		if n.center.distance_squared_to(p) > 300.0 * 300.0:
			continue
		var poly: PackedVector2Array = n.polygon
		var d := 0.0 if Geometry2D.is_point_in_polygon(p, poly) else INF
		for i in poly.size():
			var c := Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])
			d = minf(d, c.distance_to(p))
		if d < best_d:
			best_d = d
			best = n.name
	_name_position = p
	_name_at_position = best
	return best


func stats() -> Dictionary:
	var sorted := _frames.duplicate()
	sorted.sort()
	var avg := 0.0
	for f in _frames:
		avg += f
	avg /= maxf(1, _frames.size())
	var vp := get_viewport().get_viewport_rid()
	return {
		"fps": Engine.get_frames_per_second(),
		"avg_ms": avg,
		"p95_ms": sorted[int(sorted.size() * 0.95)] if sorted.size() > 0 else 0.0,
		"first_frame_ms": _first_frame_ms,
		"playable_ms": _playable_ms,
		"load_max_frame_ms": _load_max_ms,
		"load_frames_over_250ms": _load_long,
		"chunks": streamer.loaded.size(),
		"fetched_bytes": streamer.bytes_fetched,
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"objects": Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		"render_cpu_ms": RenderingServer.viewport_get_measured_render_time_cpu(vp),
		"render_gpu_ms": RenderingServer.viewport_get_measured_render_time_gpu(vp),
		"process_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		"physics_ms": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		"renderer": RenderingServer.get_current_rendering_method(),
		"shadows": _shadows_ok(),
		"load_log": streamer.load_log,
		"shadow_proxy_ms": snappedf(streamer.proxy_ms, 0.1),
	}


## --framelog: one FRAMES line a second (frames, avg/max ms by the clock, draws, process/physics ms, chunks), to
## tell steady state from load hitches in tours and benches.
var _fl_t0 := 0
var _fl_last := 0
var _fl_n := 0
var _fl_max := 0.0
var _fl_marks: Array = []      # two _Mark nodes: the first and the last to run _process each frame
var _fl_script_max := 0.0
var _fl_script_sum := 0.0


class _Mark extends Node:
	var t := 0
	var first: _Mark       # set on the last mark: dur is this frame's script time, first mark to last
	var dur := 0
	func _process(_d: float) -> void:
		t = Time.get_ticks_usec()
		if first:
			dur = t - first.t


func _framelog(now_us: int) -> void:
	if _fl_t0 == 0:
		_fl_t0 = now_us
		_fl_last = now_us
		for prio in [-1000000, 1000000]:
			var m := _Mark.new()
			m.process_priority = prio
			add_child(m)
			_fl_marks.append(m)
		_fl_marks[1].first = _fl_marks[0]
		return
	_fl_n += 1
	var gap := (now_us - _fl_last) / 1000.0
	_fl_max = maxf(_fl_max, gap)
	var script_ms: float = _fl_marks[1].dur / 1000.0     # the previous frame's scripts (_process of every node)
	_fl_script_max = maxf(_fl_script_max, script_ms)
	_fl_script_sum += script_ms
	if gap > 50.0:
		var vp := get_viewport().get_viewport_rid()
		print("HITCH t=%.2f frame=%.0f ms, scripts last frame %.1f ms, render cpu %.1f ms, draws %d" % [now_us / 1e6, gap, script_ms,
			RenderingServer.viewport_get_measured_render_time_cpu(vp), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	if now_us - _fl_t0 >= 1000000:
		print("FRAMES t=%.1f n=%d avg=%.1f max=%.1f scripts=%.2f scripts_max=%.1f rcpu=%.1f draws=%d prims=%dk proc=%.1f phys=%.1f chunks=%d" % [Time.get_ticks_msec() / 1000.0,
			_fl_n, (now_us - _fl_t0) / 1000.0 / _fl_n, _fl_max, _fl_script_sum / _fl_n, _fl_script_max, RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, streamer.loaded.size()])
		_fl_t0 = now_us
		_fl_n = 0
		_fl_max = 0.0
		_fl_script_max = 0.0
		_fl_script_sum = 0.0
	_fl_last = now_us


func _js(code: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval(code, true)


func _bench() -> void:
	var secs := float(_args.get("bench-seconds", "10"))
	var shot: String = _args.get("shot", "shots/bench.png")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await get_tree().create_timer(2.0).timeout
	_frames.clear()
	await get_tree().create_timer(secs).timeout
	var s := stats()
	s["frames"] = _frames.size()
	s["player"] = [snappedf(player.global_position.x, 0.01), snappedf(player.global_position.y, 0.01), snappedf(player.global_position.z, 0.01)]
	s["inside"] = interiors.inside
	var oc = features.crowds.get("out_crowd") if features.has("crowds") else null
	if oc:
		s["crowd"] = {"drawn": oc.drawn, "draw_calls": oc.draw_calls, "people": oc._people.size()}
	print("BENCH ", JSON.stringify(s))
	# The last drawn frame (no frame_post_draw wait: macOS stops drawing a hidden window and it never comes).
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://" + shot))
	get_tree().quit()
