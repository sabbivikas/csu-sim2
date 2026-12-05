// Downtown shop windows (stage 4): a believable room behind the glass without building one. Each window quad
// (tools/downtown/outdoor/dt_shops.gd) is shaded as a view into a box room: the eye's ray is carried into the
// room and meets its floor, ceiling, side walls or back wall, and on the way two rows of furniture. What the room
// holds depends on the kind of business; whether its lights are on follows its opening hours and the game clock.
// A rule-made view: the research (data/downtown/shops.json) gives the kind of business and, for some, a sentence
// on what shows through the window; no window here is a copy of a photo. Label: approximate.
//   UV       metres along the shop front from its left end, metres above the pavement
//   UV2.x    the front's width in metres
//   UV2.y    whole part: kind * 8 + state; fraction: a seed for this shop's colours
//            kind  0 restaurant, 1 bar, 2 cafe, 3 shop, 4 bank or office, 5 hotel or venue lobby, 6 pharmacy
//            state 0 trading (lit in its hours), 1 closed (dark), 2 vacant (bare room), 3 papered over
//   COLOR    opening hours / 32: weekday open, weekday close, weekend open, weekend close (close may pass 24)
//   hour, weekend   the local clock, set on the shared material by scripts/downtown/downtown.gd
shader_type spatial;
render_mode unshaded, cull_back;

#include "res://shaders/look_common.gdshaderinc"

uniform float hour = 12.0;
uniform float weekend = 0.0;

varying vec3 wp;
varying vec3 ray;          // from the eye to the glass, in the front's frame: x along it, y up, z into the building
varying vec4 hrs;

const float H = 3.5;       // room height
const float D = 6.0;       // room depth

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 t = normalize((MODEL_MATRIX * vec4(TANGENT, 0.0)).xyz);
	vec3 v = wp - CAMERA_POSITION_WORLD;
	ray = vec3(dot(v, t), v.y, -dot(v, n));
	hrs = COLOR * 32.0;
}

// Furniture standing in a row across the room at depth z: returns its colour in rgb and 1 in a where the ray meets a piece.
vec4 row(vec3 q, float kind, float seed, float shift) {
	float pitch = kind == 3.0 || kind == 6.0 ? 2.6 : 2.1;
	float fx = mod(q.x + shift, pitch) - pitch * 0.5;
	float ax = abs(fx);
	float y = q.y;
	vec3 wood = mix(vec3(0.30, 0.20, 0.13), vec3(0.16, 0.13, 0.12), seed);
	if (kind == 3.0 || kind == 6.0) {                           // display racks: shelves of coloured goods
		if (ax < 0.85 && y < 1.45) {
			vec2 cell = floor(vec2((q.x + shift) / 0.22, y / 0.36));
			float shelf = step(0.06, fract(y / 0.36));
			vec3 goods = 0.35 + 0.5 * vec3(h21(cell + seed), h21(cell + 7.3), h21(cell + 13.1 + seed));
			return vec4(mix(vec3(0.82), goods, shelf), 1.0);
		}
		return vec4(0.0);
	}
	if (kind == 4.0 || kind == 5.0) {                           // lounge seats and a low table
		if (ax < 0.75 && y < 0.42) return vec4(mix(vec3(0.22, 0.26, 0.36), vec3(0.40, 0.25, 0.20), seed), 1.0);
		if (ax > 0.55 && ax < 0.75 && y < 0.85) return vec4(mix(vec3(0.20, 0.24, 0.33), vec3(0.36, 0.22, 0.18), seed), 1.0);
		return vec4(0.0);
	}
	float top = kind == 1.0 ? 1.05 : 0.74;                      // bars: high tables and stools
	if (ax < 0.42 && y > top - 0.05 && y < top) return vec4(wood * 1.25, 1.0);          // table top
	if (ax < 0.04 && y < top) return vec4(vec3(0.10), 1.0);                             // its leg
	float seat = kind == 1.0 ? 0.72 : 0.46;
	if (ax > 0.52 && ax < 0.86 && y > seat - 0.05 && y < seat) return vec4(wood, 1.0);   // chair seats
	if (ax > 0.80 && ax < 0.86 && y < seat + (kind == 1.0 ? 0.12 : 0.42)) return vec4(wood * 0.8, 1.0);   // chair backs
	if (ax > 0.56 && ax < 0.60 && y < seat) return vec4(vec3(0.10), 1.0);
	return vec4(0.0);
}

