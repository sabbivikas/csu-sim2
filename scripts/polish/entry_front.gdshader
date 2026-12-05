// polish: same lighting as prop.gdshader. On the combined door-and-awning mesh,
// remove legacy door slabs within the active doorway. Preserve the awnings above them.
shader_type spatial;
#include "res://shaders/look.gdshaderinc"
void vertex() { LOOK_VERTEX }
void fragment() {
	if (look_wp.y < 2.22) {
		LOOK_PORTAL
	}
	vec3 n = look_world_normal(NORMAL, INV_VIEW_MATRIX);
	LookOut o = look_surface(COLOR.rgb, n, look_wp, CAMERA_POSITION_WORLD, vec3(0.0), 1.0 - UV.y);
	LOOK_FRAGMENT(o)
}
void light() { LOOK_LIGHT }
