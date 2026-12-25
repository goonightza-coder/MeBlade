shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/fx/fx.gdshaderinc"
// a shield of light on a ball made of triangles (uv = corner weights). p.x = strength, p.y = lines
void fragment() {
	vec3 n = normalize(NORMAL); float f = 1.0 - abs(dot(n, normalize(VIEW))); vec3 w = vec3(UV, 1.0 - UV.x - UV.y); float e = min(w.x, min(w.y, w.z));
	float line = smoothstep(0.060, 0.012, e) * p.y; float on = smoothstep(0.0, 0.15, t); float sw = smoothstep(0.10, 0.0, abs(fract(UV2.y - TIME * 0.45) - 0.5) - 0.02) * 0.45;
	float m = (pow(f, 2.4) * 0.95 + line * (0.30 + 0.70 * f + sw) + 0.10 + sw * 0.12) * on * p.x * smoothstep(1.0, 0.9, t);
	LAY(hot(pow(f, 2.0) * 0.9 + line * 0.5 + sw * 0.3, c1.rgb, c2.rgb), m)
}
