// The distant city as the lake sees it (downtown stage 3): a copy of dt_far_city's mesh that only the mirror camera
// draws (scripts/downtown/lake.gd: a camera under the water, looking up), flat walls in the look's two tones and
// fog. Any camera above the water throws every vertex away, so the copy costs the main view one empty draw.
shader_type spatial;
render_mode cull_disabled;

#include "res://shaders/look.gdshaderinc"

uniform float water_y = -1.2;

void vertex() {
	LOOK_VERTEX
	POSITION = CAMERA_POSITION_WORLD.y > water_y ? vec4(2.0, 2.0, 2.0, 1.0) : PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
}

void fragment() {
	vec3 n = look_world_normal(NORMAL, INV_VIEW_MATRIX);
	// rooms lit at night, roughly: the water breaks them up anyway
	float wall = step(abs(n.y), 0.5);
	vec2 cell = floor(vec2(dot(look_wp.xz, vec2(0.71, 0.71)) / 3.4, look_wp.y / 3.6));
	float on = step(0.72, fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453));
	vec3 emit = vec3(1.0, 0.82, 0.55) * on * wall * night * 0.8 * step(4.0, look_wp.y);
	LookOut o = look_surface(COLOR.rgb, n, look_wp, CAMERA_POSITION_WORLD, emit, 0.0);
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	EMISSION = mix(o.shade, o.lit, o.k);
}
