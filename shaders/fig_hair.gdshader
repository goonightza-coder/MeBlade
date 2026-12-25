shader_type spatial;
render_mode cull_disabled;
// hair and fur cards. Vertex colour: r light, g row of the table, b tint
//NEAR
#include "res://shaders/fig.gdshaderinc"
uniform sampler2DArray t : filter_linear_mipmap; uniform sampler2D pal : filter_nearest, repeat_disable;
varying flat vec4 root; varying flat vec3 tip;
void vertex() { int r = int(COLOR.g * 255.0 + 0.5); root = texelFetch(pal, ivec2(0, r), 0); tip = texelFetch(pal, ivec2(1, r), 0).rgb; }
void fragment() {
	THIN
	vec4 q = texture(t, vec3(UV, root.a));
	ALPHA = clamp(q.a * COLOR.a * 1.5, 0.0, 1.0); ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALBEDO = mix(root.rgb, tip, q.r * 0.75 + 0.35 * UV.y - 0.1) * mix(0.30, 1.0, COLOR.r) * COLOR.b;
	ROUGHNESS = 0.55 - 0.2 * q.r; SPECULAR = 0.35;
	BACKLIGHT = root.rgb * 0.6 + 0.02;
	NORMAL = okn(NORMAL, VIEW);
}
