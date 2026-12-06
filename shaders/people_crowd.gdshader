// Massed people (scripts/people/crowd_mm.gd): one MultiMesh per body shape, skinned here in the vertex shader
// from a small texture of baked bone matrices (scripts/people/anim.gd poses, 16 animations x 32 frames), so a
// crowd costs one draw call per shape and no CPU skinning. Colours come from per-instance palette indices.
//
// Mesh (scripts/people/body_mesh.gd crowd_mesh): the 22-bone rig (scripts/people/rig.gd), up to 4 bones a vertex:
// UV packs the joint pairs; CUSTOM0.xyz supplies weights 1 through 3 without packing.
// CUSTOM0.w marks the facial vertices and UV2.y supplies the palette slot and prop.
// INSTANCE_CUSTOM (small integers, exact even as half floats):
//   r = animation row * 32 + frame (0..31)
//   g = skin * 128 + hair * 8 + pants          b = top * 128 + shoes * 16 + hat * 2
//   a = prop id (0 none; body_mesh.gd PROPS) + 8 * eye colour + 64 * top pattern (0 plain, 1 stripes, 2 check,
//       3 quilted bands); the pattern is drawn per pixel from the rest-pose position, so it moves with the cloth
// Lighting as shaders/people_skin.gdshader (indoor = rooms' light, else the outdoor look).
shader_type spatial;

#include "res://shaders/look.gdshaderinc"

#include "res://scripts/wardrobe/fabric.gdshaderinc"
#include "res://scripts/wardrobe2_heads/skin.gdshaderinc"
varying float styles_tile;
varying flat float skin_weight;
varying flat float hair_weight; // wardrobe2
uniform sampler2D bones : filter_nearest, repeat_disable;     // width 22 * 3 texels (rows of 3x4), height anims*32 + emote rows
uniform bool indoor = false;
uniform vec3 skin_pal[12];
uniform vec3 hair_pal[10];
uniform vec3 top_pal[16];
uniform vec3 pants_pal[8];
uniform vec3 shoe_pal[8];
uniform vec3 hat_pal[8];
uniform vec3 eye_pal[6];
uniform vec3 fixed_pal[16];      // slots that do not depend on the look (dark, white, bag, badge, sole, tray, food)

varying vec3 v_col;
#include "res://scripts/wardrobe2/textile.gdshaderinc"
uniform bool w2_custom = false;
uniform vec3 w2_topColor;
uniform vec3 w2_pants;
uniform vec3 w2_shoeColor;
uniform vec3 w2_hatColor;
uniform vec3 w2_hairColor;
uniform vec3 w2_inner;
varying float wardrobe2_textile;
varying vec3 v_rest;       // rest-pose position (pattern coordinates)
varying float v_pat;       // top pattern on top-coloured vertices, else 0

mat4 bone_m(int b, int row) {
	vec4 r0 = texelFetch(bones, ivec2(b * 3, row), 0);
	vec4 r1 = texelFetch(bones, ivec2(b * 3 + 1, row), 0);
	vec4 r2 = texelFetch(bones, ivec2(b * 3 + 2, row), 0);
	return transpose(mat4(r0, r1, r2, vec4(0.0, 0.0, 0.0, 1.0)));
}

