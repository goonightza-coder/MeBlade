shader_type spatial;
// Black ice with white cracks and light far below.
#include "res://shaders/world/soft.gdshaderinc"
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 p;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float n = texture(noise, p.xz * 0.027).r, m = texture(noise, p.xz * 0.075 + 0.3).r;
	float edge = r + (n - 0.5) * 0.30;
	if (edge > 0.93) discard;
	vec3 v = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec2 deep = p.xz - v.xz / max(v.y, 0.18) * 1.1; // looks a metre into the ice
	float a = texture(noise, deep * 0.034).r;
	float crack = 1.0 - smoothstep(0.0, 0.016 + fwidth(m), abs(m - 0.5));
	float below = 1.0 - smoothstep(0.0, 0.03, abs(a - 0.48));
	ALBEDO = mix(vec3(0.03, 0.09, 0.20), vec3(0.10, 0.26, 0.46), smoothstep(0.40, 0.60, n));
	ALBEDO = mix(ALBEDO, vec3(0.70, 0.84, 1.0), max(crack * 0.8, smoothstep(0.80, 0.90, edge)));
	EMISSION = vec3(0.08, 0.36, 0.62) * below * 0.55 + vec3(0.10, 0.22, 0.40) * pow(1.0 - clamp(v.y, 0.0, 1.0), 4.0) * 0.8;
	ROUGHNESS = 0.08;
}
