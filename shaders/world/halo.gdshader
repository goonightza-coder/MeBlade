shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, depth_draw_never, fog_disabled;
// A soft ball of light that always faces the camera.
uniform float shine = 1.0;
uniform vec3 hue = vec3(1.0);
uniform sampler2D glow : source_color, filter_linear_mipmap;

void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 p = c + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * s;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	vec4 t = texture(glow, UV);
	ALBEDO = COLOR.rgb * hue * t.rgb * t.a * COLOR.a * shine;
}
