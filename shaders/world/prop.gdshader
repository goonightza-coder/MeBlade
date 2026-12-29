shader_type spatial;
// Cars, lamps and trees. COLOR.a = 1 glows. UV.x = 1 takes the paint of the single copy (INSTANCE_CUSTOM).
#include "res://shaders/world/soft.gdshaderinc"
uniform float shine = 1.0; // how strongly lamps glow
varying vec4 cc;
varying float gloss; // UV.y = 1: lacquer and glass

void vertex() {
	cc = COLOR;
#ifdef REAL
	gloss = UV.y;
#else
	gloss = 0.0;
#endif
	if (UV.x > 0.5) {
		cc.rgb *= INSTANCE_CUSTOM.rgb;
	}
}

void fragment() {
	ALBEDO = cc.a > 0.9 ? vec3(0.0) : cc.rgb;
	EMISSION = cc.a > 0.9 ? cc.rgb * 3.0 * shine : vec3(0.0);
	ROUGHNESS = mix(0.7, 0.13, gloss);
	SPECULAR = mix(0.4, 0.75, gloss);
	METALLIC = gloss * 0.12;
}
