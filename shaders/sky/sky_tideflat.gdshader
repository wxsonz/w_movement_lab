shader_type spatial;
render_mode diffuse_lambert;

#include "res://shaders/include/sky_noise.gdshaderinc"
#include "res://shaders/world/reflect.gdshaderinc"

global uniform float sky_ps2_snap;

uniform vec3 sand_lit : source_color = vec3(0.24, 0.30, 0.35);
uniform vec3 sand_dark : source_color = vec3(0.16, 0.21, 0.27);
uniform vec3 stone_col : source_color = vec3(0.21, 0.25, 0.34);
uniform vec3 stone_seam : source_color = vec3(0.10, 0.13, 0.20);
uniform vec3 water_tint : source_color = vec3(0.12, 0.27, 0.36);
uniform vec3 wet_rim_col : source_color = vec3(0.42, 0.62, 0.78);
uniform float water_level : hint_range(0.0, 1.0) = 0.62;
uniform float bar_scale = 0.022;
uniform float stone_amount : hint_range(0.0, 1.0) = 0.28;
uniform float reflect_amount : hint_range(0.0, 2.0) = 1.0;
uniform float ripple_amount : hint_range(0.0, 2.0) = 1.0;
uniform float calm_from = 35.0;
uniform float calm_to = 160.0;
uniform float min_light : hint_range(0.0, 0.2) = 0.05;
uniform float env_specular : hint_range(0.0, 1.0) = 0.0;
uniform vec3 spawn_dry = vec3(0.0, 0.0, 5.5);

uniform vec3 player_pos = vec3(0.0, -100.0, 0.0);
uniform float player_speed = 0.0;
uniform vec3 shockwave_pos = vec3(0.0, -100.0, 0.0);
uniform float shockwave_time = -100.0;
uniform float shockwave_strength = 0.0;
uniform float elapsed_time = 0.0;
uniform vec4 wade_rings[16];
const float WADE_SPEED = 1.6;
const float WADE_WIDTH = 0.22;
const float WADE_K = 18.0;
const float WADE_DECAY = 1.6;
const float WADE_LIFE = 2.2;

varying vec3 v_wpos;
varying float v_water;
varying vec3 v_refl;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = sky_ps2_snap_clip(PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), sky_ps2_snap, VIEWPORT_SIZE);
}

vec2 drop_rings(vec2 p, float t) {
	vec2 cell = floor(p * 0.42);
	vec2 local = fract(p * 0.42) - 0.5;
	float h = sky_hash2(cell);
	float period = 2.6 + h * 1.8;
	float age = fract(t / period + h * 7.3);
	vec2 off = (vec2(sky_hash2(cell + vec2(5.2, 1.7)), sky_hash2(cell + vec2(2.9, 8.4))) - 0.5) * 0.55;
	vec2 d = local - off;
	float r = length(d);
	float front = age * 0.46;
	float ring = exp(-pow((r - front) / 0.065, 2.0)) * (1.0 - age) * smoothstep(0.0, 0.08, age);
	float wave = cos((r - front) * 44.0) * ring;
	return (r > 1e-4 ? d / r : vec2(0.0)) * wave * 0.060;
}

