extends Node3D
## Sun, sky, weather and every `look_*` shader global (shaders/look_common.gdshaderinc), ported from the three.js
## game's look.js: one table keyed by the sun's height (KEYS) sets the sun and shade tints, the sky gradient and the
## fog, so it holds for any date. The game time comes from Clock (real Cleveland time by default).
## Materials do their own two-tone lighting (shaders/look.gdshaderinc): the environment adds no ambient light and
## no tone mapping, and the DirectionalLight3D only carries the direction and the shadow map.
## Weather (scripts/features/weather.gd decides it): `weather` eases towards `goal` (ease_to) or jumps (set_weather);
## the wind follows the live reading when there is one (wind_from, wind_mph); puddles fill in rain and drain after.

var env: Environment
var sun: DirectionalLight3D
var night := 0.0
var _t := 0.0
var weather := {"cover": 0.38, "overcast": 0.0, "fog": 0.0, "rain": 0.0, "snowfall": 0.0, "snow_cover": 0.0}
## Where the weather is heading (scripts/features/weather.gd sets it): weather eases towards it over about ten
## seconds, the way a front moves in (three.js main.js ease()); set_weather() jumps straight there.
var goal := weather.duplicate()
## The real wind (Open-Meteo): where it blows FROM, degrees clockwise from north, and its speed in mph. Below 0:
## no live reading, so the wind wanders on its own (look.js stepWind).
var wind_from := -1.0
var wind_mph := -1.0
var puddle := 0.0       # 0..1 how full the puddles are: fill over a minute of rain, drain over a few minutes after
var wind := Vector4(0.83, 0.56, 0.6, 0.0)    # what look_wind was last set to (x, z direction; z strength)
var _cloud_off := Vector2.ZERO
var _wind_t := 0.0
var _settling := false
const EASED := ["cover", "overcast", "fog", "rain", "snowfall", "snow_cover"]

const MOON := Vector3(0.35, 0.62, 0.7)
const SNOW_FILL := Vector3(0.62, 0.68, 0.80)
# Keys by sun elevation in degrees (look.js KEYS). Sky colours are display-space hex; the rest are multipliers.
const KEYS := [
	{"el": -14.0, "top": 0x07121f, "mid": 0x0f2236, "hor": 0x1a3446, "hor_sun": 0x203e4e, "sun": Vector3(0.36, 0.43, 0.56), "shade": Vector3(0.17, 0.21, 0.30), "bounce": Vector3(0, 0, 0), "fog": Vector2(0.00030, 0.00012), "night": 1.0, "disc": Vector3(0, 0, 0)},
	{"el": -5.0, "top": 0x14244a, "mid": 0x384a78, "hor": 0xb48478, "hor_sun": 0xe69a6e, "sun": Vector3(0.52, 0.50, 0.58), "shade": Vector3(0.27, 0.30, 0.42), "bounce": Vector3(0.02, 0.015, 0.01), "fog": Vector2(0.00030, 0.00012), "night": 0.85, "disc": Vector3(0.5, 0.25, 0.12)},
	{"el": 1.0, "top": 0x33508c, "mid": 0x7e90ba, "hor": 0xf0b890, "hor_sun": 0xffc882, "sun": Vector3(1.0, 0.74, 0.52), "shade": Vector3(0.40, 0.41, 0.58), "bounce": Vector3(0.08, 0.05, 0.03), "fog": Vector2(0.00028, 0.00010), "night": 0.4, "disc": Vector3(1.0, 0.6, 0.3)},
	{"el": 10.0, "top": 0x3c74ba, "mid": 0x8ab4da, "hor": 0xf2d8b4, "hor_sun": 0xffe2a6, "sun": Vector3(1.0, 0.87, 0.68), "shade": Vector3(0.44, 0.48, 0.63), "bounce": Vector3(0.10, 0.07, 0.04), "fog": Vector2(0.00024, 0.00009), "night": 0.0, "disc": Vector3(1.0, 0.8, 0.5)},
	{"el": 30.0, "top": 0x2c76c8, "mid": 0x78b2e4, "hor": 0xd0e4ee, "hor_sun": 0xeaf2ee, "sun": Vector3(1.0, 0.97, 0.92), "shade": Vector3(0.46, 0.54, 0.68), "bounce": Vector3(0.10, 0.07, 0.04), "fog": Vector2(0.00020, 0.00007), "night": 0.0, "disc": Vector3(1.0, 0.95, 0.85)},
	{"el": 75.0, "top": 0x2870c8, "mid": 0x70aee6, "hor": 0xcfe6f2, "hor_sun": 0xe8f2f0, "sun": Vector3(1.0, 0.98, 0.95), "shade": Vector3(0.47, 0.55, 0.69), "bounce": Vector3(0.10, 0.07, 0.04), "fog": Vector2(0.00018, 0.00007), "night": 0.0, "disc": Vector3(1.0, 0.97, 0.9)},
]


