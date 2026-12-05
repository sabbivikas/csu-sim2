extends Node
## Weather and time of day (parity rows: clouds, four fixed times, live weather, snow cover and tracks, puddles,
## thunderstorms). Ported from the three.js game's weather.js, precip.js, tracks.js, storm.js and main.js setTime.
##
## Multiplayer uses a shared NOAA Cleveland Burke Lakefront reading from the relay.
## Standalone live weather uses Cleveland's current conditions from Open-Meteo (https://open-meteo.com, CC BY 4.0, no key; only the
## campus coordinates are sent), read at start and every 15 minutes, shaped as weather.js did, and eased into the
## sky (scripts/world/sky.gd ease_to). When the feed cannot be read the game keeps a calm, partly cloudy day (FAIR).
## Like the old game, the live sky shows only at "Now"; the fixed times of day and any --time/?time test time get
## FAIR, so screenshots do not depend on today's weather.
##
## Arguments (desktop --x=y, web ?x=y):
##   weather=live (default) | off | clear | mostly-clear | partly | overcast | fog | drizzle | rain | heavy-rain |
##           snow | heavy-snow | snow-cover | snow-day | storm | code:NN[,cloud%[,snow_depth_m]]
##   wind=FROM_DEG,MPH    a fixed wind (tests)
##   tod=now|morning|afternoon|golden|night (also ?time=<name> once main.gd passes names through; see docs)
##   strike               (with weather=storm) a lightning strike 3 s after start, for screenshots
## Keys: T cycles the time of day (or the input action "time_of_day" if the settings module defines one).
## API for other modules (main.features["weather"]):
##   time_preset(i)       0 Now, 1 Morning, 2 Afternoon, 3 Golden hour, 4 Night; time_presets() the names
##   hud_text()           what the clock label should read ("Thu 3 Dec, 11:45 am · Partly cloudy · 57°F")
##   current              the live reading (or FAIR) as a Dictionary; set_live(w, every_time)
##   play_thunder(distance_m), strike(distance_m, angle), stamp(pos, dir, tyre), set_volume(v)
##   rain_sound           false to let an ambient-sound module play rain instead

const URL := "https://api.open-meteo.com/v1/forecast?latitude=41.5025&longitude=-81.6752" \
	+ "&current=temperature_2m,weather_code,cloud_cover,wind_speed_10m,wind_direction_10m,precipitation,snowfall,snow_depth" \
	+ "&temperature_unit=fahrenheit&wind_speed_unit=mph&timezone=America%2FNew_York"
const REFRESH_S := 15.0 * 60.0
const FAIR := {"live": false, "label": "", "temp_f": null, "cover": 0.38, "overcast": 0.0, "fog": 0.0, "rain": 0.0,
	"snowfall": 0.0, "snow_cover": 0.0, "storm": 0.0, "wind_from": -1.0, "wind_mph": -1.0}
# Fixed moments on a June day, UTC (three.js main.js TIMES): 8:30 am, 3:00 pm, 8:05 pm, 11:30 pm Cleveland (EDT).
const TIMES := [
	{"name": "Now", "key": "now", "utc": ""},
	{"name": "Morning", "key": "morning", "utc": "2025-06-15T12:30:00"},
	{"name": "Afternoon", "key": "afternoon", "utc": "2025-06-15T19:00:00"},
	{"name": "Golden hour", "key": "golden", "utc": "2025-06-16T00:05:00"},
	{"name": "Night", "key": "night", "utc": "2025-06-16T03:30:00"},
]
const NAMED := {"clear": [0, 5], "mostly-clear": [1, 20], "partly": [2, 45], "cloudy": [2, 75], "overcast": [3, 100],
	"fog": [45, 100], "drizzle": [53, 95], "rain": [63, 100], "heavy-rain": [65, 100], "snow": [73, 100],
	"heavy-snow": [75, 100], "snow-cover": [3, 90, 0.10], "snow-day": [71, 100, 0.10], "storm": [95, 100]}
const BOX := Vector3(60.0, 30.0, 60.0)
const TRACKS := 420

var main: Node
var sky: Node
var current: Dictionary = FAIR.duplicate()   # what the sky is heading for
var live := {}                               # the latest feed reading ({} until one arrives)
var live_always := false                     # true: live weather at the fixed times too (old setLive everyTime)
var preset := 0                              # TIMES index; 0 follows the real clock
var test_time := false                       # --time / ?time given: fixed fair weather, like the fixed times
var override := ""                           # --weather=...: a fixed test sky
var storm := 0.0
var rain_sound := true
var volume := 0.7
var strikes := 0

