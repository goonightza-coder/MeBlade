shader_type spatial;
// Roads, crossings, pavements and the round square, all painted from the place on the ground.
#include "res://shaders/world/toon.gdshaderinc"
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float glow = 0.3; // the lines of light in the plaza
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
	vec2 sp = q / vec2(0.60, 0.30); // slim pavers in a running bond
	sp.x += 0.5 * mod(floor(sp.y), 2.0);
	float sw = fwidth(sp.y);
	vec2 sf = abs(fract(sp) - 0.5);
	float hs = mix(fract(sin(dot(floor(sp), vec2(12.9898, 78.233))) * 43758.5453), 0.5, smoothstep(0.2, 0.7, sw));
	vec3 c = mix(vec3(0.22, 0.23, 0.26), vec3(0.33, 0.33, 0.35), hs) * (0.86 + 0.28 * n);
	c *= 1.0 - 0.45 * max(smoothstep(0.46, 0.49, sf.x), smoothstep(0.42, 0.47, sf.y)) * (1.0 - smoothstep(0.15, 0.5, sw));
	vec2 park = floor((q + P * 0.5) / P);
	bool green = (park.x == 0.0 && park.y > 0.0) || (park == vec2(-2.0, 1.0)) || (park == vec2(2.0, -1.0)) || (park == vec2(-1.0, 3.0)) || (park == vec2(4.0, 2.0));
	float inside = max(g.x, g.y);
	if (green && inside < 13.6 && !(park.x == 0.0 && g.x < 5.6) && !(park.x != 0.0 && min(g.x, g.y) < 1.5)) {
		c = mix(vec3(0.060, 0.125, 0.030), vec3(0.125, 0.215, 0.055), smoothstep(0.35, 0.65, n)) * (0.85 + 0.4 * f);
	}
	float along_z = rx * (1.0 - rz), along_x = rz * (1.0 - rx);
	float mk = along_z * ln(g.x, 23.0, 0.12) + along_x * ln(g.y, 23.0, 0.12);
	mk += along_z * ln(g.x, 19.6, 0.09) * step(0.5, fract(q.y / 5.0)) + along_x * ln(g.y, 19.6, 0.09) * step(0.5, fract(q.x / 5.0));
	mk += along_z * step(11.6, g.y) * step(g.y, 15.0) * step(0.5, fract(q.x / 1.3)) + along_x * step(11.6, g.x) * step(g.x, 15.0) * step(0.5, fract(q.y / 1.3));
	vec3 asphalt = vec3(0.040, 0.042, 0.050) * (0.7 + 0.7 * f) * (0.8 + 0.5 * n);
	c = mix(c, asphalt, road);
	c = mix(c, vec3(0.62), clamp(mk, 0.0, 1.0) * (0.5 + 0.4 * f));
	if (square > 0.5) {
		float r = length(q);
		float an = atan(q.x, q.y);
		vec2 t = q / 1.5;
		float tw = fwidth(t.x);
		vec2 tf = abs(fract(t) - 0.5);
		float ht = mix(fract(sin(dot(floor(t), vec2(12.9898, 78.233))) * 43758.5453), 0.5, smoothstep(0.3, 0.9, tw));
		vec3 pale = mix(vec3(0.185, 0.195, 0.225), vec3(0.265, 0.27, 0.29), ht);
		vec3 slate = mix(vec3(0.050, 0.062, 0.095), vec3(0.075, 0.090, 0.130), ht);
		c = pale;
		c = mix(c, slate, step(18.0, r) * step(r, 22.0)); // a dark ring
		float star = abs(fract(an / TAU * 8.0) - 0.5) * 2.0; // and a star of eight points
		c = mix(c, slate, step(r, 3.0 + 13.5 * pow(star, 1.6)) * step(3.0, r));
		c = mix(c, vec3(0.30, 0.22, 0.12), step(r, 3.0) * step(2.5, r));
		c *= 0.90 + 0.18 * n;
		c *= 1.0 - 0.35 * smoothstep(0.482, 0.494, max(tf.x, tf.y)) * (1.0 - smoothstep(0.06, 0.25, tw));
		float line = max(ln(r, 18.0, 0.07), max(ln(r, 22.0, 0.07), ln(r, 27.4, 0.05)));
		line = max(line, step(18.0, r) * step(r, 22.0) * ln(fract(an / TAU * 24.0) * r * 0.2618, 0.0, 0.05));
		EMISSION = vec3(0.12, 0.62, 1.0) * line * glow;
		c = mix(c, vec3(0.55, 0.62, 0.70), line * (1.0 - glow * 0.6));
	}
	ALBEDO = c * mix(brush(texture(noise, q * 0.043).r), 1.0, 0.55);
	ROUGHNESS = square > 0.5 ? 0.42 : mix(0.8, 0.34 + 0.4 * n, road);
}
