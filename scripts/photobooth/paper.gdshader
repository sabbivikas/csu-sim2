shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D print_image : source_color, filter_linear;
uniform float height;
uniform float feed : hint_range(0.0, 1.0);
void vertex() {
	VERTEX.y += height * (1.0 - feed);
}
void fragment() {
	if (UV.y < 1.0 - feed) discard;
	ALBEDO = texture(print_image, UV).rgb;
}
