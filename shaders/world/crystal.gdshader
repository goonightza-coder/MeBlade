shader_type spatial;
// Crystals full of magic, and clear ice. UV.y = height in the stone, INSTANCE_CUSTOM.rgb = its light, .a = how much it shines.
varying vec4 hue;
varying float y;

void vertex() {
	hue = INSTANCE_CUSTOM;
	y = UV.y;
	hue.a *= 0.82 + 0.18 * sin(TIME * 1.3 + MODEL_MATRIX[3].x * 0.7 + MODEL_MATRIX[3].z);
}

void fragment() {
	float f = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	float facet = fract(sin(dot(floor(NORMAL * 7.0 + 0.5), vec3(12.9, 78.2, 37.7))) * 4375.5);
	vec3 deep = hue.rgb * hue.rgb * 0.20 + vec3(0.01, 0.01, 0.03);
	float edge = smoothstep(0.35, 1.0, f);
	ALBEDO = deep;
	EMISSION = hue.rgb * hue.rgb * hue.a * (0.18 + 0.75 * step(0.62, facet) * (1.0 - 0.6 * y) + 1.5 * pow(1.0 - y, 2.2)) + mix(hue.rgb, vec3(1.0), 0.25) * edge * (0.30 + 0.45 * hue.a);
	ROUGHNESS = 0.12;
	SPECULAR = 0.8;
}
