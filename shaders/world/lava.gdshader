shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// A sea of slow lava that fades into the haze.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec2 q;

void vertex() {
	q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 u = q * 0.0032;
	float a = texture(noise, u + vec2(TIME * 0.004)).r;
	float b = texture(noise, u * 3.1 - vec2(TIME * 0.006) + a * 0.15).r;
	float s = 1.0 - smoothstep(0.0, 0.075, abs(a * 0.62 + b * 0.38 - 0.5));
	float d = length(q);
	float f = smoothstep(420.0, 150.0, d);
	vec3 hot = mix(vec3(0.022, 0.008, 0.008), vec3(0.85, 0.10, 0.008), s * s) + vec3(1.0, 0.42, 0.07) * pow(s, 8.0);
	ALBEDO = mix(vec3(0.05, 0.014, 0.020), hot, f);
	ALPHA = 1.0 - smoothstep(260.0, 900.0, d);
}
