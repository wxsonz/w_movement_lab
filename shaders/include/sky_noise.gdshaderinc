float sky_hash2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 sky_hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float sky_noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	vec2 u = f * f * (vec2(3.0) - 2.0 * f);
	float a = sky_hash2(i);
	float b = sky_hash2(i + vec2(1.0, 0.0));
	float c = sky_hash2(i + vec2(0.0, 1.0));
	float d = sky_hash2(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float sky_footprint(vec2 p) {
	vec2 w = fwidth(p);
	return max(w.x, w.y);
}

float sky_fade(float fw) {
	return smoothstep(0.30, 0.85, fw);
}

float sky_noise2_bl(vec2 p, float fw) {
	float k = sky_fade(fw);
	if (k >= 0.999) {
		return 0.5;
	}
	return mix(sky_noise2(p), 0.5, k);
}

float sky_fbm_bl(vec2 p, float fw, int octaves) {
	float v = 0.0;
	float amp = 0.5;
	float norm = 0.0;
	vec2 q = p;
	float f = fw;
	for (int i = 0; i < 5; i++) {
		if (i >= octaves) {
			break;
		}
		v += amp * sky_noise2_bl(q, f);
		norm += amp;
		q = q * 2.07 + vec2(17.2, 9.4);
		f *= 2.07;
		amp *= 0.5;
	}
	return v / max(norm, 1e-4);
}

vec3 sky_tri_weights(vec3 n, float k) {
	vec3 w = pow(abs(n) + vec3(1e-4), vec3(k));
	return w / (w.x + w.y + w.z);
}

float sky_tri_fbm(vec3 p, vec3 n, float scale, float k, int octaves) {
	vec3 w = sky_tri_weights(n, k);
	float v = 0.0;
	float wsum = 0.0;
	if (w.x > 0.02) {
		vec2 q = p.zy * scale;
		v += w.x * sky_fbm_bl(q, sky_footprint(q), octaves);
		wsum += w.x;
	}
	if (w.y > 0.02) {
		vec2 q = p.xz * scale + vec2(31.7, 5.3);
		v += w.y * sky_fbm_bl(q, sky_footprint(q), octaves);
		wsum += w.y;
	}
	if (w.z > 0.02) {
		vec2 q = p.xy * scale + vec2(-11.1, 47.9);
		v += w.z * sky_fbm_bl(q, sky_footprint(q), octaves);
		wsum += w.z;
	}
	return v / max(wsum, 1e-4);
}

vec2 sky_voronoi(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	float f1 = 8.0;
	float f2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = sky_hash22(i + g);
			float d = length(g + o - f);
			if (d < f1) {
				f2 = f1;
				f1 = d;
			} else if (d < f2) {
				f2 = d;
			}
		}
	}
	return vec2(f1, f2);
}

float sky_veins(vec2 p, float width) {
	float fw = sky_footprint(p);
	vec2 v = sky_voronoi(p);
	float e = v.y - v.x;
	float w = max(width, fw * 1.2);
	float line = 1.0 - smoothstep(w * 0.5, w, e);
	return line * (1.0 - smoothstep(0.18, 0.40, fw));
}

float sky_seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0);
	return length(pa - ba * h);
}

float sky_runes(vec2 p, float density, float stroke) {
	vec2 cell = floor(p);
	vec2 f = fract(p) - 0.5;
	float h = sky_hash2(cell + vec2(3.1, 7.7));
	if (h > density) {
		return 0.0;
	}
	float fw = sky_footprint(p);
	float d = 8.0;
	for (int s = 0; s < 3; s++) {
		vec2 r = sky_hash22(cell * 1.7 + vec2(float(s) * 4.3, h * 13.0));
		vec2 r2 = sky_hash22(cell * 2.3 + vec2(float(s) * 9.1, h * 5.0));
		vec2 a = (floor(r * 2.999) - 1.0) * 0.28;
		vec2 b = (floor(r2 * 2.999) - 1.0) * 0.28;
		if (length(a - b) < 0.01) {
			b = -a + vec2(0.0, 0.28);
		}
		d = min(d, sky_seg(f, a, b));
	}
	float w = max(stroke, fw * 0.8);
	return (1.0 - smoothstep(w * 0.5, w, d)) * (1.0 - smoothstep(0.08, 0.25, fw));
}

vec4 sky_ps2_snap_clip(vec4 clip, float snap_rows, vec2 viewport_size) {
	if (snap_rows <= 0.5 || clip.w <= 1e-4) {
		return clip;
	}
	float aspect = viewport_size.x / max(viewport_size.y, 1.0);
	vec2 grid = vec2(snap_rows * aspect, snap_rows) * 0.5;
	vec2 ndc = clip.xy / clip.w;
	ndc = floor(ndc * grid + 0.5) / grid;
	clip.xy = ndc * clip.w;
	return clip;
}
