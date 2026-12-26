shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// The surface of the sea as one sees it from the bottom.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec2 q;

void vertex() {
	q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float a = texture(noise, q * 0.0075 + vec2(TIME * 0.006, TIME * 0.004)).r, b = texture(noise, q * 0.0105 - vec2(TIME * 0.005, -TIME * 0.007)).r;
	float s = 1.0 - smoothstep(0.0, 0.075, abs(a - b));
	float d = length(q - CAMERA_POSITION_WORLD.xz);
	ALBEDO = (vec3(0.25, 0.75, 0.85) * s * 0.75 + vec3(0.05, 0.30, 0.38) * smoothstep(120.0, 0.0, d)) * smoothstep(260.0, 40.0, d);
}
