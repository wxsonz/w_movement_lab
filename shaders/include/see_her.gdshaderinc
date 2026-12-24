// What stands between the camera and her opens up, so she is never lost behind a rock. FollowCamera sets both values.
global uniform vec4 see_her;     // where she stands; w: 1 on, 0 off
global uniform vec4 see_lens;    // where the camera is; w: how tall she is, m

const float SEE_CORE = 0.42;     // m round her that is quite open
const float SEE_RIM = 0.92;      // m where it is closed again

bool see_her_opens(vec3 at, vec2 pixel, mat4 inv_view) {
	vec3 lens = inv_view[3].xyz;
	if (see_her.w < 0.01 || distance(lens, see_lens.xyz) > 0.30) {     // off, or drawn from elsewhere: a shadow, a mirror
		return false;
	}
	float depth = -at.z;
	float keep = smoothstep(0.35, 1.10, depth);
	float her = dot(see_her.xyz + vec3(0.0, see_lens.w * 0.5, 0.0) - lens, -inv_view[2].xyz);
	float before = smoothstep(0.35, 0.85, her - depth);
	if (before > 0.0) {
		vec3 q = lens + mat3(inv_view) * at * (her / max(depth, 0.01)) - see_her.xyz;
		float off = length(q - vec3(0.0, clamp(q.y, 0.35, see_lens.w - 0.25), 0.0));
		float open = (1.0 - smoothstep(SEE_CORE, SEE_RIM, off)) * smoothstep(-0.08, 0.22, q.y) * before;
		keep = min(keep, 1.0 - open);
	}
	float grain = fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715))));
	return keep < 0.999 && keep <= grain;
}

#define SEE_HER if (see_her_opens(VERTEX, FRAGCOORD.xy, INV_VIEW_MATRIX)) { discard; }
