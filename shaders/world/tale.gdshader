shader_type spatial;
// Every hard surface of the fairy-tale city. Beams, windows, doors and tiles are drawn, not modelled.
// COLOR.rgb = paint. COLOR.a = kind: 0 stone, 0.2 upper wall, 0.3 bare wall, 0.4 wall with a door, 0.55 roof, 0.7 wood, 1 light.
// UV = 0..1 over the face, UV2 = its size in metres.
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec4 cc;

float band(float x, float a, float b) {
	float f = fwidth(x);
	return smoothstep(a - f, a + f, x) * (1.0 - smoothstep(b - f, b + f, x));
}

void vertex() {
	cc = COLOR;
}

void fragment() {
	vec2 m = UV * UV2;
	vec2 e = min(m, UV2 - m); // metres to the nearest edge
	float n = texture(noise, m * 0.045 + cc.rg).r;
	vec3 c = cc.rgb;
	vec3 wood = vec3(0.085, 0.045, 0.040);
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
	if (cc.a > 0.9) {
		c = vec3(0.0);
		EMISSION = cc.rgb * 1.8;
	} else if (cc.a < 0.1) {
		c *= texture(stone, m * 0.13).rgb;
	} else if (cc.a < 0.48) {
		c *= 0.82 + 0.35 * n;
		if (cc.a < 0.25) {
			float side = abs(UV.x - 0.5) * UV2.x; // metres from the middle
			float w = UV2.x * 0.25;
			float frame = band(side, w - 0.62, w + 0.62) * band(m.y, UV2.y * 0.26, UV2.y * 0.80);
			float pane = band(side, w - 0.47, w + 0.47) * band(m.y, UV2.y * 0.26 + 0.14, UV2.y * 0.80 - 0.14) * (1.0 - band(side, w - 0.04, w + 0.04));
			float beam = max(max(1.0 - step(0.20, e.x), 1.0 - step(0.17, e.y)), 1.0 - step(0.12, side));
			c = mix(c, wood, max(beam, frame));
			c = mix(c, vec3(0.05, 0.03, 0.05), pane);
			EMISSION = vec3(1.0, 0.56, 0.22) * pane * (0.55 + 0.4 * n);
		} else if (cc.a > 0.35) {
			float side = abs(UV.x - 0.5) * UV2.x;
			float door = band(side, -1.0, 0.75) * (1.0 - smoothstep(2.15, 2.25, m.y));
			c = mix(c, wood * 1.5, door);
			c = mix(c, wood * 0.6, door * (1.0 - step(0.035, abs(fract(side * 2.2) - 0.5))));
		}
	} else if (cc.a < 0.6) {
		float row = m.y / 0.55;
		float t = fract(row);
		float col = fract(m.x / 0.5 + 0.5 * mod(floor(row), 2.0));
		float far = clamp(fwidth(row) * 1.6, 0.0, 1.0);
		c *= mix((0.55 + 0.55 * t) * (0.78 + 0.22 * smoothstep(0.0, 0.16, min(col, 1.0 - col))), 0.78, far) * (0.8 + 0.45 * n);
		ROUGHNESS = 0.7;
	} else {
		c *= 0.7 + 0.6 * n;
	}
	ALBEDO = c;
}
