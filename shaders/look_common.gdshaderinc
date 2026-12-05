// Shared by shaders/look.gdshaderinc (surfaces) and shaders/sky.gdshader: the look's globals, colour helpers,
// noise and the cloud layer. See look.gdshaderinc for what the look is.

global uniform float look_phone;         // 1 on phones (or --phone / ?phone): use the old game's phone detail
global uniform float look_far_switch;    // near/far city switch distance for buildings (streamer radius - 50 m)
global uniform float look_far_switch_lm; // the same for landmark-replaced buildings (landmark radius - 50 m)
global uniform float look_labels;        // 1 with --labels / ?labels: tint buildings by reference label (debug view)
global uniform vec3 look_light_dir;      // what casts light: the sun, or the moon at night (unit, +y up)
global uniform vec3 look_sun_dir;        // where the sun is (may be below the horizon)
global uniform vec3 look_sun_tint;
global uniform vec3 look_shade_mul;
global uniform vec3 look_bounce;
global uniform vec3 look_horizon;
global uniform vec3 look_horizon_sun;
global uniform vec3 look_sky_mid;
global uniform vec3 look_sky_top;
global uniform vec3 look_sun_color;      // the sun disc and halo (display space)
global uniform vec4 look_fog;            // distance density, height density, height falloff, max
global uniform float look_fog_desat;
global uniform float night;
global uniform vec2 look_cloud_off;
global uniform float look_cloud_cover;
global uniform float look_overcast;
global uniform float look_snow;
global uniform float look_wet;
global uniform float look_puddle;        // 0..1 how full the puddles are: fill over a minute of rain, drain after (sky.gd)
global uniform float look_rain;          // 0..1 rain falling now: rings in the puddles
global uniform float look_flash;         // 0..1 a lightning flash (scripts/features/weather.gd storm)
global uniform vec4 look_feet;           // the player's feet: x, y, z world; w 1 when standing on the ground (grass parts)
global uniform float look_split;
global uniform vec4 look_portal_a;       // Doorways cut through building shells (scripts/world/interiors.gd):
global uniform vec4 look_portal_b;       //   a, b: the two nearest Innerlink link ends; c: the nearest street door.
global uniform vec4 look_portal_c;       //   (centre x, centre z, axis x, z), the axis being half the doorway's depth
global uniform vec3 look_portal_ya;      //   each one's (floor y, ceiling y, half width); half width 0 = off
global uniform vec3 look_portal_yb;
global uniform vec3 look_portal_yc;
global uniform float look_time;          // seconds since start: wind sway, flicker
global uniform vec4 look_wind;           // x, y: direction over the ground (east, south); z: strength 0..1
global uniform float look_leaf;          // 0 bare deciduous trees (Dec-Mar) .. 1 in leaf (Apr-Nov)
global uniform float look_dome;          // 1 while the Krenzler Field dome is up (Nov-Mar)
global uniform vec3 look_focus;          // the player (or fixed camera): detail fades out around it
global uniform sampler2D look_lattice;   // 64 x 64 random values (R); read with manual bilinear, so no filter hints
global uniform sampler2D look_noise;     // 256 x 256: R coarse patches, G fine grain

