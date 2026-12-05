// Downtown's seasonal lights (stage 5): shaders/prop.gdshader with one change. A face whose glow is above 1 (a
// coloured light: the holiday tree, the lights in the Square's trees, the tunnels, the rink's edge lights) glows
// only while `lit` is up and it is dark, not all day. scripts/downtown/downtown.gd puts this material on a seasonal
// chunk's props and sets `lit` from the clock (the lights' evening hours).
//   COLOR.rgb: linear colour.  UV.x: 0 none; 0..1 warm lamp light at night; above 1: its own colour at UV.x - 1
//   while lit.  UV.y: 1 minus how much snow it keeps.
shader_type spatial;

#include "res://shaders/look.gdshaderinc"

uniform float lit = 1.0;

void vertex() { LOOK_VERTEX }

void fragment() {
	vec3 col = COLOR.rgb;
	float g = UV.x;
	vec3 emit = vec3(0.0);
	if (g > 1.0) emit = look_enc(col) * (g - 1.0) * lit * night;
	else if (g > 0.0) emit = vec3(1.0, 0.80, 0.50) * g * night;
	vec3 n = look_world_normal(NORMAL, INV_VIEW_MATRIX);
	LookOut o = look_surface(col, n, look_wp, CAMERA_POSITION_WORLD, emit, 1.0 - UV.y);
	LOOK_FRAGMENT(o)
}

void light() {
	LOOK_LIGHT
}
