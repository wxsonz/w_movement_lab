shader_type sky;

uniform vec3 zenith_col : source_color = vec3(0.014, 0.026, 0.072);
uniform vec3 mid_col : source_color = vec3(0.036, 0.078, 0.185);
uniform vec3 horizon_col : source_color = vec3(0.068, 0.145, 0.265);

uniform vec3 twilight_zenith_col : source_color = vec3(0.052, 0.088, 0.215);
uniform vec3 twilight_mid_col : source_color = vec3(0.125, 0.205, 0.375);
uniform vec3 twilight_horizon_col : source_color = vec3(0.225, 0.355, 0.495);
uniform float twilight_mix : hint_range(0.0, 1.0) = 0.0;

uniform vec3 moon_disc_col : source_color = vec3(0.92, 0.96, 1.00);
uniform vec3 moon_mare_col : source_color = vec3(0.56, 0.69, 0.88);
uniform vec3 moon_halo_col : source_color = vec3(0.54, 0.82, 1.00);
uniform float moon_size : hint_range(0.02, 0.16) = 0.088;
uniform float crescent_amount : hint_range(0.0, 1.0) = 0.0;
uniform float moon_translucency : hint_range(0.0, 0.5) = 0.14;

uniform vec3 aurora_cyan_col : source_color = vec3(0.24, 0.92, 0.86);
uniform vec3 aurora_violet_col : source_color = vec3(0.46, 0.38, 0.96);
uniform float aurora_intensity : hint_range(0.0, 1.5) = 0.58;
uniform float star_intensity : hint_range(0.0, 1.5) = 1.05;

uniform vec3 cloud_lit_col : source_color = vec3(0.42, 0.62, 0.80);
uniform vec3 cloud_shd_col : source_color = vec3(0.032, 0.058, 0.132);
uniform float cloud_speed = 0.0032;

