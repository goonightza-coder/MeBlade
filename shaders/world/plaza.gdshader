shader_type spatial;
// Streets, walks, lawns and the great round square of the city, painted by the metre.
#include "res://shaders/world/soft.gdshaderinc"
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float glow = 0.3;
varying vec2 q;

void vertex() { q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
float ln(float x, float c, float w) { float f = fwidth(x); return 1.0 - smoothstep(w - f, w + f, abs(x - c)); }
float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	const float P = 46.0;
	vec2 g = abs(mod(q + P * 0.5, P) - P * 0.5);
	float edge = max(g.x, g.y);
	vec2 cell = floor((q + P * 0.5) / P);
	float n = texture(noise, q * 0.013).r, f = texture(noise, q * 0.35).r;
	float r = length(q);
	// walks: long slabs of sand-coloured stone
	vec2 s = q / vec2(1.6, 0.8);
	s.x += 0.5 * mod(floor(s.y), 2.0);
	float far = smoothstep(0.12, 0.5, fwidth(s.y));
	vec2 sf = 0.5 - abs(fract(s) - 0.5);
	vec3 c = mix(vec3(0.36, 0.33, 0.29), vec3(0.45, 0.42, 0.37), mix(h1(floor(s)), 0.5, far));
	c *= mix(1.0 - 0.28 * (1.0 - smoothstep(0.01, 0.035, min(sf.x * 1.6, sf.y * 0.8))), 0.97, far);
	c = mix(c, vec3(0.24, 0.31, 0.35), ln(edge, 14.75, 0.16)); // a blue line along every kerb
	// lawns
	bool green = (cell.x == 0.0 && cell.y > 0.0) || cell == vec2(-2.0, 1.0) || cell == vec2(2.0, -1.0) || cell == vec2(-1.0, 3.0) || cell == vec2(4.0, 2.0);
	vec3 lawn = mix(vec3(0.12, 0.24, 0.045), vec3(0.24, 0.36, 0.075), smoothstep(0.3, 0.7, n * 0.6 + f * 0.4));
	if (green) {
		float way = cell.x == 0.0 ? step(g.x, 6.2) : step(abs(length(g - vec2(0.0)) - 7.0 - 1.5 * sin(atan(q.y, q.x) * 3.0)), 1.3);
		c = mix(c, lawn, step(edge, 13.4) * (1.0 - way));
	}
	// roads
	float rx = step(16.0, g.x), rz = step(16.0, g.y);
	float road = max(rx, rz);
	float along_z = rx * (1.0 - rz), along_x = rz * (1.0 - rx);
	vec3 tar = vec3(0.105, 0.115, 0.140) * (0.93 + 0.14 * n);
	float mk = along_z * ln(g.x, 23.0, 0.10) + along_x * ln(g.y, 23.0, 0.10);
	mk += along_z * ln(g.x, 19.6, 0.08) * step(0.5, fract(q.y / 5.0)) + along_x * ln(g.y, 19.6, 0.08) * step(0.5, fract(q.x / 5.0));
	mk += along_z * ln(g.x, 16.5, 0.07) + along_x * ln(g.y, 16.5, 0.07);
	mk += along_z * step(11.6, g.y) * step(g.y, 15.0) * step(0.5, fract(q.x / 1.3)) + along_x * step(11.6, g.x) * step(g.x, 15.0) * step(0.5, fract(q.y / 1.3));
	c = mix(c, mix(tar, vec3(0.66), clamp(mk, 0.0, 1.0) * 0.8), road);
	c = mix(c, vec3(0.55, 0.53, 0.50), ln(edge, 15.93, 0.10)); // kerb
	if (max(abs(q.x), abs(q.y)) < 30.0) { // the square: a flower of pale stone, with thin lines of gold and light
		float a = atan(q.x, q.y);
		vec2 t = vec2(a / TAU * 72.0, r / 1.7);
		t.x *= r < 7.0 ? 0.3333 : (r < 15.0 ? 0.6667 : 1.0);
		vec2 tf = 0.5 - abs(fract(t) - 0.5);
		float soft_ = smoothstep(0.10, 0.45, fwidth(t.y));
		float tone = mix(h1(floor(t)), 0.5, soft_);
		vec3 pale = mix(vec3(0.40, 0.385, 0.36), vec3(0.47, 0.455, 0.43), tone);
		vec3 blue = mix(vec3(0.17, 0.25, 0.32), vec3(0.21, 0.30, 0.38), tone);
		vec3 rose = mix(vec3(0.40, 0.29, 0.25), vec3(0.45, 0.33, 0.28), tone);
		float p8 = abs(fract(a / TAU * 8.0) - 0.5) * 2.0; // 1 on the axes of the petals
		float petal = 7.0 + 11.5 * sqrt(max(0.0, 1.0 - pow(1.0 - p8, 2.0)));
		float p8b = 1.0 - p8;
		float inner = 5.0 + 7.5 * sqrt(max(0.0, 1.0 - pow(1.0 - p8b, 2.0)));
		c = pale;
		c = mix(c, rose, step(r, 25.0) * step(22.4, r));
		c = mix(c, blue, step(r, petal));
		c = mix(c, pale, step(r, petal - 0.9));
		c = mix(c, rose, step(r, inner));
		c = mix(c, pale * 1.04, step(r, inner - 0.7));
		c = mix(c, blue, step(r, 4.2));
		c *= 1.0 - 0.22 * (1.0 - soft_) * (1.0 - smoothstep(0.012, 0.04, min(tf.x * 1.4, tf.y)));
		c *= 0.95 + 0.10 * n;
		float gold = max(max(ln(r, petal, 0.07), ln(r, inner, 0.06)), max(ln(r, 4.2, 0.06), max(ln(r, 22.4, 0.05), ln(r, 25.0, 0.05))));
		c = mix(c, vec3(0.52, 0.36, 0.13), gold * 0.85);
		EMISSION = vec3(0.20, 0.72, 1.0) * gold * glow * 0.8;
	}
	ALBEDO = c;
	ROUGHNESS = mix(0.85, 0.65, road);
	SPECULAR = 0.25;
}
