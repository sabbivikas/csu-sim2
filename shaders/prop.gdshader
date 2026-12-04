// Street furniture and other small props built by rule (tools/outdoor/*.gd), in the look (shaders/look.gdshaderinc).
// One material for all of them, so a tile's props of one kind merge into a single mesh or MultiMesh.
//   COLOR.rgb: linear colour (tools/outdoor/prop_kit.gd converts from sRGB hex).
//   UV.x: light it gives off. 0 none; 0..1 glows warm lamp light (1.0, 0.80, 0.50) at night only, at that
//         strength (lamp heads); above 1: always glows in its own colour at UV.x - 1 (signal lamps, lit signs).
//   UV.y: 1 minus how much snow it keeps (0: settles like any surface; 1: never, e.g. lamp heads, sign faces).
//   receive_shadows: false for things the three.js game let cast but not receive shadows (lamp posts): their
//   sunward faces would otherwise drop to the navy shade tone inside a building's shadow. Cloud shadows still apply.
shader_type spatial;

#include "res://shaders/look.gdshaderinc"

uniform bool receive_shadows = true;

void vertex() { LOOK_VERTEX }

void fragment() {
	vec3 col = COLOR.rgb;
	float g = UV.x;
	vec3 emit = vec3(0.0);
	if (g > 1.0) emit = look_enc(col) * (g - 1.0);
	else if (g > 0.0) emit = vec3(1.0, 0.80, 0.50) * g * night;
	vec3 n = look_world_normal(NORMAL, INV_VIEW_MATRIX);
	LookOut o = look_surface(col, n, look_wp, CAMERA_POSITION_WORLD, emit, 1.0 - UV.y);
	LOOK_FRAGMENT(o)
}

void light() {
	if (receive_shadows) {
		LOOK_LIGHT
	} else {            // LOOK_LIGHT without ATTENUATION (the shadow map)
		vec3 add = max(look_d_lit - look_d_shade, vec3(0.0)) * look_k;
		SPECULAR_LIGHT += look_split > 0.5 ? look_dec(add) : look_dec(look_d_shade + add) - look_dec(look_d_shade);
	}
}
