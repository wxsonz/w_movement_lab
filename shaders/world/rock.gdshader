shader_type spatial;
render_mode diffuse_lambert;

#include "res://shaders/include/see_her.gdshaderinc"
#include "res://shaders/include/sky_noise.gdshaderinc"
#include "res://shaders/world/toon_light.gdshaderinc"
#include "res://shaders/world/box.gdshaderinc"

uniform vec3 col_a : source_color = vec3(0.33, 0.40, 0.52);
uniform vec3 col_b : source_color = vec3(0.25, 0.31, 0.43);
uniform float detail_scale = 0.55;
uniform float detail_amount : hint_range(0.0, 1.0) = 0.55;
uniform float tri_sharpness : hint_range(1.0, 12.0) = 5.0;
uniform float calm_from = 45.0;
uniform float calm_to = 140.0;

uniform vec3 strata_col : source_color = vec3(0.22, 0.27, 0.38);
uniform float strata_amount : hint_range(0.0, 1.0) = 0.0;
uniform float strata_scale = 1.6;

uniform vec3 wear_col : source_color = vec3(0.52, 0.60, 0.72);
uniform float wear_amount : hint_range(0.0, 1.0) = 0.55;
uniform float wear_width = 0.13;
uniform float curvature_wear : hint_range(0.0, 1.0) = 0.6;

uniform vec3 moss_lit : source_color = vec3(0.20, 0.40, 0.36);
uniform vec3 moss_dark : source_color = vec3(0.12, 0.27, 0.27);
uniform float moss_amount : hint_range(0.0, 1.0) = 0.35;
uniform float moss_slope : hint_range(0.0, 1.0) = 0.80;
uniform float moss_scale = 0.7;
uniform float moss_drip = 0.35;

uniform vec3 lip_col : source_color = vec3(0.55, 0.75, 1.0);
uniform float lip_glow : hint_range(0.0, 2.0) = 0.35;

uniform vec3 under_col : source_color = vec3(0.10, 0.27, 0.32);
uniform float under_amount : hint_range(0.0, 1.0) = 0.0;
uniform float under_depth = 6.0;
uniform float under_glow : hint_range(0.0, 1.0) = 0.10;

uniform vec3 vein_col : source_color = vec3(0.35, 0.95, 1.0);
uniform float vein_glow : hint_range(0.0, 4.0) = 0.0;
uniform float vein_scale = 0.9;
uniform float rune_glow : hint_range(0.0, 4.0) = 0.0;
uniform float rune_scale = 2.2;
uniform float rune_density : hint_range(0.0, 1.0) = 0.35;

varying vec3 v_wpos;
varying vec3 v_wnorm;
varying vec3 v_lpos;
varying vec3 v_lnorm;
varying float v_origin_y;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_lpos = VERTEX;
	v_lnorm = NORMAL;
	v_origin_y = MODEL_MATRIX[3].y;
	POSITION = sky_ps2_snap_clip(PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), sky_ps2_snap, VIEWPORT_SIZE);
}

