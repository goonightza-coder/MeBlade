shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
// lids, lashes and brows. Vertex colour: r height over the middle of the eye, b which of the three
uniform sampler2D t : filter_linear_mipmap; uniform vec3 brow = vec3(0.1);
uniform float near_fade = 0.0;
varying float hy;
void vertex() { hy = (COLOR.r - 0.5) * 0.1; VERTEX += NORMAL * (0.0002 + 0.0002 * COLOR.b); }
void fragment() {
	vec4 q = texture(t, UV); float b = step(0.75, COLOR.b);
	ALBEDO = mix(vec3(0.018, 0.009, 0.008), brow, b) * (0.75 + 0.5 * dot(q.rgb, vec3(0.333)));
	ALPHA = clamp(q.a, 0.0, 1.0) * mix(mix(0.30, 1.0, smoothstep(-0.012, -0.002, hy)), 0.85, b) * (1.0 - near_fade);
}
