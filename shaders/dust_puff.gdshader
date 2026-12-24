shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled;

uniform vec3 dust_lit : source_color = vec3(0.58, 0.63, 0.74);
uniform vec3 dust_shade : source_color = vec3(0.40, 0.46, 0.60);
uniform vec3 light_dir = vec3(0.35, 0.85, 0.40);
uniform float band : hint_range(0.0, 1.0) = 0.12;

varying float v_age;
varying float v_seed;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), u.x), u.y);
}

void vertex() {
	v_age = INSTANCE_CUSTOM.x;
	v_seed = INSTANCE_CUSTOM.y;
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a0 = v_seed * 6.2832;
	vec2 c1 = vec2(cos(a0), sin(a0)) * 0.30;
	vec2 c2 = vec2(cos(a0 + 2.3), sin(a0 + 2.3)) * 0.26;
	float d = min(length(p) / 0.62, min(length(p - c1) / 0.46, length(p - c2) / 0.42));
	float wob = noise(p * 3.0 + v_seed * 17.0) * 0.35;
	float keep = 1.0 - d - wob * 0.6 - v_age * 1.05 + 0.25;
	if (keep < 0.0) {
		discard;
	}
	float r2 = clamp(dot(p, p), 0.0, 1.0);
	vec3 n = normalize(vec3(p.x, p.y, sqrt(1.0 - r2) + 0.35));
	vec3 l = normalize((VIEW_MATRIX * vec4(normalize(light_dir), 0.0)).xyz);
	float lit = smoothstep(-band, band, dot(n, l) - 0.1);
	ALBEDO = mix(dust_shade, dust_lit, lit);
}
