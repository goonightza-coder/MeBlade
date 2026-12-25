shader_type spatial;
// Still water with a soft edge.
#include "res://shaders/world/toon.gdshaderinc"
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec2 q;

void vertex() {
	q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float a = texture(noise, q * 0.05 + TIME * 0.012).r, b = texture(noise, q * 0.083 - TIME * 0.010).r;
	float edge = r + (texture(noise, q * 0.03).r - 0.5) * 0.35;
	if (edge > 0.93) discard;
	ALBEDO = mix(vec3(0.02, 0.20, 0.24), vec3(0.16, 0.34, 0.28), smoothstep(0.55, 0.95, edge));
	EMISSION = vec3(0.55, 0.60, 0.52) * (1.0 - smoothstep(0.0, 0.018, abs(a - b))) * 0.30 + vec3(0.5, 0.45, 0.35) * smoothstep(0.90, 0.93, edge) * 0.4;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((a - 0.5) * 0.25, 0.0, (b - 0.5) * 0.25, 0.0)).xyz);
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
}
