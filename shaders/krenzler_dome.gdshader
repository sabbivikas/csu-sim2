// Krenzler Field's winter dome (tools/outdoor/krenzler.gd): a white air-supported pillow over the pitch, shown only
// while the global look_dome is 1 (Nov-Mar, set by scripts/world/sky.gd from the game's date; tiles are static, so
// it is hidden here by discarding). Lit from inside at night (src/krenzler.js: + (0.9, 0.93, 1.0) * night * 0.12).
// Both sides drawn.  COLOR.rgb: linear colour (seam bands).
shader_type spatial;
render_mode cull_disabled;

#include "res://shaders/look.gdshaderinc"

void vertex() { LOOK_VERTEX }

void fragment() {
	if (look_dome < 0.5) discard;
	vec3 n = look_world_normal(NORMAL, INV_VIEW_MATRIX);
	LookOut o = look_surface(COLOR.rgb, n, look_wp, CAMERA_POSITION_WORLD, vec3(0.9, 0.93, 1.0) * night * 0.12, 1.0);
	LOOK_FRAGMENT(o)
}

void light() { LOOK_LIGHT }
