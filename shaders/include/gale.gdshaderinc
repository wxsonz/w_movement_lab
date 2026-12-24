#ifndef GALE_INC
#define GALE_INC

global uniform vec4 gale;

const float GALE_PACE = 42.0;
const float GALE_DROPS = 0.36;

float gale_age(vec2 p) {
	return (gale.z - distance(p, gale.xy)) / GALE_PACE;
}

vec2 gale_way(vec2 p) {
	return normalize(p - gale.xy + vec2(1e-3));
}

float gale_at(vec2 p) {
	if (gale.w <= 0.0) {
		return 0.0;
	}
	float a = gale_age(p);
	if (a <= 0.0) {
		return 0.0;
	}
	return gale.w * smoothstep(0.0, 0.30, a) * exp(-GALE_DROPS * a) * (0.80 + 0.20 * sin(a * 5.0 + dot(p, vec2(0.13, 0.07))));
}

vec2 gale_push(vec2 p) {
	if (gale.w <= 0.0) {
		return vec2(0.0);
	}
	float a = gale_age(p);
	if (a < -1.4) {
		return vec2(0.0);
	}
	float draw = -0.16 * smoothstep(-1.4, -0.2, a) * (1.0 - smoothstep(-0.2, 0.05, a));
	float rock = 0.20 * sin(a * 2.5 + dot(p, vec2(0.21, 0.17))) * smoothstep(0.5, 2.5, a) * exp(-0.24 * max(a, 0.0)) * smoothstep(14.0, 10.0, a);
	return gale_way(p) * (gale_at(p) + (draw + rock) * gale.w);
}

vec2 gale_carry(vec2 p, float v, out float hide) {
	hide = 1.0;
	if (gale.w <= 0.0) {
		return vec2(0.0);
	}
	float a = gale_age(p);
	if (a <= 0.0) {
		return vec2(0.0);
	}
	hide = 1.0 - smoothstep(6.0, 9.0, a) + smoothstep(9.5, 13.0, a);
	return a < 9.25 ? gale_way(p) * gale.w * v / GALE_DROPS * (1.0 - exp(-GALE_DROPS * a)) : vec2(0.0);
}

#endif
