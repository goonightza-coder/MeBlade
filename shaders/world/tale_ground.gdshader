shader_type spatial;
// Grass, cobbled streets, the ring canal and the cliff under the city, painted from the place.
#include "res://shaders/world/toon.gdshaderinc"
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 squares[4]; // x, z, radius
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}

void fragment() {
	float up = smoothstep(0.6, 0.85, wn.y);
	float n = texture(noise, wp.xz * 0.021).r;
	if (up < 0.5) {
		ALBEDO = mix(vec3(0.17, 0.13, 0.18), vec3(0.42, 0.32, 0.36), texture(noise, vec2(wp.x + wp.z, wp.y * 0.5) * 0.03).r) * (0.5 + n);
		ROUGHNESS = 0.95;
	} else {
		float r = length(wp.xz);
		float m = texture(noise, wp.xz * 0.11).r, f = texture(noise, wp.xz * 0.47).r;
		float j = (m - 0.5) * 1.6;
		float cross_d = min(abs(wp.x), abs(wp.z));
		float road = 1.0 - smoothstep(3.6, 4.4, cross_d + j);
		road = max(road, 1.0 - smoothstep(2.6, 3.3, abs(r - 52.0) + j));
		road = max(road, 1.0 - smoothstep(23.0, 24.0, r + j));
		road = max(road, 1.0 - smoothstep(3.0, 3.8, abs(r - 101.0) + j));
		for (int i = 0; i < 4; i++) {
			road = max(road, 1.0 - smoothstep(squares[i].z - 1.0, squares[i].z, distance(wp.xz, squares[i].xy) + j));
		}
		vec2 cb = wp.xz / vec2(0.62, 0.46); // rows of small round cobbles
		cb.x += 0.5 * mod(floor(cb.y), 2.0);
		vec2 ci = floor(cb), cf = abs(fract(cb) - 0.5);
		float hs = fract(sin(dot(ci, vec2(12.9898, 78.233))) * 43758.5453);
		float cw = fwidth(cb.y);
		float gap = smoothstep(0.34, 0.46, max(cf.x, cf.y) + 0.35 * cf.x * cf.y) * (1.0 - smoothstep(0.18, 0.7, cw));
		vec3 pave = mix(vec3(0.33, 0.29, 0.30), vec3(0.52, 0.45, 0.41), mix(hs, 0.5, smoothstep(0.2, 0.8, cw))) * (0.82 + 0.36 * m);
		pave = mix(pave, vec3(0.20, 0.24, 0.13), gap * 0.75); // moss between the stones
		float ringd = min(abs(r - 23.0), abs(r - 14.5)); // rings of dark slate in the great square
		pave = mix(pave, vec3(0.30, 0.31, 0.44) * (0.85 + 0.3 * hs), (1.0 - smoothstep(0.42, 0.5, ringd)) * step(r, 24.0));
		vec3 grass = mix(vec3(0.085, 0.165, 0.040), vec3(0.185, 0.285, 0.070), smoothstep(0.35, 0.65, n * 0.6 + m * 0.4)) * (0.82 + 0.4 * f);
		grass = mix(grass, vec3(0.90, 0.58, 0.66), step(0.80, f) * step(0.50, m) * 0.55); // fallen petals
		grass = mix(grass, vec3(0.34, 0.27, 0.16), smoothstep(0.28, 0.75, road) * 0.8); // a worn edge
		float d = abs(r - 79.0);
		float water = (1.0 - smoothstep(3.0, 3.2, d)) * smoothstep(5.0, 5.1, cross_d);
		float edge = smoothstep(2.6, 2.9, d) * water;
		vec3 c = mix(grass, pave, road);
		float wa = texture(noise, wp.xz * 0.05 + TIME * 0.012).r, wb = texture(noise, wp.xz * 0.085 - TIME * 0.010).r;
		vec3 sea = mix(vec3(0.03, 0.20, 0.34), vec3(0.16, 0.50, 0.58), smoothstep(1.2, 2.7, d));
		c = mix(c, sea, water);
		EMISSION = vec3(0.75, 0.80, 0.85) * (1.0 - smoothstep(0.0, 0.022, abs(wa - wb))) * 0.42 * water * (1.0 - edge);
		c = mix(c, pave * 0.75, edge);
		ALBEDO = c;
		ROUGHNESS = mix(0.93, 0.10, water * (1.0 - edge));
		SPECULAR = mix(0.2, 0.6, water);
	}
}
