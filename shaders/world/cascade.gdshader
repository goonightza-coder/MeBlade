shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
// Water that falls a long way and turns to mist.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 hue = vec3(0.80, 0.92, 1.0);

void fragment() {
	float a = texture(noise, vec2(UV.x * 0.9, UV.y * 0.55 - TIME * 0.16)).r;
	float b = texture(noise, vec2(UV.x * 2.3 + 0.4, UV.y * 1.1 - TIME * 0.27)).r;
	float v = a * 0.55 + b * 0.45;
	float e = min(UV.x, 1.0 - UV.x) * 2.0;
	ALBEDO = hue * mix(0.72, 1.12, smoothstep(0.44, 0.56, v));
	ALPHA = smoothstep(0.0, 0.35, e + (v - 0.5) * 0.8) * smoothstep(1.0, 0.45, UV.y + (v - 0.5) * 0.4) * 0.92;
}