var _http: HTTPRequest
var _refresh := 0.0
var _rain: MeshInstance3D
var _snow: MeshInstance3D
var _rain_mat: ShaderMaterial
var _snow_mat: ShaderMaterial
var _tracks: MultiMeshInstance3D
var _tracks_mat: ShaderMaterial
var _next_track := 0
var _carry := 0.0
var _left := true
var _last_feet := Vector3.INF
var _bolt: MeshInstance3D
var _bolt_mesh: ImmediateMesh
var _bolt_mat: ShaderMaterial
var _pulses: Array = []          # [start, strength]
var _clock := 0.0
var _wait := 4.0
var _flash := 0.0
var _thunder_queue: Array = []   # [play at _clock, distance]
var _thunder_wavs: Array = []    # [near, far] once generated
var _thunder_job := {}           # incremental generation state
var _thunder_players: Array = []
var _rain_player: AudioStreamPlayer
var _rain_wav: AudioStreamWAV
var _feet_w := -1.0
var _ppm := 0.0
var _strike_at := -1.0
var _rng := RandomNumberGenerator.new()


func setup(m: Node) -> void:
	main = m
	sky = m.sky
	_rng.randomize()
	var phone: bool = m._is_phone() or m._args.has("phone")
	_rain_mat = _precip_material(0.0)
	_snow_mat = _precip_material(1.0)
	_rain = _precip_mesh(3000 if phone else 9000, _rain_mat)
	_snow = _precip_mesh(3500 if phone else 11000, _snow_mat)
	_build_tracks()
	_build_bolt()
	var a: Dictionary = m._args
	override = String(a.get("weather", "live"))
	test_time = (a.has("time") or a.has("bench")) and not a.has("weather")   # tests and benches: fair weather unless --weather says otherwise (--weather=live: the real sky)
	if a.has("snow") and not a.has("weather"):
		override = "keep"            # main.gd's --snow parity shot sets the sky itself
	var tod := String(a.get("tod", a.get("time", "")))
	for i in TIMES.size():
		if TIMES[i].key == tod:
			time_preset(i)
	if a.has("wind"):
		var w := String(a.wind).split(",")
		sky.wind_from = w[0].to_float()
		sky.wind_mph = w[1].to_float() if w.size() > 1 else 10.0
	if override == "live" and not _uses_relay_weather():
		_http = HTTPRequest.new()
		_http.timeout = 20.0
		add_child(_http)
		_http.request_completed.connect(_on_feed)
		_fetch()
	if a.has("strike"):
		_strike_at = 3.0
	_apply(true)


## Switch the time of day: 0 Now (Cleveland's real clock and sky), 1-4 the fixed moments (a fair June day).
func time_preset(i: int) -> void:
	preset = posmod(i, TIMES.size())
	if preset == 0:
		Clock._offset_s = 0.0
		test_time = false
	else:
		_hold_preset()
	sky.update_now()
	_apply(false)


func time_presets() -> PackedStringArray:
	var out := PackedStringArray()
	for t in TIMES:
		out.append(t.name)
	return out


## Use a weather reading (shaped like FAIR) as the live sky; every_time: also at the fixed times.
func set_live(w: Dictionary, every_time := false) -> void:
	live = FAIR.duplicate()
	for k in w:
		live[k] = w[k]
	live.live = true
	live_always = every_time
	_apply(false)


func refresh_relay_weather() -> void:
	_apply(false)


func _uses_relay_weather() -> bool:
	var net = main.features.get("net")
	return net != null and net.has_relay()


## Multiplayer routing is independent of local presets and optional sky rendering.
static func npc_weather(m: Node) -> Dictionary:
	var net = m.features.get("net")
	if net != null and net.has_relay():
		return net.campus_weather
	return m.features.weather.current if m.features.has("weather") else m.sky.weather


func hud_text() -> String:
	if preset > 0:
		return TIMES[preset].name
	var parts := [Clock.local_string()]
	if current.get("label", "") != "":
		parts.append(current.label)
	if current.get("temp_f") != null:
		parts.append("%d°F" % int(current.temp_f))
	return " · ".join(parts)


