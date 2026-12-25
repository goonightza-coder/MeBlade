shader_type spatial;
// Six-sided pillars: dark stone below, frost and snow toward the top.
#include "res://shaders/world/toon.gdshaderinc"
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 tint;
varying float up;
varying float tall;
varying float wide;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tint = INSTANCE_CUSTOM.rgb;
	up = NORMAL.y;
	tall = length(MODEL_MATRIX[1].xyz);
	wide = length(MODEL_MATRIX[0].xyz);
}

void fragment() {
	float n = texture(noise, vec2(p.x + p.z, p.y * 0.35) * 0.09).r;
	float f = texture(noise, vec2(p.x + p.z, p.y) * 0.31).r;
	float left = (1.0 - UV.y) * tall; // metres to the top
	vec3 c = mix(vec3(0.050, 0.070, 0.13), vec3(0.13, 0.19, 0.33), smoothstep(0.42, 0.56, n)) * tint;
	c *= 0.75 + 0.5 * step(0.5, fract(p.y / 3.7 + floor(p.x) * 0.37)); // the drums a pillar is built of
	float w = clamp(fwidth(p.y) * 0.35, 0.0, 0.25);
	float snow = smoothstep(0.50 - w, 0.56 + w, f + 0.42 * smoothstep(5.0, 0.0, left) - 0.16);
	if (up > 0.7) {
		snow = 1.0;
	} else {
		float e = min(UV.x, 1.0 - UV.x) * wide;
		c = ink(c, e, f);
	}
	ALBEDO = mix(c, vec3(0.62, 0.76, 0.97) * (0.82 + 0.3 * f), snow);
	EMISSION = vec3(0.05, 0.20, 0.42) * smoothstep(7.0, 0.0, p.y + n * 5.0) * (1.0 - snow) * 0.35;
	ROUGHNESS = 0.6;
}
