shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/fx/fx.gdshaderinc"
// a star of light turned to the eye. p.x = rays, p.y = how long the rays are
varying float wy;
void vertex() { mat4 m = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); float s = length(MODEL_MATRIX[0].xyz) * (0.45 + 0.75 * ez(t * 1.6)); MODELVIEW_MATRIX = VIEW_MATRIX * m; VERTEX *= s; wy = (INV_VIEW_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).y; }
void fragment() {
	vec2 q = (UV - 0.5) * 2.0; float r = length(q); float a = atan(q.y, q.x) + seed * 6.0;
	float n = texture(noise, vec2(a / 6.2832 * floor(p.x), seed)).r; float ry = pow(abs(cos(a * p.x * 0.5)), 24.0) * (0.55 + 0.9 * n);
	float b = exp(-r * 5.5) * 1.5 + ry * exp(-r * mix(6.0, 2.0, p.y)) * 1.1; b *= smoothstep(1.0, 0.7, r) * smoothstep(1.0, 0.15, t);
	LAY(hot(b, c1.rgb, c2.rgb), smoothstep(0.02, 0.45, b) * smoothstep(0.0, 0.4, wy))
}
