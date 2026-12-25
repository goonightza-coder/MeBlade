shader_type spatial;
render_mode cull_disabled;
// metal, leather, cloth, wood: all in one. Vertex colour: r light that gets in, g worn edge, b tint, a row of the material table
//NEAR
#include "res://shaders/fig.gdshaderinc"
uniform sampler2DArray d : repeat_enable, filter_linear_mipmap;
uniform sampler2D pal : filter_nearest, repeat_disable;
instance uniform float heat : instance_index(0) = 1.0;
instance uniform vec3 tone : instance_index(1) = vec3(0.54, 0.29, 0.20); // skin of whoever wears it
instance uniform vec3 hcap : instance_index(2) = vec3(0.03, 0.02, 0.02); // the scalp under the hair
varying flat vec4 base; varying flat vec4 deep; varying flat vec4 edge; varying flat vec4 inlay; varying flat vec4 glow; varying flat vec4 k; varying flat float lay;
void vertex() {
	int r = int(COLOR.a * 255.0 + 0.5);
	base = texelFetch(pal, ivec2(0, r), 0); deep = texelFetch(pal, ivec2(1, r), 0); edge = texelFetch(pal, ivec2(2, r), 0); inlay = texelFetch(pal, ivec2(3, r), 0);
	if (base.a < -1.5) base = vec4(hcap, 0.0); else if (base.a < -0.5) { base = vec4(tone, 0.0); deep.rgb *= tone * 1.4; }
	glow = texelFetch(pal, ivec2(4, r), 0); k = texelFetch(pal, ivec2(5, r), 0); lay = texelFetch(pal, ivec2(6, r), 0).r;
}
void fragment() {
	THIN
	vec3 gn = okn(NORMAL, VIEW);
	vec4 t = texture(d, vec3(UV, lay));
	vec4 u = texture(d, vec3(UV * 0.23 + 0.37, lay));
	float ao = COLOR.r;
	float h = mix(1.0 - k.z, 1.0, t.b);
	float dirt = clamp((1.0 - ao) * 1.35 + (0.5 - u.b) * 0.55, 0.0, 1.0) * k.y;
	vec3 c = base.rgb * COLOR.b * h * (0.86 + 0.28 * u.b);
	c = mix(c, inlay.rgb, inlay.a * smoothstep(0.35, 0.6, t.b));
	float e = clamp(COLOR.g * (0.55 + 0.9 * u.a), 0.0, 1.0) * edge.a;
	c = mix(c, deep.rgb, dirt * 0.8);
	c = mix(c, edge.rgb, e);
	if (!FRONT_FACING) c *= 0.25;
	ALBEDO = c;
	METALLIC = base.a * (1.0 - dirt * 0.55);
	ROUGHNESS = clamp(deep.a * t.a * 2.0 * (0.72 + 0.56 * u.a) + dirt * 0.35 - e * 0.10, 0.09, 1.0);
	NORMAL = bend(t.rg * 2.0 - 1.0, k.x, okn(TANGENT, vec3(1.0, 0.0, 0.0)), okn(BINORMAL, vec3(0.0, 1.0, 0.0)), gn);
	AO = mix(0.25, 1.0, ao) * mix(1.0, h, 0.6); AO_LIGHT_AFFECT = 0.45;
	SPECULAR = base.a > 0.5 ? 0.5 : 0.35;
	RIM = k.w; RIM_TINT = 0.6;
	EMISSION = glow.rgb * glow.a * smoothstep(0.3, 0.6, t.b) * heat;
}
