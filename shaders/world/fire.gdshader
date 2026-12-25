shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
// One card that always stands upright and turns to the camera: flames, or a column of smoke.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
instance uniform float smoke = 0.0;
varying float seed;

void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 p = c + side * VERTEX.x * length(MODEL_MATRIX[0].xyz) + vec3(0.0, VERTEX.y * length(MODEL_MATRIX[1].xyz), 0.0);
	seed = fract(c.x * 0.137 + c.z * 0.311);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	float up = 1.0 - UV.y;
	float x = abs(UV.x - 0.5) * 2.0;
	if (smoke > 0.5) {
		float n = texture(noise, vec2(UV.x * 0.35 + seed, UV.y * 0.5 + TIME * 0.045)).r * 0.6 + texture(noise, vec2(UV.x * 0.9 - seed, UV.y * 1.2 + TIME * 0.08)).r * 0.4;
		float w = mix(0.22, 0.95, sqrt(up));
		ALPHA = smoothstep(0.36, 0.66, n) * smoothstep(w, w * 0.2, x) * smoothstep(0.0, 0.12, up) * smoothstep(1.0, 0.45, up) * 0.75;
		ALBEDO = mix(vec3(0.30, 0.11, 0.03), vec3(0.055, 0.05, 0.055), smoothstep(0.0, 0.3, up));
	} else {
		float n = texture(noise, vec2(UV.x * 0.5 + seed, UV.y * 0.55 + TIME * 0.55)).r * 0.6 + texture(noise, vec2(UV.x * 1.1 + seed, UV.y * 1.0 + TIME * 0.9)).r * 0.4;
		float f = n * 1.25 + (1.0 - x) * 0.62 - up * 1.05 - 0.36;
		ALPHA = smoothstep(0.0, 0.14, f) * smoothstep(1.0, 0.7, x);
		ALBEDO = mix(vec3(1.3, 0.16, 0.02), vec3(2.4, 1.5, 0.45), smoothstep(0.08, 0.5, f));
	}
}
