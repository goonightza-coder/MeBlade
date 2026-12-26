shader_type spatial;
// Open water: the colour of the sky at a low angle, clear and deep from above, with moving glints.
#include "res://shaders/world/soft.gdshaderinc"
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 deep = vec3(0.02, 0.18, 0.30);
uniform vec3 sky = vec3(0.45, 0.62, 0.85);
uniform float glint = 0.5;
varying vec3 p;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float a = texture(noise, p.xz * 0.055 + TIME * 0.013).r, b = texture(noise, p.xz * 0.091 - TIME * 0.011).r;
	vec3 v = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float f = pow(1.0 - clamp(v.y + (a - b) * 0.5, 0.0, 1.0), 2.5);
	ALBEDO = mix(deep, sky, f * 0.85) * 0.34;
	EMISSION = mix(deep, sky, f) * 0.30 + sky * (f * 0.16 + glint * (1.0 - smoothstep(0.0, 0.020, abs(a - b))));
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
}
