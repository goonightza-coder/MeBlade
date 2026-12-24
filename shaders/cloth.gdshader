shader_type spatial;
render_mode cull_disabled;
uniform float w0 = 0.3; uniform float w1 = 0.6; uniform float len = 1.0; uniform float amp = 0.07; uniform float ragged = 0.0;
uniform vec4 col : source_color; uniform vec4 trim : source_color;
uniform sampler2D weave : hint_normal, repeat_enable;
uniform float gust = 1.0;
varying vec2 q;
vec3 pos(vec2 u) {
	float w = mix(w0, w1, u.y);
	float s = u.x - 0.5;
	float k = smoothstep(0.0, 0.7, u.y);
	float z = sin(s * 17.0 + u.y * 2.0) * 0.16 * w * k * 0.35;
	z += amp * k * (sin(TIME * 2.3 - u.y * 5.0 + s * 3.0) + 0.5 * sin(TIME * 4.1 - u.y * 9.0 - s * 5.0)) * gust;
	z -= abs(s) * w * 0.35 * (1.0 - 0.5 * u.y);
	return vec3(s * w + amp * 0.5 * k * sin(TIME * 1.7 - u.y * 4.0), -u.y * len, z);
}
void vertex() {
	q = UV;
	vec3 a = pos(UV), dx = pos(UV + vec2(0.02, 0.0)) - a, dy = pos(UV + vec2(0.0, 0.02)) - a;
	VERTEX = a;
	NORMAL = normalize(cross(dy, dx)); TANGENT = normalize(dx); BINORMAL = normalize(-dy);
}
float h(float x) { return fract(sin(x * 91.7) * 4375.5); }
void fragment() {
	float x = q.x * 26.0, i = floor(x);
	float n = mix(h(i), h(i + 1.0), smoothstep(0.0, 1.0, fract(x)));
	if (q.y > 1.0 - ragged * n * n) discard;
	float e = min(q.x, 1.0 - q.x);
	float b = max(step(e, 0.035) * step(0.012, e), step(0.93, q.y) * step(q.y, 0.955) * step(ragged, 0.3));
	ALBEDO = mix(col.rgb * (0.75 + 0.25 * h(floor(q.y * 160.0))), trim.rgb, b);
	METALLIC = b * 0.6; ROUGHNESS = mix(0.92, 0.45, b);
	NORMAL_MAP = texture(weave, q * vec2(9.0, 18.0) * w1 * 1.6).rgb; NORMAL_MAP_DEPTH = 0.6;
	BACKLIGHT = col.rgb * 0.35;
}
