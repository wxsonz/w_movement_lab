shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://shaders/include/see_her.gdshaderinc"
#include "res://shaders/include/sky_noise.gdshaderinc"

global uniform float sky_ps2_snap;

uniform vec3 glow_col : source_color = vec3(1.0, 0.62, 0.30);
uniform vec3 core_col : source_color = vec3(1.0, 0.86, 0.62);
uniform float energy : hint_range(0.0, 8.0) = 2.2;
uniform float rib_count = 8.0;
uniform float rib_width = 0.05;
uniform float height = 1.0;
uniform float flicker : hint_range(0.0, 0.5) = 0.08;

varying vec3 v_lpos;
varying float v_phase;

void vertex() {
	v_lpos = VERTEX;
	vec3 o = MODEL_MATRIX[3].xyz;
	v_phase = sky_hash2(o.xz + o.yy) * 6.2832;
	POSITION = sky_ps2_snap_clip(PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), sky_ps2_snap, VIEWPORT_SIZE);
}

void fragment() {
	SEE_HER_SMALL
	float y = clamp(v_lpos.y / max(height, 0.01) + 0.5, 0.0, 1.0);
	float core = 1.0 - abs(y - 0.5) * 2.0;
	float a = atan(v_lpos.z, v_lpos.x) / 6.2832 * rib_count;
	float fw = max(fwidth(a), 1e-4);
	float d = abs(fract(a + 0.5) - 0.5);
	float rib = (1.0 - smoothstep(rib_width - fw, rib_width + fw, d)) * (1.0 - smoothstep(0.3, 0.6, fw));
	float band = 1.0 - smoothstep(0.02, 0.06, min(y, 1.0 - y));
	float t = TIME * 2.3 + v_phase;
	float fl = 1.0 + flicker * (sin(t) * 0.6 + sin(t * 2.7 + 1.3) * 0.4);
	vec3 c = mix(glow_col, core_col, smoothstep(0.2, 1.0, core));
	c *= 1.0 - 0.55 * max(rib, band);
	ALBEDO = c * energy * fl;
}
