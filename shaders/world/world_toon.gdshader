shader_type spatial;
render_mode diffuse_lambert;

#include "res://shaders/include/see_her.gdshaderinc"
uniform vec3 lit_color : source_color = vec3(0.90, 0.83, 0.75);
uniform vec3 shade_color : source_color = vec3(0.42, 0.34, 0.48);
uniform vec3 moss_lit : source_color = vec3(0.34, 0.54, 0.28);
uniform vec3 moss_shade : source_color = vec3(0.16, 0.27, 0.26);
uniform float moss_top : hint_range(0.0, 1.0) = 0.35;
uniform float moss_base : hint_range(0.0, 1.0) = 0.28;
uniform float moss_base_height = 0.48;
uniform float moss_scale = 0.52;
uniform float panel_strength : hint_range(0.0, 0.4) = 0.08;
uniform float panel_size = 2.0;
uniform float rain_streaks : hint_range(0.0, 0.35) = 0.12;
uniform float cel_threshold = 0.06;
uniform float cel_softness = 0.07;
uniform vec3 rim_color : source_color = vec3(1.0, 0.72, 0.46);
uniform float rim_amount : hint_range(0.0, 0.8) = 0.18;
uniform float world_grime : hint_range(0.0, 0.4) = 0.10;
uniform float surface_roughness : hint_range(0.1, 1.0) = 0.84;
uniform float spec_strength : hint_range(0.0, 1.0) = 0.16;

varying vec3 v_wpos;
varying vec3 v_wnorm;
varying float v_moss;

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
	v += 0.55 * _noise2(p);
	v += 0.30 * _noise2(p * 2.13 + vec2(17.2, 9.4));
	v += 0.15 * _noise2(p * 4.41 + vec2(3.7, 29.1));
	return v;
}

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	SEE_HER
	vec3 an = abs(v_wnorm);
	bool is_top = an.y > an.x && an.y > an.z;
	vec2 uv_tri = is_top ? v_wpos.xz : (an.x > an.z ? v_wpos.zy : v_wpos.xy);

	float n_broad = _fbm(uv_tri * 0.42);
	float n_fine = _noise2(uv_tri * 3.4);
	vec2 p_cell = abs(fract(uv_tri / max(panel_size, 0.2) - 0.5) - 0.5);
	float seam = 1.0 - smoothstep(0.0, 0.024, min(p_cell.x, p_cell.y));

	float streak = 0.0;
	if (!is_top && rain_streaks > 0.005) {
		float s_n = _noise2(vec2(uv_tri.x * 3.2, uv_tri.y * 0.22));
		float s_fine = _noise2(vec2(uv_tri.x * 8.5 + 3.1, uv_tri.y * 0.35));
		streak = smoothstep(0.56, 0.84, s_n * 0.65 + s_fine * 0.35) * rain_streaks;
	}

	float m_noise = _fbm(v_wpos.xz * moss_scale + vec2(v_wpos.y * 0.6, -v_wpos.y * 0.4));
	float top_mask = smoothstep(0.55, 0.82, v_wnorm.y)
		* smoothstep(0.58 - moss_top * 0.44, 0.72 - moss_top * 0.34, m_noise) * step(0.01, moss_top);
	float base_h = 1.0 - smoothstep(0.0, max(moss_base_height, 0.05), max(v_wpos.y, 0.0));
	float base_mask = base_h
		* smoothstep(0.54 - moss_base * 0.44, 0.70 - moss_base * 0.34, m_noise) * step(0.01, moss_base);
	float moss = clamp(max(top_mask, base_mask), 0.0, 1.0);

	float grime = 1.0 - world_grime * (1.0 - n_broad) - panel_strength * seam - streak - 0.035 * (1.0 - n_fine);
	vec3 base_lit = mix(lit_color, moss_lit, moss) * grime;

	ALBEDO = base_lit;
	v_moss = moss;
	ROUGHNESS = mix(surface_roughness, 0.94, moss);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 half_v = normalize(LIGHT + VIEW + vec3(1e-5));
	float ndh = clamp(dot(NORMAL, half_v), 0.0, 1.0);
	float spec_pow = mix(96.0, 12.0, ROUGHNESS);
	float spec_lobe = pow(max(ndh, 1e-4), spec_pow) * (1.0 - ROUGHNESS * 0.72) * spec_strength;

	if (LIGHT_IS_DIRECTIONAL) {
		float shadow_att = smoothstep(0.10, 0.70, ATTENUATION);
		float wrap_ndl = max(ndl, 0.0);
		float band = smoothstep(cel_threshold - cel_softness, cel_threshold + cel_softness, ndl) * shadow_att;
		float soft_lit = mix(wrap_ndl * shadow_att, band * (0.76 + 0.24 * wrap_ndl), 0.60);
		vec3 shd_bounce = vec3(0.08, 0.11, 0.19) * (0.65 + 0.35 * clamp(ndl * 0.5 + 0.5, 0.0, 1.0));
		DIFFUSE_LIGHT += mix(shd_bounce, vec3(soft_lit), band) * LIGHT_COLOR / PI;

		float fres = pow(max(1.0 - ndv, 1e-4), 3.4);
		float rim = smoothstep(0.42, 0.76, fres) * (0.14 + 0.86 * band) * rim_amount;
		SPECULAR_LIGHT += (rim_color * rim * 0.26 + LIGHT_COLOR * spec_lobe * band * 0.45) / PI;
	} else {
		float local_wrap = smoothstep(-0.12, 0.62, ndl);
		float att = clamp(ATTENUATION, 0.0, 2.0);
		DIFFUSE_LIGHT += LIGHT_COLOR * local_wrap * att / PI;
		SPECULAR_LIGHT += LIGHT_COLOR * spec_lobe * max(ndl, 0.0) * att * 0.65 / PI;
	}
}
