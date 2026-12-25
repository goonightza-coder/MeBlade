shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/fx/fx.gdshaderinc"
// a blade's swoosh. The strip is bent round the fighter: p = inner radius, outer radius, angle it covers, how far the ends rise
void vertex() {
	float a = (UV.x - 0.5) * p.z; float w = sin(clamp(UV.x, 0.0, 1.0) * 3.1416);
	float r = mix(mix(p.y, p.x, 0.35 + 0.65 * w), p.y, UV.y);
	VERTEX = vec3(sin(a) * r, p.w * (UV.x - 0.5), -cos(a) * r);
}
void fragment() {
	bool still = t < 0.0; float T_ = still ? 0.15 : t; // below zero: a blade of light that keeps its shape
	float h = still ? 1.0 : -0.05 + 1.5 * ez(t * 1.7); float d = h - UV.x;
	float tail = step(0.0, d) * (still ? 1.0 : exp(-max(d, 0.0) * mix(1.5, 5.0, t))) * smoothstep(0.0, 0.06, UV.x) * smoothstep(1.0, 0.94, UV.x);
	float n = texture(noise, vec2(UV.x * 1.3 - (still ? TIME * 1.5 : t * 0.9) + seed, UV.y * 0.55)).r; float s = texture(noise, vec2(UV.y * 0.9, UV.x * 0.25 + seed)).b;
	float edge = smoothstep(1.0, 0.93, UV.y);
	float body = tail * edge * (0.25 + 0.95 * pow(UV.y, 1.6)) * (0.62 + 0.75 * s);
	float m = smoothstep(0.10 + 0.55 * T_ * T_, 0.50 + 0.45 * T_, body * 1.35 - (n - 0.45) * 0.9 * (0.25 + T_));
	float core = smoothstep(0.80, 0.93, UV.y) * edge * (still ? sin(UV.x * 3.1416) : exp(-max(d, 0.0) * 6.0)) * step(0.0, d);
	LAY(hot(m * 0.75 + core * 0.8, c1.rgb, c2.rgb), m * (0.80 + core) * smoothstep(1.0, 0.72, T_))
}
