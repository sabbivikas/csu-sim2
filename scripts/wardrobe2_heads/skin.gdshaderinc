// wardrobe2: low-frequency bounce and directional wrap keep the nose and eye sockets readable.
float people_skin_fill(vec3 n, vec3 view_dir) {
	float edge = 1.0 - max(0.0, dot(n, view_dir));
	float wrap = clamp((dot(n,normalize(vec3(-0.6,0.78,0.36))) + 0.45) / 1.45,0.0,1.0);
	return 0.72 + 0.48 * wrap + 0.13 * edge * edge;
}

// A broad highlight follows the planes of each lock. Fade fine grain before it aliases.
vec3 people_hair(vec3 dye, vec3 n, vec3 rest, vec3 view_dir) {
	float wave = rest.y * 102.0 + sin(rest.z * 29.0 + rest.x * 41.0) * 2.0;
	float detail = clamp(1.0 - fwidth(wave),0.0,1.0);
	float sheen = pow(max(0.0, dot(n,normalize(view_dir + vec3(-.6,.9,.2)))), 5.0);
	return dye * (0.82 + .13 * sin(wave) * detail + .28 * sheen) + vec3(.022,.018,.015) * sheen;
}