void fragment() {
	float W = max(UV2.x, 1.0);
	float code = floor(UV2.y);
	float seed = fract(UV2.y);
	float state = mod(code, 8.0);
	float kind = floor(code / 8.0);
	float bays = max(1.0, floor(W / 4.6 + 0.5));
	float bw = W / bays;
	float bay = floor(UV.x / bw);
	vec3 p = vec3(UV.x - bay * bw, UV.y, 0.0);
	vec3 d = normalize(ray);
	float facing = clamp(d.z, 0.0, 1.0);
	d.z = max(d.z, 0.03);

	// the lights: on while it trades
	float o = mix(hrs.x, hrs.z, weekend);
	float c = mix(hrs.y, hrs.w, weekend);
	float lit = (c > o && ((hour >= o && hour < c) || hour + 24.0 < c)) ? 1.0 : 0.0;
	if (state > 0.5) lit = 0.0;
	float day = 1.0 - night;

	vec3 col;
	if (state > 2.5) {
		// papered over from inside: sheets of brown paper, their edges showing
		vec2 sheet = fract(vec2(UV.x / 0.92, UV.y / 1.1) + h21(vec2(bay, seed)) * 0.3);
		float seam = step(sheet.x, 0.02) + step(sheet.y, 0.02);
		col = vec3(0.66, 0.58, 0.46) * (0.9 + 0.1 * h21(floor(vec2(UV.x / 0.92, UV.y / 1.1)))) * (1.0 - 0.18 * min(seam, 1.0));
		col *= 0.25 + 0.75 * day;
	} else {
		// the room: where the ray lands
		float tx = d.x > 0.0 ? (bw - p.x) / d.x : (d.x < 0.0 ? -p.x / d.x : 1e9);
		float ty = d.y > 0.0 ? (H - p.y) / d.y : (d.y < 0.0 ? -p.y / d.y : 1e9);
		float tz = D / d.z;
		float t = min(tx, min(ty, tz));
		vec3 q = p + d * t;
		bool bare = state > 1.5;
		vec3 wall = bare ? vec3(0.50, 0.49, 0.47) : kind == 0.0 ? mix(vec3(0.62, 0.44, 0.30), vec3(0.30, 0.34, 0.33), seed)
			: kind == 1.0 ? mix(vec3(0.28, 0.17, 0.13), vec3(0.16, 0.20, 0.26), seed)
			: kind == 2.0 ? mix(vec3(0.80, 0.74, 0.62), vec3(0.62, 0.70, 0.66), seed)
			: kind == 3.0 ? mix(vec3(0.86, 0.85, 0.82), vec3(0.74, 0.78, 0.82), seed)
			: kind == 4.0 ? mix(vec3(0.76, 0.74, 0.70), vec3(0.60, 0.64, 0.70), seed)
			: kind == 5.0 ? mix(vec3(0.66, 0.54, 0.40), vec3(0.42, 0.36, 0.34), seed)
			: vec3(0.90, 0.90, 0.88);
		vec3 floor_c = bare ? vec3(0.40, 0.39, 0.37) : (kind == 3.0 || kind == 6.0 || kind == 4.0) ? vec3(0.62, 0.60, 0.56) : mix(vec3(0.34, 0.24, 0.16), vec3(0.24, 0.23, 0.22), seed);
		float glow = 0.0;
		if (t == tz) {
			// the back wall: a counter, and above it what the business keeps there
			col = wall;
			if (!bare) {
				float y = q.y;
				float x = q.x + bay * bw;
				if (kind <= 2.0) {
					if (y < 1.1) col = mix(vec3(0.22, 0.15, 0.10), vec3(0.14, 0.14, 0.15), seed);                      // the counter or bar
					else if (kind == 1.0 && y > 1.3 && y < 2.5) {                                                    // shelves of bottles
						vec2 cell = floor(vec2(x / 0.11, (y - 1.3) / 0.4));
						float b = step(0.25, fract(x / 0.11)) * step(fract((y - 1.3) / 0.4), 0.72);
						col = mix(wall * 0.6, 0.25 + 0.6 * vec3(h21(cell), h21(cell + 3.1) * 0.8, h21(cell + 9.7) * 0.5), b);
						glow = 0.25 * b;
					} else if (kind == 2.0 && y > 2.1 && y < 2.9 && fract(x / 1.5) > 0.08) { col = vec3(0.10, 0.11, 0.12); }   // menu boards (no text)
					else if (kind == 0.0 && y > 1.25 && y < 2.05 && fract(x / bw) > 0.25 && fract(x / bw) < 0.8) { col = vec3(0.92, 0.84, 0.66); glow = 0.5; }   // the kitchen pass
				} else if (kind == 3.0 || kind == 6.0) {
					vec2 cell = floor(vec2(x / 0.24, y / 0.42));                                                    // wall shelving
					float shelf = step(0.07, fract(y / 0.42)) * step(y, 2.6);
					col = mix(wall, 0.3 + 0.55 * vec3(h21(cell + seed), h21(cell + 5.2), h21(cell + 11.9)), shelf * 0.85);
				} else {
					if (y < 1.05 && fract(x / bw) > 0.2 && fract(x / bw) < 0.8) col = mix(vec3(0.30, 0.20, 0.13), vec3(0.18, 0.18, 0.20), seed);   // the desk
					else if (y > 1.5 && y < 2.5 && abs(fract(x / bw) - 0.5) < 0.16) col = wall * 0.55;                // a framed panel
				}
			}
		} else if (t == ty) {
			if (d.y > 0.0) {
				// the ceiling and its lamps
				col = bare ? vec3(0.45) : vec3(0.80, 0.79, 0.76);
				vec2 g = abs(fract(vec2(q.x / 1.6, q.z / 1.6)) - 0.5);
				float lamp = step(max(g.x, g.y), kind == 3.0 || kind == 6.0 || kind == 4.0 ? 0.22 : 0.09);
				if (!bare) { col = mix(col, vec3(1.0, 0.95, 0.82), lamp); glow = lamp; }
			} else {
				col = floor_c * (0.92 + 0.08 * step(0.5, fract(q.x / 1.2 + floor(q.z / 1.2) * 0.5)));
			}
		} else {
			col = wall * 0.86;
		}
		float depth = clamp((p + d * t).z / D, 0.0, 1.0);
		// two rows of furniture between the glass and the back wall
		if (!bare) {
			for (int i = 0; i < 2; i++) {
				float z = i == 0 ? 1.5 : 3.6;
				float tf = z / d.z;
				if (tf < t) {
					vec3 qf = p + d * tf;
					vec4 f = row(vec3(qf.x + bay * bw, qf.y, z), kind, seed, i == 0 ? 0.0 : 1.05);
					if (f.a > 0.5) { col = f.rgb; glow = 0.0; depth = z / D; break; }
				}
			}
		}
		// light: its own lamps while it trades, a little daylight through the glass otherwise
		float amb = lit * (1.0 - 0.3 * depth) + (1.0 - lit) * (0.34 * day * (1.0 - 0.6 * depth) + 0.035);
		vec3 warm = mix(vec3(1.0), vec3(1.0, 0.93, 0.80), lit * (kind <= 2.0 || kind == 5.0 ? 1.0 : 0.3));
		col = col * amb * warm + vec3(1.0, 0.93, 0.78) * glow * lit * 0.5;
	}
	// the glass: frame lines between bays, and the street's light in it, more at a glancing angle and by day
	float fres = pow(1.0 - facing, 3.0);
	vec3 sky = mix(look_horizon, look_sky_mid, 0.5);
	col = mix(col, sky, clamp(0.07 + 0.6 * fres, 0.0, 0.75) * (0.25 + 0.75 * day));
	float frame = step(p.x, 0.04) + step(bw - 0.04, p.x) + step(abs(UV.y - 2.42), 0.03);
	col = mix(col, vec3(0.07, 0.075, 0.08) * (0.4 + 0.6 * day), min(frame, 1.0));
	ALBEDO = look_apply_fog(col, wp, CAMERA_POSITION_WORLD);
}
