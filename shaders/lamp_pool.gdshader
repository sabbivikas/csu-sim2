// The warm pool of light under a campus lamp at night, as the three.js game drew it (src/world.js): a 15 m additive
// radial gradient on the ground, 0.6 strong at full night, gone by day.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

global uniform float night;

void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz *= 1.0 - 0.004;                 // above every ground layer (shaders/ground.gdshader)
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;     // 0 centre .. 1 edge
	// canvas gradient stops: 0 -> (255,205,130) a 1; 0.35 -> (255,190,110) a 0.45; 1 -> (255,180,100) a 0
	vec3 c = r < 0.35 ? mix(vec3(1.0, 0.804, 0.51), vec3(1.0, 0.745, 0.431), r / 0.35) : mix(vec3(1.0, 0.745, 0.431), vec3(1.0, 0.706, 0.392), (r - 0.35) / 0.65);
	float a = r < 0.35 ? mix(1.0, 0.45, r / 0.35) : mix(0.45, 0.0, clamp((r - 0.35) / 0.65, 0.0, 1.0));
	ALBEDO = c * a * 0.6 * night;
	if (night < 0.03) discard;
}
