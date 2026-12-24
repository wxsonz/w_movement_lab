shader_type spatial;
// Two tones with a hard edge.

uniform vec3 lit : source_color = vec3(1.0);
uniform vec3 shade : source_color = vec3(0.6);
uniform sampler2D paint : source_color, hint_default_white;
uniform float edge = 0.08;
uniform float soft = 0.015;
uniform float open = 0.0;       // faces stay mostly in the light
uniform float shadows = 0.7;    // how much of a shadow thrown on her shows
instance uniform int hidden_zones = 0;

void vertex() {
	if (UV2.x > 0.25 && ((hidden_zones >> int(UV2.x)) & 1) != 0) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	ALBEDO = texture(paint, UV).rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float n = dot(NORMAL, LIGHT) + open;
	float seen = LIGHT_IS_DIRECTIONAL ? mix(1.0, smoothstep(0.4, 0.6, ATTENUATION), shadows) : ATTENUATION;
	float day = smoothstep(edge - soft, edge + soft, n);
	vec3 tone = LIGHT_IS_DIRECTIONAL ? mix(shade, lit, day * seen) : lit * smoothstep(-0.2, 0.6, n) * seen * 0.7;
	DIFFUSE_LIGHT += tone * LIGHT_COLOR / PI;
}
