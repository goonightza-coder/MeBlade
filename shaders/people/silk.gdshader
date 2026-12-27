shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/people/people.gdshaderinc"
#include "res://shaders/people/flow.gdshaderinc"
#include "res://shaders/people/silk.gdshaderinc"
void vertex() { flow(VERTEX, NORMAL, UV2); row = int(COLOR.g * 255.0 + 0.5);
	vec4 q = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); // legs step back a hand's breadth along the ray, so that a knee never pokes through the skirt
	q.xyz *= 1.0 + 0.08 * (1.0 - COLOR.a) / max(length(q.xyz), 0.3);
	POSITION = PROJECTION_MATRIX * q;
}
void fragment() {
	THIN
	vec3 a; float m; vec3 em; vec3 n; silk(UV, NORMAL, VIEW, FRONT_FACING, COLOR, a, m, em, n);
	ALBEDO = a; METALLIC = m * 0.55; ROUGHNESS = 0.7; SPECULAR = 0.2; EMISSION = em + hit;
}
