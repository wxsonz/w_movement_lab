shader_type spatial;
render_mode diffuse_lambert, cull_disabled;

#include "res://shaders/include/see_her.gdshaderinc"
#include "res://shaders/include/sky_noise.gdshaderinc"
#include "res://shaders/world/toon_light.gdshaderinc"
#include "res://shaders/world/flora_wind.gdshaderinc"

uniform vec3 root_col : source_color = vec3(0.157, 0.353, 0.361);
uniform vec3 tip_col : source_color = vec3(0.408, 0.722, 0.682);
uniform vec3 tip_alt : source_color = vec3(0.45, 0.66, 0.78);
uniform float wind_amp = 0.22;
uniform float up_normal : hint_range(0.0, 1.0) = 0.75;

varying float v_t;
varying float v_tint;
varying vec3 v_wpos;

void vertex() {
	v_t = UV.y;
	v_tint = INSTANCE_CUSTOM.x;
	VERTEX *= mix(0.05, 1.0, smoothstep(1.0, 2.6, distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD)));
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 off = flora_wind_offset(wp, UV.y, wind_amp, INSTANCE_CUSTOM.y * 6.2832, 0.02);
	vec3 lo = (inverse(MODEL_MATRIX) * vec4(off, 0.0)).xyz;
	VERTEX += lo;
	v_wpos = wp + off;
	vec3 wn = normalize(mix((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz, vec3(0.0, 1.0, 0.0), up_normal));
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(wn, 0.0)).xyz);
	POSITION = sky_ps2_snap_clip(PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), sky_ps2_snap, VIEWPORT_SIZE);
}

void fragment() {
	SEE_HER_SMALL
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec3 tip = mix(tip_col, tip_alt, v_tint);
	vec3 col = mix(root_col, tip, smoothstep(0.0, 1.0, v_t));
	ALBEDO = col;
	EMISSION = sky_floor(col);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	v_band_off = sky_band_offset(v_wpos, vec3(0.0, 1.0, 0.0), band_wobble);
	v_spec_mask = 0.0;
}
