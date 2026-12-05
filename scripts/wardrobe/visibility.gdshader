// Only the QA fixture installs this material, after the timed run.
shader_type spatial;
render_mode unshaded, fog_disabled;
uniform sampler2D bones : filter_nearest, repeat_disable;
uniform bool inverted = false;
varying flat vec3 identifier;

mat4 joint(int bone, int row) {
	return transpose(mat4(texelFetch(bones, ivec2(bone * 3, row), 0),
		texelFetch(bones, ivec2(bone * 3 + 1, row), 0),
		texelFetch(bones, ivec2(bone * 3 + 2, row), 0), vec4(0.0, 0.0, 0.0, 1.0)));
}

void vertex() {
	int row = int(INSTANCE_CUSTOM.r + 0.5);
	int prop = int(UV2.y + 0.5) / 64;
	int held = int(INSTANCE_CUSTOM.a + 0.5) % 8;
	if (prop != 0 && prop != held) VERTEX = vec3(0.0);
	else {
		int i01 = int(UV.x + 0.5), i23 = int(UV.y + 0.5);
		int wq = int(UV2.x + 0.5);
		vec4 w;
		w.w = float(wq / 65536) / 255.0;
		w.z = float((wq / 256) - (wq / 65536) * 256) / 255.0;
		w.y = float(wq - (wq / 256) * 256) / 255.0;
		w.x = 1.0 - w.y - w.z - w.w;
		vec4 p = vec4(VERTEX, 1.0);
		mat4 m = joint(i01 - (i01 / 32) * 32, row) * w.x;
		if (w.y > 0.0) m += joint(i01 / 32, row) * w.y;
		if (w.z > 0.0) m += joint(i23 - (i23 / 32) * 32, row) * w.z;
		if (w.w > 0.0) m += joint(i23 / 32, row) * w.w;
		VERTEX = (m * p).xyz;
	}
	int id = int(INSTANCE_CUSTOM.g + 0.5) - 1;
	identifier = vec3(float(35 + (id % 8) * 25), float(35 + ((id / 8) % 8) * 25),
		float(35 + (id / 64) * 40)) / 255.0;
}
void fragment() {
	ALBEDO = inverted ? vec3(1.0) - identifier : identifier;
}
