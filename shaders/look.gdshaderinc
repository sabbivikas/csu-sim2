// The look, ported from the three.js game (src/look.js): flat colour, two-tone sun and shade where the shade keeps
// the surface's own hue, height fog to the horizon colour, cloud shadows from the same cloud layer the sky draws,
// snow settling on upward faces, rain darkening them. One table keyed by the sun's height sets the globals
// (scripts/world/sky.gd). Colours are worked in linear space and encoded once, like three.js with no tone mapping.
//
// How the two tones reach the screen in Godot's Compatibility renderer (measured, tests/probe_blend.gd):
//  - EMISSION is written to the screen as is (display space): the base pass carries the shade colour.
//  - The sun's light() output is added in linear space in the same pass when the sun has no shadows, but in
//    display space in a separate pass when it has shadows. look_light() undoes either, so a lit pixel ends up
//    exactly at the sunlit colour. global `look_split` says which case applies (1 = shadows on).
//
// Use in a spatial shader:
//   #include "res://shaders/look.gdshaderinc"
//   void vertex() { LOOK_VERTEX }
//   void fragment() { ... LookOut o = look_surface(albedo_linear, world_normal, look_wp, CAMERA_POSITION_WORLD, emit, snow_keep);
//                     LOOK_FRAGMENT(o) }
//   void light() { LOOK_LIGHT }

#include "res://shaders/look_common.gdshaderinc"

varying vec3 look_wp;
varying vec3 look_d_shade;
varying vec3 look_d_lit;
varying float look_k;

vec3 look_world_normal(vec3 view_n, mat4 inv_view) { return normalize((inv_view * vec4(view_n, 0.0)).xyz); }

// A doorway through a building's shell where an Innerlink bridge meets it, only while the player is inside: the
// shells are drawn from outside, so their outer walls would otherwise close each bridge's end.
// d: (centre x, centre z, axis x, z), the axis being the link direction times half the doorway's length.
// y: (floor y, ceiling y, half width); half width 0 = off. Also a street door (c) when the player is near it.
bool look_in_portal(vec3 p, vec4 d, vec3 y) {
	if (y.z <= 0.0 || p.y < y.x - 0.05 || p.y > y.y) return false;
	vec2 r = p.xz - d.xy;
	float l2 = dot(d.zw, d.zw);
	return abs(dot(r, d.zw)) < l2 && abs(dot(r, vec2(-d.w, d.z))) < y.z * sqrt(l2);
}
#define LOOK_PORTAL if (look_in_portal(look_wp, look_portal_a, look_portal_ya) || look_in_portal(look_wp, look_portal_b, look_portal_yb) || look_in_portal(look_wp, look_portal_c, look_portal_yc)) { discard; }

#define LOOK_VERTEX look_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#define LOOK_FRAGMENT(o) look_d_shade = o.shade; look_d_lit = o.lit; look_k = o.k; ALBEDO = vec3(0.0); SPECULAR = 0.0; ROUGHNESS = 1.0; EMISSION = o.shade;
// Shadows fade out as night falls: the three.js game shows no moon shadows (parity: night_euclid).
#define LOOK_LIGHT { vec3 add = max(look_d_lit - look_d_shade, vec3(0.0)) * look_k * mix(ATTENUATION, 1.0, night); \
	SPECULAR_LIGHT += look_split > 0.5 ? look_dec(add) : look_dec(look_d_shade + add) - look_dec(look_d_shade); \
	DIFFUSE_LIGHT += vec3(0.0); }

struct LookOut { vec3 shade; vec3 lit; float k; };

// Snow and wet on a surface (three.js weatherGlsl). keep: how much snow the surface keeps (roads 0.42, paths 0.68).
vec3 look_weather(vec3 albedo, vec3 n, vec3 wp, float keep) {
	if (look_snow <= 0.0 && look_wet <= 0.0) return albedo;
	float up = smoothstep(0.5, 0.92, n.y);
	float a = look_lat(wp.xz / 23.0), b = look_noi(wp.xz / 3.1).y;
	float cover = clamp(look_snow * keep * 1.7 - (1.0 - (a * 0.7 + b * 0.3)) * 0.95, 0.0, 1.0);
	float bank = (1.0 - smoothstep(0.0, 0.10 + 0.32 * a, wp.y)) * step(n.y, 0.5) * min(look_snow * 1.5, 1.0) * step(0.001, keep);
	vec3 snow = vec3(0.90, 0.93, 0.98) * (0.93 + 0.07 * b);
	float wet = look_wet * up * (1.0 - cover);
	return mix(albedo * (1.0 - 0.34 * wet), snow, max(up * smoothstep(0.0, 0.35, cover), bank));
}

