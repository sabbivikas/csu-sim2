// Window and vision-panel glass from the furnishing kit (tools/interiors/kit.gd): see-through, slightly tinted,
// a faint sheen that grows at grazing angles, darker and more reflective at night (the room shows in it).
// Same vertex layout as shaders/prop.gdshader: COLOR.rgb linear tint; UV unused.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

#include "res://shaders/look_common.gdshaderinc"

void fragment() {
	vec3 v = normalize(VIEW);
	float fres = pow(1.0 - abs(dot(NORMAL, v)), 3.0);
	vec3 tint = look_enc(COLOR.rgb);
	ALBEDO = mix(tint, vec3(0.92, 0.95, 1.0), fres * 0.6);
	ALPHA = clamp(0.16 + 0.12 * night + fres * 0.5, 0.0, 0.85);
}
