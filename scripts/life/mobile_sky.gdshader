shader_type sky;
#include "res://shaders/look_common.gdshaderinc"

// Small-screen sky uses the same Cleveland clock, cloud layer, wind, cover and lightning
// as the ground. Two filtered noise taps replace repeated procedural cloud lighting.
void sky() {
	vec3 ray = EYEDIR;
	float h = max(ray.y, 0.0);
	vec3 gradient = mix(look_horizon_color(ray), look_sky_mid, smoothstep(0.0, 0.19, h));
	gradient = mix(gradient, look_sky_top, smoothstep(0.19, 0.85, h));
	if (AT_CUBEMAP_PASS) {
		COLOR = gradient;
	} else {
		float sun = max(dot(ray, look_sun_dir), 0.0);
		gradient += look_sun_color * (0.22 * pow(sun, 9.0) + 1.7 * smoothstep(0.9992, 0.9997, sun)) * (1.0 - look_overcast);
		vec2 uv = look_cloud_uv(POSITION.xz + ray.xz * (LOOK_CLOUD_H / (h + 0.16)));
		float cloud = look_cloud_amount(look_cloud_base(uv)) * smoothstep(0.03, 0.23, h);
		vec3 lit = mix(look_horizon_sun, vec3(1.0), 0.55) * (1.0 - 0.86 * night);
		vec3 sky_color = mix(gradient, lit, cloud * 0.83);
		COLOR = mix(sky_color, look_horizon * (0.94 - h * 0.22), look_overcast) + look_flash * vec3(0.16, 0.19, 0.27);
	}
}
