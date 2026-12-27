shader_type spatial;
// The light round a flying blade and the tail behind it: one strip that turns about the blade to face the eye. UV.y 0 at the point, 1 at the end of the tail.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;
uniform vec3 c1 : source_color = vec3(1.0);
uniform vec3 c2 : source_color = vec3(0.2, 0.5, 1.0);
uniform float power = 1.0;
uniform float blade = 0.5; // how much of the strip lies beside the blade
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(0.0, VERTEX.y, 0.0, 1.0)).xyz;
	vec3 up = MODEL_MATRIX[1].xyz;
	vec3 side = cross(up, CAMERA_POSITION_WORLD - p);
	p += side / max(length(side), 0.0001) * VERTEX.x * length(up);
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float y = UV.y;
	float body = smoothstep(0.0, 0.10, y) * (1.0 - smoothstep(blade, 1.0, y) );
	float w = mix(1.0, 0.45, smoothstep(blade, 1.0, y));
	float soft = exp(-x * x * 7.0 / (w * w)) - 0.0009;
	float core = exp(-x * x * 90.0 / (w * w)) * smoothstep(blade * 0.8, blade * 1.1, y);
	ALBEDO = (c2 * soft * 0.75 + c1 * core * 0.9) * body * power;
}
