// Grass around the camera (tools/outdoor/flora.gd), as the three.js game drew it (src/flora.js pickGrass and its
// grass shader): one tuft per 0.4 m cell within 28 m, jittered, sized and spun by a hash of the cell, so tufts never
// move as you walk; only where the lawn mask says lawn (lawns and woods, minus roads, paths and buildings). Clumps
// are taller and dry patches paler; blades bend downwind, tips most, a gust front flattens the lawn as it passes;
// by night they darken to the lawn's colour; snow buries all but the tips, which turn to straw; deep snow (look_snow over 0.6) buries the lot (a change from
// flora.js, whose tips stayed up through any depth of snow). Lit like the ground it grows from.
// One instance is a patch of 8 x 8 tufts (UV2: the tuft's cell in the patch); its origin names the patch's 3.2 m block
// (scripts/world/streamer.gd lists the blocks with lawn near look_focus; tools/outdoor/flora.gd bakes which have lawn). Each tile draws only the tufts that fall inside it, from its own crop of the lawn mask.
shader_type spatial;
render_mode cull_disabled, skip_vertex_transform;   // receives shadows like the ground (the look's light pass assumes it)

#include "res://shaders/look.gdshaderinc"

// flora.js RADIUS and STEP: 28 m and 0.4 m on desktop, 20 m and 0.62 m on phones (look_phone). A patch wholly outside the disc
// or this tile is dropped before any per-tuft work. (flora.js drew phone grass from a 1024 px mask; this one is 2048 px, so lawn edges are a little finer.)
const float HALF = 1200.0;     // the lawn mask covers 2400 m ...
const float S = 2048.0 / 2400.0;   // ... at 2048 px

uniform sampler2D mask : filter_nearest, repeat_disable;
uniform ivec2 mask_origin;
uniform ivec2 mask_size;
uniform vec2 tile_min;
uniform vec2 tile_max;
varying vec3 grass_tint;

uint cell_hash(int i, int j) {   // flora.js: Math.imul(i, 374761393) + Math.imul(j, 668265263), then mixed
	uint h = uint(i) * 374761393u + uint(j) * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return h ^ (h >> 16u);
}

float smooth_noise(float x, float z) {   // flora.js smoothNoise: value noise on the same hash
	float xi = floor(x), zi = floor(z), fx = x - xi, fz = z - zi;
	int i = int(xi), j = int(zi);
	float u = fx * fx * (3.0 - 2.0 * fx), v = fz * fz * (3.0 - 2.0 * fz);
	float a = float(cell_hash(i, j)) / 4294967296.0, b = float(cell_hash(i + 1, j)) / 4294967296.0;
	float c = float(cell_hash(i, j + 1)) / 4294967296.0, d = float(cell_hash(i + 1, j + 1)) / 4294967296.0;
	return (a * (1.0 - u) + b * u) * (1.0 - v) + (c * (1.0 - u) + d * u) * v;
}

