// The light strips in the East 14th Street pavement (src/playhouse.js): 0x9fe8ff, unlit, see-through, 0.18 strong
// by day and 0.93 at full night. No fog.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

global uniform float night;

void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz *= 1.0 - 0.0045;                // above the ground layers and the pavers (shaders/ground.gdshader)
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	ALBEDO = vec3(0.624, 0.910, 1.0);
	ALPHA = 0.18 + 0.75 * night;
}
