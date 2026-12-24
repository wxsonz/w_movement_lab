instance uniform vec3 half_ext = vec3(0.0);
instance uniform float lip_width = 0.0;

void sky_box_dist(vec3 lpos, vec3 lnorm, out float edge_d, out float top_d) {
	edge_d = 1e3;
	top_d = 1e3;
	if (half_ext.x <= 0.0) {
		return;
	}
	vec3 an = abs(lnorm);
	vec3 d = half_ext - abs(lpos);
	if (an.x >= an.y && an.x >= an.z) {
		edge_d = min(d.y, d.z);
	} else if (an.y >= an.z) {
		edge_d = min(d.x, d.z);
	} else {
		edge_d = min(d.x, d.y);
	}
	top_d = half_ext.y - lpos.y;
}

float sky_lip_mask(vec3 lnorm, float edge_d, float top_d) {
	if (half_ext.x <= 0.0 || lip_width <= 0.0) {
		return 0.0;
	}
	if (abs(lnorm.y) < 0.6) {
		float fw = max(fwidth(top_d), 1e-4);
		return 1.0 - smoothstep(lip_width - fw, lip_width + fw, top_d);
	}
	if (lnorm.y > 0.6) {
		float fw = max(fwidth(edge_d), 1e-4);
		return 1.0 - smoothstep(lip_width * 0.35 - fw, lip_width * 0.35 + fw, edge_d);
	}
	return 0.0;
}

float sky_box_wear(float edge_d, float n, float width) {
	if (half_ext.x <= 0.0) {
		return 0.0;
	}
	float fw = max(fwidth(edge_d), 1e-4);
	float e = edge_d + (n - 0.5) * width * 0.9;
	return 1.0 - smoothstep(width * 0.25, width + fw, e);
}

float sky_curvature_wear(vec3 n, vec3 wpos, float n01) {
	vec3 dnx = dFdx(n);
	vec3 dny = dFdy(n);
	vec3 dpx = dFdx(wpos);
	vec3 dpy = dFdy(wpos);
	float curv = (length(dnx) + length(dny)) / max(length(dpx) + length(dpy), 1e-4);
	float convex = step(0.0, dot(dnx, dpx) + dot(dny, dpy));
	return smoothstep(1.5, 6.0, curv + (n01 - 0.5) * 2.0) * convex;
}
