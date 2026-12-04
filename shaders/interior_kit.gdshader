// Interior surfaces built with the furnishing kit (tools/interiors/kit.gd). A superset of shaders/interior.gdshader:
// lit by the ceiling lights, not the sun, emission only, same vertex layout (tools/outdoor/prop_kit.gd):
//   COLOR.rgb: linear colour.
//   UV.x: 0 lit surface; above 1: a light that glows in its own colour at UV.x - 1.
//   UV.y: below 2: plain (exactly as interior.gdshader; build_interiors.gd writes 1.0 there).
//         2 and up: a procedural finish, floor(UV.y) = which one, fract(UV.y) = its contrast (0..0.95):
//          2 carpet tile    50 cm tiles laid quarter-turned, a ribbed weave across each (P7: charcoal/grey tile)
//          3 VCT            30 cm vinyl tiles in a checker of the colour and a darker one
//          4 terrazzo       chips in a binder
//          5 lay-in ceiling 2x2 ft (61 cm) grid with square LED panels every 3rd tile in both directions (P7)
//          6 lay-in ceiling 2x2 ft grid, no lights in it
//          7 rubber stud    raised discs (P1: Innerlink bridge floor)
//          8 wood strip     planks running along x
//          9 block wall     concrete block coursing, 40 x 20 cm (P8: painted block)
//         10 cork           notice boards
//         11 troffer ceiling 2x4 ft grid with a fluorescent troffer every other tile (P8, pre-renovation rooms)
//         12 wood panel     vertical grain bands, 1.2 m panels (P3/P6 cherry wall panels)
// Patterns are in world metres (floors and ceilings in x/z, walls along their face), so neighbouring faces line up.
shader_type spatial;

#include "res://shaders/look.gdshaderinc"
uniform float hours_light = 1.0;         // scripts/features/hours.gd: 1 open, 0.28 closed (eased over 15 min)

varying vec3 kit_n;

