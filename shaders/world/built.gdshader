shader_type spatial;
render_mode diffuse_lambert;

#include "res://shaders/include/see_her.gdshaderinc"
#include "res://shaders/include/sky_noise.gdshaderinc"
#include "res://shaders/world/toon_light.gdshaderinc"
#include "res://shaders/world/box.gdshaderinc"

uniform int pattern = 0;
uniform vec3 col_a : source_color = vec3(0.40, 0.33, 0.30);
uniform vec3 col_b : source_color = vec3(0.30, 0.24, 0.24);
uniform vec3 col_c : source_color = vec3(0.55, 0.62, 0.72);
uniform float scale_a = 0.30;
uniform float scale_b = 2.0;
uniform float variation : hint_range(0.0, 1.0) = 0.35;
uniform float calm_from = 40.0;
uniform float calm_to = 130.0;
uniform vec3 wear_col : source_color = vec3(0.30, 0.22, 0.20);
uniform float wear_amount : hint_range(0.0, 1.0) = 0.5;
uniform float wear_width = 0.06;
uniform float curvature_wear : hint_range(0.0, 1.0) = 0.5;
uniform vec3 lip_col : source_color = vec3(0.55, 0.75, 1.0);
uniform float lip_glow : hint_range(0.0, 2.0) = 0.35;
uniform float glow : hint_range(0.0, 2.0) = 0.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.85;
uniform float spec_mask : hint_range(0.0, 1.0) = 0.3;

varying vec3 v_wpos;
varying vec3 v_wnorm;
varying vec3 v_lpos;
varying vec3 v_lnorm;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_lpos = VERTEX;
	v_lnorm = NORMAL;
	POSITION = sky_ps2_snap_clip(PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), sky_ps2_snap, VIEWPORT_SIZE);
}

vec2 face_uv(vec3 p, vec3 n) {
	vec3 an = abs(n);
	if (an.y >= an.x && an.y >= an.z) {
		return p.xz;
	}
	return vec2(an.x > an.z ? p.z : p.x, p.y);
}

float aa_line(float x, float width) {
	float fw = max(fwidth(x), 1e-4);
	float d = abs(fract(x + 0.5) - 0.5);
	float w = max(width, fw);
	return (1.0 - smoothstep(w - fw, w + fw, d)) * (1.0 - smoothstep(0.3, 0.6, fw));
}

