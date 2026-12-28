shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
// what is drawn over the eyes. Vertex colour: b 0 lid, 0.25 spark, 0.5 lashes, 1 brow
uniform sampler2D t : source_color, filter_linear_mipmap; uniform vec3 brow = vec3(0.1); uniform float dye = 0.0;
uniform float near_fade = 0.0;
void vertex() { VERTEX += NORMAL * (0.0002 + 0.0003 * COLOR.b); }
void fragment() {
	vec4 q = texture(t, UV); float b = step(0.75, COLOR.b); float spark = step(0.12, COLOR.b) * step(COLOR.b, 0.37);
	ALBEDO = mix(q.rgb, brow, b * dye); EMISSION = q.rgb * spark * 0.7;
	ALPHA = clamp(q.a, 0.0, 1.0) * (1.0 - near_fade);
}
