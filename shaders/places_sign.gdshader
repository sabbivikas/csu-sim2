// Place name signs (tools/outdoor/places.gd), in the look (shaders/look.gdshaderinc). As the three.js game drew them
// (src/places.js): the sign board is lit like any wall by day and glows in its own colour at night
// (lookEmit += colour * night * 0.85, added after fog). Snow never settles on a sign face.
//   COLOR.rgb: linear colour.   UV.x: how much it glows at night (1 for the boards).
shader_type spatial;

#include "res://shaders/look.gdshaderinc"

void vertex() { LOOK_VERTEX }

void fragment() {
	vec3 col = COLOR.rgb;
	vec3 emit = col * night * 0.85 * UV.x;
	vec3 n = look_world_normal(NORMAL, INV_VIEW_MATRIX);
	LookOut o = look_surface(col, n, look_wp, CAMERA_POSITION_WORLD, emit, 0.0);
	LOOK_FRAGMENT(o)
}

void light() { LOOK_LIGHT }