float _hash2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float _noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	vec2 u = f * f * (vec2(3.0) - 2.0 * f);
	float a = _hash2(i);
	float b = _hash2(i + vec2(1.0, 0.0));
	float c = _hash2(i + vec2(0.0, 1.0));
	float d = _hash2(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float _fbm(vec2 p) {
	float v = 0.0;
	float a = 0.52;
	mat2 rot = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	for (int i = 0; i < 4; i++) {
		v += a * _noise2(p);
		p = rot * p * 2.03 + vec2(11.7, 6.3);
		a *= 0.5;
	}
	return v;
}

vec3 _star_layer(vec2 uv, float threshold, float size_min, float size_max, float t) {
	vec2 cell = floor(uv);
	vec2 f = fract(uv) - 0.5;
	float h = _hash2(cell);
	if (h < threshold) {
		return vec3(0.0);
	}
	vec2 jitter = (vec2(_hash2(cell + vec2(19.1, 3.7)), _hash2(cell + vec2(7.3, 41.9))) - 0.5) * 0.58;
	vec2 d = f - jitter;
	float dist = length(d);
	float core = 1.0 - smoothstep(size_min, size_max, dist);

	float bright_norm = clamp((h - threshold) / max(1.0 - threshold, 1e-4), 0.0, 1.0);
	float cross_glint = exp(-abs(d.x) * 26.0) * exp(-abs(d.y) * 5.5)
		+ exp(-abs(d.y) * 26.0) * exp(-abs(d.x) * 5.5);
	float star_shape = core + cross_glint * 0.35 * smoothstep(0.55, 1.0, bright_norm);

	float twinkle = 0.62 + 0.38 * sin(t * (1.8 + fract(h * 27.3) * 3.4) + h * 62.83);
	float hue_pick = fract(h * 13.7);
	vec3 star_col = mix(vec3(0.72, 0.88, 1.00), vec3(1.00, 0.96, 0.86), smoothstep(0.25, 0.85, hue_pick));
	star_col = mix(star_col, vec3(0.78, 0.76, 1.00), smoothstep(0.82, 0.98, hue_pick) * 0.55);
	return star_col * star_shape * twinkle * (0.55 + 0.75 * bright_norm);
}

void sky() {
	vec3 dir = normalize(EYEDIR + vec3(1e-6));
	vec3 moon_d = length(LIGHT0_DIRECTION) > 1e-4
		? normalize(LIGHT0_DIRECTION)
		: normalize(vec3(0.45, 0.44, -0.77));

	float y = dir.y;
	float moon_dot = clamp(dot(dir, moon_d), 0.0, 1.0);

	vec3 z_col = mix(zenith_col, twilight_zenith_col, twilight_mix);
	vec3 m_col = mix(mid_col, twilight_mid_col, twilight_mix);
	vec3 h_col = mix(horizon_col, twilight_horizon_col, twilight_mix);

	float b0 = smoothstep(0.00, 0.22, y);
	float b1 = smoothstep(0.18, 0.62, y);
	vec3 col = mix(h_col, m_col, b0);
	col = mix(col, z_col, b1);

	float mist_band = exp(-pow(max(y, 0.0) / 0.13, 2.0));
	col += h_col * mist_band * (0.20 + 0.12 * twilight_mix);

	float moon_scatter = pow(max(moon_dot, 1e-4), 6.0) * 0.14 + pow(max(moon_dot, 1e-4), 22.0) * 0.22;
	col += moon_halo_col * moon_scatter * (0.82 + 0.22 * twilight_mix);

	float star_vis = smoothstep(0.04, 0.28, y) * (1.0 - 0.35 * twilight_mix) * star_intensity;
	if (star_vis > 0.01) {
		vec2 sky_uv = dir.xz / (y + 0.38);
		vec3 stars = _star_layer(sky_uv * 52.0, 0.968, 0.045, 0.19, TIME) * 1.15;
		stars += _star_layer(sky_uv * 110.0 + vec2(37.2, 14.8), 0.955, 0.04, 0.16, TIME * 1.25) * 0.62;
		stars += _star_layer(sky_uv * 195.0 + vec2(-22.5, 51.4), 0.942, 0.03, 0.13, TIME * 0.85) * 0.28;

		float mw_coord = dir.x * 0.72 + dir.z * 0.69 - 0.18 * dir.y;
		float mw_band = exp(-pow(mw_coord * 3.1, 2.0)) * smoothstep(0.10, 0.45, y);
		float mw_noise = _fbm(sky_uv * 1.8 + vec2(3.1, -1.7));
		vec3 mw_col = mix(vec3(0.20, 0.34, 0.62), vec3(0.36, 0.64, 0.86), mw_noise);
		col += mw_col * mw_band * smoothstep(0.32, 0.74, mw_noise) * 0.20 * (1.0 - 0.4 * twilight_mix);

		float moon_glare_mask = 1.0 - smoothstep(0.955, 0.994, moon_dot);
		col += stars * star_vis * moon_glare_mask;
	}

	if (y > 0.06 && aurora_intensity > 0.01) {
		vec2 a_uv = dir.xz / (y + 0.46);
		float drift = TIME * 0.038;
		float wave1 = sin(a_uv.x * 1.35 + a_uv.y * 0.65 + drift * 2.1 + _fbm(a_uv * 0.85 + vec2(drift, -drift * 0.4)) * 3.6);
		float ribbon1 = exp(-pow(wave1 * 2.4, 2.0));

		float wave2 = sin(a_uv.x * 0.95 - a_uv.y * 1.15 - drift * 1.5 + _fbm(a_uv * 1.15 + vec2(-drift * 0.7, drift)) * 3.1 + 1.4);
		float ribbon2 = exp(-pow(wave2 * 2.8, 2.0));

		float curtain = 0.55 + 0.45 * _noise2(vec2(a_uv.x * 5.2 + drift * 2.4, a_uv.y * 1.8 - drift));
		float height_env = smoothstep(0.10, 0.28, y) * (1.0 - smoothstep(0.58, 0.90, y));

		vec3 a_col1 = mix(aurora_cyan_col, aurora_violet_col, smoothstep(0.22, 0.65, y));
		vec3 a_col2 = mix(vec3(0.36, 0.96, 0.80), aurora_violet_col, 0.55);
		vec3 aurora = (a_col1 * ribbon1 * 0.72 + a_col2 * ribbon2 * 0.50) * curtain * height_env;
		col += aurora * aurora_intensity * (1.0 - 0.30 * twilight_mix) * 0.48;
	}

	vec3 m_up = abs(moon_d.y) < 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
	vec3 m_right = normalize(cross(m_up, moon_d));
	vec3 m_top = normalize(cross(moon_d, m_right));
	vec2 m_local = vec2(dot(dir, m_right), dot(dir, m_top)) / max(moon_size, 0.01);
	float m_r = length(m_local);

	if (moon_dot > 0.0) {
		float disc = 1.0 - smoothstep(0.96, 1.015, m_r);
		if (disc > 0.001) {
			float mare = _fbm(m_local * 2.6 + vec2(1.4, -0.9));
			float mare_fine = _noise2(m_local * 6.5 + vec2(-2.1, 3.3));
			float mare_mask = smoothstep(0.44, 0.72, mare * 0.75 + mare_fine * 0.25);

			float lit_crescent = 1.0;
			if (crescent_amount > 0.01) {
				vec2 sh_off = vec2(0.58 + (1.0 - crescent_amount) * 1.15, 0.14);
				float sh_r = length(m_local - sh_off);
				lit_crescent = smoothstep(0.86, 0.97, sh_r);
			}

			float limb = smoothstep(0.55, 0.98, m_r);
			vec3 lit_moon = mix(moon_disc_col, moon_mare_col, mare_mask * 0.34);
			lit_moon = mix(lit_moon, vec3(0.96, 0.99, 1.00), limb * 0.28);
			vec3 earthshine = mix(col, moon_mare_col * 0.32, 0.45);
			vec3 final_moon = mix(earthshine, lit_moon * 1.18, lit_crescent);

			float moon_alpha = disc * (1.0 - moon_translucency * (1.0 - limb * 0.65));
			col = mix(col, final_moon, clamp(moon_alpha, 0.0, 1.0));
		}

		float corona = exp(-max(m_r - 0.98, 0.0) * 5.2) * smoothstep(0.85, 1.02, m_r);
		float outer_halo = pow(max(moon_dot, 1e-4), 42.0) * 0.52;
		col += moon_halo_col * (corona * 0.58 + outer_halo);
	}

	if (y > -0.01) {
		float az = atan(dir.x, -dir.z);
		vec2 dome_uv = vec2(az * 2.1 + TIME * cloud_speed, y * 4.8);
		float c_base = _fbm(dome_uv * vec2(1.1, 0.95));
		float c_detail = _fbm(dome_uv * vec2(2.6, 2.8) + vec2(3.4, -1.2));
		float c_env = smoothstep(0.015, 0.075, y) * (1.0 - smoothstep(0.18, 0.36, y));
		float density = (c_base * 0.58 + c_detail * 0.42) * 0.78 + c_env * 0.36 - 0.24;
		float cloud_mask = smoothstep(0.46, 0.56, density) * smoothstep(0.01, 0.05, y);

		if (cloud_mask > 0.001) {
			float moon_az = atan(moon_d.x, -moon_d.z);
			vec2 m_off = normalize(vec2(sin(moon_az - az), max(moon_d.y - y + 0.14, 0.12)) + vec2(1e-5)) * 0.15;
			float d_m = (_fbm((dome_uv + m_off) * vec2(1.1, 0.95)) * 0.58
				+ _fbm((dome_uv + m_off) * vec2(2.6, 2.8) + vec2(3.4, -1.2)) * 0.42) * 0.78 + c_env * 0.36 - 0.24;
			float self_lit = smoothstep(-0.07, 0.08, density - d_m);
			float rim = smoothstep(0.46, 0.53, density) * (1.0 - smoothstep(0.53, 0.65, density)) * pow(max(moon_dot, 1e-4), 1.8);
			vec3 c_col = mix(cloud_shd_col, cloud_lit_col, clamp(self_lit * 0.62 + pow(max(moon_dot, 1e-4), 3.0) * 0.45, 0.0, 1.0));
			c_col += moon_halo_col * rim * 0.75;
			col = mix(col, c_col, cloud_mask * 0.76);
		}
	}

	if (y < 0.0) {
		col = mix(h_col * 0.72, vec3(0.025, 0.048, 0.105), smoothstep(0.0, -0.35, y));
	}

	COLOR = clamp(col, vec3(0.0), vec3(2.4));
}
