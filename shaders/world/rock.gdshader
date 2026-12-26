shader_type spatial;
// The mountain under the castle: dark slate in long folds, veins of fire at its foot, smooth flags on the floors.
// UV = metres along the cliff and height, or the place on a flat floor. COLOR = tint of this floor of the castle.
#include "res://shaders/world/soft.gdshaderinc"
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 cc;
varying float hi;
varying float up;

float h1(vec2 q) { return fract(sin(dot(q, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	cc = COLOR.rgb;
	hi = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	up = NORMAL.y;
}

void fragment() {
	vec3 c;
	vec3 e = vec3(0.0);
	float n = texture(noise, UV * 0.011).r;
	if (up > 0.85) {
		vec2 q = UV / vec2(2.2, 1.5);
		q.x += 0.5 * mod(floor(q.y), 2.0) + (texture(noise, UV * 0.05).r - 0.5) * 0.35;
		vec2 g = 0.5 - abs(fract(q) - 0.5);
		float fade = clamp(1.4 - fwidth(q.y) * 3.0, 0.0, 1.0);
		float gap = (1.0 - smoothstep(0.012, 0.05, min(g.x * 1.4, g.y))) * fade;
		c = mix(vec3(0.095, 0.080, 0.130), cc * 0.22, 0.38) * mix(1.0, 0.82 + 0.34 * h1(floor(q)), fade) * (0.80 + 0.45 * n);
		float moss = smoothstep(0.55, 0.66, texture(noise, UV * 0.028 + 0.4).r);
		c = mix(c, cc * vec3(0.13, 0.10, 0.15), moss * 0.6);
		c *= 1.0 - 0.45 * gap;
		e = cc * gap * smoothstep(0.52, 0.64, texture(noise, UV * 0.021 + 0.7).r) * 0.85; // light in the joints
	} else {
		float a = texture(noise, UV * vec2(0.020, 0.0045)).r, b = texture(noise, UV * vec2(0.075, 0.020)).r;
		float fold = smoothstep(0.32, 0.68, a * 0.6 + b * 0.4);
		c = mix(vec3(0.030, 0.024, 0.052), mix(vec3(0.130, 0.100, 0.180), cc * 0.24, 0.40), fold);
		c *= 0.86 + 0.28 * texture(noise, UV * 0.09).r;
		float vein = (1.0 - smoothstep(0.0, 0.020, abs(b - 0.5))) * smoothstep(0.48, 0.62, texture(noise, UV * 0.013 + 0.2).r);
		e = mix(vec3(1.5, 0.36, 0.06), cc * 1.4, smoothstep(10.0, 60.0, hi)) * vein * (0.70 + 0.30 * sin(TIME * 0.8 + UV.x * 0.1));
		e += vec3(1.0, 0.24, 0.05) * exp(-max(hi + 5.0, 0.0) * 0.10) * 0.30;
	}
	ALBEDO = c;
	EMISSION = e;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
