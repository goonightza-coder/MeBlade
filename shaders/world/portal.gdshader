shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// The light that fills an open doorway.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 hue = vec3(0.4, 0.8, 1.0);

void fragment() {
	float n = texture(noise, UV * vec2(0.35, 0.5) + vec2(0.0, TIME * 0.05)).r * 0.6 + texture(noise, UV * 0.9 - vec2(TIME * 0.04, 0.0)).r * 0.4;
	float e = min(min(UV.x, 1.0 - UV.x), 1.0 - UV.y);
	ALBEDO = hue * (0.10 + 0.75 * smoothstep(0.42, 0.66, n) + 0.8 * exp(-e * 14.0));
}
