// Modelled buildings (models/*.glb from Blender), in the three.js game's look (src/landmarks.js): masonry with a
// slightly darker foot, and glass as a dark tinted grey with a hint of sky higher up whose rooms light at night
// (one 3.6 x 3.7 m cell per room, a fixed pick, the same hash as the old game). Material colour comes from the model.
shader_type spatial;

#include "res://shaders/look.gdshaderinc"

uniform float label = 1.0;   // reference label for the ?labels debug view: 0 no reference, 1 approximate, 2 verified

uniform vec4 albedo = vec4(0.6, 0.6, 0.6, 1.0);     // linear (set from GDScript: Compatibility does not decode source_color)
uniform bool glass = false;

void vertex() { LOOK_VERTEX }

void fragment() {
	LOOK_PORTAL
	vec3 wp = look_wp;
	vec3 col = albedo.rgb;
	vec3 emit = vec3(0.0);
	if (glass) {
		col = col * 1.5 + vec3(0.04, 0.055, 0.075);                                  // dark tinted grey, never black
		col += vec3(0.05, 0.09, 0.13) * smoothstep(0.0, 45.0, wp.y) * (1.0 - night);   // a hint of sky higher up
		vec3 cell = floor(vec3(wp.x / 3.6, wp.y / 3.7, wp.z / 3.6));
		float room = fract(dot(cell, vec3(0.1031, 0.11369, 0.13787)) * 43.7 + cell.x * cell.y * 0.37 + cell.z * 0.71);
		emit = vec3(1.0, 0.74, 0.45) * step(0.55, fract(room * 7.31)) * night * 0.85;
	} else {
		col *= mix(0.84, 1.0, smoothstep(0.0, 14.0, wp.y));
	}
	vec3 n = look_world_normal(NORMAL, INV_VIEW_MATRIX);
	if (look_labels > 0.5) { col = look_label_tint(label); emit = vec3(0.0); }   // debug view (?labels)
	LookOut o = look_surface(col, n, wp, CAMERA_POSITION_WORLD, emit, 1.0);
	LOOK_FRAGMENT(o)
}

void light() { LOOK_LIGHT }
