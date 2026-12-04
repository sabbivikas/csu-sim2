// The glass panes of the Innerlink sky bridges (tools/outdoor/skybridges.gd), as the three.js game drew them
// (src/innerlink.js): MeshBasicMaterial 0x9fc4d8, opacity 0.28, double sided, no depth write, unlit, no fog (the old
// game had no scene fog, so a basic material was never fogged). The look is the old game's own invention.
// Unshaded ALBEDO reaches the screen as written (display space), and the blend happens in display space like
// three.js did, so the sRGB value goes in directly.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

void fragment() {
	ALBEDO = vec3(0.624, 0.769, 0.847);   // 0x9fc4d8
	ALPHA = 0.28;
}