func set_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)


func _hold_preset() -> void:
	Clock._offset_s = Time.get_unix_time_from_datetime_string(TIMES[preset].utc) - Time.get_unix_time_from_system()


# --- weather: choose, fetch, shape --------------------------------------------------------------------------------

func _apply(instant: bool) -> void:
	var w: Dictionary
	if override == "keep":
		w = FAIR.duplicate()
		for k in sky.weather:
			w[k] = sky.weather[k]
	elif override != "live" and override != "off":
		w = _named(override)
	elif override == "live" and _uses_relay_weather() and preset == 0 and not test_time:
		w = main.features.net.campus_weather
	elif (preset == 0 and not test_time or live_always) and not live.is_empty():
		w = live
	else:
		w = FAIR.duplicate()
	current = w
	storm = float(w.get("storm", 0.0))
	if not main._args.has("wind"):
		sky.wind_from = float(w.get("wind_from", -1.0))
		sky.wind_mph = float(w.get("wind_mph", -1.0))
	var goal := {}
	for k in sky.EASED:
		goal[k] = float(w.get(k, 0.0))
	if instant:
		sky.set_weather(goal)
	else:
		sky.ease_to(goal)


func _named(n: String) -> Dictionary:
	var spec: Array
	if n.begins_with("code:"):
		spec = []
		for s in n.substr(5).split(","):
			spec.append(s.to_float())
		if spec.size() < 2:
			spec.append(100.0)
	elif n == "fair":
		return FAIR.duplicate()
	elif NAMED.has(n):
		spec = NAMED[n]
	else:
		push_warning("weather: unknown --weather=%s, using fair weather" % n)
		return FAIR.duplicate()
	var w := shape({"weather_code": int(spec[0]), "cloud_cover": spec[1], "snow_depth": spec[2] if spec.size() > 2 else 0.0})
	w.live = false
	return w


## WMO weather code -> label and effects (weather.js describe).
static func describe(code: int) -> Array:
	if code == 0: return ["Clear", {}]
	if code == 1: return ["Mostly clear", {}]
	if code == 2: return ["Partly cloudy", {}]
	if code == 3: return ["Overcast", {}]
	if code == 45 or code == 48: return ["Fog", {"fog": 1.0}]
	if code >= 51 and code <= 57: return ["Drizzle", {"rain": 0.3}]
	if code >= 61 and code <= 67: return ["Heavy rain" if code >= 65 else "Rain", {"rain": 1.0 if code >= 65 else 0.6}]
	if code >= 71 and code <= 77: return ["Heavy snow" if code >= 75 else "Snow", {"snowfall": 1.0 if code >= 75 else 0.55}]
	if code >= 80 and code <= 82: return ["Showers", {"rain": 1.0 if code == 82 else 0.6}]
	if code == 85 or code == 86: return ["Snow showers", {"snowfall": 1.0 if code == 86 else 0.6}]
	if code >= 95: return ["Thunderstorm", {"rain": 1.0, "storm": 1.0}]
	return ["", {}]


## Open-Meteo "current" block -> the sky's weather (weather.js fetchWeather).
static func shape(c: Dictionary) -> Dictionary:
	var d: Array = describe(int(c.get("weather_code", 2)))
	var fx: Dictionary = d[1]
	var cover := clampf(float(c.get("cloud_cover", 38.0)) / 100.0, 0.0, 1.0)
	var wet: float = fx.get("rain", 0.0) + fx.get("snowfall", 0.0)
	cover = maxf(cover, 0.9 if wet > 0.0 else 0.0)          # it does not rain from a clear sky
	var depth = c.get("snow_depth", 0.0)
	var temp = c.get("temperature_2m")
	return {"live": true, "label": d[0], "temp_f": roundi(float(temp)) if temp != null else null, "cover": cover,
		"overcast": maxf(0.0, (cover - 0.7) / 0.3), "fog": fx.get("fog", 0.0), "rain": fx.get("rain", 0.0),
		"snowfall": fx.get("snowfall", 0.0), "storm": fx.get("storm", 0.0),
		"snow_cover": minf(1.0, float(depth if depth != null else 0.0) / 0.04 + fx.get("snowfall", 0.0) * 0.5),   # 4 cm reads as fully white
		"wind_from": float(c.get("wind_direction_10m", -1.0)) if c.get("wind_direction_10m") != null else -1.0,
		"wind_mph": float(c.get("wind_speed_10m", -1.0)) if c.get("wind_speed_10m") != null else -1.0}


