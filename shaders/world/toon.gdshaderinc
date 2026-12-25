// Light as in a drawn story: two clear tones with a crisp border, a hard little shine and a thin cold rim.
// Cheaper than the built-in lighting, so the look costs nothing on a phone.
const float ink_soft = 0.10;

// Broad strokes of a dry brush: darker and lighter patches with a clear border.
float brush(float n) {
	return 0.74 + 0.30 * smoothstep(0.44, 0.50, n) + 0.12 * smoothstep(0.60, 0.65, n);
}

// The rim of a face: a worn bright line and a thin dark one outside it. d = metres to the rim.
vec3 ink(vec3 c, float d, float n) {
	float w = fwidth(d);
	float near = 1.0 - smoothstep(0.05, 0.16, w);
	float worn = (1.0 - smoothstep(0.07 + 0.09 * n, 0.09 + 0.09 * n + w, d)) * smoothstep(0.40, 0.46, n);
	c = mix(c, c * 1.75 + vec3(0.020, 0.024, 0.034), worn * near);
	return c * mix(1.0, 0.32 + 0.68 * smoothstep(0.012, 0.03 + w, d), near);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float a = ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		a = smoothstep(0.30, 0.62, a);
	} else { // lamps fall off in two rings
		a = mix(a, smoothstep(0.02, 0.09, a) * 0.10 + smoothstep(0.16, 0.24, a) * 0.24 + a * 0.55, 0.65);
	}
	float k = smoothstep(0.02, 0.02 + ink_soft, nl) * (0.72 + 0.28 * nl);
	DIFFUSE_LIGHT += LIGHT_COLOR * a * k / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float g = 1.0 - ROUGHNESS;
	float s = pow(max(dot(NORMAL, h), 0.0), mix(8.0, 260.0, g * g));
	SPECULAR_LIGHT += LIGHT_COLOR / PI * a * smoothstep(0.35, 0.60, s) * g * g * 0.75 * step(0.0, nl);
}
