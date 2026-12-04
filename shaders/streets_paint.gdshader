// Paint on the road (tools/outdoor/streets.gd): white lane dashes, stop bars, zebra crossings and the green bike
// lanes, in the look like every prop (shaders/prop.gdshader: COLOR linear, UV.y = 1 - snow kept). The three.js game
// lifted them 4.5 cm and used polygonOffset; here they also pull towards the camera by a fraction of their distance,
// above every ground layer (shaders/ground.gdshader uses i * 0.0008, layers 0..3), so they win from high cameras too.
shader_type spatial;

#include "res://shaders/look.gdshaderinc"

void vertex() {
	LOOK_VERTEX
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz *= 1.0 - 0.0032;
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	LookOut o = look_surface(COLOR.rgb, vec3(0.0, 1.0, 0.0), look_wp, CAMERA_POSITION_WORLD, vec3(0.0), 1.0 - UV.y);
	LOOK_FRAGMENT(o)
}

void light() { LOOK_LIGHT }