void vertex() {
	bool phone = look_phone > 0.5;
	float R = phone ? 20.0 : 28.0;
	float STEP = phone ? 0.62 : 0.4;
	vec3 f = look_focus;
	// The instance's origin (with the tile node's position added by MODEL_MATRIX) is the patch's block: 8 x 8 cells
	// from cell 8 * block. scripts/world/streamer.gd lists only blocks with lawn near the camera.
	int pi = int(round(MODEL_MATRIX[3].x)) * 8;
	int pj = int(round(MODEL_MATRIX[3].z)) * 8;
	vec2 lo = (vec2(float(pi), float(pj)) - 0.5) * STEP, hi = (vec2(float(pi), float(pj)) + 7.5) * STEP;   // the patch's tufts lie in here
	vec2 near_p = clamp(f.xz, lo, hi);
	if (look_snow > 0.95 || dot(near_p - f.xz, near_p - f.xz) > R * R
			|| hi.x < tile_min.x || lo.x >= tile_max.x || hi.y < tile_min.y || lo.y >= tile_max.y) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
		grass_tint = vec3(0.0);
	} else {
		int i = pi + int(UV2.x + 0.5);
		int j = pj + int(UV2.y + 0.5);
		uint h = cell_hash(i, j);
		float x = (float(i) + (float(h & 1023u) / 1023.0 - 0.5)) * STEP;
		float z = (float(j) + (float((h >> 10u) & 1023u) / 1023.0 - 0.5)) * STEP;
		bool show = (x - f.x) * (x - f.x) + (z - f.z) * (z - f.z) <= R * R
			&& x >= tile_min.x && x < tile_max.x && z >= tile_min.y && z < tile_max.y;
		ivec2 px = ivec2(int((x + HALF) * S), int((z + HALF) * S)) - mask_origin;
		show = show && px.x >= 0 && px.y >= 0 && px.x < mask_size.x && px.y < mask_size.y && texelFetch(mask, px, 0).r > 0.5;

		float patch_n = smooth_noise(x / 7.0, z / 7.0), dryness = smooth_noise(x / 19.0 + 40.0, z / 19.0);   // longer in clumps, paler in dry patches
		float k = 0.75 + float((h >> 20u) & 255u) / 255.0 * 0.45;
		float ang = float((h >> 4u) & 255u) / 255.0 * 6.28;
		mat3 rs = mat3(vec3(cos(ang), 0.0, -sin(ang)), vec3(0.0, 1.0, 0.0), vec3(sin(ang), 0.0, cos(ang)))
			* mat3(vec3(k, 0.0, 0.0), vec3(0.0, k * (0.6 + patch_n * 1.1), 0.0), vec3(0.0, 0.0, k));
		vec3 parched = vec3(0.791, 0.716, 0.352);     // 0xe6dca0, linear
		grass_tint = mix(vec3(1.0), parched, max(0.0, dryness - 0.55) * 1.6) * (0.9 + patch_n * 0.2);

		vec3 ip = vec3(x, 0.0, z);
		mat3 to_local = transpose(rs);
		vec3 t = VERTEX;
		// wardrobe2: maintain short turf in the five lawn seating circles.
		float d2 = 1e6;
		d2 = min(d2, dot(ip.xz-vec2(-20.75,-11.49), ip.xz-vec2(-20.75,-11.49)));
		d2 = min(d2, dot(ip.xz-vec2(13.69,-38.38), ip.xz-vec2(13.69,-38.38)));
		d2 = min(d2, dot(ip.xz-vec2(-37.68,-23.22), ip.xz-vec2(-37.68,-23.22)));
		d2 = min(d2, dot(ip.xz-vec2(-43.82,-10.83), ip.xz-vec2(-43.82,-10.83)));
		d2 = min(d2, dot(ip.xz-vec2(-40.01,-28.4), ip.xz-vec2(-40.01,-28.4)));
		t.y *= mix(.10, 1.0, smoothstep(9.0, 23.0, d2));
		t.y *= 1.0 - 0.72 * look_snow;                                                  // snow buries all but the tips
		t.y *= 1.0 - smoothstep(0.6, 0.95, look_snow);    // not in flora.js: deep snow (over 0.6) buries the tips too
		float hgt = t.y, gust = look_wind_gust(ip.xz);
		float force = look_wind.z * (0.22 + 1.15 * gust);                               // a gust front flattens the lawn as it passes
		float flutter = sin(look_time * (5.0 + 4.0 * gust) + ip.x * 2.1 + ip.z * 1.7) * 0.16 * force;
		vec3 wl = normalize(to_local * vec3(look_wind.x, 0.0, look_wind.y));
		float bend = (force * 0.85 + flutter) * hgt * hgt * 2.6;                        // a blade is stiff at the root: tips move most
		vec2 away;
		float press = look_feet_press(ip, away);                                        // the player's feet push blades aside (flora.js)
		vec3 away_l = to_local * vec3(away.x, 0.0, away.y);                             // a rotation: stays unit length (or zero)
		t.xz += wl.xz * bend + vec2(-wl.z, wl.x) * flutter * hgt * 0.5 + away_l.xz * press * hgt * 1.2;
		t.y = max(t.y - bend * bend * 1.2 - press * hgt * 0.55, 0.0);                   // bending lays a blade over; it does not stretch
		t *= 1.0 - smoothstep(R * 0.7, R * 0.97, distance(ip.xz, f.xz));

		vec3 wp = ip + rs * t;
		look_wp = wp;
		VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz;
		NORMAL = mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0);
		POSITION = show ? PROJECTION_MATRIX * vec4(VERTEX, 1.0) : vec4(2.0, 2.0, 2.0, 1.0);
	}
}

void fragment() {
	vec3 wp = look_wp;
	vec3 col = COLOR.rgb * grass_tint;
	// Not in flora.js: by night the blades take the lawn's own colour (0x6c9846), tips as light as the lawn and roots
	// darker, so they never glow brighter than the ground they grow from (the tuft colours are lighter than the lawn).
	float shade = clamp(look_luma(COLOR.rgb) / look_luma(vec3(0.392, 0.630, 0.125)), 0.6, 1.0);   // 0xa8d064 tip = 1
	col = mix(col, vec3(0.150, 0.314, 0.061) * shade * grass_tint, night);
	float gA = look_lat(wp.xz / 1500.0), gB = look_lat(wp.xz / 210.0 + 0.37);     // the ground's own break-up
	float gC = look_noi(wp.xz / 9.0).y;
	col *= 0.90 + 0.12 * gA + 0.08 * gB + 0.05 * gC;
	col = mix(col, vec3(0.50, 0.45, 0.26), look_snow * 0.6);                     // dormant straw under snow
	LookOut o = look_surface(col, vec3(0.0, 1.0, 0.0), wp, CAMERA_POSITION_WORLD, vec3(0.0), 0.55);
	LOOK_FRAGMENT(o)
}

void light() { LOOK_LIGHT }
