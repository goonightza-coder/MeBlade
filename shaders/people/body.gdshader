shader_type spatial;
render_mode cull_disabled;
// cloth, leather and metal in flat tones. Vertex colour: r light that gets in, g worn edge, b tint, a row of the table
#include "res://shaders/people/people.gdshaderinc"
#include "res://shaders/people/flow.gdshaderinc"
uniform sampler2D pal : filter_nearest, repeat_disable;
instance uniform vec3 tone : instance_index(1) = vec3(0.54, 0.29, 0.20); // skin of whoever wears it
instance uniform vec3 hit : instance_index(2) = vec3(0.0); // light over everything for a moment
instance uniform vec4 cut : instance_index(5) = vec4(0.0); // whoever comes out of a break is only there on this side of it: which way, how far
varying float out_;
varying flat vec4 base; varying flat vec4 edge; varying flat vec4 glow; varying flat vec3 deep; varying flat float lining;
void vertex() {
	lining = flow(VERTEX, NORMAL, UV2);
	out_ = dot(cut.xyz, (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz) - cut.w;
	int r = int(COLOR.a * 255.0 + 0.5);
	base = texelFetch(pal, ivec2(0, r), 0); edge = texelFetch(pal, ivec2(1, r), 0); glow = texelFetch(pal, ivec2(2, r), 0); deep = texelFetch(pal, ivec2(3, r), 0).rgb;
	if (base.a < -0.5) base = vec4(tone, 0.0);
}
void light() {
	float dt = dot(NORMAL, LIGHT) * 0.5 + 0.5; float at = LIGHT_IS_DIRECTIONAL ? smoothstep(0.30, 0.62, ATTENUATION) : ATTENUATION;
	float lit = (0.62 * smoothstep(0.46, 0.50, dt) + 0.38 * smoothstep(0.74, 0.78, dt));
	DIFFUSE_LIGHT += mix(vec3(0.10, 0.09, 0.14), vec3(1.0), lit * at) * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
	if (LIGHT_IS_DIRECTIONAL) SPECULAR_LIGHT += back(NORMAL, VIEW, LIGHT, at) * (ALBEDO * 1.8 + 0.20) * LIGHT_COLOR / PI;
	float nh = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
	SPECULAR_LIGHT += (smoothstep(0.955, 0.965, nh) * 0.9 + smoothstep(0.86, 0.88, nh) * 0.22) * METALLIC * at * LIGHT_COLOR * (ALBEDO * 0.9 + 0.05) * 0.6;
}
void fragment() {
	if (out_ < 0.0) discard;
	THIN
	if (lining > 0.75) discard;
	vec3 n = ok3(NORMAL, VIEW);
	vec3 c = base.rgb * COLOR.b; c = mix(c, deep, clamp(1.0 - COLOR.r, 0.0, 1.0) * 0.45); c = mix(c, edge.rgb, smoothstep(0.42, 0.56, COLOR.g) * edge.a);
	if (!FRONT_FACING) c *= lining > 0.25 ? 0.62 : 0.35;
	c += vec3(0.020, 0.022, 0.040) * (1.0 - smoothstep(0.0, 0.10, dot(c, vec3(0.33)))); // black cloth is never a hole: its folds stay readable
	c = calm(c);
	ALBEDO = c; METALLIC = max(base.a, 0.0) * 0.55; ROUGHNESS = 0.7; SPECULAR = 0.2;
	EMISSION = (c * 1.2 + 0.07) * rimc * rim(n, VIEW, 0.52, 0.66) * 1.3 + glow.rgb * glow.a * 1.4 + hit + vec3(2.6, 0.34, 0.16) * dot(cut.xyz, cut.xyz) * (1.0 - smoothstep(0.02, 0.22, out_));
}
