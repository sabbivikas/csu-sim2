// styles: tiles 1–4 contain stripe, plaid, geometric print and scarf weave.
uniform sampler2D styles_fabric : filter_nearest, repeat_disable;
vec3 styles_cloth(vec3 color, vec3 rest, float tile) {
	if (tile < 0.5) return color;
	vec2 uv = fract(vec2(rest.x + rest.z, rest.y) * 6.0);
	vec2 pixel = floor(uv * 16.0) + vec2(0.5);
	vec2 at = vec2((16.0 * (tile - 1.0) + pixel.x) / 64.0, pixel.y / 16.0);
	return color * texture(styles_fabric, at).r;
}
