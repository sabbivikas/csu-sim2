// The GE Chandelier's crystals (tools/outdoor/playhouse.gd), one MultiMesh of octahedra. As src/playhouse.js: each
// crystal sparkles at its own rate (from its position) on look_time; a warm LED glow at night, glints in the sun by day.
shader_type spatial;

#include "res://shaders/look.gdshaderinc"

varying float spark;

void vertex() {
	LOOK_VERTEX
	vec3 ip = MODEL_MATRIX[3].xyz;        // this crystal's position (MODEL_MATRIX includes the instance transform)
	spark = 0.5 + 0.5 * sin(look_time * (1.6 + fract(ip.x * 7.13) * 5.0) + ip.y * 40.0 + ip.z * 17.0);
}

void fragment() {
	vec3 col = vec3(0.8879, 0.9216, 0.956);   // 0xf2f6fa, linear
	vec3 emit = vec3(1.0, 0.85, 0.6) * (0.06 + 1.15 * night) * (0.35 + 0.65 * spark * spark)
		+ vec3(0.9, 0.95, 1.0) * (1.0 - night) * pow(spark, 12.0) * 0.6;
	vec3 n = look_world_normal(NORMAL, INV_VIEW_MATRIX);
	LookOut o = look_surface(col, n, look_wp, CAMERA_POSITION_WORLD, emit, 0.0);
	LOOK_FRAGMENT(o)
}

void light() { LOOK_LIGHT }
