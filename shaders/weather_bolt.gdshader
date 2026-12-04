// A lightning bolt (the three.js game's src/storm.js): thin lines from the cloud base to the ground, added on top
// of the picture, gone in a third of a second. scripts/features/weather.gd rebuilds the lines for each strike.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform float opacity = 0.0;

void fragment() {
	ALBEDO = vec3(0.902, 0.929, 1.0) * opacity;    // 0xe6edff
}
