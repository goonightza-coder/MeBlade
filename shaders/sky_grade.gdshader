shader_type sky;
// the same painted sky in another light. lava = 1 turns the sea of clouds into cooling lava
uniform sampler2D pan : source_color, filter_linear, repeat_enable;
uniform vec3 deep : source_color;
uniform vec3 cloud : source_color;
uniform vec3 sun : source_color;
uniform vec3 low : source_color;
uniform vec3 veil : source_color;
uniform float lava = 0.0;
uniform float aurora = 0.0;
void sky() {
	vec2 uv = vec2(atan(EYEDIR.x, -EYEDIR.z) / TAU + 0.5, acos(clamp(EYEDIR.y, -1.0, 1.0)) / PI);
	vec3 c = textureLod(pan, uv, 0.0).rgb;
	float l = dot(c, vec3(0.3, 0.5, 0.2));
	float w = smoothstep(-0.10, 0.16, c.r - c.b); // clouds are warm, the open sky is blue
	vec3 o = mix(deep * (0.35 + l * 1.7), cloud * (0.20 + l), w);
	o += sun * smoothstep(0.75, 3.0, l) * 2.2;
	float dn = smoothstep(0.0, -0.05, EYEDIR.y);
	vec3 sea = low * (0.25 + l * 0.9);
	if (lava > 0.5) sea = mix(vec3(0.020, 0.010, 0.010), low * 2.6, smoothstep(0.02, -0.12, c.r - c.b)) + low * 0.10;
	o = mix(o, sea, dn);
	float hz = exp(-abs(EYEDIR.y) * 13.0);
	o = mix(o, veil, hz * 0.55);
	if (aurora > 0.0 && EYEDIR.y > 0.02) {
		float a = atan(EYEDIR.x, -EYEDIR.z);
		float e = EYEDIR.y;
		for (int i = 0; i < 3; i++) {
			float f = float(i);
			float y0 = 0.10 + 0.13 * f + 0.05 * sin(a * (2.0 + f) + f * 2.1) + 0.04 * sin(a * 7.0 + f);
			float d = e - y0;
			float ray = 0.55 + 0.45 * sin(a * (38.0 + 9.0 * f) + sin(a * 11.0) * 3.0);
			float b = smoothstep(-0.015, 0.02, d) * exp(-max(d, 0.0) * (9.0 - f)) * ray;
			o += mix(vec3(0.05, 0.75, 0.42), vec3(0.32, 0.15, 0.80), clamp(d * 4.5, 0.0, 1.0)) * b * aurora * (1.0 - 0.2 * f);
		}
	}
	COLOR = o;
}
