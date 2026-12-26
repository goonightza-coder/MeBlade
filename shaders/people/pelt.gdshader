shader_type spatial;
#include "res://shaders/people/fur.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;
uniform float gloss = 0.0; // scales, sleek hide, stone: 0 dull fur .. 1
uniform float burn = 0.0; // how strongly the light shines that is kept in the alpha of the skin
void fragment() {
	THIN
	vec3 n = ok3(NORMAL, VIEW); vec4 k = texture(skin, UV); vec3 c = k.rgb; float e = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	float hot = burn > 0.0 ? k.a : 0.0;
	ALBEDO = c * mix(1.0, 1.25, e * e); ROUGHNESS = 0.9; SPECULAR = 0.1;
	// a sky that is not there: light from above slides over the smooth places
	vec3 r = reflect(-VIEW, n); vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; float s = dot(r, up);
	EMISSION = (c + 0.03) * rimc * smoothstep(0.35, 1.0, e) * smoothstep(-0.3, 0.6, n.y + n.x * 0.5) * 0.9 + hit
		+ gloss * (c * 1.4 + 0.085) * rimc * (smoothstep(0.35, 0.95, s) * 0.55 + smoothstep(0.80, 0.97, s) * 0.8) * (0.35 + 0.65 * e)
		+ c * hot * burn * (0.85 + 0.15 * sin(TIME * 2.3 + UV.x * 40.0));
}
