shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled;
// Lava running down a cliff.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

void fragment() {
	float a = texture(noise, vec2(UV.x * 0.35, UV.y * 0.6 - TIME * 0.25)).r;
	float b = texture(noise, vec2(UV.x * 0.9 + 0.3, UV.y * 0.9 - TIME * 0.4)).r;
	float e = min(UV.x, 1.0 - UV.x), v = a * 0.6 + b * 0.4;
	if (e < 0.12 * v) discard;
	ALBEDO = mix(vec3(0.45, 0.03, 0.004), vec3(1.5, 0.42, 0.05), smoothstep(0.40, 0.62, v)) * smoothstep(0.0, 0.25, e + 0.08);
}
