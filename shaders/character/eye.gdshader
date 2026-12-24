shader_type spatial;
// Her iris and the white round it, drawn from a few colours.
render_mode unshaded, cull_back, shadows_disabled;

uniform bool iris = true;
uniform vec3 top_color : source_color = vec3(0.42, 0.20, 0.08);
uniform vec3 mid_color : source_color = vec3(0.78, 0.45, 0.14);
uniform vec3 bottom_color : source_color = vec3(0.98, 0.78, 0.32);
uniform vec3 ring_color : source_color = vec3(0.20, 0.09, 0.04);
uniform vec3 pupil_color : source_color = vec3(0.10, 0.04, 0.02);
uniform vec3 white_color : source_color = vec3(1.0);
uniform vec3 lid_shadow_color : source_color = vec3(0.78, 0.74, 0.80);
uniform vec2 pupil_size = vec2(0.22, 0.30);
uniform float ring_width = 0.12;
uniform float lid_shadow = 0.32;

void fragment() {
	float lid = smoothstep(0.0, lid_shadow, UV.y);
	if (iris) {
		vec2 p = UV * 2.0 - 1.0;
		vec3 c = mix(top_color, mid_color, smoothstep(0.0, 0.5, UV.y));
		c = mix(c, bottom_color, smoothstep(0.5, 0.95, UV.y));
		c = mix(pupil_color, c, smoothstep(0.92, 1.0, length(p / (pupil_size * 2.0))));
		c = mix(c, ring_color, smoothstep(1.0 - ring_width, 1.0 - 0.4 * ring_width, length(p)));
		ALBEDO = c * mix(0.55, 1.0, lid);
	} else {
		ALBEDO = mix(lid_shadow_color, white_color, lid);
	}
}
