shader_type spatial;
render_mode cull_back;
// Cut plates of a nano machine. Vertex colour: r light that gets in, a row of the table (0 lacquer, 1 jewel lacquer, 2 gold, 3 silver, 4 dark metal, 5 the suit below, 6 to 8 light);
// the tangent is the smooth direction for the drawn line
#include "res://shaders/people/people.gdshaderinc"
#include "res://shaders/people/nano.gdshaderinc"
uniform sampler2D pal : filter_nearest, repeat_disable;
instance uniform vec3 hit : instance_index(2) = vec3(0.0);
varying flat vec4 base; varying flat vec3 glow; varying flat vec3 dark; varying flat float metal; varying vec3 rest;
void vertex() {
	rest = VERTEX;
	COME
	int r = int(COLOR.a * 255.0 + 0.5);
	base = texelFetch(pal, ivec2(r, 0), 0); glow = texelFetch(pal, ivec2(7, 0), 0).rgb;
	vec3 sh = r == 0 ? texelFetch(pal, ivec2(9, 0), 0).rgb : (r == 2 ? texelFetch(pal, ivec2(10, 0), 0).rgb : base.rgb * vec3(0.42, 0.40, 0.58));
	dark = sh / max(base.rgb, vec3(0.02)); metal = r == 2 ? 1.0 : (r == 3 || r == 4 ? 0.6 : (r == 5 ? 0.1 : 0.30));
}
void light() {
	float dt = dot(NORMAL, LIGHT) * 0.5 + 0.5; float at = LIGHT_IS_DIRECTIONAL ? smoothstep(0.30, 0.62, ATTENUATION) : ATTENUATION;
	float lit = 0.55 * smoothstep(0.42, 0.50, dt) + 0.45 * smoothstep(0.66, 0.80, dt);
	DIFFUSE_LIGHT += mix(dark * 0.62, vec3(1.0), lit * at) * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
	if (LIGHT_IS_DIRECTIONAL) SPECULAR_LIGHT += back(NORMAL, VIEW, LIGHT, at) * (ALBEDO * 1.8 + 0.24) * LIGHT_COLOR / PI;
	float nh = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
	SPECULAR_LIGHT += (smoothstep(0.90, 0.96, nh) * 0.8 + smoothstep(0.72, 0.80, nh) * 0.16) * at * LIGHT_COLOR * (ALBEDO + 0.06) * 1.5 * metal;
}
void fragment() {
	THIN
	if (dust(rest, here)) discard;
	vec3 n = ok3(NORMAL, VIEW); vec3 c = base.rgb; float lamp = base.a;
	vec3 up = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	float sky = smoothstep(-0.05, 0.05, up.y) * 0.5 + smoothstep(0.42, 0.55, up.y) * 0.5; // a hard horizon in the plates
	c *= mix(1.0 - 0.30 * metal, 1.0 + 0.35 * metal, sky); c *= mix(vec3(0.50, 0.50, 0.66), vec3(1.0), COLOR.r);
	c += mix(vec3(0.004, 0.005, 0.010), vec3(0.018, 0.024, 0.044), sky) * (1.0 - smoothstep(0.0, 0.5, dot(c, vec3(0.33)))); // dark plates still mirror the sky
	float m = max(c.r, max(c.g, c.b)); if (m > 0.46) c *= (0.46 + (m - 0.46) * 0.35) / m;
	ALBEDO = lamp > 0.05 ? base.rgb * 0.3 : c; METALLIC = 0.0; ROUGHNESS = 0.6; SPECULAR = 0.2;
	float arrive = here < 0.999 ? 1.0 - here * 0.8 : 0.0;
	EMISSION = base.rgb * lamp * 1.25 + (lamp > 0.05 ? vec3(0.0) : (c * 1.1 + 0.06) * rimc * rim(n, VIEW, 0.52, 0.66) * 1.2) + hit + glow * arrive * 1.6;
}
