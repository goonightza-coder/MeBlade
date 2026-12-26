// Light for everyone who walks: two flat tones like the world of chat B, and a thin cold rim.
uniform vec3 rimc = vec3(0.35, 0.45, 1.0);
vec3 ok3(vec3 a, vec3 b) { float d = dot(a, a); return d > 0.25 && d < 4.0 ? a : b; }
// n and v in view space: a rim on the upper right side
float rim(vec3 n, vec3 v, float a, float b) { return smoothstep(a, b, 1.0 - clamp(abs(dot(n, v)), 0.0, 1.0)) * smoothstep(0.0, 0.4, n.x * 0.8 + n.y * 0.3); }
// whoever stands right in front of the camera thins out
uniform float near_fade = 0.0;
#define THIN if (near_fade > 0.0 && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) < near_fade) discard;
// very pale colours give back less light, so that white cloth keeps its folds in full sun
vec3 calm(vec3 c) { float m = max(c.r, max(c.g, c.b)); return m > 0.36 ? c * (0.36 + (m - 0.36) * 0.30) / m : c; }
