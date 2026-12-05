shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 seat : source_color;
uniform float detail_distance;
uniform int occupancy;
uniform bool phone;
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 base = world_pos - vec3(0.0, UV.y * 1.43, 0.0);
	if (distance(base, CAMERA_POSITION_WORLD) < detail_distance) { discard; }
	float x = abs(fract(UV.x) - 0.5);
	float y = UV.y * 1.43;
	int n = int(floor(UV.x));
	bool occupied = (!phone || n % 3 != 0) && (n * 37 + 13) % 50 < occupancy * 4;
	vec3 col = seat.rgb;
	if (occupied && y > 1.08 && y < 1.37 && x < 0.21) {
		col = mix(vec3(0.43,0.30,0.22),vec3(0.77,0.57,0.44),float(n % 3)*0.5);
	} else if (occupied && y > 0.46 && y < 1.09 && x < 0.37) {
		int palette = (n * 7 + n / 9) % 4;
		if (palette == 1) { col = mix(col,vec3(0.85),0.23); }
		if (palette == 2) { col = vec3(0.78,0.73,0.61); }
		if (palette == 3) { col = vec3(0.32,0.39,0.46); }
	} else if (x > 0.44 || y < 0.36 || y > 0.85) { discard; }
	ALBEDO = col * 0.88;
}
