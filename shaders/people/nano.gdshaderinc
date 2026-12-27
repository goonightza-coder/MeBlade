// The pieces of a machine come flying and close round the body from the feet up. UV2: how high a piece sits, from which side it comes.
instance uniform float form : instance_index(6) = 1.0; // 0 nothing is there, 1 all of it
varying float here; // 0 just arriving, 1 in its place
#define COME here = clamp((form * 1.42 - UV2.x) / 0.42, 0.0, 1.0); VERTEX = come(VERTEX, UV2, here);
vec3 come(vec3 v, vec2 at, float h) {
	float k = 1.0 - h; k *= k;
	float a = at.y * 6.2831853;
	return v + vec3(cos(a) * 0.62, 0.30 * sin(a * 7.0) + 0.18, sin(a) * 0.62) * k;
}
float grain(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
bool dust(vec2 uv, float h) { return h < 0.999 && grain(floor(uv * 6.0)) > h * 1.25; }
