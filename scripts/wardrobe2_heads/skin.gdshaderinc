// wardrobe2: low-frequency bounce and directional wrap keep the nose and eye sockets readable.
float people_skin_fill(vec3 n, vec3 view_dir) {
	float edge = 1.0 - max(0.0, dot(n, view_dir));
	float wrap = clamp((dot(n,normalize(vec3(-0.6,0.78,0.36))) + 0.45) / 1.45,0.0,1.0);
	return 0.72 + 0.48 * wrap + 0.13 * edge * edge;
}

// A broad highlight follows the planes of each lock. Fade fine grain before it aliases.
// hair3d: hair close to the scalp sits in its own shadow and a cool rim separates
// near-black hair from dark skin, so both read at game distance.
vec3 people_hair(vec3 dye, vec3 n, vec3 rest, vec3 view_dir) {
	float wave = rest.y * 102.0 + sin(rest.z * 29.0 + rest.x * 41.0) * 2.0;
	float detail = clamp(1.0 - fwidth(wave),0.0,1.0);
	float sheen = pow(max(0.0, dot(n,normalize(view_dir + vec3(-.6,.9,.2)))), 5.0);
	float depth = length((rest - vec3(0.0, 1.655, 0.0)) / vec3(.116, .114, .116));
	float root = mix(.55, 1.0, max(smoothstep(1.0, 1.38, depth), 1.0 - smoothstep(1.50, 1.60, rest.y)));
	float rim = pow(1.0 - max(dot(n, view_dir), 0.0), 3.0);
	vec3 c = dye * root * (0.86 + .10 * sin(wave) * detail + .30 * sheen);
	return c + vec3(.022,.018,.015) * sheen + (vec3(.030,.032,.036) + .35 * dye) * rim;
}

float people_hash(float n) {
	return fract(sin(n * 12.9898 + 4.1414) * 43758.5453);
}

// Card coverage and shade. x: 1 keeps the fragment. y: root shadow to bright ends.
vec2 people_hair_card(float lateral, float v) {
	if (lateral < .5) {
		// Four strands of uneven length taper to soft points and drift apart.
		float l = clamp(lateral / (7.0 / 15.0), 0.0, 1.0);
		// Opaque through the body, splitting into tapered locks over the last part of the length.
		float s = l * 3.0;
		float id = floor(s);
		s += .16 * sin(v * 6.5 + id * 1.7) * smoothstep(.4, 1.0, v);
		id = floor(s);
		float cell = fract(s) - .5;
		float reach = 1.0 - .22 * people_hash(id + 7.0);
		float half_width = mix(.53, .08, smoothstep(.62, reach, v));
		float edge = mix(.0, .06, smoothstep(.3, .9, v));
		// Far away the strands are thinner than a pixel: fill them in so the hair keeps its mass.
		float blur = clamp(fwidth(l * 3.0) * 1.6 - .2, 0.0, 1.0);
		half_width = mix(half_width, .5, blur);
		reach = mix(reach, 1.0, blur);
		edge *= 1.0 - blur;
		bool keep = abs(cell) < half_width && v < reach && l > edge && l < 1.0 - edge;
		return vec2(keep ? 1.0 : 0.0, mix(.62, 1.05, smoothstep(.0, .55, v)));
	}
	// Two coiled strands per card loop back on themselves: an uneven, springy edge.
	float l = clamp((lateral - 8.0 / 15.0) / (7.0 / 15.0), 0.0, 1.0);
	float coil = 0.0;
	for (int k = 0; k < 3; k++) {
		float phase = v * 13.0 + float(k) * 2.1;
		vec2 c = vec2(.18 + .32 * float(k) + .14 * cos(phase), .5 + .5 * sin(phase));
		float across = abs(l - c.x);
		float width = mix(.16, .09, v) * (.7 + .3 * abs(sin(phase)));
		coil = max(coil, step(across, width));
	}
	float blur = clamp(fwidth(l) * 4.0 - .3, 0.0, 1.0);
	bool keep = (coil > .5 || people_hash(floor(l * 9.0) + floor(v * 9.0) * 9.0) < blur * .8) && v < .97 - .15 * step(.5, l) * step(.8, v);
	return vec2(keep ? 1.0 : 0.0, mix(.58, 1.08, smoothstep(.0, .6, v)));
}

// hair3d: strand texture on plaits (1), two-strand twists (2), locs (3) and cornrows (4), in rest space.
float people_hair_texture(float kind, vec3 rest, vec3 rn) {
	vec3 radial = normalize(vec3(rest.x, 0.0, rest.z) + vec3(0.0, 0.0, 1e-4));
	vec3 side = vec3(-radial.z, 0.0, radial.x);
	float lateral = dot(rn, side);
	float along = rest.y;
	if (kind > 3.5) {
		along = atan(rest.z, rest.y - 1.655) * .12;
		lateral = rn.x;
	}
	float k = kind > 2.5 && kind < 3.5 ? 260.0 : (kind > 1.5 && kind < 2.5 ? 420.0 : 560.0);
	float phase = along * k;
	float pattern;
	if (kind > 1.5 && kind < 2.5) pattern = sin(phase + 3.2 * lateral);
	else if (kind > 2.5 && kind < 3.5) pattern = sin(phase + 1.7 * sin(rest.x * 211.0 + rest.z * 173.0)) * .7;
	else pattern = sin(phase + 3.4 * abs(lateral));
	float fade = clamp(1.4 - fwidth(phase) * .45, 0.0, 1.0);
	return mix(.86, .70 + .34 * smoothstep(-.35, .65, pattern), fade);
}

// hair3d: close up, stubble breaks into fine dark grain; further away it settles into its shadow.
float people_stubble_grain(float cover, vec3 rest) {
	vec2 cell = floor(vec2(atan(rest.x, -rest.z) * 260.0, rest.y * 1500.0));
	float dot_ = people_hash(cell.x * 7.1 + cell.y * 13.7);
	float fade = clamp(1.6 - fwidth(rest.y * 1500.0) * .8, 0.0, 1.0);
	return mix(1.0, mix(1.10, .78, step(.55, dot_)), fade * smoothstep(.1, .6, cover));
}
