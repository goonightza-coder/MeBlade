shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// Northern lights on a long curtain.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

void fragment() {
	float a = texture(noise, vec2(UV.x * 0.55 + TIME * 0.006, 0.2)).r;
	float b = texture(noise, vec2(UV.x * 2.3 - TIME * 0.011, 0.7)).r;
	float up = 1.0 - UV.y;
	float ray = smoothstep(0.34, 0.72, a * 0.6 + b * 0.4);
	float h = smoothstep(0.0, 0.07, up) * pow(1.0 - up, 2.2);
	ALBEDO = mix(vec3(0.10, 0.95, 0.62), vec3(0.42, 0.22, 1.0), smoothstep(0.05, 0.6, up)) * ray * h * 0.85;
}
