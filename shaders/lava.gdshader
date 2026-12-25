shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// slow lava far below the arena: dark crust, bright seams
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 q;
void vertex() { q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = q.xz * 0.035;
	float a = texture(noise, u + vec2(TIME * 0.004, TIME * 0.006)).r;
	float b = texture(noise, u * 2.7 - vec2(TIME * 0.007, TIME * 0.003) + a * 0.12).r;
	float s = 1.0 - smoothstep(0.0, 0.17, abs(a * 0.62 + b * 0.38 - 0.5));
	float far = smoothstep(55.0, 18.0, length(q.xz));
	vec3 c = mix(vec3(0.030, 0.010, 0.007), vec3(1.0, 0.16, 0.012), s * s) + vec3(1.0, 0.55, 0.12) * pow(s, 7.0) * 1.3;
	ALBEDO = c;
	ALPHA = far;
}
