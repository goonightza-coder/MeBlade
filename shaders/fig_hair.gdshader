shader_type spatial;
render_mode cull_disabled;
// hair and fur cards. Vertex colour: r light, g row of the table, b tint
//NEAR
#include "res://shaders/fig.gdshaderinc"
uniform sampler2DArray t : filter_linear_mipmap; uniform sampler2D pal : filter_nearest, repeat_disable;
instance uniform vec3 hc0 : instance_index(3) = vec3(0.01); instance uniform vec3 hc1 : instance_index(4) = vec3(0.06);
instance uniform float crop : instance_index(7) = 0.0; varying float low; // long hair is tucked in where a big collar stands
varying flat vec4 root; varying flat vec3 tip;
void vertex() { low = VERTEX.y; int r = int(COLOR.g * 255.0 + 0.5); root = texelFetch(pal, ivec2(0, r), 0); tip = texelFetch(pal, ivec2(1, r), 0).rgb; if (root.a > 1.5) { root = vec4(hc0, 0.0); tip = hc1; } }
void fragment() {
	THIN
	if (crop > 0.5 && low < 1.455 + 0.02 * sin(UV.x * 40.0 + COLOR.b * 60.0)) discard;
	vec4 q = texture(t, vec3(UV, root.a));
	ALPHA = clamp(q.a * COLOR.a * 1.5, 0.0, 1.0); ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALBEDO = mix(root.rgb, tip, q.r * 0.75 + 0.35 * UV.y - 0.1) * mix(0.30, 1.0, COLOR.r) * COLOR.b;
	ROUGHNESS = 0.55 - 0.2 * q.r; SPECULAR = 0.35;
	BACKLIGHT = root.rgb * 0.6 + 0.02;
	NORMAL = okn(NORMAL, VIEW);
}