void fragment() {
	vec2 p = v_wpos.xz;
	float t = TIME;
	float dist = length(CAMERA_POSITION_WORLD - v_wpos);
	float calm = 1.0 - smoothstep(calm_from, calm_to, dist);

	vec2 bq = p * bar_scale;
	float depth_n = sky_fbm_bl(bq, sky_footprint(bq), 4);
	float sp_warp = (sky_noise2_bl(p * 0.35, sky_footprint(p * 0.35)) - 0.5) * 3.0;
	float dry_spawn = 1.0 - smoothstep(spawn_dry.z, spawn_dry.z + 3.0, length(p - spawn_dry.xy) + sp_warp);
	float bar = max(depth_n, dry_spawn * 0.9);
	float fwb = max(fwidth(bar), 1e-4);
	float water = 1.0 - smoothstep(water_level - fwb, water_level + 0.02 + fwb, bar);
	float depth = clamp((water_level - bar) / 0.25, 0.0, 1.0);

	float warp = sky_noise2_bl(p * 0.15, sky_footprint(p * 0.15)) * 6.0;
	float rq = dot(p, normalize(vec2(0.8, 0.35))) * 3.2 + warp;
	float rfw = fwidth(rq);
	float marks = mix(0.5, 0.5 + 0.5 * sin(rq), (1.0 - smoothstep(0.6, 1.6, rfw)) * calm);
	float grain = sky_noise2_bl(p * 1.3, sky_footprint(p * 1.3));
	vec3 sand = mix(sand_dark, sand_lit, clamp(marks * 0.6 + grain * 0.4 * calm, 0.0, 1.0));

	vec3 ground = sand;
	if (stone_amount > 0.001) {
		float patch = sky_noise2_bl(p * 0.06 + vec2(11.0, 3.0), sky_footprint(p * 0.06));
		float stones = smoothstep(1.0 - stone_amount - 0.05, 1.0 - stone_amount + 0.05, patch);
		if (stones > 0.001) {
			vec2 sq = p * 0.42;
			vec2 vv = sky_voronoi(sq);
			float e = vv.y - vv.x;
			float fw = sky_footprint(sq);
			float seam = (1.0 - smoothstep(0.05, 0.05 + max(fw, 0.02) * 1.5, e)) * (1.0 - smoothstep(0.25, 0.5, fw));
			float sh = sky_hash2(floor(sq + vv.x));
			vec3 sc = stone_col * (0.9 + 0.2 * sh * calm);
			ground = mix(ground, mix(sc, stone_seam, seam * 0.55), stones);
		}
	}

	vec3 under = mix(ground, ground * water_tint * 2.2, 0.35 + 0.45 * depth);
	vec3 col = mix(ground, under, water);
	vec3 n_w = vec3(0.0, 1.0, 0.0);
	vec3 refl_col = vec3(0.0);
	if (water > 0.005) {
		vec2 g = vec2(0.0);
		float rk = calm * ripple_amount;
		if (rk > 0.01) {
			vec2 wq = p * 1.6;
			float wfw = sky_footprint(wq);
			g.x += cos(p.x * 1.15 + t * 1.1) * 0.006 + (sky_noise2_bl(wq + vec2(t * 0.25, -t * 0.18), wfw) - 0.5) * 0.014;
			g.y += sin(p.y * 1.25 - t * 0.95) * 0.006 + (sky_noise2_bl(wq + vec2(-t * 0.20, t * 0.22) + vec2(7.1, 3.3), wfw) - 0.5) * 0.014;
			g += drop_rings(p, t) * (1.0 - smoothstep(0.3, 0.7, sky_footprint(p * 0.42 * 6.0)));
			vec2 to_p = p - player_pos.xz;
			float d_pl = length(to_p);
			float near_ground = 1.0 - smoothstep(0.35, 1.35, abs(player_pos.y - v_wpos.y));
			if (d_pl < 6.5 && near_ground > 0.01) {
				float amp = clamp(0.28 + player_speed * 0.12, 0.28, 1.15);
				float env = exp(-d_pl * 0.62) * smoothstep(0.08, 0.42, d_pl) * near_ground * amp;
				g += (d_pl > 1e-4 ? to_p / d_pl : vec2(0.0)) * cos(d_pl * 9.5 - elapsed_time * 10.5) * env * 0.13;
			}
			float s_age = elapsed_time - shockwave_time;
			if (s_age >= 0.0 && s_age < 2.4 && shockwave_strength > 0.01) {
				vec2 sd = p - shockwave_pos.xz;
				float sr = length(sd);
				float ring = exp(-pow((sr - s_age * 7.2) / 1.15, 2.0));
				float env = exp(-s_age * 1.55) * clamp(shockwave_strength, 0.0, 1.6);
				g += (sr > 1e-4 ? sd / sr : vec2(0.0)) * sin((sr - s_age * 7.2) * 7.5) * ring * env * 0.22;
			}
			if (d_pl < 9.0) {
				for (int i = 0; i < 16; i++) {
					vec4 wr = wade_rings[i];
					float w_age = elapsed_time - wr.z;
					if (wr.w <= 0.0 || w_age < 0.0 || w_age >= WADE_LIFE) {
						continue;
					}
					vec2 wd = p - wr.xy;
					float wrr = length(wd);
					float dd = wrr - w_age * WADE_SPEED;
					float env = exp(-pow(dd / WADE_WIDTH, 2.0)) * exp(-w_age * WADE_DECAY) * wr.w;
					float slope = (-sin(dd * WADE_K) * WADE_K - cos(dd * WADE_K) * 2.0 * dd / (WADE_WIDTH * WADE_WIDTH)) * env;
					g += (wrr > 1e-4 ? wd / wrr : vec2(0.0)) * slope * 0.012;
				}
			}
			g *= rk;
		}
		n_w = normalize(vec3(-g.x, 1.0, -g.y));
		vec3 view_v = normalize(CAMERA_POSITION_WORLD - v_wpos);
		float ndv = clamp(dot(n_w, view_v), 0.0, 1.0);
		float fres = 0.025 + 0.975 * pow(max(1.0 - ndv, 1e-4), 4.2);
		vec3 r = sky_reflect(reflect(-view_v, n_w), t, 0.6 * calm * calm);
		r += moon_col * smoothstep(0.05, 0.16, length(g)) * 0.14;
		refl_col = r * mix(0.35, 1.0, fres) * reflect_amount * water;
		col = mix(col, col * 0.55, water * fres);
	}

	float rim = (1.0 - smoothstep(0.0, 0.035 + fwb * 2.0, abs(bar - water_level - 0.01))) * calm * 0.7;
	col = mix(col, wet_rim_col * 0.6, rim * 0.5);

	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(n_w, 0.0)).xyz, water));
	ALBEDO = col;
	EMISSION = refl_col * 0.55 + col * min_light + wet_rim_col * rim * 0.06;
	ROUGHNESS = mix(0.92, 0.06, water);
	SPECULAR = env_specular;
	v_water = water;
	v_refl = refl_col;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		float shadow_att = smoothstep(0.10, 0.70, ATTENUATION);
		float band = smoothstep(0.02, 0.16, ndl) * shadow_att;
		float lit = band * (0.80 + 0.20 * max(ndl, 0.0));
		DIFFUSE_LIGHT += mix(vec3(0.07, 0.10, 0.18), vec3(lit), band) * LIGHT_COLOR / PI;
		if (v_water > 0.005) {
			vec3 h = normalize(LIGHT + VIEW + vec3(1e-5));
			float ndh = clamp(dot(NORMAL, h), 0.0, 1.0);
			float glint = smoothstep(0.9982, 0.9995, ndh) * 0.14 + pow(max(ndh, 1e-4), 128.0) * 0.015;
			SPECULAR_LIGHT += LIGHT_COLOR * glint * shadow_att * v_water / PI;
		}
	} else {
		float att = clamp(ATTENUATION, 0.0, 2.0);
		DIFFUSE_LIGHT += LIGHT_COLOR * smoothstep(-0.08, 0.55, ndl) * att / PI;
		if (v_water > 0.005) {
			vec3 h = normalize(LIGHT + VIEW + vec3(1e-5));
			float ndh = clamp(dot(NORMAL, h), 0.0, 1.0);
			SPECULAR_LIGHT += LIGHT_COLOR * pow(max(ndh, 1e-4), 110.0) * 0.9 * att * v_water / PI;
		}
	}
}
