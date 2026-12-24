shader_type spatial;
render_mode diffuse_lambert;

#include "res://shaders/include/see_her.gdshaderinc"
#include "res://shaders/include/sky_noise.gdshaderinc"
#include "res://shaders/world/toon_light.gdshaderinc"

uniform vec3 body_col : source_color = vec3(0.22, 0.48, 0.62);
uniform vec3 deep_col : source_color = vec3(0.10, 0.20, 0.36);
uniform vec3 glow_col : source_color = vec3(0.40, 0.95, 1.00);
uniform float inner_glow : hint_range(0.0, 3.0) = 0.6;
uniform float vein_glow : hint_range(0.0, 6.0) = 2.2;
uniform float vein_scale = 2.4;
uniform float vein_width = 0.05;
uniform float tip_height = 1.0;
uniform float pulse_speed = 1.1;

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

void fragment() {
	SEE_HER
	vec3 n = normalize(v_wnorm);
	vec3 view_v = normalize(CAMERA_POSITION_WORLD - v_wpos);
	float ndv = clamp(dot(n, view_v), 0.0, 1.0);
	float tip = clamp(v_lpos.y / max(tip_height, 0.01), 0.0, 1.0);
	vec3 col = mix(deep_col, body_col, 0.35 + 0.65 * tip);

	vec3 w = sky_tri_weights(v_lnorm, 6.0);
	float vein = 0.0;
	if (w.x > 0.05) { vein += w.x * sky_veins(v_lpos.zy * vein_scale, vein_width); }
	if (w.y > 0.05) { vein += w.y * sky_veins(v_lpos.xz * vein_scale + vec2(3.1, 7.7), vein_width); }
	if (w.z > 0.05) { vein += w.z * sky_veins(v_lpos.xy * vein_scale + vec2(-5.3, 1.9), vein_width); }

	float pulse = 0.7 + 0.3 * sin(TIME * pulse_speed + v_wpos.y * 1.7 + v_wpos.x * 0.4);
	float thick = pow(1.0 - ndv, 2.0);
	vec3 emis = glow_col * (inner_glow * (0.25 + 0.75 * thick) * (0.4 + 0.6 * tip) + vein * vein_glow * pulse);

	ALBEDO = mix(col, glow_col * 0.7, vein * 0.6);
	EMISSION = emis * 0.5 + sky_floor(col) * 2.0;
	ROUGHNESS = 0.2;
	SPECULAR = 0.2;
	v_band_off = 0.0;
	v_spec_mask = 1.0;
}
