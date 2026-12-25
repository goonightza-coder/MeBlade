shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/fx/fx.gdshaderinc"
// tongues round a body while a spell lasts. p.x = strength, p.y = 1: smoke instead of light
void fragment() {
	float up = 1.0 - UV.y; float n = texture(noise, vec2(UV.x * 2.0 + seed, UV.y * 0.7 + TIME * 0.9)).r; float n2 = texture(noise, vec2(UV.x * 4.0, UV.y * 1.1 + TIME * 1.6)).r;
	float f = 1.0 - pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5) * 0.75;
	float b = (1.10 - up * 1.05) + (n + n2 - 1.0) * 1.15;
	float m = smoothstep(0.35, 0.85, b) * f * smoothstep(0.0, 0.06, up + 0.02) * p.x * smoothstep(0.0, 0.12, t);
	LAY(hot(m * 0.75 * (1.0 - p.y), c1.rgb, c2.rgb), m * 0.85)
}
