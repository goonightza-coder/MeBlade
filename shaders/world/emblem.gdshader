shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, depth_draw_never;
// The mark of the hunters: a sword through a ring.
uniform vec3 col = vec3(0.45, 1.25, 1.9);

float box(vec2 p, vec2 c, vec2 h) {
	vec2 d = abs(p - c) - h;
	float f = fwidth(p.x) + 0.004;
	return 1.0 - smoothstep(-f, f, max(d.x, d.y));
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float f = fwidth(p.x) + 0.004;
	float ring = 1.0 - smoothstep(0.045 - f, 0.045 + f, abs(length(p) - 0.62));
	float sword = max(box(p, vec2(0.0, -0.12), vec2(0.06, 0.78)), max(box(p, vec2(0.0, 0.44), vec2(0.28, 0.045)), box(p, vec2(0.0, 0.74), vec2(0.04, 0.24))));
	ALBEDO = col * ring + vec3(1.9, 2.1, 2.4) * sword;
}
