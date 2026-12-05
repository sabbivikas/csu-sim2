// Walls and roofs of buildings built by rule (extruded OSM footprints), ported from the three.js game's facade
// material (src/world.js facadeMaterial): brick coursing, joints and rain streaks, weathering, splash grime, plinth,
// parapet, recessed windows with a mullion and sill, shop glass on campus ground floors, rooms lit at night and the
// sky in the glass by day. The window grid is generic, placed by rule: real layouts are only on modelled buildings.
//   COLOR.rgb: wall tone (linear); COLOR.a: 1 on walls, 0 on roofs.
//   UV: (metres along this wall, metres above ground). UV2: (style, building height); style = family 1..9, +10 campus.
//   CUSTOM0: (floor height, bay width, glass fraction, tone).
//   CUSTOM1: near/far switch (centre x, centre z, radius, kind): a building draws from its streamed tile while
//   (distance from look_focus to its centre) - radius is under look_far_switch (kind 0), or under
//   look_far_switch_lm for a landmark-replaced building (kind 1), and from the far city chunk otherwise
//   (tools/build_world.gd _save_far). Exactly one copy draws; the other collapses to a point.
shader_type spatial;
render_mode cull_back;

#include "res://shaders/look.gdshaderinc"

varying vec4 facade;
uniform bool far_copy = false;     // true on the far city chunk

float fband(float x, float w, float fw) { float c = abs(fract(x) - 0.5) * 2.0; return 1.0 - smoothstep(1.0 - w - fw, 1.0 - w + fw, c); }
float fhash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	float sd = length(look_focus.xz - CUSTOM1.xy) - CUSTOM1.z;
	bool near_side = sd < (CUSTOM1.w > 0.5 ? look_far_switch_lm : look_far_switch);
	if (far_copy == near_side) VERTEX = vec3(0.0);
	LOOK_VERTEX
	facade = CUSTOM0;
}

