shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled;
// walls and feathers of light
#include "res://shaders/people/nano.gdshaderinc"
uniform sampler2D pal : filter_nearest, repeat_disable; uniform float near_fade = 0.0;
varying flat vec4 base;
void vertex() { COME base = texelFetch(pal, ivec2(int(COLOR.a * 255.0 + 0.5), 0), 0); }
void fragment() {
	if (here < 0.6 || near_fade > 0.4) discard;
	float r = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	ALBEDO = base.rgb * (0.22 + 0.9 * r * r) * (0.9 + 0.1 * sin(TIME * 5.0 + UV2.y * 40.0)); ALPHA = 0.75;
}
