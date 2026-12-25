shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// A beam of daylight that falls through leaves or water.
uniform vec3 hue = vec3(0.7, 0.85, 0.5);
varying float seed;

void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	seed = fract(c.x * 0.173 + c.z * 0.119);
	vec3 axis = normalize(MODEL_MATRIX[1].xyz);
	vec3 side = normalize(cross(axis, CAMERA_POSITION_WORLD - c));
	vec3 p = c + side * VERTEX.x * length(MODEL_MATRIX[0].xyz) * (1.0 + (0.5 - UV.y) * -0.5) + MODEL_MATRIX[1].xyz * VERTEX.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float ray = 0.6 + 0.4 * sin(UV.x * 23.0 + seed * 40.0 + TIME * 0.25) * sin(UV.x * 9.0 - TIME * 0.17);
	ALBEDO = hue * smoothstep(1.0, 0.0, x) * ray * smoothstep(1.0, 0.55, UV.y) * smoothstep(0.0, 0.25, UV.y) * (0.75 + 0.25 * sin(TIME * 0.4 + seed * 30.0));
}
