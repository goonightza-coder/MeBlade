shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded, shadows_disabled;
// the fire under the feet and on the back
uniform sampler2D pal : filter_nearest, repeat_disable; uniform float near_fade = 0.0;
instance uniform float jet : instance_index(7) = 0.0;
varying flat vec3 a; varying flat vec3 b;
void vertex() { a = texelFetch(pal, ivec2(8, 0), 0).rgb; b = texelFetch(pal, ivec2(6, 0), 0).rgb; }
void fragment() {
	float v = UV.y / max(jet, 0.001) * (1.0 + 0.16 * sin(TIME * 47.0 + UV.x * 25.0) + 0.10 * sin(TIME * 71.0));
	if (v > 1.0 || jet < 0.02 || near_fade > 0.4) discard;
	float f = abs(dot(normalize(NORMAL), VIEW));
	ALBEDO = mix(a * 2.2, b * 1.6, smoothstep(0.05, 0.6, v)) * (1.0 - v) * (0.25 + 0.75 * f * f); ALPHA = 0.9;
}
