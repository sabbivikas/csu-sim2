// Bulb lettering (tools/outdoor/playhouse.gd): the rooftop sign's two lines and the marquee blades' names, each
// letter a grid of small always-lit bulbs. Unlit, in the vertex colour (the old game drew these as an unlit
// texture, src/playhouse.js). COLOR.rgb: linear colour.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

void fragment() {
	vec3 c = COLOR.rgb;
	ALBEDO = mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c));   // display space
}
