#include "res://shaders/include/gale.gdshaderinc"

global uniform vec4 map_wind;

float flora_gust(vec2 wp, float t) {
	vec2 dir = normalize(map_wind.xy + vec2(1e-4));
	vec2 q = wp * 0.045 - dir * t * map_wind.w * 0.06;
	float g = sky_noise2(q) * 0.7 + sky_noise2(q * 2.3 + vec2(5.1, 1.7)) * 0.3;
	return 0.15 + 0.85 * smoothstep(0.25, 0.85, g);
}

vec3 flora_wind_offset(vec3 wpos, float bend, float amp, float phase, float flutter) {
	float t = TIME;
	vec2 dir = normalize(map_wind.xy + vec2(1e-4));
	float s = map_wind.z;
	float gust = flora_gust(wpos.xz, t);
	float sway = sin(t * 1.6 + phase + dot(wpos.xz, dir) * 0.35) * 0.35 + 0.65;
	vec2 main_b = dir * gust * sway * s * amp * bend * bend;
	float f = (abs(fract(t * 2.7 + phase * 1.7 + wpos.y * 1.3) * 2.0 - 1.0) - 0.5) * flutter * s * gust * bend;
	vec3 calm = vec3(main_b.x + f * dir.y, -abs(main_b.x + main_b.y) * 0.25 * bend, main_b.y - f * dir.x);
	if (gale.w <= 0.0) {
		return calm;
	}
	float hard = gale_at(wpos.xz);
	vec2 blown = gale_push(wpos.xz) * amp * bend * bend * (3.2 + hard * sin(t * 23.0 + phase * 3.0) * 0.5);
	return calm + vec3(blown.x, -length(blown) * 0.30 * bend, blown.y);
}
