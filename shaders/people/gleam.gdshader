shader_type spatial;
render_mode cull_disabled;
// eyes, horns, teeth, gold: colour of the corners, light where UV2 says so. UV: rough, metal
#include "res://shaders/people/fur.gdshaderinc"
void fragment() {
	THIN
	vec3 c = COLOR.rgb * COLOR.rgb; vec3 n = NORMAL; float e = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0); float glow = UV2.x;
	vec3 r = reflect(-VIEW, n); vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; float s = dot(r, up); float g = 1.0 - UV.x;
	float sky = smoothstep(-0.10, 0.25, s) * 0.45 + smoothstep(0.45, 0.80, s) * 0.8 + e * 0.35;
	ALBEDO = c * mix(1.0, 0.65, UV.y); ROUGHNESS = 0.3; SPECULAR = 0.5;
	EMISSION = c * glow * 1.35 * shine + c * sky * UV.y * 0.9 + (c * 0.6 + 0.05) * rimc * g * smoothstep(0.55, 0.95, s) * (1.0 - UV.y) * 0.8 + hit;
}
