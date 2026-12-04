// One flat colour in the look (shaders/look.gdshaderinc): the placeholder player body until step 7.
//   albedo: LINEAR colour as a Vector4 (a source_color uniform set from GDScript is not decoded in this renderer).
shader_type spatial;

#include "res://shaders/look.gdshaderinc"

uniform vec4 albedo = vec4(1.0);

void vertex() { LOOK_VERTEX }

void fragment() {
	vec3 n = look_world_normal(NORMAL, INV_VIEW_MATRIX);
	LookOut o = look_surface(albedo.rgb, n, look_wp, CAMERA_POSITION_WORLD, vec3(0.0), 0.0);
	LOOK_FRAGMENT(o)
}

void light() { LOOK_LIGHT }
