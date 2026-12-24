shader_type spatial;
render_mode diffuse_lambert, cull_disabled;

#include "res://shaders/include/see_her.gdshaderinc"
#include "res://shaders/include/sky_noise.gdshaderinc"
#include "res://shaders/world/toon_light.gdshaderinc"
#include "res://shaders/world/flora_wind.gdshaderinc"

uniform bool use_instance = true;
uniform bool culm_follow = false;
uniform vec3 tint_alt : source_color = vec3(0.80, 0.90, 1.0);
uniform float tint_amount : hint_range(0.0, 1.0) = 0.25;
uniform float wind_amp = 0.12;
uniform float flutter = 0.03;
uniform float glow : hint_range(0.0, 4.0) = 0.0;

varying vec3 v_col;
varying float v_glow;
varying vec3 v_wpos;

void vertex() {
	float tint = use_instance ? INSTANCE_CUSTOM.x : 0.0;
	float phase = use_instance ? INSTANCE_CUSTOM.y * 6.2832 : 0.0;
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	v_col = mix(c, c * tint_alt, tint * tint_amount);
	v_glow = UV.x;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 off;
	if (culm_follow) {
		float h = max(INSTANCE_CUSTOM.w, 0.5);
		float t = clamp((wp.y - INSTANCE_CUSTOM.z) / h, 0.0, 1.0);
		off = flora_wind_offset(vec3(MODEL_MATRIX[3].x, wp.y, MODEL_MATRIX[3].z), t, h * 0.035, phase, 0.0);
		off += flora_wind_offset(wp, UV.y, wind_amp, phase + 1.3, flutter);
	} else {
		off = flora_wind_offset(wp, UV.y, wind_amp, phase, flutter);
	}
	VERTEX += (inverse(MODEL_MATRIX) * vec4(off, 0.0)).xyz;
	v_wpos = wp + off;
	POSITION = sky_ps2_snap_clip(PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), sky_ps2_snap, VIEWPORT_SIZE);
}

void fragment() {
	SEE_HER_TREE
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = v_col;
	EMISSION = sky_floor(v_col) + v_col * glow * v_glow;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	v_band_off = sky_band_offset(v_wpos, NORMAL, band_wobble);
	v_spec_mask = 0.0;
}
