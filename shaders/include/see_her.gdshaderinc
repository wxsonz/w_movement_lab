global uniform vec4 see_her;
global uniform vec4 see_lens;
global uniform vec4 see_wide;

const float SEE_CORE = 0.42;
const float SEE_RIM = 0.92;

const int SEE_SOLID = 0;
const int SEE_TREE = 1;
const int SEE_SMALL = 2;

float see_her_wide(vec3 at, vec3 off_her, mat4 view, mat4 proj, vec2 edge, int kind) {
	vec3 feet = (view * vec4(see_her.xyz, 1.0)).xyz;
	vec3 body = mat3(view) * vec3(0.0, see_lens.w, 0.0);
	vec2 spot = proj[3][3] > 0.5 ? at.xy : at.xy * feet.z / min(at.z, -0.01);
	float t = clamp(dot(spot - feet.xy, body.xy) / max(dot(body.xy, body.xy), 0.0001), 0.0, 1.0);
	float off = distance(spot, feet.xy + body.xy * t);
	float behind = dot(off_her.xz, normalize(vec2(-view[0].z, -view[2].z)));
	float over = kind == SEE_SMALL ? 0.0 : smoothstep(see_wide.y * 0.5, see_wide.y, off_her.y);
	over *= kind == SEE_TREE ? 1.0 - smoothstep(1.2, 2.4, behind) : 1.0 - smoothstep(0.1, 0.5, behind);
	float before = smoothstep(0.10, 0.40, at.z - feet.z - body.z * t) * smoothstep(0.05, 0.35, off_her.y);
	float r = mix(SEE_CORE, max(see_wide.x, SEE_CORE), over) + edge.x;
	return (1.0 - smoothstep(r, r + edge.y, off)) * before * mix(1.0, see_wide.z, smoothstep(SEE_CORE, SEE_RIM, off));
}

bool see_her_off(mat4 inv_view) {
	return see_her.w < 0.01 || distance(inv_view[3].xyz, see_lens.xyz) > 0.30;
}

float see_her_leaf(vec3 wp, float chance, mat4 view, mat4 inv_view, mat4 proj) {
	if (see_wide.x <= 0.0 || see_her_off(inv_view)) {
		return 1.0;
	}
	float open = see_her_wide((view * vec4(wp, 1.0)).xyz, wp - see_her.xyz, view, proj, vec2((chance - 0.5) * see_wide.w, 0.25 + 0.5 * see_wide.w), SEE_TREE);
	return 1.0 - smoothstep(chance * 0.75, chance * 0.75 + 0.25, open);
}

bool see_her_opens(vec3 at, vec2 pixel, mat4 view, mat4 inv_view, mat4 proj, int kind) {
	if (see_her_off(inv_view)) {
		return false;
	}
	float grain = fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715))));
	if (see_wide.x > 0.0) {
		return see_her_wide(at, (inv_view * vec4(at, 1.0)).xyz - see_her.xyz, view, proj, vec2(0.0, 0.15 + 0.5 * see_wide.w), kind) > grain + 0.001;
	}
	vec3 lens = inv_view[3].xyz;
	float depth = -at.z;
	float keep = smoothstep(0.35, 1.10, depth);
	float her = dot(see_her.xyz + vec3(0.0, see_lens.w * 0.5, 0.0) - lens, -inv_view[2].xyz);
	float before = smoothstep(0.35, 0.85, her - depth);
	if (before > 0.0) {
		vec3 q = lens + mat3(inv_view) * at * (her / max(depth, 0.01)) - see_her.xyz;
		float up = clamp(q.y, 0.35, see_lens.w - 0.25);
		float off = length(q - vec3(0.0, up, 0.0));
		float open = (1.0 - smoothstep(SEE_CORE, SEE_RIM, off)) * smoothstep(-0.08, 0.22, q.y) * before;
		keep = min(keep, 1.0 - open);
	}
	keep = mix(1.0, keep, see_her.w);
	return keep < 0.999 && keep <= grain;
}

#define SEE_HER if (see_her_opens(VERTEX, FRAGCOORD.xy, VIEW_MATRIX, INV_VIEW_MATRIX, PROJECTION_MATRIX, SEE_SOLID)) { discard; }
#define SEE_HER_TREE if (see_her_opens(VERTEX, FRAGCOORD.xy, VIEW_MATRIX, INV_VIEW_MATRIX, PROJECTION_MATRIX, SEE_TREE)) { discard; }
#define SEE_HER_SMALL if (see_her_opens(VERTEX, FRAGCOORD.xy, VIEW_MATRIX, INV_VIEW_MATRIX, PROJECTION_MATRIX, SEE_SMALL)) { discard; }
#define SEE_HER_CARD if (see_wide.x <= 0.0) { SEE_HER }
