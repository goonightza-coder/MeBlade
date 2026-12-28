shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// A cloud of dust that turns to the eye. INSTANCE_CUSTOM: r = age 0..1, g = which cloud. What is thin is not drawn at all.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 lit = vec3(0.74, 0.68, 0.58);
varying flat vec2 k;
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
	k = INSTANCE_CUSTOM.rg;
}
void fragment() {
	vec2 u = UV * 2.0 - 1.0;
	float n = texture(noise, UV * 0.55 + k.y * 7.0).r * 0.6 + texture(noise, UV * 1.7 + k.y * 3.0 + vec2(0.0, k.x * 0.2)).r * 0.4;
	float a = smoothstep(0.95, 0.15, length(u) + (0.5 - n) * 1.5) * smoothstep(0.0, 0.10, k.x) * (1.0 - smoothstep(0.35, 1.0, k.x));
	if (a < 0.02) discard;
	ALBEDO = lit * mix(0.42, 1.05, clamp(n * 1.2 - u.y * 0.30, 0.0, 1.0));
	ALPHA = a * 0.66;
}