func setup(shadows: bool, mobile := false) -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = preload("res://scripts/life/mobile_sky.gdshader") if mobile else preload("res://shaders/sky.gdshader") # downtown-life
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL if mobile else Sky.PROCESS_MODE_REALTIME
	if mobile: # downtown-life: scene lighting uses the sun directly.
		sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.BLACK
	env.ambient_light_energy = 0.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = false
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = shadows
	sun.light_energy = 1.0
	sun.directional_shadow_max_distance = 400.0
	# Four splits, the first only 24 m deep, so small things near the camera (bins, benches, lamp posts) get crisp
	# shadows that start at their feet; the old 0.25 / 2.5 biases pushed shadows ~1 m off their casters.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_split_1 = 0.06
	sun.directional_shadow_split_2 = 0.18
	sun.directional_shadow_split_3 = 0.45
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = float(OS.get_environment("CSU_SHADOW_BIAS")) if OS.get_environment("CSU_SHADOW_BIAS") != "" else 0.05
	sun.shadow_normal_bias = float(OS.get_environment("CSU_SHADOW_NBIAS")) if OS.get_environment("CSU_SHADOW_NBIAS") != "" else 1.0
	add_child(sun)
	RenderingServer.global_shader_parameter_set("look_split", 1.0 if shadows else 0.0)
	RenderingServer.global_shader_parameter_set("look_lattice", _lattice_texture())
	RenderingServer.global_shader_parameter_set("look_noise", _noise_texture())
	update_now()


## Weather from command-line or URL parameters (the live Open-Meteo feed sets the same dictionary).
func set_weather(w: Dictionary) -> void:
	for k in w:
		weather[k] = w[k]
		goal[k] = w[k]
	update_now()


## Ease towards this weather (keys as `weather`; missing keys keep their goal).
func ease_to(w: Dictionary) -> void:
	for k in w:
		goal[k] = w[k]
	_settling = true


func _process(delta: float) -> void:
	_wind_t += delta
	# Clouds ride the wind (look.js stepWind): the real one when the feed gave it, else a slowly wandering one.
	var t := _wind_t
	var heading := 0.6 + sin(t * 0.013) * 0.5 + sin(t * 0.004 + 2.0) * 0.4
	var wx := cos(heading)
	var wz := sin(heading)
	var force := clampf(0.55 + 0.28 * sin(t * 0.05) + 0.14 * sin(t * 0.17 + 1.0), 0.15, 1.0)
	if wind_from >= 0.0:      # reported as where it blows FROM, clockwise from north (+x east, +z south)
		var from := deg_to_rad(wind_from) + sin(t * 0.021) * 0.25
		wx = -sin(from)
		wz = cos(from)
		force = clampf(wind_mph / 24.0, 0.08, 1.0) * (0.8 + 0.25 * sin(t * 0.07) + 0.1 * sin(t * 0.23))
	wind = Vector4(wx, wz, force, 0.0)
	var drift := (4.0 + 12.0 * force) / 1400.0 * 0.11 * delta
	_cloud_off -= Vector2(wx, wz) * drift
	var frozen := 0.05 if weather.snow_cover > 0.3 else 0.0
	var p := clampf(puddle + delta * (weather.rain * 0.03 - 0.006 - frozen), weather.rain * 0.4, 1.0)
	var g := RenderingServer
	if p != puddle:
		puddle = p
		g.global_shader_parameter_set("look_puddle", puddle)
	g.global_shader_parameter_set("look_cloud_off", _cloud_off)
	g.global_shader_parameter_set("look_time", _wind_t)
	g.global_shader_parameter_set("look_wind", wind)
	if _settling:             # weather never snaps (three.js main.js ease)
		_settling = false
		for k in EASED:
			var d: float = goal[k] - weather[k]
			if absf(d) > 0.003:
				weather[k] += d * minf(1.0, delta * 0.35)
				_settling = true
			else:
				weather[k] = goal[k]
	_t += delta
	if _t > 1.0 or (_settling and _t > 0.1):      # the sun moves 0.25 degree a minute: once a second is plenty
		_t = 0.0
		update_now()


static func _rgb(hex: int) -> Vector3:
	return Vector3(((hex >> 16) & 255) / 255.0, ((hex >> 8) & 255) / 255.0, (hex & 255) / 255.0)


