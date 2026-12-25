shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/fx/fx.gdshaderinc"
// a wave running outwards over the ground. p.x = how thick, p.y = how torn
void fragment() {
	vec2 q = (UV - 0.5) * 2.0; float r = length(q); float a = atan(q.y, q.x) / 6.2832;
	float R = 0.12 + 0.84 * ez(t * 1.15); float n = texture(noise, vec2(a * 6.0, r * 0.5 - t * 0.8 + seed)).r; float s = texture(noise, vec2(a * 5.0 + seed, r * 0.35 - t * 0.5)).b;
	float w = p.x * (1.0 - 0.55 * t); float d = (R + (n - 0.5) * 0.10 * p.y) - r;
	float front = smoothstep(-0.015, 0.02, d) * exp(-max(d, 0.0) / w * 1.6);
	float inner = smoothstep(0.0, 0.05, d) * exp(-max(d, 0.0) / w * 0.42) * smoothstep(0.45, 0.85, s) * 0.55;
	float m = max(front, inner) * smoothstep(1.0, 0.55, t);
	LAY(hot(front * 0.98 + inner * 0.25, c1.rgb, c2.rgb), m)
}