void vertex() {
	LOOK_VERTEX
	kit_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float kit_hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float kit_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(kit_hash(i), kit_hash(i + vec2(1.0, 0.0)), f.x), mix(kit_hash(i + vec2(0.0, 1.0)), kit_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Grid line mask (1 on a line), cell size s, line width w (metres), anti-aliased by fwidth.
float kit_grid(vec2 p, vec2 s, float w) {
	vec2 q = abs(fract(p / s + 0.5) - 0.5) * s;
	vec2 aa = fwidth(p) + 1e-4;
	vec2 l = 1.0 - smoothstep(vec2(w) * 0.5, vec2(w) * 0.5 + aa, q);
	return max(l.x, l.y);
}

vec3 kit_pattern(vec3 col, int id, float amt, vec3 wp, vec3 n, inout float glow) {
	vec2 p = wp.xz;
	if (abs(n.y) < 0.5) p = vec2(abs(n.z) > abs(n.x) ? wp.x : wp.z, wp.y);   // walls: along the face, up
	if (id == 2) {            // carpet tile
		vec2 cell = floor(p / 0.5);
		vec2 f = fract(p / 0.5);
		bool turn = mod(cell.x + cell.y, 2.0) > 0.5;
		float along = turn ? f.x : f.y;
		float rib = 0.5 + 0.5 * sin(along * 6.2832 * 9.0 + kit_noise(p * 30.0) * 2.0);
		float tile = kit_hash(cell) * 0.5;
		float seam = kit_grid(p, vec2(0.5), 0.006);
		float k = rib * 0.55 + tile * 0.45 + (kit_noise(p * 80.0) - 0.5) * 0.4;
		return col * (1.0 - amt * k) * (1.0 - 0.25 * seam);
	}
	if (id == 3) {            // VCT checker
		vec2 cell = floor(p / 0.3048);
		float chk = mod(cell.x + cell.y, 2.0);
		float spk = step(0.93, kit_hash(floor(p * 140.0))) * 0.15;
		float seam = kit_grid(p, vec2(0.3048), 0.003);
		return col * (1.0 - amt * chk) * (1.0 - spk) * (1.0 - 0.2 * seam);
	}
	if (id == 4) {            // terrazzo
		vec2 q = p * 55.0;
		float h = kit_hash(floor(q));
		float chip = step(0.72, kit_noise(q * 0.9)) ;
		vec3 c2 = mix(col * (1.0 - amt), col * (1.0 + amt * 0.6), step(0.5, h));
		return mix(col, c2, chip) * (0.97 + 0.06 * kit_noise(p * 3.0));
	}
	if (id == 5 || id == 6 || id == 11) {   // lay-in ceiling grids
		vec2 s = id == 11 ? vec2(0.61, 1.22) : vec2(0.61);
		vec2 cell = floor(p / s);
		float tee = kit_grid(p, s, 0.02);
		vec3 c = col * (0.96 + 0.04 * kit_noise(p * 40.0));
		bool lamp = false;
		if (id == 5) lamp = mod(cell.x, 3.0) < 0.5 && mod(cell.y, 3.0) < 0.5;
		if (id == 11) lamp = mod(cell.x, 2.0) < 0.5 && mod(cell.y, 2.0) < 0.5;
		if (lamp) {
			vec2 f = abs(fract(p / s) - 0.5) * s;
			float inner = step(f.x, s.x * 0.5 - 0.04) * step(f.y, s.y * 0.5 - 0.04);
			glow = max(glow, inner * 2.05);
			c = mix(c, vec3(1.0, 0.98, 0.94), inner);
		}
		return mix(c, col * (1.0 - amt), tee);
	}
	if (id == 7) {            // rubber studs
		vec2 f = fract(p / 0.06) - 0.5;
		float disc = 1.0 - smoothstep(0.24, 0.30, length(f));
		return col * (1.0 + amt * disc * 0.8);
	}
	if (id == 8) {            // wood strip
		float row = floor(p.y / 0.127);
		float plank = floor((p.x + kit_hash(vec2(row, 1.0)) * 3.0) / 1.2);
		float tone = kit_hash(vec2(row, plank));
		float grain = kit_noise(vec2(p.x * 3.0, p.y * 90.0));
		float seam = kit_grid(vec2(p.x + kit_hash(vec2(row, 1.0)) * 3.0, p.y), vec2(1.2, 0.127), 0.003);
		return col * (1.0 - amt * (tone * 0.6 + grain * 0.4)) * (1.0 - 0.3 * seam);
	}
	if (id == 9) {            // block coursing (running bond)
		float row = floor(p.y / 0.2032);
		vec2 q = vec2(p.x + mod(row, 2.0) * 0.2032, p.y);
		float joint = kit_grid(q, vec2(0.4064, 0.2032), 0.010);
		return col * (1.0 - amt * joint) * (0.98 + 0.04 * kit_noise(p * 25.0));
	}
	if (id == 10) {           // cork
		float s = kit_noise(p * 90.0) * 0.6 + kit_hash(floor(p * 300.0)) * 0.4;
		return col * (1.0 - amt * s);
	}
	if (id == 12) {           // wood panel
		float panel = floor(p.x / 1.2);
		float grain = kit_noise(vec2(p.x * 40.0, p.y * 1.5 + panel * 7.0));
		float seam = kit_grid(p, vec2(1.2, 2.4), 0.008);
		return col * (1.0 - amt * grain) * (1.0 - 0.5 * seam) * (0.95 + 0.1 * kit_hash(vec2(panel, 3.0)));
	}
	return col;
}

void fragment() {
	vec3 col = COLOR.rgb;
	float glow = UV.x;
	if (UV.y >= 2.0) col = kit_pattern(col, int(floor(UV.y)), fract(UV.y), look_wp, kit_n, glow);
	vec3 n = look_world_normal(NORMAL, INV_VIEW_MATRIX);
	float light = 0.80 + 0.14 * n.y + 0.04 * n.x;     // floors 0.94, walls ~0.8, ceilings 0.66
	vec3 c = look_enc(col * light * 1.15);
	if (glow > 1.0) c = look_enc(col) * (glow - 1.0);
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	EMISSION = clamp(c, 0.0, 1.0) * hours_light;
}

void light() {}
