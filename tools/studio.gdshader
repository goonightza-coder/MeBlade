shader_type sky;
float box(vec3 d, vec3 c, vec2 s, float soft) { vec3 z = normalize(c); vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), z)); vec3 y = cross(z, x); float k = dot(d, z); if (k <= 0.0) return 0.0; vec2 p = abs(vec2(dot(d, x), dot(d, y)) / k) - s; return smoothstep(soft, 0.0, max(p.x, p.y)); }
void sky() {
	vec3 d = EYEDIR;
	vec3 c = mix(vec3(0.030, 0.028, 0.040), vec3(0.16, 0.17, 0.22), smoothstep(-0.6, 0.9, d.y));
	c += vec3(5.2, 4.8, 4.2) * box(d, vec3(-0.75, 0.75, 0.75), vec2(0.42, 0.55), 0.10);
	c += vec3(2.6, 3.0, 3.9) * box(d, vec3(1.0, 0.25, 0.45), vec2(0.16, 0.80), 0.08);
	c += vec3(3.0, 2.3, 1.6) * box(d, vec3(-1.0, 0.0, -0.55), vec2(0.14, 0.9), 0.08);
	c += vec3(2.2, 2.4, 3.0) * box(d, vec3(0.7, 0.4, -1.0), vec2(0.30, 0.5), 0.12);
	c += vec3(1.2, 1.1, 1.0) * box(d, vec3(0.0, -0.8, 0.8), vec2(0.7, 0.12), 0.15);
	COLOR = c;
}
