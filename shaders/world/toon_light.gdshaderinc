global uniform float sky_ps2_snap;

uniform vec3 shade_tint : source_color = vec3(0.42, 0.47, 0.62);
uniform vec3 rim_color : source_color = vec3(0.55, 0.75, 1.0);
uniform float rim_amount : hint_range(0.0, 1.0) = 0.22;
uniform float band_threshold : hint_range(-0.5, 0.5) = 0.04;
uniform float band_softness : hint_range(0.005, 0.3) = 0.035;
uniform float band_wobble : hint_range(0.0, 0.3) = 0.14;
uniform float min_light : hint_range(0.0, 0.3) = 0.10;
uniform vec3 shade_floor : source_color = vec3(0.10, 0.14, 0.24);
uniform float shade_floor_amount : hint_range(0.0, 2.0) = 0.6;
uniform float spec_strength : hint_range(0.0, 1.0) = 0.10;
uniform float spec_size : hint_range(0.0, 1.0) = 0.5;

varying float v_band_off;
varying float v_spec_mask;

float sky_band_offset(vec3 wp, vec3 n, float amount) {
	vec2 q = (abs(n.y) > 0.6) ? wp.xz : vec2(wp.x + wp.z, wp.y);
	float fw = sky_footprint(q * 0.9);
	float a = sky_noise2_bl(q * 0.9, fw) - 0.5;
	float b = sky_noise2_bl(q * 3.1 + vec2(4.7, 1.3), fw * 3.4) - 0.5;
	return (a * 0.75 + b * 0.25) * amount;
}

vec3 sky_floor(vec3 albedo) {
	return albedo * min_light + shade_floor * shade_floor_amount * 0.35;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	if (LIGHT_IS_DIRECTIONAL) {
		float shadow_att = smoothstep(0.10, 0.70, ATTENUATION);
		float thr = band_threshold + v_band_off;
		float band = smoothstep(thr - band_softness, thr + band_softness, ndl) * shadow_att;
		float lit = band * (0.80 + 0.20 * max(ndl, 0.0));
		vec3 irr = mix(shade_tint * (0.42 + 0.14 * clamp(ndl * 0.5 + 0.5, 0.0, 1.0)), vec3(lit), band);
		DIFFUSE_LIGHT += irr * LIGHT_COLOR / PI;

		vec3 h = normalize(LIGHT + VIEW + vec3(1e-5));
		float ndh = clamp(dot(NORMAL, h), 0.0, 1.0);
		float spec = smoothstep(0.990 - spec_size * 0.02, 0.996 - spec_size * 0.02, ndh) * spec_strength * v_spec_mask;
		float fres = pow(max(1.0 - ndv, 1e-4), 3.0);
		float rim = smoothstep(0.45, 0.75, fres) * (0.25 + 0.75 * band) * rim_amount;
		SPECULAR_LIGHT += (rim_color * rim * 0.30 + LIGHT_COLOR * spec * band * 0.35) / PI;
	} else {
		float att = clamp(ATTENUATION, 0.0, 2.0);
		float wrap = smoothstep(-0.10, 0.55, ndl);
		DIFFUSE_LIGHT += LIGHT_COLOR * wrap * att / PI;
	}
}
