shader_type spatial;
// Roads, crossings, pavements and the round square, all painted from the place on the ground.
#include "res://shaders/world/toon.gdshaderinc"
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec2 q;

void vertex() {
	q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float ln(float x, float c, float w) {
	float f = fwidth(x);
	return 1.0 - smoothstep(w - f, w + f, abs(x - c));
}

void fragment() {
	const float P = 46.0; // middle of one block to the middle of the next
	vec2 g = abs(mod(q + P * 0.5, P) - P * 0.5);
	float rx = step(16.0, g.x), rz = step(16.0, g.y);
	float road = max(rx, rz);
	float square = step(max(abs(q.x), abs(q.y)), 30.0);
	float n = texture(noise, q * 0.05).r, f = texture(noise, q * 0.6).r;
	vec3 c = texture(stone, q * 0.22).rgb * vec3(0.42, 0.42, 0.45);
	float along_z = rx * (1.0 - rz), along_x = rz * (1.0 - rx);
	float mk = along_z * ln(g.x, 23.0, 0.12) + along_x * ln(g.y, 23.0, 0.12);
	mk += along_z * ln(g.x, 19.6, 0.09) * step(0.5, fract(q.y / 5.0)) + along_x * ln(g.y, 19.6, 0.09) * step(0.5, fract(q.x / 5.0));
	mk += along_z * step(11.6, g.y) * step(g.y, 15.0) * step(0.5, fract(q.x / 1.3)) + along_x * step(11.6, g.x) * step(g.x, 15.0) * step(0.5, fract(q.y / 1.3));
	vec3 asphalt = vec3(0.040, 0.042, 0.050) * (0.7 + 0.7 * f) * (0.8 + 0.5 * n);
	c = mix(c, asphalt, road);
	c = mix(c, vec3(0.62), clamp(mk, 0.0, 1.0) * (0.5 + 0.4 * f));
	if (square > 0.5) {
		float r = length(q);
		vec3 dark = vec3(0.16, 0.17, 0.20);
		c = texture(stone, q * 0.21).rgb * vec3(0.44, 0.45, 0.50);
		c = mix(c, dark, max(ln(r, 27.0, 0.14), max(ln(r, 26.4, 0.06), max(ln(r, 18.0, 0.12), ln(r, 9.0, 0.10)))));
		c = mix(c, dark, step(r, 26.4) * step(18.0, r) * step(0.965, fract(atan(q.x, q.y) / TAU * 24.0)));
	}
	ALBEDO = c * brush(texture(noise, q * 0.043).r);
	ROUGHNESS = mix(0.8, 0.34 + 0.4 * n, road * (1.0 - square));
}