void fragment() {
	SEE_HER
	vec3 n = normalize(v_wnorm);
	float dist = length(CAMERA_POSITION_WORLD - v_wpos);
	float calm = 1.0 - smoothstep(calm_from, calm_to, dist);
	vec2 uv = face_uv(v_lpos, v_lnorm);
	float base_n = sky_fbm_bl(uv * scale_a, sky_footprint(uv * scale_a), 3);
	vec3 col = mix(col_b, col_a, mix(0.5, base_n, variation * calm));
	vec3 emis = vec3(0.0);
	float spec_m = spec_mask;

	vec3 he = half_ext;
	int gax = 1;
	if (he.x > 0.0) {
		gax = (he.x >= he.y && he.x >= he.z) ? 0 : ((he.y >= he.z) ? 1 : 2);
	}

	if (pattern == 1 || pattern == 2) {
		float along = gax == 0 ? v_lpos.x : (gax == 1 ? v_lpos.y : v_lpos.z);
		float across = (gax == 1) ? (abs(v_lnorm.x) > abs(v_lnorm.z) ? v_lpos.z : v_lpos.x)
			: (abs(v_lnorm.y) > 0.6 ? (gax == 0 ? v_lpos.z : v_lpos.x) : v_lpos.y);
		vec2 g = vec2(along * 0.35, across * 9.0);
		float grain = sky_noise2_bl(g, sky_footprint(g));
		float plank = floor(across * scale_b);
		float ph = sky_hash2(vec2(plank, 1.7));
		vec3 wood = mix(col_b, col_a, clamp(0.35 + ph * 0.4 + (grain - 0.5) * 0.6 * calm, 0.0, 1.0));
		wood *= 1.0 - 0.35 * aa_line(across * scale_b, 0.02) * calm;
		if (pattern == 1) {
			col = wood;
		} else {
			col = mix(col_b, col_a, mix(0.5, base_n, 0.5 * calm));
			spec_m = 0.9;
		}
	} else if (pattern == 3) {
		vec2 t = uv * vec2(1.0 / 0.28, 1.0 / 0.24);
		float roll = 0.5 + 0.5 * cos(fract(t.x) * 6.2832);
		float lap = smoothstep(0.0, 0.18, fract(t.y)) * (0.75 + 0.25 * fract(t.y));
		float th = sky_hash2(floor(t) + vec2(9.0, 2.0));
		float fw = sky_footprint(t);
		float k = 1.0 - smoothstep(0.3, 0.7, fw);
		col = mix(col_b, col_a, clamp(mix(0.55, roll * 0.7 + lap * 0.3, k * calm) + (th - 0.5) * 0.25 * calm, 0.0, 1.0));
		spec_m = 0.6 * roll;
	} else if (pattern == 4) {
		vec2 pq = uv * scale_b;
		float seam = max(aa_line(pq.x, 0.015), aa_line(pq.y, 0.015));
		vec2 rv = vec2(pq.x * 6.0, pq.y);
		float rivet = 1.0 - smoothstep(0.06, 0.10, length(vec2(fract(rv.x) - 0.5, (fract(rv.y + 0.5) - 0.5) * 6.0) / vec2(1.0, 6.0)));
		rivet *= (1.0 - smoothstep(0.3, 0.6, sky_footprint(rv))) * calm;
		col *= 1.0 - 0.45 * seam * calm;
		col = mix(col, col_c, rivet * 0.6);
		spec_m = 0.8;
	} else if (pattern == 5) {
		float y = v_lpos.y;
		float fwy = max(fwidth(y), 1e-4);
		float stripe = smoothstep(scale_a - fwy, scale_a + fwy, y) * (1.0 - smoothstep(scale_a + 0.25 - fwy, scale_a + 0.25 + fwy, y));
		col = mix(col, col_c, stripe);
		float seam = aa_line(uv.x * scale_b, 0.01);
		col *= 1.0 - 0.4 * seam * calm;
		vec2 rq = vec2(uv.x * 6.0, uv.y * 0.35);
		float streak = smoothstep(0.62, 0.85, sky_noise2_bl(rq, sky_footprint(rq)));
		col = mix(col, wear_col, streak * 0.45 * calm * step(abs(v_lnorm.y), 0.6));
		spec_m = 0.7;
	} else if (pattern == 6) {
		float y = v_lpos.y * scale_b;
		float seg = floor(y);
		float jitter = (sky_hash2(vec2(seg, 4.4)) - 0.5) * 0.2;
		float ring = aa_line(y + jitter, 0.035);
		float swell = aa_line(y + jitter, 0.09) - ring;
		float around = atan(v_lpos.z, v_lpos.x) * 6.0;
		vec2 fq = vec2(around, y * 0.6);
		float fibre = sky_noise2_bl(fq, sky_footprint(fq));
		col = mix(col_b, col_a, clamp(0.45 + (fibre - 0.5) * 0.5 * calm + sky_hash2(vec2(seg, 1.0)) * 0.2, 0.0, 1.0));
		col = mix(col, col_c, swell * 0.7 * calm);
		col *= 1.0 - 0.45 * ring * calm;
		spec_m = 0.7;
	}

	float edge_d;
	float top_d;
	sky_box_dist(v_lpos, v_lnorm, edge_d, top_d);
	float wn = sky_noise2_bl(v_wpos.xz * 4.0 + v_wpos.yy * 3.0, sky_footprint(v_wpos.xz * 4.0));
	float wear = half_ext.x > 0.0 ? sky_box_wear(edge_d, wn, wear_width) : sky_curvature_wear(n, v_wpos, wn) * curvature_wear;
	wear *= wear_amount * calm;
	col = mix(col, wear_col, wear);
	spec_m *= 1.0 - wear;

	float lip = sky_lip_mask(v_lnorm, edge_d, top_d);
	col = mix(col, lip_col, lip);

	ALBEDO = col;
	EMISSION = sky_floor(col) + col * glow + lip_col * lip * lip_glow + emis;
	ROUGHNESS = roughness;
	SPECULAR = 0.12;
	v_band_off = sky_band_offset(v_wpos, n, band_wobble * calm);
	v_spec_mask = spec_m + lip;
}
