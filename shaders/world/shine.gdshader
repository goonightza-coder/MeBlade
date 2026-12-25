shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, depth_draw_never;
// Light that lies on a wet floor under a lamp.
uniform sampler2D glow : source_color, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec2 q;

void vertex() {
	q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec4 t = texture(glow, UV);
	float n = texture(noise, q * 0.11).r;
	ALBEDO = COLOR.rgb * t.rgb * t.a * COLOR.a * (0.35 + 0.9 * smoothstep(0.40, 0.52, n));
}