void fragment() {
	SEE_HER
	vec3 n = normalize(v_wnorm);
	float dist = length(CAMERA_POSITION_WORLD - v_wpos);
	float calm = 1.0 - smoothstep(calm_from, calm_to, dist);

	float st = sky_tri_fbm(v_wpos, n, detail_scale, tri_sharpness, 3);
	float st_fine = sky_tri_fbm(v_wpos + vec3(7.3), n, detail_scale * 3.7, tri_sharpness, 2);
	float v = mix(0.5, st * 0.75 + st_fine * 0.25, detail_amount * calm);
	vec3 col = mix(col_b, col_a, smoothstep(0.30, 0.70, v));

	if (strata_amount > 0.001) {
		vec2 sq = vec2(v_wpos.x + v_wpos.z, v_wpos.y) * vec2(0.18, 1.0);
		float warp = sky_noise2_bl(sq * vec2(1.0, 0.0) + vec2(0.0, floor(v_wpos.y * 0.5)), sky_footprint(sq)) - 0.5;
		float sy = (v_wpos.y + warp * 0.6) * strata_scale;
		float fw = fwidth(sy);
		float layer = fract(sy);
		float th = 0.22 + 0.18 * sky_hash2(vec2(floor(sy), 3.0));
		float line = smoothstep(th - fw, th + fw, layer) * (1.0 - smoothstep(0.92 - fw, 0.92 + fw, layer));
		float fade = 1.0 - smoothstep(0.25, 0.6, fw);
		col = mix(col, strata_col, (1.0 - line) * strata_amount * fade * (1.0 - smoothstep(0.75, 0.95, abs(n.y))));
	}

	float edge_d;
	float top_d;
	sky_box_dist(v_lpos, v_lnorm, edge_d, top_d);
	bool is_side = abs(v_lnorm.y) < 0.6;
	bool has_box = half_ext.x > 0.0;

	float wn = sky_noise2_bl(v_wpos.xz * 3.0 + v_wpos.yy * 2.0, sky_footprint(v_wpos.xz * 3.0));
	float wear = has_box ? sky_box_wear(edge_d, wn, wear_width) : sky_curvature_wear(n, v_wpos, wn) * curvature_wear;
	wear *= wear_amount * calm;
	col = mix(col, wear_col, wear);

	float under = 0.0;
	if (under_amount > 0.001) {
		float depth = clamp((v_origin_y - v_wpos.y) / max(under_depth, 0.1), 0.0, 1.0);
		under = smoothstep(0.05, 1.0, depth) * under_amount;
		col = mix(col, under_col, under);
	}

	float moss = 0.0;
	if (moss_amount > 0.001) {
		vec2 mq = v_wpos.xz * moss_scale;
		float mfw = sky_footprint(mq);
		float mn = sky_fbm_bl(mq, mfw, 3);
		float slope = smoothstep(moss_slope - 0.10, moss_slope + 0.04, n.y);
		float cover = smoothstep(1.0 - moss_amount - 0.08, 1.0 - moss_amount + 0.08, mn + 0.15 * moss_amount);
		moss = slope * cover;
		if (has_box && is_side && moss_drip > 0.0) {
			float dq = sky_noise2_bl(vec2((v_wpos.x + v_wpos.z) * 2.6, 0.0), fwidth(v_wpos.x + v_wpos.z) * 2.6);
			float drip_len = moss_drip * moss_amount * (0.25 + dq);
			moss = max(moss, 1.0 - smoothstep(drip_len * 0.6, drip_len, top_d));
		}
		float clump = sky_noise2_bl(mq * 4.0, mfw * 4.0);
		vec3 mcol = mix(moss_dark, moss_lit, smoothstep(0.25, 0.75, mix(0.5, clump, calm)));
		col = mix(col, mcol, moss);
	}

	float lip = sky_lip_mask(v_lnorm, edge_d, top_d);
	col = mix(col, lip_col, lip);

	vec3 emis = sky_floor(col) + under_col * under * under_glow;
	if (vein_glow > 0.001) {
		vec3 w = sky_tri_weights(n, 6.0);
		vec2 q = (w.y > w.x && w.y > w.z) ? v_wpos.xz : (w.x > w.z ? v_wpos.zy : v_wpos.xy);
		float vein = sky_veins(q * vein_scale, 0.06);
		float pulse = 0.75 + 0.25 * sin(TIME * 1.3 + v_wpos.y * 0.8 + v_wpos.x * 0.3);
		emis += vein_col * vein * vein_glow * pulse * (1.0 - moss);
		col = mix(col, vein_col * 0.6, vein * 0.5);
	}
	if (rune_glow > 0.001 && is_side) {
		vec2 q = vec2(abs(v_lnorm.x) > abs(v_lnorm.z) ? v_wpos.z : v_wpos.x, v_wpos.y) * rune_scale;
		float r = sky_runes(q, rune_density, 0.07);
		float pulse = 0.65 + 0.35 * sin(TIME * 0.9 + sky_hash2(floor(q)) * 6.28);
		emis += vein_col * r * rune_glow * pulse;
	}
	emis += lip_col * lip * lip_glow;

	ALBEDO = col;
	EMISSION = emis;
	ROUGHNESS = 0.9;
	SPECULAR = 0.12;
	v_band_off = sky_band_offset(v_wpos, n, band_wobble * calm);
	v_spec_mask = (1.0 - moss) * 0.6 + lip;
}
