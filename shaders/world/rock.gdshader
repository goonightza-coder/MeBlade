shader_type spatial;
// The mountain under the castle. UV = metres along the cliff and height, or the place on a flat floor.
// COLOR = tint of this floor of the castle.
#include "res://shaders/world/toon.gdshaderinc"
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 cc;
varying float hi;
varying float up;

void vertex() {
	cc = COLOR.rgb;
	hi = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	up = NORMAL.y;
}

void fragment() {
	vec3 c;
	if (up > 0.85) {
		c = texture(stone, UV * 0.10).rgb * mix(vec3(0.42), cc, 0.35) * 1.15;
		c *= 0.7 + 0.6 * texture(noise, UV * 0.013).r;
		EMISSION = cc * 0.012;
	} else {
		float r1 = texture(noise, UV * vec2(0.028, 0.016)).r;
		float r2 = texture(noise, UV * vec2(0.116, 0.050)).r;
		float r3 = texture(noise, UV * vec2(0.50, 0.28)).r;
		float crack = smoothstep(0.0, 0.06, abs(r2 - 0.5));
		float t = (0.14 + r1 * r2) * (0.55 + 0.9 * r3) * mix(0.55, 1.0, crack);
		t *= brush(texture(noise, UV * vec2(0.05, 0.021)).r);
		c = t * mix(vec3(0.24, 0.21, 0.30), cc * vec3(0.62, 0.55, 0.72), 0.45) * 0.95;
		float ledge = smoothstep(0.60, 0.66, fract(UV.y * 0.085 + r1 * 1.1)) * smoothstep(0.45, 0.55, r3 + 0.2);
		c = mix(c, c * 1.9 + vec3(0.012, 0.010, 0.018), ledge * 0.6);
		float vein = (1.0 - smoothstep(0.0, 0.022, abs(r2 - 0.5))) * smoothstep(0.50, 0.62, r1) * exp(-max(hi, 0.0) * 0.012);
		EMISSION = t * (vec3(1.0, 0.20, 0.03) * exp(-max(hi + 4.0, 0.0) * 0.075) + cc * 0.05) + vec3(1.6, 0.36, 0.05) * vein * (0.75 + 0.35 * sin(TIME * 0.8 + UV.x * 0.1));
	}
	ALBEDO = c;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
