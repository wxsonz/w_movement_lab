shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert;

#include "res://shaders/include/see_her.gdshaderinc"
#include "res://shaders/include/sky_noise.gdshaderinc"
#include "res://shaders/world/toon_light.gdshaderinc"
#include "res://shaders/world/reflect.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.45, 0.65, 0.85);
uniform float base_alpha : hint_range(0.0, 1.0) = 0.16;
uniform float edge_alpha : hint_range(0.0, 1.0) = 0.70;
uniform vec3 frame_col : source_color = vec3(0.20, 0.25, 0.34);
uniform float frame_scale = 0.8;
uniform float frame_width = 0.025;
uniform float reflect_amount : hint_range(0.0, 2.0) = 0.9;

varying vec3 v_wpos;
varying vec3 v_wnorm;
varying vec3 v_lpos;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_lpos = VERTEX;
	POSITION = sky_ps2_snap_clip(PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), sky_ps2_snap, VIEWPORT_SIZE);
}

void fragment() {
	SEE_HER
	vec3 n = normalize(v_wnorm);
	vec3 view_v = normalize(CAMERA_POSITION_WORLD - v_wpos);
	float ndv = clamp(dot(n, view_v), 0.0, 1.0);
	float fres = 0.04 + 0.96 * pow(1.0 - ndv, 4.0);
	vec3 refl = sky_reflect(reflect(-view_v, n), TIME, 1.0);

	vec3 w = sky_tri_weights(normalize(v_lpos + vec3(1e-4)), 4.0);
	vec2 q = (w.y > w.x && w.y > w.z) ? v_lpos.xz : (w.x > w.z ? v_lpos.zy : v_lpos.xy);
	float frame = frame_width > 0.0 ? sky_veins(q * frame_scale, frame_width) : 0.0;

	ALBEDO = mix(tint * 0.5, frame_col, frame);
	ALPHA = clamp(mix(base_alpha, edge_alpha, fres) + frame, 0.0, 1.0);
	EMISSION = refl * fres * reflect_amount + sky_floor(tint) * 2.0;
	ROUGHNESS = 0.1;
	SPECULAR = 0.2;
	v_band_off = 0.0;
	v_spec_mask = 1.0 - frame;
}
