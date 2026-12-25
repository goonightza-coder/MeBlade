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
		vec3 pave = texture(stone, wp.xz * 0.19).rgb * vec3(0.92, 0.78, 0.80);
		vec3 grass = mix(vec3(0.085, 0.16, 0.075), vec3(0.24, 0.27, 0.12), n) * (0.55 + 0.9 * f);
		grass = mix(grass, vec3(0.62, 0.22, 0.36), step(0.80, f) * step(0.52, m) * 0.7); // fallen petals
		float d = abs(r - 79.0);
		float water = (1.0 - smoothstep(3.0, 3.2, d)) * smoothstep(5.0, 5.1, cross_d);
		float edge = smoothstep(2.6, 2.9, d) * water;
		vec3 c = mix(grass, pave, road);
		c = mix(c, mix(vec3(0.03, 0.08, 0.17), vec3(0.24, 0.24, 0.42), texture(noise, wp.xz * 0.06 + TIME * 0.01).r), water);
		c = mix(c, pave * 0.75, edge);
		ALBEDO = c;
		ROUGHNESS = mix(0.93, 0.10, water * (1.0 - edge));
		SPECULAR = mix(0.2, 0.6, water);
	}
}
