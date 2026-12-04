shader_type spatial;
// Flat ground layers (ground plane, areas, walks, roads) in the three.js game's look (src/world.js GROUND_ALBEDO,
// ASPHALT, PAVING): break-up at three scales in world space, asphalt patches and cracks, 1.5 m concrete slabs.
// Coplanar layers are kept apart by moving each layer's vertices towards the camera along the view ray by a small
// fraction of their distance: the picture does not move, only the depth does, so later layers win at any distance.

#include "res://shaders/look.gdshaderinc"

uniform float layer = 0.0;              // 0 ground plane, 1 areas, 2 roads, 3 walks and road lines
uniform vec4 albedo = vec4(1.0);        // linear (Compatibility does not decode source_color set from script)

void vertex() {
	LOOK_VERTEX
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz *= 1.0 - layer * 0.0008;
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	vec3 wp = look_wp;
	vec3 col = COLOR.rgb * albedo.rgb;      // vertex colours are already linear (tools/build_world.gd _tri)
	float gA = look_lat(wp.xz / 1500.0), gB = look_lat(wp.xz / 210.0 + 0.37);
	float gC = look_noi(wp.xz / 9.0).y;
	col *= 0.90 + 0.12 * gA + 0.08 * gB + 0.05 * gC;
	float dist = length(wp - CAMERA_POSITION_WORLD);
	float keep = layer < 0.5 ? 0.85 : 1.0;
	if (layer > 1.5 && layer < 2.5) {       // asphalt: newer and older patches, grain and cracks near the camera
		keep = 0.42;
		float near_g = 1.0 - smoothstep(40.0, 180.0, dist);
		float patch_a = look_lat(wp.xz / 37.0 + 0.11), grain = look_noi(wp.xz / 1.7).y;
		float crack = look_noi(wp.xz / 6.0 + 0.3).x;
		col *= 0.92 + 0.16 * smoothstep(0.55, 0.75, patch_a) + (grain - 0.5) * 0.10 * near_g
			- smoothstep(0.47, 0.5, crack) * smoothstep(0.53, 0.5, crack) * 0.18 * near_g;
	} else if (layer > 2.5) {               // paving: concrete slabs with joints (not the yellow centre line)
		keep = 0.68;
		if (col.r > 0.5 && col.b > 0.3) {
			vec2 q = wp.xz / 1.5, fwq = fwidth(q);
			vec2 e = abs(fract(q) - 0.5) * 2.0;
			float j = max(smoothstep(0.93 - fwq.x * 2.0, 0.97, e.x), smoothstep(0.93 - fwq.y * 2.0, 0.97, e.y));
			float near_p = 1.0 - smoothstep(25.0, 90.0, dist);
			vec2 sid = floor(q);
			float tint = fract(sin(dot(sid, vec2(12.9898, 78.233))) * 43758.5453);
			col *= 1.0 - j * 0.16 * near_p + (tint - 0.5) * 0.05 * near_p;
		}
	}
	LookOut o = look_surface(col, vec3(0.0, 1.0, 0.0), wp, CAMERA_POSITION_WORLD, vec3(0.0), keep);
	if (layer > 1.5) look_puddles(o, wp, CAMERA_POSITION_WORLD, keep);    // rain pools on hard ground (roads, walks)
	LOOK_FRAGMENT(o)
}

void light() { LOOK_LIGHT }
