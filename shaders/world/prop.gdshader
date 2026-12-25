shader_type spatial;
// Cars, lamps and trees. COLOR.a = 1 glows. UV.x = 1 takes the paint of the single copy (INSTANCE_CUSTOM).
#include "res://shaders/world/toon.gdshaderinc"
uniform float shine = 1.0; // how strongly lamps glow
varying vec4 cc;

void vertex() {
	cc = COLOR;
	if (UV.x > 0.5) {
		cc.rgb *= INSTANCE_CUSTOM.rgb;
	}
}

void fragment() {
	ALBEDO = cc.a > 0.9 ? vec3(0.0) : cc.rgb;
	EMISSION = cc.a > 0.9 ? cc.rgb * 3.0 * shine : vec3(0.0);
	ROUGHNESS = 0.7;
	SPECULAR = 0.4;
}
