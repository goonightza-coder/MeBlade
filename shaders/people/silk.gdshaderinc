// Painted silk: the clothes of the schools and the flying arms. c: the picture, e: r gold thread and metal, g light of its own.
// Vertex colour: r light that gets into the folds, g row of the lining (0 none), b tint.
uniform sampler2D c : source_color, filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2D e : filter_linear_mipmap, repeat_disable;
uniform vec4 lin[8]; uniform float power = 1.0;
instance uniform vec3 hit : instance_index(2) = vec3(0.0);
varying flat int row;
void light() {
	float dt = dot(NORMAL, LIGHT) * 0.5 + 0.5; float at = LIGHT_IS_DIRECTIONAL ? smoothstep(0.30, 0.62, ATTENUATION) : ATTENUATION;
	float lit = 0.58 * smoothstep(0.44, 0.51, dt) + 0.42 * smoothstep(0.66, 0.80, dt);
	DIFFUSE_LIGHT += mix(vec3(0.13, 0.12, 0.19), vec3(1.0), lit * at) * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
	float nh = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
	SPECULAR_LIGHT += ((smoothstep(0.945, 0.965, nh) * 0.9 + smoothstep(0.80, 0.90, nh) * 0.34) * METALLIC * (ALBEDO + 0.06) + smoothstep(0.90, 0.985, nh) * 0.022 * (1.0 - METALLIC)) * at * LIGHT_COLOR * 0.8;
	if (LIGHT_IS_DIRECTIONAL) SPECULAR_LIGHT += back(NORMAL, VIEW, LIGHT, at) * (ALBEDO * 1.8 + 0.14) * LIGHT_COLOR / PI;
}
void silk(vec2 uv, vec3 nn, vec3 v, bool front, vec4 col, out vec3 a, out float m, out vec3 em, out vec3 n) {
	n = ok3(nn, v); a = texture(c, uv).rgb; vec2 q = texture(e, uv).rg; m = q.r;
	if (!front && row > 0) { a = lin[row].rgb * 0.50; m = 0.0; q.g = 0.0; }
	vec3 raw = a; float f = clamp(col.r, 0.0, 1.0); a *= mix(vec3(0.42, 0.40, 0.52), vec3(1.0), f) * col.b;
	a += vec3(0.011, 0.011, 0.020) * (1.0 - smoothstep(0.0, 0.10, dot(a, vec3(0.33)))); a = calm(a);
	float up = 0.5 + 0.5 * n.y; a = mix(a, a * (0.72 + 0.75 * smoothstep(0.35, 0.95, up)), m); // gold mirrors a bright sky and dark ground
	em = (a * 1.2 + 0.05) * rimc * rim(n, v, 0.52, 0.68) * 1.15 + raw * q.g * 1.9 * power;
}