func _fetch() -> void:
	_refresh = REFRESH_S
	if _http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	var err := _http.request(URL)
	if err != OK:
		push_warning("weather: live weather unavailable (request error %d), using fair weather" % err)


func _on_feed(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		print("weather: live weather unavailable (result %d, HTTP %d), using fair weather" % [result, code])
		return
	var j = JSON.parse_string(body.get_string_from_utf8())
	if typeof(j) != TYPE_DICTIONARY or typeof(j.get("current")) != TYPE_DICTIONARY:
		print("weather: live weather unreadable, using fair weather")
		return
	live = shape(j.current)
	print("weather: live %s, %s°F, cloud %s%%, wind %s mph from %s" % [live.label, str(live.temp_f), str(j.current.get("cloud_cover")),
		str(j.current.get("wind_speed_10m")), str(j.current.get("wind_direction_10m"))])
	_apply(false)


# --- every frame -------------------------------------------------------------------------------------------------

func _unhandled_input(e: InputEvent) -> void:
	if sky == null:
		return
	var hit := false
	if InputMap.has_action("time_of_day"):
		hit = e.is_action_pressed("time_of_day")
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_T:
		hit = true
	if hit:
		time_preset(preset + 1)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if sky == null:
		return
	_clock += delta
	if _http:
		_refresh -= delta
		if _refresh <= 0.0:
			_fetch()
	if preset > 0 and Engine.get_process_frames() % 30 == 0:
		_hold_preset()           # the fixed times stand still, as in the old game
	var ints = main.interiors
	var outside: bool = ints == null or (ints.outdoor_on and not ints.inside)
	var w: Dictionary = sky.weather
	# Rain and snow: only outdoors, and never inside (the box would fill the corridor you stand in).
	_rain.visible = outside and w.rain > 0.01
	_snow.visible = outside and w.snowfall > 0.01
	if _rain.visible or _snow.visible:      # keep flake and streak sizes true to the window and lens
		var cam := get_viewport().get_camera_3d()
		if cam:
			var ppm: float = float(get_window().size.y) / (2.0 * tan(deg_to_rad(cam.fov) * 0.5))
			if absf(ppm - _ppm) > 0.5:
				_ppm = ppm
				_rain_mat.set_shader_parameter("px_per_m", ppm)
				_snow_mat.set_shader_parameter("px_per_m", ppm)
	if _rain.visible:
		_rain_mat.set_shader_parameter("amount", minf(1.0, w.rain))
	if _snow.visible:
		_snow_mat.set_shader_parameter("amount", minf(1.0, w.snowfall))
	_update_feet(outside)
	_update_tracks(outside)
	_update_storm(delta, outside)
	_update_rain_sound(outside)


func _update_feet(outside: bool) -> void:
	var p: CharacterBody3D = main.player
	var fw := 1.0 if (p and outside and p.is_on_floor()) else 0.0
	if p and (fw > 0.0 or _feet_w != 0.0):
		RenderingServer.global_shader_parameter_set("look_feet", Vector4(p.global_position.x, p.global_position.y, p.global_position.z, fw))
	_feet_w = fw


# --- precipitation -----------------------------------------------------------------------------------------------

func _precip_material(kind: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/weather_precip.gdshader")
	m.set_shader_parameter("snow", kind)
	m.set_shader_parameter("box", BOX)
	m.render_priority = 5
	return m


func _precip_mesh(n: int, mat: ShaderMaterial) -> MeshInstance3D:
	var r := RandomNumberGenerator.new()
	r.seed = 20261203 + n
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	v.resize(n * 4)
	uv.resize(n * 4)
	uv2.resize(n * 4)
	idx.resize(n * 6)
	var corners := [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 1)]
	for i in n:
		var s := Vector3(r.randf(), r.randf(), r.randf())
		var f := float(i) / float(n)
		for c in 4:
			v[i * 4 + c] = s
			uv[i * 4 + c] = corners[c]
			uv2[i * 4 + c] = Vector2(f, 0.0)
		var b := i * 4
		var o := i * 6
		idx[o] = b; idx[o + 1] = b + 1; idx[o + 2] = b + 2
		idx[o + 3] = b; idx[o + 4] = b + 2; idx[o + 5] = b + 3
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.custom_aabb = AABB(Vector3(-1e5, -1e4, -1e5), Vector3(2e5, 2e4, 2e5))   # moved in the shader: never culled
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	mi.name = "precip_%s" % ("snow" if mat.get_shader_parameter("snow") > 0.5 else "rain")
	add_child(mi)
	return mi


# --- footprints and tyre lines -----------------------------------------------------------------------------------

func _build_tracks() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var pm := PlaneMesh.new()
	pm.size = Vector2(1, 1)
	mm.mesh = pm
	mm.instance_count = TRACKS
	for i in TRACKS:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -1000, 0)))
		mm.set_instance_custom_data(i, Color(-1e6, 0, 0, 0))
	_tracks_mat = ShaderMaterial.new()
	_tracks_mat.shader = preload("res://shaders/weather_tracks.gdshader")
	_tracks_mat.render_priority = 2
	_tracks = MultiMeshInstance3D.new()
	_tracks.multimesh = mm
	_tracks.material_override = _tracks_mat
	_tracks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tracks.custom_aabb = AABB(Vector3(-1e5, -100, -1e5), Vector3(2e5, 400, 2e5))
	_tracks.name = "snow_tracks"
	add_child(_tracks)


