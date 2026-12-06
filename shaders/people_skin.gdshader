// People drawn one by one (scripts/people/person.gd): a skinned mesh (Skeleton3D) whose COLOR holds each vertex's
// linear colour (scripts/people/body_mesh.gd palette). Outdoors it is lit like everything else (the look's two
// tones, shaders/look.gdshaderinc); indoors (indoor = true) like the rooms around it (shaders/interior.gdshader:
// ceiling light, no sun), with a little shaping so faces still read.
// No snow settles on people (old look.js noSnow).
shader_type spatial;

#include "res://shaders/look.gdshaderinc"

// styles: share the fabric atlas with the crowd renderer.
#include "res://scripts/wardrobe/fabric.gdshaderinc"
#include "res://scripts/wardrobe2_heads/skin.gdshaderinc"
#include "res://scripts/wardrobe2/textile.gdshaderinc"
uniform vec3 wardrobe2_sway1;
uniform vec3 wardrobe2_sway2;
uniform vec3 wardrobe2_sway3;
uniform vec3 wardrobe2_sway4;
varying vec3 styles_rest;
varying vec3 hair_rest_normal; // hair3d
uniform bool indoor = false;
uniform bool wardrobe2_floor_seat = false;

void vertex() {
	styles_rest = VERTEX;
	hair_rest_normal = NORMAL;
	int chain = int(UV2.x+.5);
	vec3 sway = chain == 1 ? wardrobe2_sway1 : chain == 2 ? wardrobe2_sway2 : chain == 3 ? wardrobe2_sway3 : wardrobe2_sway4;
	if (chain > 0) VERTEX += sway*UV2.y;
	if (wardrobe2_floor_seat) VERTEX.y = max(VERTEX.y, 0.002); // wardrobe2: drape long hems on the lawn
	LOOK_VERTEX
}

void fragment() {
	// hair3d: cards cut out fine strands (u 0..7/15) or springy coils (u 8/15..1).
	bool flyaway = UV.x > 7.5;
	float card_shade = 1.0;
	if (flyaway) {
		float lateral = UV.x - 8.0;
		vec2 strand = people_hair_card(lateral, UV.y);
		if (strand.x < .5) discard;
		card_shade = strand.y;
	}
	vec3 cloth = flyaway ? COLOR.rgb : styles_cloth(COLOR.rgb, styles_rest, UV.x);
	if (!flyaway) cloth = wardrobe2_surface(cloth,styles_rest,UV.y); // wardrobe2
	if (UV.x < -.01 && UV.x > -1.5) cloth *= people_stubble_grain(-UV.x, styles_rest); // hair3d
	vec3 n = look_world_normal(NORMAL, INV_VIEW_MATRIX);
	cloth *= mix(1.0, people_skin_fill(n, normalize(CAMERA_POSITION_WORLD - look_wp)), float(UV.y < -0.5 && UV.y > -1.5));
	if (flyaway || UV.y < -1.5) cloth = people_hair(cloth,n,styles_rest,normalize(CAMERA_POSITION_WORLD - look_wp)) * card_shade; // wardrobe2
	if (!flyaway && UV.y < -2.5) cloth *= people_hair_texture(floor(-UV.y - 1.5), styles_rest, normalize(hair_rest_normal)); // hair3d
	if (indoor) {
		float light = 0.74 + 0.14 * n.y + 0.14 * dot(n, normalize(vec3(-0.48, 0.55, 0.45) + normalize(CAMERA_POSITION_WORLD - look_wp)));
		ALBEDO = vec3(0.0); SPECULAR = 0.0; ROUGHNESS = 1.0;
		EMISSION = clamp(look_enc(cloth * light * 1.15), 0.0, 1.0);
	} else {
		LookOut o = look_surface(cloth, n, look_wp, CAMERA_POSITION_WORLD, vec3(0.0), 0.0);
		LOOK_FRAGMENT(o)
	}
}

void light() {
	if (!indoor) LOOK_LIGHT
}
