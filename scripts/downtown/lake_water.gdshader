// Lake Erie (downtown stage 3): the water of world/chunks/dt_lake.scn, baked by tools/downtown/build_lake.gd.
// Flat geometry; everything that moves is worked out per pixel, in the game's flat look (shaders/look.gdshaderinc):
//   waves      four trains running with the wind (look_wind), bigger in a stronger wind, calmer at the quay and in
//              the harbour (the shore-distance map), fading out with distance; whitecaps in a strong wind
//   reflection the sky at a shallow angle (horizon and mid sky colours, so it follows the hour and the weather), the
//              sun's or the moon's glitter path, and the mirrored skyline (scripts/downtown/lake.gd draws the distant
//              city upside down into `mirror`), all broken up by the waves
//   weather    greyer and darker under cloud, rings where rain falls, cloud shadows and ship shadows from the look
//   winter     `ice` (0..1, set by lake.gd from the month and the live temperature): a sheet of ice out from the
//              quay and round the piers, floes beyond it, snow settling on the ice (look_snow) but not on open water
// Label: approximate throughout (colours judged from photos listed in research/downtown-2026-12-05-lake.md).
shader_type spatial;

#include "res://shaders/look.gdshaderinc"

uniform sampler2D shore : filter_linear, repeat_disable;     // metres to the nearest quay, pier or rock: r * 72 - 8
uniform vec3 shore_box = vec3(-1700.0, -1000.0, 1000.0);     // the square it covers: centre x, z and half size
uniform sampler2D mirror : filter_linear, repeat_disable;    // the skyline upside down (alpha: something is there)
uniform float mirror_on = 0.0;
uniform float ice = 0.0;
uniform vec3 deep = vec3(0.0137, 0.0742, 0.1714);            // linear #1f4d73: the open lake on a clear day (photos)
uniform vec3 shallow = vec3(0.0578, 0.1195, 0.1441);         // linear #44616a: greener inside the harbour (photos)
uniform vec3 grey = vec3(0.0931, 0.1248, 0.1441);            // linear #56636a: under cloud (photos: #6e7981 with the sky in it)
uniform vec3 ice_col = vec3(0.497, 0.515, 0.521);            // linear #bbbebf: bare sheet ice (photos); snow whitens it
uniform vec3 ice_thin = vec3(0.330, 0.340, 0.350);           // linear #9c9c9b: thin new ice and slush at the sheet's edge

float shore_m(vec2 xz) {
	vec2 uv = (xz - shore_box.xy) / (2.0 * shore_box.z) + 0.5;
	vec2 e = abs(uv - 0.5);
	float edge = max(e.x, e.y);
	if (edge >= 0.5) return 64.0;
	return mix(texture(shore, uv).r * 72.0 - 8.0, 64.0, smoothstep(0.44, 0.5, edge));
}

void vertex() { LOOK_VERTEX }