## Press a print into the snow at pos (feet height), facing dir (x, z). tyre: a bike or car tyre instead of a shoe.
## For the bike and traffic modules too.
func stamp(pos: Vector3, dir: Vector2, tyre := false) -> void:
	var f := Vector3(dir.x, 0.0, dir.y).normalized()
	if f == Vector3.ZERO:
		f = Vector3.FORWARD
	var basis := Basis.looking_at(f, Vector3.UP)      # local -z (the toe) along f
	basis = basis.scaled_local(Vector3(0.075, 1.0, 0.62) if tyre else Vector3(0.13, 1.0, 0.31))
	_tracks.multimesh.set_instance_transform(_next_track, Transform3D(basis, pos + Vector3(0, 0.035, 0)))
	_tracks.multimesh.set_instance_custom_data(_next_track, Color(sky._wind_t, 1.0 if tyre else 0.0, 0, 0))
	_next_track = (_next_track + 1) % TRACKS


func _update_tracks(outside: bool) -> void:
	var w: Dictionary = sky.weather
	_tracks.visible = w.snow_cover > 0.05
	_tracks_mat.set_shader_parameter("life", 150.0 / (0.35 + 2.2 * w.snowfall))   # fresh snow fills prints in
	var p: CharacterBody3D = main.player
	if p == null:
		return
	var at := p.global_position
	var moved := Vector2(at.x - _last_feet.x, at.z - _last_feet.z) if _last_feet != Vector3.INF else Vector2.ZERO
	_last_feet = at
	if w.snow_cover < 0.12 or not outside or not p.is_on_floor() or moved.length() > 3.0 or moved.length() < 1e-4:
		return
	_carry += moved.length()
	var speed := Vector2(p.velocity.x, p.velocity.z).length()
	var stride := 1.05 if speed > 2.5 else 0.68
	if _carry < stride:
		return
	_carry = 0.0
	var f := moved.normalized()
	var side := Vector2(-f.y, f.x) * (-0.1 if _left else 0.1)     # alternate feet, a little apart
	_left = not _left
	stamp(Vector3(at.x + side.x, at.y, at.z + side.y), f, false)


# --- thunderstorms -----------------------------------------------------------------------------------------------

func _build_bolt() -> void:
	_bolt_mesh = ImmediateMesh.new()
	_bolt_mat = ShaderMaterial.new()
	_bolt_mat.shader = preload("res://shaders/weather_bolt.gdshader")
	_bolt_mat.render_priority = 6
	_bolt = MeshInstance3D.new()
	_bolt.mesh = _bolt_mesh
	_bolt.material_override = _bolt_mat
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bolt.visible = false
	_bolt.name = "lightning"
	add_child(_bolt)


