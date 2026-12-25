shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/fx/fx.gdshaderinc"
// a circle of signs drawn on the floor (or in the sky). p.x = points of the star, p.y = 1: stays until taken away
float ln(float x, float w_) { return smoothstep(w_, w_ * 0.35, abs(x)); }
float star(vec2 q, float n_, float R, float w_) { float o = 0.0; for (int i = 0; i < 2; i++) { float a = atan(q.y, q.x) + float(i) * 3.1416 / n_; float k = 6.2832 / n_; a = mod(a + k * 0.5, k) - k * 0.5; o = max(o, ln(length(q) * cos(a) - R, w_)); } return o; }
void fragment() {
	vec2 q = (UV - 0.5) * 2.0; float r = length(q); float a = atan(q.y, q.x); float T = TIME;
	float on = smoothstep(0.0, 0.10, t); float off = p.y > 0.5 ? 1.0 : smoothstep(1.0, 0.75, t);
	float draw = smoothstep(0.0, 0.08, ez(t * 4.0) * 1.1 - fract(a / 6.2832 + 0.25));
	float c_ = cos(T * 0.5); float s_ = sin(T * 0.5); vec2 u = mat2(vec2(c_, s_), vec2(-s_, c_)) * q; vec2 v = mat2(vec2(c_, -s_), vec2(s_, c_)) * q;
	float m = ln(r - 0.95, 0.016) + ln(r - 0.90, 0.008) + ln(r - 0.70, 0.010) + ln(r - 0.36, 0.012);
	m += star(u, p.x, 0.46, 0.012) * step(r, 0.70) + star(v, p.x, 0.25, 0.010) * step(r, 0.36);
	float cells = 28.0; float ca = (a + T * 0.25) / 6.2832 * cells; float id = floor(ca); vec2 g = vec2(fract(ca) - 0.5, (r - 0.80) * 9.0); float k = floor(hs(mod(id, cells)) * 4.0);
	float rune = ln(g.x + 0.12, 0.07) * step(abs(g.y), 0.55) + (k < 1.0 ? ln(g.y - g.x * 1.2, 0.09) : k < 2.0 ? ln(abs(g.y) - 0.42, 0.09) : k < 3.0 ? ln(length(g - vec2(0.05, 0.1)) - 0.26, 0.08) : ln(g.y + g.x * 1.6 - 0.1, 0.09)) * step(abs(g.x), 0.34) * step(abs(g.y), 0.6);
	m = clamp(m + rune, 0.0, 1.0) * draw;
	float glow = (exp(-abs(r - 0.93) * 11.0) * 0.55 + exp(-abs(r - 0.36) * 9.0) * 0.30 + smoothstep(1.0, 0.0, r) * 0.18) * step(r, 1.0) * smoothstep(1.0, 0.94, r);
	float pulse = 0.85 + 0.15 * sin(T * 9.0);
	LAY(mix(c2.rgb * 0.8, hot(0.72 * pulse, c1.rgb, c2.rgb), m), (m * 0.95 + glow * 0.75) * on * off)
}