vec3 look_dec(vec3 c) { c = clamp(c, 0.0, 1.0); return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); }
vec3 look_enc(vec3 c) { c = clamp(c, 0.0, 1.0); return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c)); }
float look_luma(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

// Smooth value noise from the lattice texture (bilinear, like the three.js LinearFilter lookups): p in texels/64.
float look_lat(vec2 p) {
	if (look_phone > 0.5) return texture(look_lattice, fract(p)).r; // downtown-life: a single hardware-filtered lookup.
	vec2 q = p * 64.0 - 0.5;
	ivec2 i = ivec2(floor(q));
	vec2 f = fract(q);
	float a = texelFetch(look_lattice, (i) & ivec2(63), 0).r, b = texelFetch(look_lattice, (i + ivec2(1, 0)) & ivec2(63), 0).r;
	float c = texelFetch(look_lattice, (i + ivec2(0, 1)) & ivec2(63), 0).r, d = texelFetch(look_lattice, (i + ivec2(1, 1)) & ivec2(63), 0).r;
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
vec2 look_noi(vec2 p) {                  // the 256 noise texture, bilinear: x = R patches, y = G grain
	if (look_phone > 0.5) return texture(look_noise, fract(p)).rg; // downtown-life
	vec2 q = p * 256.0 - 0.5;
	ivec2 i = ivec2(floor(q));
	vec2 f = fract(q);
	vec2 a = texelFetch(look_noise, (i) & ivec2(255), 0).rg, b = texelFetch(look_noise, (i + ivec2(1, 0)) & ivec2(255), 0).rg;
	vec2 c = texelFetch(look_noise, (i + ivec2(0, 1)) & ivec2(255), 0).rg, d = texelFetch(look_noise, (i + ivec2(1, 1)) & ivec2(255), 0).rg;
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// --- clouds: the same functions as the sky shader (shaders/sky.gdshader) ----------------------------------------
const float LOOK_CLOUD_H = 1400.0;
float look_cnoise(vec2 p) {              // quintic fade between lattice values, no diamond grid
	p *= 64.0;
	vec2 i = floor(p), f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	ivec2 j = ivec2(i);
	float a = texelFetch(look_lattice, j & ivec2(63), 0).r, b = texelFetch(look_lattice, (j + ivec2(1, 0)) & ivec2(63), 0).r;
	float c = texelFetch(look_lattice, (j + ivec2(0, 1)) & ivec2(63), 0).r, d = texelFetch(look_lattice, (j + ivec2(1, 1)) & ivec2(63), 0).r;
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
float look_cfbm(vec2 p) {
	mat2 R = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8));   // GLSL mat2(0.8, -0.6, 0.6, 0.8), column-major
	float n = 0.5 * look_cnoise(p); p = R * p * 2.03 + 0.17;
	n += 0.25 * look_cnoise(p);     p = R * p * 2.01 + 0.31;
	n += 0.125 * look_cnoise(p);    p = R * p * 2.02 + 0.53;
	n += 0.0625 * look_cnoise(p);
	return n / 0.9375;
}
float look_cloud_base(vec2 p) {
	if (look_phone > 0.5) { // downtown-life: filter the existing tileable noise texture directly.
		return 0.74 * texture(look_noise, fract(p * 1.57)).r + 0.26 * texture(look_noise, fract(p * 3.29 + 0.17)).r;
	}
	p *= 0.42;
	vec2 w = vec2(look_cnoise(p * 0.7 + 0.13), look_cnoise(p * 0.7 + 0.61)) - 0.5;
	return look_cfbm(p + w * 0.06);
}
vec2 look_cloud_uv(vec2 xz) { return xz / LOOK_CLOUD_H * 0.11 + look_cloud_off; }
float look_cloud_amount(float n) { float lo = mix(0.66, 0.30, look_cloud_cover); return smoothstep(lo, lo + 0.16, n); }
float look_cloud_shadow(vec3 wp) {
	vec2 at = wp.xz + look_light_dir.xz * (LOOK_CLOUD_H / max(look_light_dir.y, 0.2));
	return 1.0 - 0.8 * look_cloud_amount(look_cloud_base(look_cloud_uv(at))) * (1.0 - 0.6 * night);
}

vec3 look_horizon_color(vec3 dir) {
	float to_sun = pow(max(dot(normalize(vec3(dir.x, 0.0, dir.z) + 1e-5), normalize(vec3(look_sun_dir.x, 0.0, look_sun_dir.z) + 1e-5)), 0.0), 4.0);
	return mix(look_horizon, look_horizon_sun, to_sun);
}

vec3 look_apply_fog(vec3 col, vec3 wp, vec3 cam) {
	vec3 v = wp - cam;
	float d = length(v);
	float fd = 1.0 - exp(-look_fog.x * d);
	float k = look_fog.z, dy = v.y;
	float h_int = abs(dy) > 0.01 ? (exp(-k * cam.y) - exp(-k * wp.y)) / (k * dy) * d : exp(-k * cam.y) * d;
	float fh = 1.0 - exp(-look_fog.y * max(h_int, 0.0));
	float f = min(1.0 - (1.0 - fd) * (1.0 - fh), look_fog.w);
	col = mix(col, vec3(dot(col, vec3(0.299, 0.587, 0.114))), look_fog_desat * f);
	return mix(col, look_horizon_color(v / max(d, 1e-3)), f);
}


// Gust fronts that travel downwind across the campus (0 calm .. 1 full gust): look.js windGust.
float look_wind_gust(vec2 xz) {
	float a = look_lat((xz - look_wind.xy * look_time * 7.0) / 260.0);
	float b = look_lat((xz - look_wind.xy * look_time * 11.0) / 70.0 + 0.4);
	return clamp(a * 0.8 + b * 0.5 - 0.3, 0.0, 1.0);
}


// The player's feet push grass blades aside (flora.js press): 0..1 for a tuft at ip, and which way it leans (unit).
// Only while the player stands on the ground at about the tuft's height (look_feet.w, set by scripts/features/weather.gd).
float look_feet_press(vec3 ip, out vec2 away) {
	vec2 d = ip.xz - look_feet.xz;
	float ad = length(d);
	away = d / max(ad, 0.05);
	return (1.0 - smoothstep(0.2, 1.0, ad)) * look_feet.w * (1.0 - smoothstep(0.4, 0.9, abs(look_feet.y - ip.y)));
}


// Debug view (?labels): the linear colour for a reference label. 0 no reference (red), 1 approximate (amber),
// 2 verified (green). Buildings carry their label in UV2 (see tools/build_world.gd _add_building).
vec3 look_label_tint(float lab) {
	vec3 c = lab > 1.5 ? vec3(0.180, 0.620, 0.310) : lab > 0.5 ? vec3(0.880, 0.650, 0.150) : vec3(0.760, 0.250, 0.230);
	return look_dec(c);
}
