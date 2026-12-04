// Trees (tools/outdoor/flora.gd), as the three.js game drew them (src/flora.js): leaf clusters cut out of one leaf
// texture, lit in the look with the crown's stored normals (the same on both faces of a card), the whole tree bending
// downwind as a cantilever, boughs swaying on their own rhythm and leaves fluttering faster in gusts (TREE_WIND).
// Leaf cards vanish while the deciduous trees are bare (look_leaf 0, December to March); spruces keep their needles.
//   UV: leaf texture (bark parts sit in its opaque white strip at u 0.03). UV2: sway phase, sway amount.
//   Instance transform: spin and scale, with the tree's tint (linear rgb / 100) in the shear slots x.y, y.x, y.z and
//   (kind + 8 if phones leave the tree out) / 100 in z.y. COLOR.a < 1: this vertex belongs to kind COLOR.a * 16 of the combined distant mesh.
//   lod_range: this mesh is drawn for trees whose distance from look_focus (the camera) is in [x, y): flora.js
//   picked near (< 150 m), far and distant (> 320 m) meshes per tree the same way. On phones (look_phone) the
//   near/far switch is at 80 m, as flora.js had it, and the trees world.js never placed on a phone are left out.
shader_type spatial;
render_mode cull_disabled, skip_vertex_transform;

#include "res://shaders/look.gdshaderinc"

uniform sampler2D leaf_tex : filter_linear_mipmap, repeat_disable;
uniform vec2 lod_range = vec2(0.0, 1e9);

varying vec3 tree_n;
varying vec3 tree_tint;

void vertex() {
	mat4 m = MODEL_MATRIX;
	tree_tint = vec3(m[0].y, m[1].x, m[1].z) * 100.0;
	float kind = m[2].y * 100.0;
	bool phone = look_phone > 0.5;
	bool dropped = kind > 7.5;
	kind -= dropped ? 8.0 : 0.0;
	m[0].y = 0.0; m[1].x = 0.0; m[1].z = 0.0; m[2].y = 0.0;
	vec3 ip = m[3].xyz;
	float d = length(ip.xz - look_focus.xz);
	vec2 lod = lod_range;
	if (phone) lod = mix(lod, vec2(80.0), step(abs(lod - 150.0), vec2(0.5)));   // the 150 m switch moves to 80 m
	bool hide = d < lod.x || d >= lod.y || (look_leaf < 0.5 && UV.x > 0.05) || (phone && dropped)
		|| (COLOR.a < 0.99 && abs(COLOR.a * 16.0 - kind) > 0.5);

	if (hide) {                                // nothing more to work out for a tree this mesh does not draw
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
		tree_n = vec3(0.0, 1.0, 0.0);
	} else {
		vec3 t = VERTEX;
		float gust = look_wind_gust(ip.xz);
		float force = look_wind.z * (0.3 + 1.0 * gust);
		vec3 wl = normalize(transpose(mat3(m)) * vec3(look_wind.x, 0.0, look_wind.y));   // the wind, in the tree's own frame
		float up = max(t.y - 0.8, 0.0) / 8.0;
		float trunk = (force * 0.5 + sin(look_time * 1.15 + ip.x * 0.31 + ip.z * 0.23) * 0.13 * force) * up * up * 1.7;   // the top moves most
		float bough = sin(look_time * 2.2 + UV2.x * 1.9 + ip.x) * 0.11 * force * UV2.y;                                // each bough on its own rhythm
		float leaf = sin(look_time * (6.5 + 5.0 * gust) + UV2.x * 3.1 + t.x * 4.0 + t.y * 2.7) * 0.055 * force * UV2.y;   // flutter
		t.xz += wl.xz * (trunk + bough);
		t.y += bough * 0.35 + leaf - trunk * trunk * 0.5;
		t.x += leaf * 0.6;

		vec3 wp = (m * vec4(t, 1.0)).xyz;
		look_wp = wp;
		tree_n = normalize(mat3(m) * NORMAL);
		VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz;
		NORMAL = normalize(mat3(VIEW_MATRIX) * tree_n);
		POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	}
}

void fragment() {
	vec4 tex = texture(leaf_tex, UV);
	if (tex.a < 0.42) discard;
	vec3 col = COLOR.rgb * tree_tint * look_dec(tex.rgb);
	LookOut o = look_surface(col, normalize(tree_n), look_wp, CAMERA_POSITION_WORLD, vec3(0.0), 1.0);
	LOOK_FRAGMENT(o)
}

void light() { LOOK_LIGHT }
