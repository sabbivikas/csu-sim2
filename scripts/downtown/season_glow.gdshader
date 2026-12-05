// Downtown's seasonal coloured floodlight (stage 5): a thin shell just outside a building's lit top that adds its
// vertex colour at night and nothing by day. Used for the Terminal Tower's red and green December crown
// (tools/downtown/build_downtown.gd _season_crown; shown in its dates by scripts/downtown/seasons.gd).
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;

global uniform float night;
uniform float strength = 0.6;

void fragment() {
	ALBEDO = COLOR.rgb * night * strength;
}
