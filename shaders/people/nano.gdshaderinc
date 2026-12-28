// The pieces of a machine come flying and close round the body from the feet up, wings grow from the back outwards. UV2: how high a piece sits, from which side it comes.
instance uniform float form : instance_index(6) = 1.0; // 0 nothing is there, 1 all of it
instance uniform float flap : instance_index(7) = 0.0; // wings only: how far they are swept forward, in radians
varying float here; // 0 just arriving, 1 in its place
#define COME here = clamp((form * 1.42 - UV2.x) / 0.42, 0.0, 1.0); VERTEX = come(VERTEX, UV2, here); if (flap != 0.0) { VERTEX = beat(VERTEX); NORMAL = turn(NORMAL, sign(VERTEX.x) * flap); }
vec3 come(vec3 v, vec2 at, float h) {
	float k = 1.0 - h; k *= k;
	float a = at.y * 6.2831853;
	return v + vec3(cos(a) * 0.62, 0.30 * sin(a * 7.0) + 0.18, sin(a) * 0.62) * k;
}
vec3 turn(vec3 v, float a) { float c = cos(a), s = sin(a); return vec3(v.x * c + v.z * s, v.y, v.z * c - v.x * s); }
// the root stands still, the tips lag a little behind
vec3 beat(vec3 v) { float d = abs(v.x); vec3 o = vec3(0.0, 0.0, 0.16); return turn(v - o, sign(v.x) * flap * smoothstep(0.03, 0.30, d) * (1.0 + 0.35 * d)) + o; }
float grain(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
bool dust(vec3 p, float h) { return h < 0.999 && grain(floor(p.xy * 70.0) + floor(p.z * 70.0)) > h * 1.25; }
