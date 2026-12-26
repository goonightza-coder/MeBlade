// Clear, gentle daylight: a wide soft border between light and shade, warm where the two meet.
// A wash of paint, hardly seen.
float brush(float n) {
	return 0.95 + 0.10 * n;
}

// Edges: a little lighter where hands have worn them, a thin soft line outside. d = metres to the rim.
vec3 ink(vec3 c, float d, float n) {
	float w = fwidth(d);
	float near = 1.0 - smoothstep(0.05, 0.16, w);
	c *= 1.0 + 0.16 * (1.0 - smoothstep(0.03, 0.12 + w, d)) * near;
	return c * mix(1.0, 0.72 + 0.28 * smoothstep(0.0, 0.02 + w, d), near);
}

uniform vec3 dusk = vec3(1.0, 0.76, 0.70); // the colour where light turns into shade

void light() {
	float nl = dot(NORMAL, LIGHT);
	float a = LIGHT_IS_DIRECTIONAL ? smoothstep(0.08, 0.85, ATTENUATION) : ATTENUATION;
	float k = smoothstep(-0.12, 0.62, nl) * a;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * k * mix(dusk, vec3(1.0), smoothstep(0.0, 0.65, k));
	vec3 h = normalize(LIGHT + VIEW);
	float g = 1.0 - ROUGHNESS;
	SPECULAR_LIGHT += LIGHT_COLOR / PI * k * smoothstep(0.30, 0.75, pow(max(dot(NORMAL, h), 0.0), mix(8.0, 220.0, g * g))) * g * g * 0.8;
}
