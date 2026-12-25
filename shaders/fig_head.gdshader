shader_type spatial;
// painted faces, one layer each (vertex colour g)
//NEAR
#include "res://shaders/fig.gdshaderinc"
uniform sampler2DArray a : source_color, filter_linear_mipmap; uniform sampler2DArray n : filter_linear_mipmap; uniform sampler2DArray d : repeat_enable, filter_linear_mipmap;
instance uniform vec3 face : instance_index(6) = vec3(1.0); // darker or lighter than painted
varying flat float lay;
void vertex() { lay = floor(COLOR.g * 255.0 + 0.5); }
void fragment() {
	THIN
	vec3 gn = okn(NORMAL, VIEW);
	vec3 t = texture(n, vec3(UV, lay)).rgb; vec4 q = texture(d, vec3(UV * vec2(9.0, 17.0), 6.0));
	float ao = COLOR.r;
	ALBEDO = texture(a, vec3(UV, lay)).rgb * face * mix(vec3(0.42, 0.22, 0.18), vec3(1.0), smoothstep(0.0, 0.85, ao));
	ROUGHNESS = clamp(t.b * (0.8 + 0.4 * q.a), 0.2, 1.0); SPECULAR = 0.42;
	NORMAL = bend((t.rg * 2.0 - 1.0) + (q.rg * 2.0 - 1.0) * 0.30, 0.9, okn(TANGENT, vec3(1.0, 0.0, 0.0)), okn(BINORMAL, vec3(0.0, 1.0, 0.0)), gn);
	AO = mix(0.4, 1.0, ao); AO_LIGHT_AFFECT = 0.35;
	BACKLIGHT = vec3(0.16, 0.035, 0.018);
	RIM = 0.10; RIM_TINT = 0.7;
}
