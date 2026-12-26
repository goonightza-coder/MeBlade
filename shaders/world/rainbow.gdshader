shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform float power = 0.16;

void fragment() {
	vec3 c = clamp(abs(fract(vec3(UV.y * 0.80) + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
	ALBEDO = c * power * smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.7, UV.y) * smoothstep(0.0, 0.22, UV.x) * smoothstep(1.0, 0.78, UV.x);
}
