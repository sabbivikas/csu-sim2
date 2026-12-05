// wardrobe2: a low-cost soft fill in shadows, with a small camera-facing edge lift.
float people_skin_fill(vec3 n, vec3 view_dir) {
	float rim = 1.0 - max(0.0, dot(n, view_dir));
	return 1.0 + 0.07 * (0.5 + 0.5 * n.y) + 0.045 * rim * rim;
}
