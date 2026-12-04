// The painted sky of the three.js game (src/look.js createSky): gradient to the same horizon colour the fog uses,
// sun halo and disc, stars at night, and the cloud layer 1.4 km up whose shadows the ground shows. Display-space
// colours throughout.
shader_type sky;

#include "res://shaders/look_common.gdshaderinc"

float cloud_density(vec2 p) {
	float detail = look_cfbm(mat2(vec2(0.6, 0.8), vec2(-0.8, 0.6)) * p * 3.1 + 0.4);
	return look_cloud_amount(look_cloud_base(p) + (detail - 0.5) * 0.09);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = clamp(d.y, -0.2, 1.0);
	vec3 sky = h < 0.18 ? mix(look_horizon_color(d), look_sky_mid, smoothstep(0.0, 0.18, h)) : mix(look_sky_mid, look_sky_top, smoothstep(0.18, 0.85, h));
	float away = 0.5 - 0.5 * dot(normalize(d.xz + 1e-4), normalize(look_sun_dir.xz + 1e-4));
	sky *= 1.0 - 0.10 * away * smoothstep(0.0, 0.5, h);
	float c = max(dot(d, look_sun_dir), 0.0);
	sky += look_sun_color * (0.22 * pow(c, 8.0) + 0.30 * pow(c, 64.0));
	sky += look_sun_color * smoothstep(0.9993, 0.9996, c) * step(-0.01, look_sun_dir.y) * 2.0 * (1.0 - look_overcast);
	vec3 g = floor(d * 420.0);
	float s = fract(dot(g, vec3(0.1031, 0.11369, 0.13787)) * 437.5 + g.x * g.z * 0.013);
	// Stars only through a clear sky: heavy cover (Open-Meteo cloud_cover, 0..1) or an overcast lid hides them all,
	// as the three.js game shows none under 100% cloud; the gaps of a partial layer still let some through.
	float clear = (1.0 - smoothstep(0.55, 0.85, look_cloud_cover)) * (1.0 - smoothstep(0.0, 0.4, look_overcast));
	sky += vec3(0.85, 0.9, 1.0) * step(0.9990, s) * (0.4 + 0.6 * fract(s * 91.7)) * night * smoothstep(0.02, 0.3, h) * clear;
	vec2 cp = look_cloud_uv(POSITION.xz + d.xz / (d.y + 0.16) * LOOK_CLOUD_H);
	float dens = cloud_density(cp);
	float toward = cloud_density(cp + normalize(look_sun_dir.xz + 1e-4) * 0.03);
	float lift = clamp((dens - toward) * 1.6 + 0.62 - dens * 0.22, 0.0, 1.0);
	vec3 cloud_lit = mix(look_horizon_sun, vec3(1.0), 0.6) * mix(vec3(1.0), look_sun_tint, 0.65) * (1.0 - 0.82 * night) + vec3(0.09, 0.12, 0.18) * night;
	vec3 cloud_shade = mix(sky, cloud_lit, 0.42) * (1.0 - 0.10 * dens);
	vec3 cloud_col = mix(cloud_shade, cloud_lit, lift);
	cloud_col += look_sun_color * pow(c, 10.0) * dens * (1.0 - dens) * 1.6;
	float seen = smoothstep(0.02, 0.24, d.y);
	float high = smoothstep(0.56, 0.78, look_cfbm((cp - look_cloud_off * 0.6) * vec2(0.22, 0.6) + 0.5)) * 0.14 * seen;
	sky = mix(sky, mix(sky, cloud_lit, 0.7), high);
	sky = mix(sky, cloud_col, dens * seen * 0.94);
	vec3 lid_tone = mix(look_horizon, vec3(dot(look_horizon, vec3(0.333))), 0.8);
	vec3 lid = lid_tone * mix(0.86, 0.66, smoothstep(0.0, 0.7, h)) * (0.97 + 0.06 * look_cloud_base(cp * 0.6));
	sky = mix(sky, lid, smoothstep(0.0, 0.85, look_overcast));
	sky += look_flash * vec3(0.20, 0.23, 0.32) * (0.5 + 0.5 * look_cloud_base(cp * 0.5));    // lightning lights the cloud from inside
	COLOR = sky;      // measured: the sky COLOR reaches the screen as written (display space)
}
