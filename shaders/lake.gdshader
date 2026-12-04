// Lake Erie, as in the three.js game (src/setting.js): flat water with slow patches of wind on it and the sky
// showing at a shallow angle. No snow.
shader_type spatial;

#include "res://shaders/look.gdshaderinc"

uniform vec4 albedo = vec4(0.0437, 0.2086, 0.3813, 1.0);   // 0x3b7ea6, linear

void vertex() {
	LOOK_VERTEX
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz *= 1.0 - 0.0024;                     // above the ground layers (shaders/ground.gdshader)
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	vec3 wp = look_wp;
	vec3 col = albedo.rgb * (0.84 + 0.30 * look_lat(wp.xz / 520.0 + look_cloud_off * 4.0));
	vec3 emit = pow(1.0 - max(normalize(CAMERA_POSITION_WORLD - wp).y, 0.0), 5.0) * look_horizon * 0.3;
	LookOut o = look_surface(col, vec3(0.0, 1.0, 0.0), wp, CAMERA_POSITION_WORLD, emit, 0.0);
	LOOK_FRAGMENT(o)
}

void light() { LOOK_LIGHT }
