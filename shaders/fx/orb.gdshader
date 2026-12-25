shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/fx/fx.gdshaderinc"
// a burning ball turned to the eye. p.x = turning speed, p.y = 1: fire, 0: pure light
void vertex() { mat4 m = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); MODELVIEW_MATRIX = VIEW_MATRIX * m; VERTEX *= length(MODEL_MATRIX[0].xyz); }
void fragment() {
	vec2 q = (UV - 0.5) * 2.0; float r = length(q); float a = atan(q.y, q.x) / 6.2832; float n = texture(noise, vec2(a * 2.0 + TIME * 0.3 * p.x, r * 0.5 - TIME * 0.9)).r; float n2 = texture(noise, q * 0.5 + TIME * vec2(0.3, -0.5)).r;
	float b = smoothstep(1.0, 0.25, r + (n - 0.45) * mix(0.35, 0.9, p.y)); float core = smoothstep(0.55, 0.12, r + (n2 - 0.5) * 0.4); float ring = smoothstep(0.05, 0.0, abs(r - 0.62)) * (1.0 - p.y) * 0.8;
	LAY(hot(b * 0.62 + core * 0.7 + ring * 0.4, c1.rgb, c2.rgb), max(b, ring))
}
