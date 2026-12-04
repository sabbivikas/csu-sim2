// The soft halo round the chandelier at night (src/playhouse.js): a 17 m camera-facing sprite, additive, a radial
// gradient (255,226,170) a 0.9 at the centre -> (255,200,120) a 0.28 at 0.4 -> (255,190,100) a 0 at the edge,
// 0.75 strong at full night, gone by day. No fog.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

global uniform float night;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	if (night < 0.03) discard;
	float r = clamp((length(UV - 0.5) * 2.0 - 0.0625) / 0.9375, 0.0, 1.0);   // canvas gradient from r 4 to 64 of 64
	vec3 c = r < 0.4 ? mix(vec3(1.0, 0.886, 0.667), vec3(1.0, 0.784, 0.471), r / 0.4) : mix(vec3(1.0, 0.784, 0.471), vec3(1.0, 0.745, 0.392), (r - 0.4) / 0.6);
	float a = r < 0.4 ? mix(0.9, 0.28, r / 0.4) : mix(0.28, 0.0, (r - 0.4) / 0.6);
	ALBEDO = c * a * 0.75 * night;
}
