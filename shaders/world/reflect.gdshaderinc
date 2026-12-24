uniform vec3 sky_zenith_col : source_color = vec3(0.014, 0.026, 0.072);
uniform vec3 sky_mid_col : source_color = vec3(0.036, 0.078, 0.185);
uniform vec3 sky_horizon_col : source_color = vec3(0.068, 0.145, 0.265);
uniform vec3 moon_col : source_color = vec3(0.80, 0.90, 1.00);
uniform vec3 moon_dir = vec3(0.45, 0.44, -0.77);

vec3 sky_reflect(vec3 refl, float t, float star_amount) {
	refl.y = max(refl.y, 0.015);
	refl = normalize(refl);
	vec3 r = mix(sky_horizon_col, sky_mid_col, smoothstep(0.01, 0.24, refl.y));
	r = mix(r, sky_zenith_col, smoothstep(0.18, 0.65, refl.y));
	vec3 m_dir = normalize(moon_dir + vec3(1e-5));
	float m_dot = clamp(dot(refl, m_dir), 0.0, 1.0);
	float m_disc = smoothstep(0.9950, 0.9978, m_dot);
	float m_halo = pow(max(m_dot, 1e-4), 64.0) * 0.18 + pow(max(m_dot, 1e-4), 16.0) * 0.05;
	r += moon_col * m_halo;
	r = mix(r, moon_col * 0.85, m_disc);
	vec2 suv = refl.xz / (refl.y + 0.42) * 46.0;
	vec2 cell = floor(suv);
	vec2 f = fract(suv) - 0.5;
	float h = sky_hash2(cell);
	float star = step(0.964, h) * (1.0 - smoothstep(0.05, 0.20, length(f)));
	r += vec3(0.76, 0.90, 1.00) * star * (0.60 + 0.40 * sin(t * 2.4 + h * 45.0)) * 0.48 * star_amount;
	return r;
}
