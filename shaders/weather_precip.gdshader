// Rain and snow (the three.js game's src/precip.js): particles in a box that follows the camera. Each wraps around
// inside the box, so a few thousand fill everything you can see; they ride the wind (look_wind). No particle
// system: one static mesh of quads (scripts/features/weather.gd _precip_mesh), moved entirely in this vertex
// shader, so it costs one draw call and nothing per frame on the CPU (GPU particles are not used: the Compatibility
// renderer's are CPU-fed on WebGL 2).
//   VERTEX: the particle's seed, three numbers in 0..1 (the same for its four corners).
//   UV: the corner, x -1 or 1 across, y 0 or 1 along.  UV2.x: the particle's index / count.
// Snow: flakes are real sizes (2-7 cm clumps) drawn in perspective, so near ones are big and soft and far ones are
// specks never smaller than 1.3 px. They fall slowly, slide with the wind and wander on their own slow spiral.
// Rain: fast streaks slanted by the wind, one pixel wide, longer and brighter when near.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;

#include "res://shaders/look_common.gdshaderinc"

uniform float snow = 0.0;            // 0 rain, 1 snow
uniform float amount = 0.0;          // 0..1: light falls draw fewer particles, not fainter ones
uniform vec3 box = vec3(60.0, 30.0, 60.0);
uniform float px_per_m = 600.0;      // screen pixels per metre at 1 m away (weather.gd sets it from the camera; the
                                     // VIEWPORT_SIZE built-in read as about 0 in the vertex stage here)

varying float v_alpha;
varying float v_soft;
varying vec2 v_corner;
varying float v_px;

void vertex() {
	vec3 seed = VERTEX;
	vec3 cam = CAMERA_POSITION_WORLD;
	float t = mod(look_time, 3000.0);      // keeps the float exact; one invisible reshuffle every 50 minutes
	vec2 w = look_wind.xy * look_wind.z;
	vec3 p;
	vec3 vel;
	float size = 0.0;
	if (snow > 0.5) {
		size = 0.02 + 0.05 * seed.z * seed.z;                                      // metres: mostly small, a few big clumps
		float fall = 0.7 + 0.9 * seed.x + size * 6.0;                              // bigger clumps fall a little faster
		vel = vec3(w.x * (3.0 + 4.0 * seed.y), -fall, w.y * (3.0 + 4.0 * seed.y));
		p = seed * box + vel * t;
		float turn = t * (0.5 + seed.y * 0.7);                                     // each flake wanders on its own slow spiral
		p.x += sin(turn + seed.z * 40.0) * (0.35 + seed.x * 0.5) + sin(t * 2.1 + seed.y * 57.0) * 0.12;
		p.z += cos(turn * 0.9 + seed.x * 33.0) * (0.35 + seed.z * 0.5) + cos(t * 1.8 + seed.z * 61.0) * 0.12;
	} else {
		float fall = 9.0 + 4.0 * seed.x;
		vel = vec3(w.x * 6.0, -fall, w.y * 6.0);
		p = seed * box + vel * t;
	}
	p = mod(p - cam, box) - box * 0.5 + cam;                                       // wrap in a box around the camera
	vec3 vc = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	float dist = max(-vc.z, 0.05);
	float far = 1.0 - smoothstep(box.x * 0.33, box.x * 0.5, length(p - cam));
	bool show = UV2.x < amount * 1.15 && vc.z < -0.1;
	v_corner = UV;
	if (snow > 0.5) {
		float px = size * px_per_m / dist;
		float r = clamp(px, 1.3, 46.0) * 0.5 * dist / px_per_m;                    // half the drawn size, metres
		v_px = px;
		v_soft = smoothstep(4.0, 26.0, px);                                        // flakes close to the eye go out of focus
		v_alpha = far * smoothstep(0.25, 1.2, dist) * mix(0.95, 0.42, v_soft) * min(1.0, px / 1.3);
		VERTEX = vc + vec3(UV.x, UV.y * 2.0 - 1.0, 0.0) * r;
	} else {
		vec3 tail = p - normalize(vel) * (0.55 + 0.5 * seed.z);
		vec3 vt = (VIEW_MATRIX * vec4(tail, 1.0)).xyz;
		vec3 along = vt - vc;
		vec3 end = mix(vc, vt, UV.y);
		vec2 side = normalize(vec2(-along.y, along.x) + vec2(1e-5, 0.0));          // across the streak, on screen
		float half_w = 0.5 * max(-end.z, 0.05) / px_per_m;                         // one pixel wide
		VERTEX = end + vec3(side * UV.x * half_w, 0.0);
		v_soft = 0.0;
		v_px = 0.0;
		v_alpha = far * mix(0.22, 0.6, 1.0 - smoothstep(2.0, 18.0, dist));
	}
	POSITION = show ? PROJECTION_MATRIX * vec4(VERTEX, 1.0) : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	float a;
	vec3 col;
	if (snow > 0.5) {
		float r = length(vec2(v_corner.x, v_corner.y * 2.0 - 1.0));
		a = 1.0 - smoothstep(mix(0.55, 0.05, v_soft), 1.0, r);                    // crisp speck far away, soft blob up close
		a = mix(1.0, a, smoothstep(2.0, 4.0, v_px));          // a GL point that small covers its pixel; a quad's corners would not
		col = vec3(0.95, 0.96, 0.99) * (1.0 - 0.5 * night);
	} else {
		a = 1.0;
		col = mix(look_horizon, vec3(0.92, 0.95, 1.0), 0.55) * (1.0 - 0.5 * night);
	}
	col += look_flash * vec3(0.5, 0.55, 0.7);
	if (a * v_alpha < 0.01) discard;
	ALBEDO = col;
	ALPHA = a * v_alpha;
}
