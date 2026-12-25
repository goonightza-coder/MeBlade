shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_opaque, shadows_disabled, fog_disabled;
#include "res://shaders/fx/fx.gdshaderinc"
// a body or a weapon made of light: rim bright, middle clear. p.x = strength
void fragment() { float f = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))); float n = texture(noise, UV * 0.2 + TIME * 0.2).r; float m = (0.34 + 0.8 * f * f) * p.x * smoothstep(1.0, 0.25, t); LAY(hot(f * 0.95 + (n - 0.5) * 0.3, c1.rgb, c2.rgb), m) }