void fragment() {
	vec3 wp = look_wp, cam = CAMERA_POSITION_WORLD;
	vec3 v = normalize(cam - wp);
	float dist = length(cam - wp);
	float sd = shore_m(wp.xz);

	// --- ice --------------------------------------------------------------------------------------------------
	float cover = 0.0, floe = 0.0;
	if (ice > 0.001) {
		float n1 = look_cnoise(wp.xz / (64.0 * 260.0));               // 260 m: how far out the sheet reaches, along the shore
		float n2 = look_cnoise(wp.xz / (64.0 * 23.0) + 0.37);         // 23 m: its ragged edge
		float width = ice * (22.0 + 34.0 * n1);
		float rag = sd + (n2 - 0.5) * 12.0 * ice;
		cover = 1.0 - smoothstep(width - 2.0, width, rag);
		// a hard winter: pack ice over the open lake too, with leads of open water that close as `ice` nears 1
		float open_ice = smoothstep(0.30, 0.90, ice);
		if (open_ice > 0.0) {
			float big = look_cnoise(wp.xz / (64.0 * 700.0) + 0.19) * 0.7 + look_cnoise(wp.xz / (64.0 * 140.0) + 0.57) * 0.3;
			cover = max(cover, smoothstep(0.95 - open_ice, 1.03 - open_ice, big + (n2 - 0.5) * 0.06));
		}
		// floes beyond the sheet: rounded plates, fewer further out, drifting slowly downwind
		vec2 q = wp.xz + look_wind.xy * look_time * 0.02;
		float plate = look_cnoise(q / (64.0 * 9.0)) * 0.65 + look_cnoise(q / (64.0 * 3.3) + 0.51) * 0.35;
		float reach = 1.0 - smoothstep(width, width + 14.0 + 40.0 * ice, rag);
		floe = smoothstep(0.60 - 0.20 * reach, 0.625 - 0.20 * reach, plate) * reach * (1.0 - cover);
	}
	float solid = max(cover, floe);

	// --- waves --------------------------------------------------------------------------------------------------
	vec2 wd = normalize(look_wind.xy + vec2(1e-4, 0.0));
	vec2 wx = vec2(-wd.y, wd.x);
	float str = clamp(look_wind.z, 0.0, 1.0);
	float calm = mix(0.35, 1.0, smoothstep(2.0, 45.0, sd));           // sheltered by the quay
	float px = max(length(dFdx(wp.xz)), length(dFdy(wp.xz)));         // metres a pixel covers here
	vec2 p = wp.xz + (vec2(look_cnoise(wp.xz / (64.0 * 37.0)), look_cnoise(wp.xz / (64.0 * 37.0) + 0.43)) - 0.5) * 9.0;   // bend the crests a little
	float t = look_time;
	vec2 g = vec2(0.0);
	float h = 0.0;
	// direction, length (m), steepness
	vec2 d1 = wd, d2 = normalize(wd + wx * 0.45), d3 = normalize(wd - wx * 0.62), d4 = normalize(wd + wx * 1.3);
	float L1 = 19.0, L2 = 8.7, L3 = 4.3, L4 = 2.1;
	float k1 = 6.2832 / L1, k2 = 6.2832 / L2, k3 = 6.2832 / L3, k4 = 6.2832 / L4;
	// the long waves come in groups: patches of higher and lower swell, drifting downwind
	float grp = look_cnoise((wp.xz - wd * t * 2.0) / (64.0 * 85.0) + 0.31);
	float grp2 = look_cnoise((wp.xz - wd * t * 1.4) / (64.0 * 41.0) + 0.77);
	float a1 = 0.16 * (0.25 + 1.5 * grp) * (1.0 - smoothstep(0.20, 0.55, px / L1));
	float a2 = 0.15 * (0.30 + 1.4 * grp2) * (1.0 - smoothstep(0.20, 0.55, px / L2));
	float a3 = 0.13 * (1.0 - smoothstep(0.20, 0.55, px / L3));
	float a4 = 0.11 * (1.0 - smoothstep(0.20, 0.55, px / L4));
	float ph1 = dot(p, d1) * k1 - t * sqrt(9.8 * k1), ph2 = dot(p, d2) * k2 - t * sqrt(9.8 * k2);
	float ph3 = dot(p, d3) * k3 - t * sqrt(9.8 * k3), ph4 = dot(p, d4) * k4 - t * sqrt(9.8 * k4);
	vec2 g_lo = d1 * a1 * cos(ph1) + d2 * a2 * cos(ph2);              // the long waves alone (the glitter path)
	g += g_lo + d3 * a3 * cos(ph3) + d4 * a4 * cos(ph4);
	h += a1 * sin(ph1) + a2 * sin(ph2) + a3 * sin(ph3) + a4 * sin(ph4);
	float rough = (0.30 + 0.70 * str) * calm * (1.0 - solid);
	vec3 n = normalize(vec3(-g.x * rough, 1.0, -g.y * rough));

	// --- colour -------------------------------------------------------------------------------------------------
	float patch = look_lat(wp.xz / 520.0 + look_cloud_off * 4.0);     // slow patches of wind, as the old lake had
	vec3 body = mix(shallow, deep, smoothstep(0.0, 60.0, sd)) * (0.82 + 0.30 * patch);
	body = mix(body, grey * (0.85 + 0.25 * patch), clamp(look_overcast, 0.0, 1.0) * 0.75);
	body *= 1.0 + h * rough * 0.35;                                   // crests a little lighter than troughs
	// far off, the waves no longer drawn still tilt the surface: it mirrors sky from higher up and less of it, so
	// the lake meets the sky as a darker line (photos), not as a mirror; and single crests stop flashing white
	float far = smoothstep(120.0, 1400.0, dist) * (1.0 - solid);
	float fres = 0.02 + 0.98 * pow(1.0 - max(dot(normalize(mix(n, vec3(0.0, 1.0, 0.0), far * 0.8)), v), 0.0), 5.0);
	vec3 r = reflect(-v, n);
	r.y = max(abs(r.y), 0.16 * far);
	vec3 sky_d = mix(look_horizon_color(r), look_sky_mid, smoothstep(0.02, 0.55, r.y));
	vec3 sky = look_dec(sky_d);
	float refl = fres * mix(0.85, 0.50, far);
	vec3 col = mix(body, sky, refl);
	// the skyline upside down, pushed about by the waves
	float mir_a = 0.0;
	vec3 mir = vec3(0.0);
	if (mirror_on > 0.5) {
		vec2 muv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + n.xz * vec2(0.035, 0.06) * rough / (1.0 + dist * 0.004);
		vec4 mt = texture(mirror, clamp(muv, vec2(0.001), vec2(0.999)));
		mir_a = mt.a * (0.30 + 0.55 * fres) * (1.0 - solid);
		mir = look_dec(mt.rgb / max(mt.a, 0.01));
		col = mix(col, mir * 0.80 + body * 0.20, mir_a);
	}
	// whitecaps in a strong wind, out on the open lake
	float caps = smoothstep(0.55, 0.9, str) * smoothstep(0.78, 0.9, look_cnoise((p - wd * t * 1.5) / (64.0 * 6.0)) * 0.6 + (h / 0.5) * 0.25 + 0.3)
		* smoothstep(20.0, 70.0, sd) * (1.0 - smoothstep(250.0, 900.0, dist));
	col = mix(col, vec3(0.80, 0.84, 0.86), caps * 0.8);
	// rain: rings
	if (look_rain > 0.01) {
		vec2 rc = wp.xz * 1.6, rid = floor(rc), rf = fract(rc) - 0.5;
		float rph = fract(fract(dot(rid, vec2(0.1031, 0.11369)) * 43.7) + look_time * 1.15);
		float ring = (1.0 - smoothstep(0.0, 0.05, abs(length(rf) - rph * 0.42))) * (1.0 - rph) * look_rain;
		col += ring * 0.10 * (1.0 - smoothstep(30.0, 110.0, dist)) * (1.0 - solid);
	}
	// ice: a grey-white sheet with pressure cracks, thin and bluer at its edge; floes a little paler
	if (solid > 0.0) {
		float near_i = 1.0 - smoothstep(60.0, 240.0, dist);
		// cracks: the mid contour of two noises, a pixel or two wide at any distance
		float s1 = look_cnoise(wp.xz / (64.0 * 15.0) + 0.2), s2 = look_cnoise(wp.xz / (64.0 * 6.0) + 0.63);
		float c1 = abs(s1 - 0.5) / max(length(vec2(dFdx(s1), dFdy(s1))), 1e-5);
		float c2 = abs(s2 - 0.42) / max(length(vec2(dFdx(s2), dFdy(s2))), 1e-5);
		float crack = max(1.0 - smoothstep(0.6, 1.8, c1), (1.0 - smoothstep(0.4, 1.3, c2)) * 0.6) * near_i;
		float tex = look_cnoise(wp.xz / (64.0 * 2.4) + 0.71);
		vec3 sheet = ice_col * (0.92 + 0.12 * tex) * (1.0 - 0.25 * crack);
		sheet = mix(ice_thin, sheet, smoothstep(0.10, 0.80, cover));
		vec3 c_ice = mix(ice_col * 1.06, sheet, step(floe, cover));
		c_ice = mix(c_ice, sky, fres * 0.22);
		col = mix(col, c_ice, solid);
	}

	// --- glitter: the sun's (or the moon's) path, added after the fog as the look adds lights ------------------------
	vec2 gg = (g_lo + (g - g_lo) * 0.35) * rough * 1.6;
	vec3 rr = reflect(-v, normalize(vec3(-gg.x, 1.0, -gg.y)));
	float far_g = 1.0 / (1.0 + dist * 0.02);                          // far off the sparkles run together into a sheen
	float sp = pow(max(dot(rr, look_light_dir), 0.0), mix(700.0, 140.0, str) * mix(0.12, 1.0, far_g)) * mix(0.30, 1.0, far_g);
	float wide = pow(max(dot(rr, look_light_dir), 0.0), 24.0);
	float clear = (1.0 - clamp(look_overcast, 0.0, 1.0)) * (1.0 - solid * 0.85) * smoothstep(0.0, 0.06, look_light_dir.y);
	vec3 thru = 1.0 - look_apply_fog(vec3(0.0), wp, cam) / max(look_horizon_color(-v), vec3(0.02));    // what the fog lets through
	float haze = clamp(min(thru.r, min(thru.g, thru.b)), 0.0, 1.0);
	vec3 emit = look_sun_color * (sp * 1.4 + wide * 0.10) * clear * mix(1.0, 0.30, night) * haze;

	LookOut o = look_surface(col, vec3(0.0, 1.0, 0.0), wp, cam, emit, solid);
	LOOK_FRAGMENT(o)
}

void light() { LOOK_LIGHT }
