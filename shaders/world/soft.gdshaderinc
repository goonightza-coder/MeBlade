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

uniform float overcast = 0.55; // what is left of the light under a cloud

// Shadows of clouds that wander over the whole land, overcast .. 1. Three waves, no picture is read.
float clouds(vec3 w) {
	vec2 q = w.xz * 0.043 + vec2(TIME, TIME * 0.6) * 0.022;
	float s = sin(q.x + 1.7 * sin(q.y * 0.8 + 1.0)) + sin(q.y * 1.3 - 1.2 * sin(q.x * 0.9)) + 0.45 * sin(q.x * 2.9 + q.y * 2.3);
	return mix(overcast, 1.0, smoothstep(-0.95, 0.05, s));
}

#ifdef REAL // light as it falls on real things: a clear border, a gloss that follows the roughness (the home city)
uniform vec3 dusk = vec3(1.0, 0.88, 0.80); // the colour where light turns into shade

void light() {
	float nl = dot(NORMAL, LIGHT);
	float a = LIGHT_IS_DIRECTIONAL ? smoothstep(0.04, 0.90, ATTENUATION) : ATTENUATION;
	float back = 0.0;
	if (LIGHT_IS_DIRECTIONAL) {
		// where this dot lies in the world, from its depth: no varying is needed, so every shader has it for free
		float z = PROJECTION_MATRIX[3][2] / (FRAGCOORD.z + PROJECTION_MATRIX[2][2]);
		a *= clouds((INV_VIEW_MATRIX * vec4(VIEW * (-z / VIEW.z), 1.0)).xyz);
		float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		back = edge * edge * edge * smoothstep(-0.1, 0.9, dot(-VIEW, LIGHT));
	}
	float k = smoothstep(-0.05, 0.10, nl) * max(nl, 0.02) * a;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * back * a * 0.20;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * k * mix(dusk, vec3(1.0), smoothstep(0.0, 0.5, k)) * 1.12;
	vec3 h = normalize(LIGHT + VIEW);
	float r2 = max(ROUGHNESS * ROUGHNESS, 0.012);
	float nh = max(dot(NORMAL, h), 0.0), lh = max(dot(LIGHT, h), 0.0);
	float d = nh * nh * (r2 * r2 - 1.0) + 1.00001;
	SPECULAR_LIGHT += min(LIGHT_COLOR / PI * k * SPECULAR_AMOUNT * (0.16 * r2 * r2 / (d * d * max(0.1, lh * lh) * (ROUGHNESS * 4.0 + 2.0))), vec3(4.0));
}
#else
uniform vec3 dusk = vec3(1.0, 0.76, 0.70); // the colour where light turns into shade

void light() {
	float nl = dot(NORMAL, LIGHT);
	float a = LIGHT_IS_DIRECTIONAL ? smoothstep(0.08, 0.85, ATTENUATION) : ATTENUATION;
	float back = 0.0;
	if (LIGHT_IS_DIRECTIONAL) {
		// where this dot lies in the world, from its depth: no varying is needed, so every shader has it for free
		float z = PROJECTION_MATRIX[3][2] / (FRAGCOORD.z + PROJECTION_MATRIX[2][2]);
		a *= clouds((INV_VIEW_MATRIX * vec4(VIEW * (-z / VIEW.z), 1.0)).xyz);
		float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		back = edge * edge * edge * smoothstep(-0.1, 0.9, dot(-VIEW, LIGHT)); // looking towards the sun, every rim burns
	}
	float k = smoothstep(-0.12, 0.62, nl) * a;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * back * a * 0.75;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * k * mix(dusk, vec3(1.0), smoothstep(0.0, 0.65, k));
	vec3 h = normalize(LIGHT + VIEW);
	float g = 1.0 - ROUGHNESS;
	SPECULAR_LIGHT += LIGHT_COLOR / PI * k * smoothstep(0.30, 0.75, pow(max(dot(NORMAL, h), 0.0), mix(8.0, 220.0, g * g))) * g * g * 0.8;
}
#endif
