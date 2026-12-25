shader_type spatial;
render_mode cull_back;
#include "res://shaders/fx/fx.gdshaderinc"
// broken floor thrown up. p = speed, size, seconds it lasts, glow
varying float h; varying float rr;
void vertex() {
	float rd = INSTANCE_CUSTOM.w; float T = max(t * p.z - rd * 0.05, 0.0); vec3 v = INSTANCE_CUSTOM.xyz * p.x * (0.55 + 0.75 * hs(rd * 5.0));
	vec3 o = vec3(v.x * T, v.y * T - 6.5 * T * T, v.z * T); float land = v.y / 6.5; if (T > land) { o = vec3(v.x * land, 0.0, v.z * land); }
	float a = min(T, land) * (4.0 + 9.0 * rd); vec3 k = normalize(vec3(hs(rd), hs(rd + 1.0), hs(rd + 2.0)) - 0.5); mat3 K = mat3(vec3(0.0, k.z, -k.y), vec3(-k.z, 0.0, k.x), vec3(k.y, -k.x, 0.0)); mat3 R = mat3(1.0) + sin(a) * K + (1.0 - cos(a)) * K * K;
	float s = p.y * (0.4 + 0.9 * hs(rd * 3.0)) * smoothstep(1.0, 0.85, t) * smoothstep(0.0, 0.05, t) * smoothstep(1.6, 3.6, distance((MODEL_MATRIX * vec4(o, 1.0)).xyz, CAMERA_POSITION_WORLD)); rr = VERTEX.y; VERTEX = R * VERTEX * s + o; NORMAL = R * NORMAL; h = exp(-t * 3.0);
}
void fragment() { float n = texture(noise, UV * 0.9).r; ALBEDO = c2.rgb * (0.6 + 0.8 * n); ROUGHNESS = 0.9; EMISSION = c1.rgb * smoothstep(0.045, 0.012, abs(n - 0.56)) * h * p.w * 1.3; }
