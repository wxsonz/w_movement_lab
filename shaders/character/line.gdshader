shader_type spatial;
// The dark line round her: a shell turned inside out, a little larger than she is.
render_mode unshaded, cull_back, shadows_disabled;

uniform vec3 color : source_color = vec3(0.1);
uniform float grow = 0.008;
uniform float screen_px = 0.0;    // more than 0: about so many pixels wide, near or far
uniform float shell = 0.0;
instance uniform int hidden_zones = 0;

void vertex() {
	if (screen_px > 0.0) {
		float far = max(-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z, 0.01);
		float wide = clamp(screen_px * 2.0 * far / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y), 0.0004, 0.02);
		VERTEX -= NORMAL * (wide - shell) / length(MODEL_MATRIX[0].xyz);
	} else {
		VERTEX -= NORMAL * grow;
	}
	if ((UV2.x > 0.25 && ((hidden_zones >> int(UV2.x)) & 1) != 0) || PROJECTION_MATRIX[3][3] == 1.0) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	ALBEDO = color;
}
