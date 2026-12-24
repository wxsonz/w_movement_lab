shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded;

uniform vec3 moon_dir = vec3(0.45, 0.44, -0.77);
uniform float brightness : hint_range(0.2, 2.0) = 1.0;
uniform float base_thickness_nm : hint_range(200.0, 900.0) = 440.0;
uniform float wobble_amount : hint_range(0.0, 0.2) = 0.085;

varying vec3 v_local_n;
varying float v_phase;
varying float v_thick_bias;
varying float v_alpha_env;
varying float v_pop;

vec3 _thin_film_rgb(float ndv, float thickness_nm) {
	float n_film = 1.33;
	float sin2_t = max(1.0 - ndv * ndv, 0.0) / (n_film * n_film);
	float cos_t = sqrt(max(1.0 - sin2_t, 1e-4));
	float opd = 2.0 * n_film * thickness_nm * cos_t;
	vec3 phase = (6.2831853 * opd) / vec3(650.0, 510.0, 475.0) + 3.14159265;
	return 0.5 + 0.5 * cos(phase);
}

void vertex() {
	float phase = INSTANCE_CUSTOM.x;
	float pop = clamp(INSTANCE_CUSTOM.w, 0.0, 1.0);

	float t = TIME * 2.5 + phase * 6.2831853;
	float squash = 1.0 + wobble_amount * sin(t);
	float stretch = 1.0 / sqrt(max(squash, 0.25));
	VERTEX.y *= squash;
	VERTEX.xz *= stretch;

	float expand = mix(1.0, 1.62, pop * pop);
	VERTEX *= expand;

	v_local_n = normalize(NORMAL + vec3(1e-5));
	v_phase = phase;
	v_thick_bias = INSTANCE_CUSTOM.y;
	v_alpha_env = clamp(INSTANCE_CUSTOM.z, 0.0, 1.0);
	v_pop = pop;
}

void fragment() {
	if (v_alpha_env <= 0.005 || v_pop >= 0.995) {
		discard;
	}

	vec3 n_view = normalize(NORMAL + vec3(1e-5));
	vec3 v_view = normalize(VIEW + vec3(1e-5));
	float ndv = clamp(dot(n_view, v_view), 0.0, 1.0);

	float t = TIME * 0.75 + v_phase * 6.2831853;
	float swirl = sin(v_local_n.y * 4.5 + t * 1.4) * cos(v_local_n.x * 3.8 - t * 1.1)
		+ 0.45 * sin(v_local_n.z * 5.2 + v_local_n.y * 3.1 + t * 0.9);
	float thickness = base_thickness_nm + (v_thick_bias - 0.5) * 220.0 + swirl * 155.0;

	vec3 film = _thin_film_rgb(ndv, thickness);
	float hue_t = fract(thickness * 0.0022 + (1.0 - ndv) * 0.35);
	vec3 pastel = vec3(0.58, 0.58, 0.70) + vec3(0.42, 0.38, 0.36) * cos(6.2831853 * (hue_t + vec3(0.06, 0.36, 0.68)));
	vec3 irid = mix(film, pastel, 0.46);

	float fres = pow(max(1.0 - ndv, 1e-4), 2.25);
	float rim_band = 0.055 + 0.945 * fres;

	vec3 moon_v = normalize((VIEW_MATRIX * vec4(normalize(moon_dir + vec3(1e-5)), 0.0)).xyz + vec3(1e-5));
	vec3 h_primary = normalize(moon_v + v_view + vec3(1e-5));
	float spec_hi = smoothstep(0.950, 0.980, clamp(dot(n_view, h_primary), 0.0, 1.0));

	vec3 bounce_world = normalize(vec3(-moon_dir.x, -abs(moon_dir.y) * 0.55 - 0.35, -moon_dir.z) + vec3(1e-5));
	vec3 bounce_v = normalize((VIEW_MATRIX * vec4(bounce_world, 0.0)).xyz + vec3(1e-5));
	vec3 h_secondary = normalize(bounce_v + v_view + vec3(1e-5));
	float spec_lo = smoothstep(0.915, 0.958, clamp(dot(n_view, h_secondary), 0.0, 1.0)) * 0.55;

	float pop_mask = 1.0;
	float pop_flash = 0.0;
	if (v_pop > 0.001) {
		float hole = smoothstep(v_pop * 0.92, min(v_pop * 0.92 + 0.24, 1.0), fres);
		float fade_end = 1.0 - smoothstep(0.68, 1.0, v_pop);
		pop_mask = hole * fade_end;
		pop_flash = exp(-pow((fres - v_pop * 0.95) / 0.14, 2.0)) * fade_end * 0.95;
	}

	vec3 shell_col = irid * rim_band * (0.72 + 0.48 * fres) * pop_mask;
	vec3 spec_col = vec3(0.94, 0.98, 1.00) * (spec_hi * 1.15 + spec_lo * 0.65) * (1.0 - v_pop);
	vec3 pop_col = mix(irid, vec3(0.86, 0.96, 1.00), 0.5) * pop_flash;

	vec3 final_col = (shell_col + spec_col + pop_col) * v_alpha_env * brightness;
	ALBEDO = clamp(final_col, vec3(0.0), vec3(1.9));
	ALPHA = 1.0;
}
