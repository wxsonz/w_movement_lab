shader_type spatial;
render_mode diffuse_lambert;

#include "res://shaders/include/see_her.gdshaderinc"
#include "res://shaders/include/sky_noise.gdshaderinc"
#include "res://shaders/world/toon_light.gdshaderinc"
#include "res://shaders/world/flora_wind.gdshaderinc"

uniform vec3 col_a : source_color = vec3(0.34, 0.56, 0.50);
uniform vec3 col_b : source_color = vec3(0.22, 0.42, 0.40);
uniform vec3 node_col : source_color = vec3(0.52, 0.72, 0.64);
uniform vec3 base_col : source_color = vec3(0.20, 0.33, 0.34);
uniform float node_spacing = 0.42;

varying float v_y;
varying float v_h;
varying float v_tint;
varying vec3 v_wpos;
varying vec3 v_lpos;

void vertex() {
	float h = max(INSTANCE_CUSTOM.w, 0.5);
	v_y = VERTEX.y;
	v_h = h;
	v_tint = INSTANCE_CUSTOM.x;
	v_lpos = VERTEX;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 off = flora_wind_offset(vec3(base.x, wp.y, base.z), VERTEX.y, h * 0.035, INSTANCE_CUSTOM.y * 6.2832, 0.0);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(off, 0.0)).xyz;
	v_wpos = wp + off;
	POSITION = sky_ps2_snap_clip(PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), sky_ps2_snap, VIEWPORT_SIZE);
}

void fragment() {
	SEE_HER_TREE
	float m = v_y * v_h;
	float u = v_y;
	float stretch = 0.75 + 0.55 * sin(clamp(u * 1.6, 0.0, 1.0) * 3.14159);
	float s = m / (node_spacing * stretch);
	float seg = floor(s);
	float jit = (sky_hash2(vec2(seg, v_tint * 17.0)) - 0.5) * 0.25;
	float fw = max(fwidth(s), 1e-4);
	float d = abs(fract(s + jit + 0.5) - 0.5);
	float ring = (1.0 - smoothstep(0.03, 0.03 + fw * 1.5, d)) * (1.0 - smoothstep(0.3, 0.6, fw));
	float swell = (1.0 - smoothstep(0.08, 0.08 + fw * 1.5, d)) * (1.0 - smoothstep(0.3, 0.6, fw)) - ring;
	vec3 col = mix(col_b, col_a, clamp(0.35 + sky_hash2(vec2(seg, 3.0)) * 0.3 + u * 0.3, 0.0, 1.0));
	col = mix(col, node_col, swell * 0.7);
	col *= 1.0 - 0.4 * ring;
	col = mix(base_col, col, smoothstep(0.0, 0.08, u));
	ALBEDO = col;
	EMISSION = sky_floor(col);
	ROUGHNESS = 0.5;
	SPECULAR = 0.15;
	v_band_off = sky_band_offset(v_wpos, normalize(NORMAL), band_wobble);
	v_spec_mask = 0.5;
}
