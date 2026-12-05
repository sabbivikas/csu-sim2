// Tile rows run along the grain. Use explicit gradients across tile boundaries.
uniform sampler2D wardrobe2_weave : filter_linear, repeat_disable;
vec3 wardrobe2_surface(vec3 dye, vec3 rest, float textile) {
	if (textile < 0.5) return dye;
	vec2 grain = vec2(rest.x + rest.z * .64, rest.y);
	vec2 tile = fract(grain * 6.0);
	float value = texture(wardrobe2_weave,vec2((textile-1.0+(tile.x*31.0+.5)/32.0)/7.0,(tile.y*31.0+.5)/32.0)).r;
	float fade = clamp(1.3-length(fwidth(grain))*110.0,0.0,1.0);
	vec3 cloth = dye * mix(.90,.54+.58*value,fade);
	if (textile < 1.5) {
		float wash = pow(.5+.5*cos(rest.y*17.0+sin(rest.x*31.0)),3.0);
		cloth = cloth*(.94+.10*wash)+vec3(.002,.003,.005)*wash;
	}
	return cloth;
}
