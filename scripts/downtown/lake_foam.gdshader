// The water against a quay wall, a pier or breakwater rock (downtown stage 3; mesh "Foam" of dt_lake.scn):
// a thin strip lying on the lake, lighter where the swell laps the wall. COLOR.a is 1 at the wall and 0 at the
// strip's outer edge. None under winter ice (`ice`, set with the water's by scripts/downtown/lake.gd).
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;

#include "res://shaders/look_common.gdshaderinc"

uniform float ice = 0.0;

varying vec3 wp;

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	float along = look_noi(wp.xz / 5.3 + vec2(look_time * 0.021, 0.0)).x;
	float lap = 0.5 + 0.5 * sin(look_time * 0.9 + along * 9.0 + wp.x * 0.11 + wp.z * 0.07);
	float reach = mix(0.25, 0.80, lap) * (0.55 + 0.45 * clamp(look_wind.z, 0.0, 1.0));
	float a = smoothstep(1.0 - reach, 1.0 - reach * 0.35, COLOR.a) * (0.45 + 0.35 * along);
	a *= 1.0 - smoothstep(0.05, 0.3, ice);
	a *= 1.0 - smoothstep(180.0, 420.0, length(wp - CAMERA_POSITION_WORLD));
	vec3 lit = mix(look_shade_mul * 1.6 + 0.05, look_sun_tint, 0.75) * vec3(0.78, 0.84, 0.86);
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	EMISSION = look_apply_fog(look_enc(lit), wp, CAMERA_POSITION_WORLD);      // display space, as the look writes it
	ALPHA = a;
}
