shader_type spatial;
render_mode cull_disabled; // no alpha to coverage: it leaves holes in the see-through picture of the servant page
#include "res://shaders/people/fur.gdshaderinc"
uniform sampler2D locks : filter_linear_mipmap_anisotropic, repeat_disable;
varying float lit_;
void vertex() {
	float w = COLOR.a * 2.0; float t = TIME * 2.1 + VERTEX.z * 2.6 + VERTEX.x * 3.0;
	VERTEX += vec3(sin(t * 0.8 + 1.0) * 0.6, sin(t) * 0.5, cos(t * 0.6) * 0.25) * w * w * 0.022;
	lit_ = UV2.x;
}
void fragment() {
	THIN
	vec4 k = texture(locks, UV); vec3 c = COLOR.rgb * COLOR.rgb; vec3 n = ok3(NORMAL, VIEW); if (!FRONT_FACING) n = -n;
	if (dot(n, VIEW) < 0.0) n = normalize(n + VIEW * 0.8);
	ALPHA = k.a; ALPHA_SCISSOR_THRESHOLD = 0.36;
	NORMAL = n; ALBEDO = c * mix(0.45, 1.35, k.r); ROUGHNESS = 0.9; SPECULAR = 0.1; float e = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	EMISSION = (ALBEDO + 0.02) * rimc * smoothstep(0.4, 1.0, e) * smoothstep(-0.3, 0.6, n.y + n.x * 0.5) * 0.8 + fire * lit_ * lit_ * mix(0.20, 0.9, k.r) * shine + hit;
}
