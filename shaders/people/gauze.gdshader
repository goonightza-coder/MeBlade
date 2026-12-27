shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// the same silk, so thin that one sees through it
#include "res://shaders/people/people.gdshaderinc"
#include "res://shaders/people/flow.gdshaderinc"
#include "res://shaders/people/silk.gdshaderinc"
void vertex() { flow(VERTEX, NORMAL, UV2); row = 0; }
void fragment() {
	THIN
	vec3 a; float m; vec3 em; vec3 n; silk(UV, NORMAL, VIEW, true, COLOR, a, m, em, n);
	float f = 1.0 - abs(dot(n, normalize(VIEW)));
	ALBEDO = a * 1.15; METALLIC = m * 0.55; ROUGHNESS = 0.7; SPECULAR = 0.2; EMISSION = em + a * 0.10 + hit; ALPHA = clamp(0.40 + 0.45 * f * f + m * 0.5, 0.0, 0.92);
}
