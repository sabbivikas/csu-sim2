// Playhouse Square's painted parts (tools/outdoor/playhouse.gd): chandelier arms and bands, arches, marquees, the
// sign's lattice, planters and benches. As src/playhouse.js lit them: lit like any surface by day; at night a part
// glows in its own colour at glow * 0.55, except the sign's lattice (glow exactly 1), which glows in the frame tint
// (purple by default; the real frame colour changes for events, research/playhouse-square.md).
//   COLOR.rgb: linear colour.  UV.x: glow (old per-vertex `glow`).  UV.y: 1 minus how much snow it keeps.
shader_type spatial;

#include "res://shaders/look.gdshaderinc"

const vec3 FRAME_TINT = vec3(0.3231, 0.0782, 0.6308);   // 0x9a4fd0, linear

void vertex() { LOOK_VERTEX }

void fragment() {
	vec3 col = COLOR.rgb;
	float g = UV.x;
	vec3 emit = (g > 0.95 && g < 1.05 ? FRAME_TINT * 0.9 : col * g * 0.55) * night;
	vec3 n = look_world_normal(NORMAL, INV_VIEW_MATRIX);
	LookOut o = look_surface(col, n, look_wp, CAMERA_POSITION_WORLD, emit, 1.0 - UV.y);
	LOOK_FRAGMENT(o)
}

void light() { LOOK_LIGHT }