// Everything after the surface colour is known. albedo: linear. n: world normal. emit: added after fog in display
// space, as three.js did (its fog ran after the sRGB encode): lit windows, lamps. Returns the two display-space
// colours and how lit the surface is before shadows.
LookOut look_surface(vec3 albedo, vec3 n, vec3 wp, vec3 cam, vec3 emit, float snow_keep) {
	albedo = look_weather(albedo, n, wp, snow_keep);
	float ndl = dot(n, look_light_dir);
	float wall = 1.0 - abs(n.y);
	vec3 sun = albedo * look_sun_tint;
	vec3 form = albedo * mix(look_shade_mul, look_shade_mul * 1.55 + 0.04, 0.6) + albedo * look_bounce * wall;
	vec3 cast_sh = albedo * look_shade_mul + albedo * look_bounce * wall * 0.5;
	vec3 shade = ndl < 0.0 ? form : cast_sh;
	shade *= min(1.0, 0.6 * look_luma(sun) / max(look_luma(shade), 1e-4));
	sun *= mix(1.0, mix(0.82, 1.0, clamp(ndl, 0.0, 1.0)), wall);
	// Rain and melt give wet upward faces a sheen of sky at grazing angles (look.js lookSheen); a lightning flash
	// lights everything a cold blue-white for an instant (look.js uFlash). Both linear, before fog.
	if (look_wet > 0.0 && snow_keep > 0.0) {
		float fres = pow(1.0 - max(dot(n, normalize(cam - wp)), 0.0), 4.0);
		vec3 hor = look_dec(look_horizon);
		vec3 sheen = look_wet * smoothstep(0.5, 0.92, n.y) * fres * 0.30 * hor * hor;
		sun += sheen; shade += sheen;
	}
	vec3 flash = albedo * look_flash * vec3(0.50, 0.57, 0.74);
	sun += flash; shade += flash;
	LookOut o;
	o.shade = clamp(look_apply_fog(look_enc(shade), wp, cam) + emit, 0.0, 1.0);
	o.lit = clamp(look_apply_fog(look_enc(sun), wp, cam) + emit, 0.0, 1.0);
	o.k = smoothstep(-0.05, 0.12, ndl) * look_cloud_shadow(wp);
	return o;
}

// Puddles on hard flat ground (look.js weatherGlsl with puddles): they gather in the low spots of the noise and
// spread as they fill; flat mirrors of the sky, strongest at a shallow angle; each raindrop sends out a ring. None
// where snow lies. Mixes into look_surface's display-space colours: call it right after look_surface.
void look_puddles(inout LookOut o, vec3 wp, vec3 cam, float snow_keep) {
	if (look_puddle <= 0.001) return;
	float pn = look_lat(wp.xz / 9.0 + 0.13) * 0.65 + look_lat(wp.xz / 2.7) * 0.35;
	float edge = mix(1.0, 0.66, look_puddle);
	float pud = smoothstep(edge, edge + 0.035, pn);
	if (pud <= 0.0) return;
	float a = look_lat(wp.xz / 23.0), b = look_noi(wp.xz / 3.1).y;
	float cover = clamp(look_snow * snow_keep * 1.7 - (1.0 - (a * 0.7 + b * 0.3)) * 0.95, 0.0, 1.0);
	pud *= 1.0 - smoothstep(0.0, 0.3, cover);
	vec3 v = normalize(cam - wp);
	float fres = pow(1.0 - max(v.y, 0.0), 4.0);
	vec2 rc = wp.xz * 2.3, rid = floor(rc), rf = fract(rc) - 0.5;
	float rph = fract(fract(dot(rid, vec2(0.1031, 0.11369)) * 43.7) + look_time * 1.15);
	float ring = (1.0 - smoothstep(0.0, 0.04, abs(length(rf) - rph * 0.42))) * (1.0 - rph) * look_rain;
	vec3 hor = look_dec(look_horizon), mid = look_dec(look_sky_mid);
	vec3 mirror = mix(hor * hor, mid * mid, 0.5) * (0.07 + 0.93 * fres) + ring * 0.16 + look_flash * vec3(0.25, 0.28, 0.37);
	// three.js mixed in linear before fog: undo our fog-free display colours roughly by working in linear on them.
	vec3 m = look_dec(look_apply_fog(look_enc(mirror), wp, cam));
	o.shade = mix(o.shade, look_enc(look_dec(o.shade) * 0.5 + m), pud);
	o.lit = mix(o.lit, look_enc(look_dec(o.lit) * 0.5 + m), pud);
}