func _fork(pts: PackedVector3Array, a: Vector3, b: Vector3, jitter: float, depth: int) -> void:
	var steps := 9
	var prev := a
	for i in range(1, steps + 1):
		var p := a.lerp(b, float(i) / steps)
		if i < steps:
			p += Vector3(_rng.randf() - 0.5, (_rng.randf() - 0.5) * 0.3, _rng.randf() - 0.5) * jitter
		pts.append(prev)
		pts.append(p)
		if depth > 0 and i > 2 and i < steps and _rng.randf() < 0.3:
			var end := p + Vector3((_rng.randf() - 0.5) * jitter * 6.0, -p.y * (0.25 + _rng.randf() * 0.3), (_rng.randf() - 0.5) * jitter * 6.0)
			_fork(pts, p, end, jitter * 0.6, depth - 1)
		prev = p


## A strike: a forked bolt from the cloud base at this distance and bearing from the camera, two or three flashes in
## quick succession, and thunder that arrives distance / 343 m/s later. Returns {distance, seconds}.
func strike(distance := -1.0, angle := -1.0) -> Dictionary:
	if distance < 0.0:
		distance = 260.0 + pow(_rng.randf(), 1.5) * 1300.0
	if angle < 0.0:
		angle = _rng.randf() * TAU
	var cam := get_viewport().get_camera_3d()
	var c := cam.global_position if cam else Vector3.ZERO
	var x := c.x + cos(angle) * distance
	var z := c.z + sin(angle) * distance
	var pts := PackedVector3Array()
	_fork(pts, Vector3(x + (_rng.randf() - 0.5) * 180.0, 950.0, z + (_rng.randf() - 0.5) * 180.0), Vector3(x, 0.0, z), 46.0, 2)
	_bolt_mesh.clear_surfaces()
	_bolt_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for o in [Vector3.ZERO, Vector3(1.3, 0, 0.6), Vector3(-0.9, 0, -1.1)]:   # lines are one pixel wide: three, slightly apart
		for p in pts:
			_bolt_mesh.surface_add_vertex(p + o)
	_bolt_mesh.surface_end()
	var k := clampf(1.15 - distance / 1700.0, 0.35, 1.0)
	_pulses = [[_clock, k], [_clock + 0.07 + _rng.randf() * 0.05, k * 0.55], [_clock + 0.17 + _rng.randf() * 0.08, k * 0.85]]
	if _rng.randf() < 0.4:
		_pulses.append([_clock + 0.42, k * 0.4])
	_thunder_queue.append([_clock + distance / 343.0, distance])
	strikes += 1
	return {"distance": roundi(distance), "seconds": snappedf(distance / 343.0, 0.1)}


func _update_storm(delta: float, outside: bool) -> void:
	if _strike_at >= 0.0 and _clock >= _strike_at and main._playable_ms >= 0:
		_strike_at = -1.0
		strike(600.0, 4.0)
	if storm > 0.5:
		if _thunder_wavs.is_empty() and _thunder_job.is_empty():
			_thunder_job = {"i": 0, "which": 0, "last": 0.0, "data": PackedByteArray()}
		_wait -= delta
		if _wait <= 0.0:
			strike()
			_wait = 5.0 + _rng.randf() * 16.0
	if not _thunder_job.is_empty():
		_make_thunder_step()
	var flash := 0.0
	for pu in _pulses:
		if _clock >= pu[0]:
			flash = maxf(flash, pu[1] * exp(-(_clock - pu[0]) * 16.0))
	if not outside:
		flash *= 0.35          # seen through windows only
	if flash > 0.002 or _flash > 0.0:
		_flash = flash if flash > 0.002 else 0.0
		RenderingServer.global_shader_parameter_set("look_flash", _flash)
	var lit := minf(1.0, flash * 2.2) if (not _pulses.is_empty() and _clock - _pulses[0][0] < 0.3) else 0.0   # the bolt is gone in a third of a second
	_bolt.visible = lit > 0.02
	if _bolt.visible:
		_bolt_mat.set_shader_parameter("opacity", lit)
	while not _thunder_queue.is_empty() and _clock >= _thunder_queue[0][0]:
		play_thunder(_thunder_queue.pop_front()[1], outside)


## Thunder from a strike this far away (metres), now. Near strikes crack, far ones rumble (storm.js thunder).
func play_thunder(distance: float, outside := true) -> void:
	if volume <= 0.0 or _thunder_wavs.size() < 2:
		return
	var near := clampf(1.0 - distance / 1600.0, 0.12, 1.0)
	var p := AudioStreamPlayer.new()
	p.stream = _thunder_wavs[0] if near > 0.55 else _thunder_wavs[1]
	p.volume_db = linear_to_db(maxf(0.0002, near * volume * (1.0 if outside else 0.4)))
	p.pitch_scale = 0.9 + _rng.randf() * 0.2
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


