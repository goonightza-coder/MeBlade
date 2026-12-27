shader_type spatial;
render_mode cull_back;
// cut plates of a machine. Vertex colour: r light that gets in, g what kind of face (0 four corners), a row of the table; the tangent is the smooth direction for the drawn line
#include "res://shaders/people/people.gdshaderinc"
#include "res://shaders/people/nano.gdshaderinc"
uniform sampler2D pal : filter_nearest, repeat_disable;
instance uniform vec3 hit : instance_index(2) = vec3(0.0);
instance uniform vec4 cut : instance_index(5) = vec4(0.0);
varying flat vec4 base; varying flat vec3 glow;
void vertex() {
	COME
	int r = int(COLOR.a * 255.0 + 0.5);
	base = texelFetch(pal, ivec2(r, 0), 0); glow = texelFetch(pal, ivec2(7, 0), 0).rgb;
}
void light() {
	float dt = dot(NORMAL, LIGHT) * 0.5 + 0.5; float at = LIGHT_IS_DIRECTIONAL ? smoothstep(0.30, 0.62, ATTENUATION) : ATTENUATION;
	float lit = 0.58 * smoothstep(0.44, 0.50, dt) + 0.42 * smoothstep(0.70, 0.80, dt);
	DIFFUSE_LIGHT += mix(vec3(0.12, 0.12, 0.18), vec3(1.0), lit * at) * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
	if (LIGHT_IS_DIRECTIONAL) SPECULAR_LIGHT += back(NORMAL, VIEW, LIGHT, at) * (ALBEDO * 1.8 + 0.24) * LIGHT_COLOR / PI;
	float nh = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
	SPECULAR_LIGHT += (smoothstep(0.90, 0.96, nh) * 0.8 + smoothstep(0.72, 0.80, nh) * 0.16) * at * LIGHT_COLOR * (ALBEDO * 0.9 + 0.08) * 2.6 * METALLIC;
}
void fragment() {
	THIN
	if (dust(UV, here)) discard;
	vec3 n = ok3(NORMAL, VIEW);
	vec3 c = base.rgb;
	float e = COLOR.g < 0.25 ? min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y)) : 1.0;
	float w = max(fwidth(UV.x), fwidth(UV.y));
	float rimline = (1.0 - smoothstep(0.03, 0.05 + w, e)) * (1.0 - smoothstep(0.10, 0.35, w)); // light caught by an edge, where it is near enough to be seen
	vec3 up = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	float sky = smoothstep(-0.05, 0.05, up.y) * 0.5 + smoothstep(0.42, 0.55, up.y) * 0.5; // a hard horizon in the plates
	c *= mix(0.86, 1.20, sky); c *= mix(vec3(0.62, 0.64, 0.74), vec3(1.0), COLOR.r);
	c += mix(vec3(0.004, 0.005, 0.010), vec3(0.018, 0.024, 0.044), sky) * (1.0 - smoothstep(0.0, 0.5, dot(c, vec3(0.33)))); // dark plates still mirror the sky
	c = mix(c, c * 1.7 + 0.03, rimline * COLOR.r);
	float m = max(c.r, max(c.g, c.b)); if (m > 0.44) c *= (0.44 + (m - 0.44) * 0.35) / m;
	float lamp = base.a;
	ALBEDO = lamp > 0.05 ? base.rgb * 0.3 : c; METALLIC = lamp > 0.05 ? 0.0 : 0.2; ROUGHNESS = 0.6; SPECULAR = 0.2;
	float arrive = here < 0.999 ? 1.0 - here * 0.8 : 0.0;
	EMISSION = base.rgb * lamp * 1.25 + (lamp > 0.05 ? vec3(0.0) : (c * 1.1 + 0.06) * rimc * rim(n, VIEW, 0.52, 0.66) * 1.2) + hit + glow * arrive * 1.6;
}
