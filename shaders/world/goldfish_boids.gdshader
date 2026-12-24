shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

uniform vec3 vermilion_col : source_color = vec3(0.96, 0.24, 0.12);
uniform vec3 belly_gold_col : source_color = vec3(0.96, 0.64, 0.24);
uniform vec3 sarasa_white_col : source_color = vec3(0.95, 0.88, 0.78);
uniform vec3 amber_gold_col : source_color = vec3(0.95, 0.52, 0.14);
uniform vec3 fin_rim_col : source_color = vec3(1.00, 0.74, 0.38);

varying float v_spine;
varying float v_fin;
varying float v_eye;
varying float v_morph;
varying float v_glow;
varying float v_phase;
varying vec2 v_uv;

void vertex() {
	float speed_mul = clamp(INSTANCE_CUSTOM.y, 0.6, 2.8);
	float phase = TIME * (5.4 * speed_mul) + INSTANCE_CUSTOM.x * 6.2831853;

	float z_norm = clamp(UV.x, 0.0, 1.0);
	float spine_flex = COLOR.r;
	float fin_mask = COLOR.g;
	float fin_vert = COLOR.b;

	float body_wave = sin(phase - z_norm * 4.4) * 0.13 * spine_flex;
	float fin_wave_x = sin(phase - z_norm * 5.8 - 1.45) * 0.19 * fin_mask;
	float fin_wave_y = cos(phase * 0.85 - z_norm * 4.2 - 0.95) * 0.075 * fin_mask * fin_vert;

	float twist = cos(phase - z_norm * 2.6) * 0.13 * spine_flex;
	float ct = cos(twist);
	float st = sin(twist);
	vec2 rot_xy = vec2(VERTEX.x * ct - VERTEX.y * st, VERTEX.x * st + VERTEX.y * ct);
	VERTEX.xy = rot_xy;

	VERTEX.x += body_wave + fin_wave_x;
	VERTEX.y += fin_wave_y;

	v_spine = z_norm;
	v_fin = fin_mask;
	v_eye = COLOR.a;
	v_morph = clamp(INSTANCE_CUSTOM.z, 0.0, 1.0);
	v_glow = clamp(INSTANCE_CUSTOM.w, 0.4, 2.0);
	v_phase = INSTANCE_CUSTOM.x;
	v_uv = UV;
}

void fragment() {
	float dorsal_grad = smoothstep(0.18, 0.82, v_uv.y);
	vec3 ryukin = mix(belly_gold_col, vermilion_col, dorsal_grad);

	float patch_wave = sin(v_spine * 11.5 + v_phase * 18.0) * cos(v_uv.y * 6.5 - v_phase * 9.0);
	float sarasa_mask = smoothstep(-0.08, 0.22, patch_wave);
	vec3 sarasa = mix(sarasa_white_col, vermilion_col, sarasa_mask);

	vec3 oranda = mix(vec3(0.96, 0.80, 0.48), amber_gold_col, dorsal_grad * 0.85);

	vec3 body_col = v_morph < 0.5
		? mix(ryukin, sarasa, v_morph * 2.0)
		: mix(sarasa, oranda, (v_morph - 0.5) * 2.0);

	vec3 fin_col = mix(body_col * 1.04, fin_rim_col, smoothstep(0.25, 0.95, v_spine) * 0.65 + 0.15);
	vec3 col = mix(body_col, fin_col, v_fin);

	float eye_m = smoothstep(0.65, 0.90, v_eye);
	col = mix(col, vec3(0.04, 0.05, 0.09), eye_m);

	float ndv = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float fres = pow(max(1.0 - ndv, 1e-4), 2.2);

	float pulse = 0.90 + 0.10 * sin(TIME * 2.4 + v_phase * 12.56);
	vec3 body_emiss = col * (0.20 + 0.24 * fres) * v_glow * pulse * (1.0 - eye_m);
	vec3 fin_emiss = mix(col, fin_rim_col, 0.45) * (0.34 + 0.36 * fres) * v_glow * pulse;

	ALBEDO = clamp(col, vec3(0.0), vec3(1.2));
	EMISSION = clamp(mix(body_emiss, fin_emiss, v_fin), vec3(0.0), vec3(0.95));
	ROUGHNESS = 0.35;
}

void light() {
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float ndv = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float fres = pow(max(1.0 - ndv, 1e-4), 2.8);

	if (LIGHT_IS_DIRECTIONAL) {
		float shadow_att = smoothstep(0.12, 0.70, ATTENUATION);
		float band = smoothstep(0.04, 0.24, ndl) * shadow_att;
		DIFFUSE_LIGHT += mix(vec3(0.18), vec3(0.85 + 0.15 * ndl), band) * LIGHT_COLOR / PI;
		SPECULAR_LIGHT += fin_rim_col * fres * (0.20 + 0.80 * v_fin) * 0.20 * LIGHT_COLOR / PI;
	} else {
		float att = clamp(ATTENUATION, 0.0, 2.0);
		DIFFUSE_LIGHT += LIGHT_COLOR * (0.35 + 0.65 * ndl) * att / PI;
	}
}