func update_now() -> void:
	var dir := Clock.sun_direction(Clock.unix())
	var el := rad_to_deg(asin(clampf(dir.y, -1.0, 1.0)))
	var i := 0
	while i < KEYS.size() - 2 and el > KEYS[i + 1].el:
		i += 1
	var a: Dictionary = KEYS[i]
	var b: Dictionary = KEYS[i + 1]
	var t := clampf((el - a.el) / (b.el - a.el), 0.0, 1.0)
	var sun_tint: Vector3 = a.sun.lerp(b.sun, t)
	var shade: Vector3 = a.shade.lerp(b.shade, t)
	var fog: Vector2 = a.fog.lerp(b.fog, t)
	night = lerpf(a.night, b.night, t)
	var o: float = weather.overcast
	var wet := maxf(weather.rain, weather.snowfall)
	sun_tint *= 1.0 - 0.2 * o                                   # under a lid of cloud the light is flat:
	shade = shade.lerp(sun_tint * 0.94, o * 0.85)               # sun and shade nearly meet
	fog.x *= 1.0 + weather.fog * 9.0 + wet * 2.5
	fog.y *= 1.0 + weather.fog * 6.0 + wet * 1.5
	shade = shade.lerp(SNOW_FILL, weather.snow_cover * 0.35 * (1.0 - night * 0.6))   # snow throws light into the shade
	var light_dir := dir if el > 1.5 else MOON.normalized()
	var g := RenderingServer
	g.global_shader_parameter_set("look_sky_top", _rgb(a.top).lerp(_rgb(b.top), t))
	g.global_shader_parameter_set("look_sky_mid", _rgb(a.mid).lerp(_rgb(b.mid), t))
	g.global_shader_parameter_set("look_horizon", _rgb(a.hor).lerp(_rgb(b.hor), t))
	g.global_shader_parameter_set("look_horizon_sun", _rgb(a.hor_sun).lerp(_rgb(b.hor_sun), t))
	g.global_shader_parameter_set("look_sun_color", a.disc.lerp(b.disc, t))
	g.global_shader_parameter_set("look_sun_tint", sun_tint)
	g.global_shader_parameter_set("look_shade_mul", shade)
	g.global_shader_parameter_set("look_bounce", a.bounce.lerp(b.bounce, t))
	g.global_shader_parameter_set("look_fog", Vector4(fog.x, fog.y, 1.0 / 35.0, 0.9))
	g.global_shader_parameter_set("look_fog_desat", 0.18 + 0.25 * maxf(o, weather.fog))
	g.global_shader_parameter_set("night", night)
	g.global_shader_parameter_set("look_cloud_cover", weather.cover)
	g.global_shader_parameter_set("look_overcast", o)
	g.global_shader_parameter_set("look_snow", weather.snow_cover)
	g.global_shader_parameter_set("look_rain", weather.rain)
	g.global_shader_parameter_set("look_wet", maxf(weather.rain, maxf(weather.snow_cover * 0.55, weather.snowfall * 0.5)))
	g.global_shader_parameter_set("look_sun_dir", dir)
	g.global_shader_parameter_set("look_light_dir", light_dir)
	var month: int = Time.get_datetime_dict_from_unix_time(int(Clock.unix() + Clock.utc_offset_h(Clock.unix()) * 3600.0)).month
	g.global_shader_parameter_set("look_leaf", 1.0 if month >= 4 and month <= 11 else 0.0)   # look.js: leafy Apr-Nov
	g.global_shader_parameter_set("look_dome", 1.0 if month >= 11 or month <= 3 else 0.0)    # Krenzler dome Nov-Mar
	sun.look_at_from_position(Vector3.ZERO, -light_dir, Vector3.UP if absf(light_dir.y) < 0.99 else Vector3.FORWARD)


# The same two noise textures as the three.js game, from the same seeded generator (mulberry32), so clouds and
# ground patches fall in the same places.
static func _mulberry(seed: int) -> Callable:
	var st := [seed & 0xffffffff]
	return func() -> float:
		var a: int = (st[0] + 0x6d2b79f5) & 0xffffffff
		st[0] = a
		var t: int = _imul(a ^ (a >> 15), 1 | a)
		t = ((t + _imul(t ^ (t >> 7), 61 | t)) & 0xffffffff) ^ t
		return float((t ^ (t >> 14)) & 0xffffffff) / 4294967296.0


static func _imul(x: int, y: int) -> int:
	return ((x & 0xffffffff) * (y & 0xffffffff)) & 0xffffffff


static func _lattice_texture() -> ImageTexture:
	var r := _mulberry(13)
	var img := Image.create(64, 64, false, Image.FORMAT_R8)
	for i in 64 * 64:
		img.set_pixel(i % 64, i / 64, Color(floorf(255.0 * r.call()) / 255.0, 0, 0))
	return ImageTexture.create_from_image(img)


static func _noise_texture() -> ImageTexture:
	var r := _mulberry(7)
	var coarse := PackedFloat32Array()
	for i in 32 * 32:
		coarse.append(r.call())
	var img := Image.create(256, 256, false, Image.FORMAT_RG8)
	for y in 256:
		for x in 256:
			img.set_pixel(x, y, Color(roundf(255.0 * coarse[(y >> 3) * 32 + (x >> 3)]) / 255.0, roundf(255.0 * r.call()) / 255.0, 0))   # canvas ImageData rounds
	return ImageTexture.create_from_image(img)