# Two thunder sounds made from brown noise at 11,025 Hz (thunder is all below 1 kHz), each with the envelope and the
# falling low-pass of storm.js baked in: near (0.9 near: a crack, then a rumble) and far (0.2: rumble only). Made a
# few thousand samples a frame when a storm first begins, so there is no hitch.
const SR := 11025
func _make_thunder_step() -> void:
	var j := _thunder_job
	var near: float = 0.9 if j.which == 0 else 0.2
	var n := int(SR * (3.4 + 2.5 * (1.0 - near) + 0.6))
	if j.i == 0:
		j.data = PackedByteArray()
		j.data.resize(n * 2)
		j.last = 0.0
		j.lp = 0.0
		j.r = RandomNumberGenerator.new()
		j.r.seed = 343 + j.which
	var r: RandomNumberGenerator = j.r
	var data: PackedByteArray = j.data
	var last: float = j.last
	var lp: float = j.lp
	var end := mini(n, j.i + 1500)
	var f0 := 90.0 + 900.0 * near * near
	var tail := 3.2 + 2.5 * (1.0 - near)
	for i in range(j.i, end):
		var t := float(i) / SR
		last = last * 0.985 + (r.randf() * 2.0 - 1.0) * 0.12
		var cut := f0 * pow(70.0 / f0, minf(t / 1.2, 1.0))
		var a := 1.0 - exp(-TAU * cut / SR)
		lp += (last * 4.0 - lp) * a
		var g: float
		if t < 0.04:
			g = lerpf(0.0, 0.78, t / 0.04)
		elif t < 0.7:
			g = 0.78 * pow(0.26 / 0.78, (t - 0.04) / 0.66)
		else:
			g = 0.26 * pow(0.0001 / 0.26, clampf((t - 0.7) / (tail - 0.7), 0.0, 1.0))
		data.encode_s16(i * 2, int(clampf(lp * g * 1.6, -1.0, 1.0) * 32767.0))
	j.i = end
	j.last = last
	j.lp = lp
	j.data = data
	if end >= n:
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = SR
		wav.stereo = false
		wav.data = data
		_thunder_wavs.append(wav)
		if j.which == 0:
			_thunder_job = {"i": 0, "which": 1, "last": 0.0, "data": PackedByteArray()}
		else:
			_thunder_job = {}


# Rain: a 1.5 s loop of high-passed noise with drops in it (not in the old game, which had no rain sound), made once
# when rain first falls (about 33,000 samples), louder in heavier rain, quieter indoors.
const RAIN_SR := 22050
func _update_rain_sound(outside: bool) -> void:
	var w: float = sky.weather.rain
	if not rain_sound or w < 0.02 or volume <= 0.0:
		if _rain_player and _rain_player.playing:
			_rain_player.stop()
		return
	if _rain_player == null:
		_rain_player = AudioStreamPlayer.new()
		_rain_player.stream = _make_rain()
		add_child(_rain_player)
	_rain_player.volume_db = linear_to_db(maxf(0.0002, w * 0.35 * volume * (1.0 if outside else 0.15)))
	if not _rain_player.playing:
		_rain_player.play()


func _make_rain() -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = 61
	var n := int(RAIN_SR * 1.5)
	var data := PackedByteArray()
	data.resize(n * 2)
	var hp := 0.0
	var prev := 0.0
	var vals := PackedFloat32Array()
	vals.resize(n)
	for i in n:
		var x := r.randf() * 2.0 - 1.0
		hp = 0.7 * (hp + x - prev)          # high-pass: hiss, not roar
		prev = x
		vals[i] = hp * 0.35
	for d in 60:                            # drops: short ticks
		var at := r.randi_range(0, n - 200)
		var amp := 0.2 + r.randf() * 0.4
		for k in 120:
			vals[at + k] += sin(k * 1.9) * amp * exp(-k / 18.0)
	var fade := 600                          # cross-fade the ends so the loop has no seam
	for k in fade:
		var a := float(k) / fade
		vals[k] = vals[k] * a + vals[n - fade + k] * (1.0 - a)
	for i in n - fade:
		data.encode_s16(i * 2, int(clampf(vals[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RAIN_SR
	wav.data = data.slice(0, (n - fade) * 2)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n - fade
	return wav
