// Footprints and tyre lines pressed into snow (the three.js game's src/tracks.js). Each step stamps a small decal
// (one MultiMesh instance, scripts/features/weather.gd) that darkens the snow beneath it to a shallow blue hollow,
// multiplied onto what is drawn there, and fades as fresh snow fills it in: quickly in a heavy fall, slowly in a
// light one. INSTANCE_CUSTOM: x the look_time it was made, y the kind (0 a shoe, 1 a tyre).
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://shaders/look_common.gdshaderinc"

uniform float life = 120.0;      // seconds until a print has filled in

varying float v_age;
varying float v_kind;

void vertex() {
	v_age = look_time - INSTANCE_CUSTOM.x;
	v_kind = INSTANCE_CUSTOM.y;
}

void fragment() {
	vec2 p = UV - 0.5;           // PlaneMesh UV: v grows towards +z, so the toe (local -z) is at p.y < 0
	p.y = -p.y;
	float sole = 1.0 - smoothstep(0.75, 1.0, length((p - vec2(0.0, 0.13)) / vec2(0.40, 0.33)));
	float heel = 1.0 - smoothstep(0.75, 1.0, length((p + vec2(0.0, 0.29)) / vec2(0.30, 0.19)));
	float tyre = (1.0 - smoothstep(0.55, 1.0, abs(p.x) * 2.0)) * (0.75 + 0.25 * step(0.5, fract(UV.y * 5.0)));   // tread
	float shape = mix(max(sole, heel), tyre, v_kind);
	float k = shape * (1.0 - smoothstep(life * 0.55, life, v_age)) * smoothstep(0.10, 0.35, look_snow);
	ALBEDO = mix(vec3(1.0), vec3(0.62, 0.69, 0.83), k);
}
