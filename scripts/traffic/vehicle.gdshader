// Vehicles (scripts/features/traffic.gd), lit like every other surface (shaders/look.gdshaderinc). One MultiMesh per
// vehicle model; each part's colour is in UV2.xy and UV.y (r, g, b linear; COLOR is not used because a
// MultiMesh multiplies it by instance data in the Compatibility renderer) and what kind of part it is in UV.x:
//   0 a fixed colour (glass, tyres, trim)    1 bodywork: the instance's paint (INSTANCE_CUSTOM.rgb, linear)
//   2 headlight   3 tail light   4 left turn signal   5 right turn signal (the driver's left is +x, nose +z)
//   6 a HealthLine door on the platform side: drawn only while the doors are open (a dark opening)
// INSTANCE_CUSTOM.a carries lamp bits / 255: 1 brake, 2 left signal lit, 4 right signal lit, 8 doors open.
// Headlights and running tail lights come on with the dark or rain (the old game: night > 0.35 or rain), from the
// shared globals, so the CPU only sends brake, signal and door bits.
shader_type spatial;

#include "res://shaders/look.gdshaderinc"

varying vec3 v_col;
varying vec3 v_emit;

void vertex() {
	int kind = int(UV.x + 0.5);
	int bits = int(INSTANCE_CUSTOM.a * 255.0 + 0.5);
	float dark = (night > 0.35 || look_wet > 0.2) ? 1.0 : 0.0;
	v_col = kind == 1 ? INSTANCE_CUSTOM.rgb : vec3(UV2, UV.y);
	v_emit = vec3(0.0);
	if (kind == 2) {
		v_emit = vec3(1.0, 0.95, 0.78) * dark * 1.15;
	} else if (kind == 3) {
		float on = (bits & 1) != 0 ? 1.0 : dark * 0.3;
		v_emit = vec3(1.0, 0.07, 0.04) * on * 1.15;
	} else if (kind == 4 || kind == 5) {
		float on = (bits & (kind == 4 ? 2 : 4)) != 0 ? 1.0 : 0.0;
		v_emit = vec3(1.0, 0.55, 0.08) * on * 1.15;
	} else if (kind == 6) {
		if ((bits & 8) == 0) VERTEX = vec3(0.0);       // closed: a degenerate triangle, the bodywork shows
	}
	LOOK_VERTEX
}

void fragment() {
	vec3 n = look_world_normal(NORMAL, INV_VIEW_MATRIX);
	LookOut o = look_surface(v_col, n, look_wp, CAMERA_POSITION_WORLD, v_emit, 0.6);
	LOOK_FRAGMENT(o)
}

void light() { LOOK_LIGHT }