void fragment() {
	LOOK_PORTAL
	vec3 wp = look_wp;
	vec3 col = COLOR.rgb;
	vec3 emit = vec3(0.0);
	float g_lit = 0.0, g_win = 0.0, g_sky = 0.0;
	if (UV2.x > 0.5 && COLOR.a > 0.5) {
		float st = mod(UV2.x, 10.0), campus = step(9.5, mod(UV2.x, 100.0)), H = UV2.y;
		float y = UV.y, u = UV.x;
		float tone = facade.w;
		float dist = length(wp - CAMERA_POSITION_WORLD);
		float near = 1.0 - smoothstep(60.0, 260.0, dist);
		vec3 base = col;
		float m = 1.0;
		if (st > 2.5 && st < 4.5) {                // brick: 20 cm courses, running bond, a tint per brick
			float cy = y / 0.2, row = floor(cy);
			vec2 bid = vec2(floor(u / 0.42 + 0.5 * mod(row, 2.0)), row);
			float fwy = fwidth(cy);
			float mortar = (1.0 - fband(cy, 0.84, fwy)) * near * clamp(1.0 - fwy * 2.5, 0.0, 1.0);
			m *= 1.0 + (fhash(bid) - 0.5) * 0.14 * near;
			base = mix(base, vec3(0.70, 0.67, 0.62), mortar * 0.45);
		} else if (abs(st - 6.0) < 0.1) {         // curtain wall: the glass below does it
		} else {                                   // concrete, precast, stone, panel: joints and rain streaks
			float fwj = fwidth(u / 1.5);
			float joint = (1.0 - fband(u / 1.5, 0.96, fwj)) * near * 0.06;
			float streak = look_noi(vec2(u * 0.22, y * 0.02 + tone)).y;
			m *= 1.0 - joint - (streak - 0.5) * 0.12 * (1.0 - smoothstep(0.0, H, y) * 0.5);
		}
		m *= 0.93 + 0.12 * look_lat(vec2(u, y) / 23.0 + tone);   // big blotches of weathering
		m *= mix(0.80, 1.0, smoothstep(0.0, 1.4, y));              // splash grime at the foot
		if (abs(st - 6.0) > 0.1 && abs(st - 8.0) > 0.1 && y < 0.55) m *= 0.78;   // a darker plinth
		float top = H - y;
		if (abs(st - 9.0) > 0.1) m *= top < 0.45 ? 1.10 : (top < 0.62 ? 0.78 : 1.0);   // parapet coping and shadow line
		col = base * m;
		if (facade.x > 0.0) {                      // windows: floor height, bay width, glass fraction
			vec2 f = vec2(u / facade.y, y / facade.x);
			vec2 cell = fract(f), id = floor(f);
			vec2 fw = fwidth(f) + 1e-4;
			float gf = facade.z, ylo = 0.30, yhi = 0.84;
			bool shop = campus > 0.5 && id.y < 0.5 && abs(st - 8.0) > 0.1 && abs(st - 9.0) > 0.1;
			if (shop) { gf = 0.86; ylo = 0.04; yhi = 0.86; }
			if (top < 0.65) gf = 0.0;
			float lo = (1.0 - gf) * 0.5;
			float ax = smoothstep(lo - fw.x, lo + fw.x, cell.x) - smoothstep(1.0 - lo - fw.x, 1.0 - lo + fw.x, cell.x);
			float ay = smoothstep(ylo - fw.y, ylo + fw.y, cell.y) - smoothstep(yhi - fw.y, yhi + fw.y, cell.y);
			float fade = clamp(1.0 - max(fw.x, fw.y) * 2.0, 0.0, 1.0);
			float win = mix(gf * 0.54, ax * ay, fade);
			float rnd = fhash(id + tone * 17.0);
			g_lit = win * step(0.6, fract(rnd * 7.31 + 0.13)) * (shop ? 1.4 : 1.0);
			g_lit *= step(0.8, COLOR.a);            // downtown: alpha 0.75 marks a closed or vacant building: no rooms lit
			float wy = (cell.y - ylo) / max(yhi - ylo, 0.01), wx = (cell.x - lo) / max(1.0 - 2.0 * lo, 0.01);
			float recess = mix(1.0, 0.55, smoothstep(0.80, 0.97, wy)) * mix(1.0, 0.75, 1.0 - smoothstep(0.0, 0.08, wx));
			float mull = 1.0 - (abs(st - 6.0) < 0.1 || shop ? fband(wx * 2.0 + 0.5, 0.06, fw.x * 4.0) : fband(wx + 0.5, 0.05, fw.x * 2.0));
			vec3 glass = mix(vec3(0.05, 0.065, 0.09), vec3(0.20, 0.19, 0.17), step(0.74, rnd) * 0.7) * mix(1.0, recess, fade);
			glass = mix(glass, vec3(0.62, 0.62, 0.60), mull * fade * 0.85);
			float sill = (smoothstep(ylo - 0.07, ylo - 0.03, cell.y) - smoothstep(ylo - 0.01, ylo + 0.01, cell.y)) * ax * fade * (shop ? 0.0 : 1.0);
			float slab = 1.0 - 0.10 * (1.0 - smoothstep(0.0, 0.06, cell.y)) * fade;
			col = mix(col * slab * (1.0 + 0.22 * sill), glass, win);
			g_win = win * (1.0 - mull * fade) * near;
			g_sky = pow(clamp(wy, 0.0, 1.0), 2.2) * (0.5 + 0.9 * rnd);
		}
	}
	emit += vec3(1.0, 0.74, 0.45) * g_lit * night * 0.9;
	emit += mix(look_horizon * 0.75, mix(look_horizon, vec3(0.55, 0.70, 0.95), 0.5), g_sky) * g_win * (0.03 + 0.11 * g_sky) * (1.0 - night) * (1.0 - 0.6 * look_overcast);
	vec3 n = look_world_normal(NORMAL, INV_VIEW_MATRIX);
	if (look_labels > 0.5) {                     // debug view: label in UV2 (walls: style + 100 * label; roofs: 0.1 * (label + 1))
		float lab = UV2.x > 0.5 ? floor(UV2.x / 100.0) : floor(UV2.x * 10.0 + 0.5) - 1.0;
		col = look_label_tint(lab) * (UV2.x > 0.5 ? 1.0 : 0.8);
		emit = vec3(0.0);
	}
	LookOut o = look_surface(col, n, wp, CAMERA_POSITION_WORLD, emit, 1.0);
	LOOK_FRAGMENT(o)
}

void light() { LOOK_LIGHT }
