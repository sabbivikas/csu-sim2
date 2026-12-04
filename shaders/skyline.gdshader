// The downtown skyline beyond the map, as in the three.js game (src/setting.js): painted massing read through the
// haze, with a window grid that melts into a tone far away and rooms lit at night. Shapes are approximate.
shader_type spatial;

#include "res://shaders/look.gdshaderinc"

uniform float label = 1.0;   // reference label for the ?labels debug view: 0 no reference, 1 approximate, 2 verified

void vertex() { LOOK_VERTEX }

void fragment() {
	vec3 wp = look_wp;
	vec2 sc = vec2((wp.x + wp.z) / 3.6, wp.y / 4.0), sf = fract(sc), sid = floor(sc);
	float seen = clamp(1.0 - max(fwidth(sc.x), fwidth(sc.y)) * 1.5, 0.0, 1.0);
	float win = step(0.3, sf.x) * step(0.35, sf.y) * step(4.0, wp.y);
	float room = fract(dot(sid, vec2(0.1031, 0.11369)) * 43.7 + sid.x * sid.y * 0.37);
	float lit = mix(0.22, win * step(0.55, room), seen);
	vec3 col = mix(COLOR.rgb, vec3(0.07, 0.09, 0.12), mix(0.2, win * 0.55, seen));
	vec3 emit = vec3(1.0, 0.74, 0.45) * lit * night * 0.7;
	vec3 n = look_world_normal(NORMAL, INV_VIEW_MATRIX);
	if (look_labels > 0.5) { col = look_label_tint(label); emit = vec3(0.0); }   // debug view (?labels)
	LookOut o = look_surface(col, n, wp, CAMERA_POSITION_WORLD, emit, 1.0);
	LOOK_FRAGMENT(o)
}

void light() { LOOK_LIGHT }