void vertex() {
	vec4 cu = INSTANCE_CUSTOM;
	vec3 vertex_rest = VERTEX;
	int row = int(cu.r + 0.5);
	int slot_prop = int(UV2.y + 0.5);
	int detail = int(CUSTOM0.w + 0.5);
	wardrobe2_textile = float(slot_prop / 512); // wardrobe2
	slot_prop %= 512;
	int prop = slot_prop / 64;
	int slot = slot_prop - prop * 64;
	hair_weight = float(slot == 1);
	skin_weight = (slot == 0 || slot >= 44) ? 1.0 : 0.0;
	// Blinks are in local pose space, staggered by the stable placement and eye palette.
	if (detail >= 2 && abs(VERTEX.y - 1.653) < 0.027 && VERTEX.z < -0.04) {
		float seed = abs(MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.61);
		float phase = mod(TIME + seed, 4.2 + mod(seed, 2.0));
		float blink = max(0.0, 1.0 - abs(phase - 0.14) / 0.09);
		int animation = row / 32; // Anim.BAKED
		if (animation == 19 || animation == 7) blink = max(blink, 0.25);
		if (detail == 5 && animation >= 14 && animation <= 16) VERTEX.y -= 0.0025;
		if (detail == 2 || detail == 3 || detail == 7) {
			float eye_y = 1.653 + (VERTEX.y - 1.653) * 0.25;
			VERTEX.y = mix(VERTEX.y, eye_y, blink);
			if (detail == 3 || detail == 7) {
				VERTEX.x += 0.003 * sin(floor((TIME + seed) / 2.4) * 2.39);
			}
		}
	}
	if ((detail == 4 || detail == 7) && VERTEX.y < 1.621) {
		int animation = row / 32;
		float smile = animation == 23 ? 1.0 : (animation == 9 || animation == 18 ? 0.68 : 0.0);
		VERTEX.y += smile * 0.007 * smoothstep(0.0, 0.031, abs(VERTEX.x));
	}
	int a = int(cu.a + 0.5);
	int want = a - (a / 8) * 8;      // prop: the low 3 bits
	if (prop != 0 && prop != want) {
		VERTEX = vec3(0.0); NORMAL = vec3(0.0, 1.0, 0.0);      // a prop this person is not holding: collapsed
	} else {
		int i01 = int(UV.x + 0.5), i23 = int(UV.y + 0.5);
		vec4 w = vec4(1.0 - CUSTOM0.x - CUSTOM0.y - CUSTOM0.z, CUSTOM0.xyz);
		vec4 p = vec4(VERTEX, 1.0);
		mat4 m = bone_m(i01 - (i01 / 32) * 32, row) * w.x;
		if (w.y > 0.0) m += bone_m(i01 / 32, row) * w.y;
		if (w.z > 0.0) m += bone_m(i23 - (i23 / 32) * 32, row) * w.z;
		if (w.w > 0.0) m += bone_m(i23 / 32, row) * w.w;
		VERTEX = (m * p).xyz;
		if (row / 32 == 12) VERTEX.y = max(VERTEX.y, 0.002); // wardrobe2: Anim.BAKED sit_floor
		NORMAL = normalize(mat3(m) * NORMAL);
	}
	v_rest = vertex_rest;
	int inner_low = a / 256; // styles: colour of the hem under a coat
	a %= 256;
	int pat = a / 64;
	int eye = (a - pat * 64) / 8;
	v_pat = (slot == 2) ? float(pat) : 0.0;
	int g = int(cu.g + 0.5), b = int(cu.b + 0.5);
	int skin = g / 128, hair = (g / 8) - (g / 128) * 16, pants = g - (g / 8) * 8;
	int top = b / 128, shoes = (b / 16) - (b / 128) * 8, hat = (b / 2) - (b / 16) * 8;
	vec3 c = fixed_pal[min(slot, 15)];
	styles_tile = (slot >= 39 ? 0.0 : float(clamp(slot - 24, 0, 4)));
	// PR #8's fitted soft stubble: a subtle hair-colour shadow, including custom dye.
	if (slot >= 44) {
		vec3 dye = w2_custom ? w2_hairColor : hair_pal[hair];
		c = skin_pal[skin] * mix(vec3(1.0), vec3(.69) + .20 * dye, float(slot - 43) / 10.0);
	}
	else if (slot == 43) c = mix(hair_pal[hair],vec3(.66,.42,.17),.66); // wardrobe2
	else if (slot >= 39) c = mix(skin_pal[skin],hair_pal[hair],.25+.225*float(slot-39));
	else if (slot == 37) c = mix(skin_pal[skin], vec3(0.402, 0.082, 0.110), 0.55);
	else if (slot == 38) c = mix(skin_pal[skin], vec3(0.191, 0.025, 0.063), 0.64);
	else if (slot >= 29) c = hat_pal[slot - 29]; // styles: woven dye
	else if (slot == 28) c = fixed_pal[8];
	else if (slot >= 25) c = top_pal[top];
	else if (slot == 24) c = top_pal[(b % 2) * 8 + inner_low];
	else if (slot >= 16) c = hat_pal[slot - 16]; // styles: accessory dye
	vec3 s = skin_pal[skin];
	if (slot == 0) c = s;
	else if (slot == 1) c = hair_pal[hair];
	else if (slot == 2) c = top_pal[top];
	else if (slot == 3) c = top_pal[top] * 0.5;          // trim: 0.71 in display space is about 0.5 linear
	else if (slot == 4) c = pants_pal[pants];
	else if (slot == 5) c = shoe_pal[shoes];
	else if (slot == 6) c = hat_pal[hat];
	else if (slot == 10) c = s * vec3(0.77, 0.49, 0.51);   // lips: skin times (0.79, 0.53, 0.57) display -> linear
	else if (slot == 12) c = eye_pal[eye];
	if (w2_custom) {
		if (slot == 1) c = w2_hairColor;
		else if (slot >= 39 && slot <= 41) c = mix(skin_pal[skin], w2_hairColor, .25+.225*float(slot-39));
		else if (slot == 2 || (slot >= 25 && slot <= 27)) c = w2_topColor;
		else if (slot == 3) c = .5*w2_topColor;
		else if (slot == 4) c = w2_pants;
		else if (slot == 5) c = w2_shoeColor;
		else if (slot == 6) c = w2_hatColor;
		else if (slot == 24) c = w2_inner;
	}
	// wardrobe2: fitted facial hair carries fractional coverage at the soft perimeter.
	v_col = (slot == 1 && detail == 1) ? mix(s, .80 * c, UV2.x) : c * UV2.x;
	LOOK_VERTEX
}

