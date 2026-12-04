// Krenzler Field's turf, markings, goals, grandstand and press box (tools/outdoor/krenzler.gd), in the look. As
// src/krenzler.js: one flat-colour mesh that keeps 0.9 of the snow. The old game lifted the flat turf and lines off
// the ground with a polygon offset; here each flat layer is pulled toward the camera along the view ray by a small
// fraction of its distance (as shaders/ground.gdshader does), above every ground layer.
//   COLOR.rgb: linear colour.  UV.x: depth layer (0 solid parts; 1 turf, 2 mown bands, 3 lines).
shader_type spatial;

#include "res://shaders/look.gdshaderinc"

void vertex() {
	LOOK_VERTEX
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz *= 1.0 - (UV.x > 0.5 ? 0.0036 + UV.x * 0.0004 : 0.0);
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	vec3 n = look_world_normal(NORMAL, INV_VIEW_MATRIX);
	LookOut o = look_surface(COLOR.rgb, n, look_wp, CAMERA_POSITION_WORLD, vec3(0.0), 0.9);
	LOOK_FRAGMENT(o)
}

void light() { LOOK_LIGHT }
