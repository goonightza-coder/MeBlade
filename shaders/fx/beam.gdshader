shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/fx/fx.gdshaderinc"
// a column of light or fire on a tube of radius 1 and height 1. p.x = streaks round it, p.y = speed upwards, p.z = 1: fire
void fragment() {
	float up = 1.0 - UV.y; float n = texture(noise, vec2(UV.x * p.x + seed, UV.y * 0.8 + t * p.y)).r; float s = texture(noise, vec2(UV.x * p.x * 1.6 + seed, UV.y * 0.3 + t * p.y * 1.7)).b;
	float f = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.8);
	float grow = smoothstep(0.0, 0.25, ez(t * 5.0) * 1.3 - up);
	float b = mix(0.12 + 1.05 * s, (1.35 - up * 1.25) + (n - 0.5) * 1.7, p.z) * grow;
	float m = smoothstep(0.38, 0.95, b) * f * smoothstep(1.0, mix(0.25, 0.6, p.z), up) * smoothstep(0.0, 0.07, up) * smoothstep(1.0, 0.45, t);
	LAY(hot(m * (0.60 + 0.5 * n) + (1.0 - up) * 0.10, c1.rgb, c2.rgb), m * mix(0.52, 0.80, p.z))
}