vec3 pattern(vec3 c) {
	if (v_pat < 0.5) return c;
	if (v_pat < 1.5) return c * (fract(v_rest.y * 16.0) < 0.5 ? 0.62 : 1.0);                       // stripes
	if (v_pat < 2.5) {                                                                           // check
		float a = step(0.5, fract(v_rest.y * 11.0));
		float b = step(0.5, fract((v_rest.x + v_rest.z) * 11.0));
		return c * (1.0 - 0.22 * a - 0.22 * b) + vec3(0.02) * a * b;
	}
	float q = abs(fract(v_rest.y * 9.0) - 0.5);                                                  // quilted bands
	return c * (0.7 + 0.3 * smoothstep(0.0, 0.18, q));
}

void fragment() {
	vec3 col = styles_cloth(pattern(v_col),v_rest,styles_tile);
	col = wardrobe2_surface(col,v_rest,wardrobe2_textile); // wardrobe2
	vec3 n = look_world_normal(NORMAL, INV_VIEW_MATRIX);
	col *= mix(1.0, people_skin_fill(n, normalize(CAMERA_POSITION_WORLD - look_wp)), skin_weight);
	if (hair_weight > .5) col = people_hair(col,n,v_rest,normalize(CAMERA_POSITION_WORLD - look_wp)); // wardrobe2
	if (indoor) {
		float light = 0.74 + 0.14 * n.y + 0.14 * dot(n, normalize(vec3(-0.48, 0.55, 0.45) + normalize(CAMERA_POSITION_WORLD - look_wp)));
		ALBEDO = vec3(0.0); SPECULAR = 0.0; ROUGHNESS = 1.0;
		EMISSION = clamp(look_enc(col * light * 1.15), 0.0, 1.0);
	} else {
		LookOut o = look_surface(col, n, look_wp, CAMERA_POSITION_WORLD, vec3(0.0), 0.0);
		LOOK_FRAGMENT(o)
	}
}

void light() {
	if (!indoor) LOOK_LIGHT
}
