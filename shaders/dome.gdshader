shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
uniform float a = 1.0;
void fragment() {
	float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.4);
	float l = smoothstep(0.92, 1.0, sin(UV.y * 60.0 - TIME * 5.0)) * 0.25;
	ALBEDO = vec3(1.0, 0.80, 0.45); ALPHA = clamp((f * 0.55 + l * (0.12 + f * 0.6)) * a, 0.0, 1.0);
}
