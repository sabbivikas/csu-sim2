// Traffic-signal poles and heads (tools/outdoor/streets.gd): shaders/prop.gdshader, except that they receive no
// shadows, as in the three.js game (src/streets.js: the poles' InstancedMesh casts shadows but never set
// receiveShadow). They still get cloud shadows, which the old look applied to everything. Without this the sunward
// faces of a pole standing in a building's shadow drop to the navy shade tone instead of the old near-black.
shader_type spatial;

#include "res://shaders/look.gdshaderinc"

void vertex() { LOOK_VERTEX }

void fragment() {
	vec3 col = COLOR.rgb;
	vec3 n = look_world_normal(NORMAL, INV_VIEW_MATRIX);
	LookOut o = look_surface(col, n, look_wp, CAMERA_POSITION_WORLD, vec3(0.0), 1.0 - UV.y);
	LOOK_FRAGMENT(o)
}

void light() {      // LOOK_LIGHT without ATTENUATION (the shadow map)
	vec3 add = max(look_d_lit - look_d_shade, vec3(0.0)) * look_k;
	SPECULAR_LIGHT += look_split > 0.5 ? look_dec(add) : look_dec(look_d_shade + add) - look_dec(look_d_shade);
	DIFFUSE_LIGHT += vec3(0.0);
}
