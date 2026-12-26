shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// A bank of mist that lies on the snow and drifts. It opens before whoever comes near, so it never fills the screen.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 hue = vec3(0.42, 0.68, 0.82);
uniform float thick = 0.5;
varying float near;
varying vec2 seat;

void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	vec3 d = c - CAMERA_POSITION_WORLD;
	near = smoothstep(16.0, 46.0, length(d.xz));
	vec3 r = normalize(vec3(-d.z, 0.0, d.x) + vec3(0.0001, 0.0, 0.0));
	vec2 s = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	seat = c.xz * 0.013;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(c + r * VERTEX.x * s.x + vec3(0.0, VERTEX.y * s.y, 0.0), 1.0);
}

void fragment() {
	vec2 u = UV - 0.5;
	float n = texture(noise, vec2(UV.x * 0.55 + TIME * 0.006, UV.y * 0.22) + seat).r * 0.65 + texture(noise, vec2(UV.x * 1.4 - TIME * 0.009, UV.y * 0.5) + seat * 1.7).r * 0.35;
	float top = smoothstep(0.02, 0.55 + 0.5 * (n - 0.5), UV.y);
	float a = smoothstep(0.30, 0.66, n + 0.10) * top * smoothstep(0.5, 0.18, abs(u.x)) * smoothstep(1.0, 0.80, UV.y);
	ALBEDO = hue * (0.85 + 0.35 * n);
	ALPHA = a * near * thick;
}
