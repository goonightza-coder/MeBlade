shader_type spatial;
// Giant trunks and roots, and rocks grown over: ridges run along the UV, moss lies on top.
#include "res://shaders/world/toon.gdshaderinc"
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 dark = vec3(0.055, 0.040, 0.030);
uniform vec3 light = vec3(0.26, 0.19, 0.13);
uniform vec3 moss = vec3(0.13, 0.22, 0.05);
uniform float mossy = 1.0;
varying vec3 p;
varying float up;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
}

void fragment() {
	float r = texture(noise, UV * vec2(0.16, 0.022)).r;
	float q = texture(noise, UV * vec2(0.55, 0.09)).r;
	float n = texture(noise, p.xz * 0.05 + p.y * 0.031).r;
	float ridge = smoothstep(0.30, 0.68, r * 0.62 + q * 0.38);
	vec3 c = mix(dark, light, ridge) * (0.65 + 0.7 * n);
	float g = mossy * clamp(smoothstep(0.1, 0.75, up + (n - 0.5) * 1.3) + smoothstep(9.0, 0.0, p.y + n * 9.0) * 0.8, 0.0, 1.0);
	ALBEDO = mix(c, moss * (0.45 + 1.1 * q), g);
	ALBEDO *= brush(texture(noise, UV * vec2(0.28, 0.05)).r);
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
