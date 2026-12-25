shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// A wall of magic that nobody gets through, on foot or in the air.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 hue = vec3(1.0, 0.30, 0.62);
uniform float k = 1.0; // 1 stands, 0 gone
uniform float tall = 60.0;
uniform float base = 0.0; // height of the ground it stands on
varying vec3 q;

void vertex() {
	q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 u = vec2(q.x + q.z, q.y);
	float n = texture(noise, u * 0.018 + vec2(TIME * 0.008, -TIME * 0.02)).r;
	float l = 1.0 - smoothstep(0.0, 0.05, abs(n - 0.5));
	float foot = exp(-max(q.y - base, 0.0) * 0.20);
	float high = 1.0 - smoothstep(0.35, 1.0, (q.y - base) / tall);
	float gone = smoothstep(0.0, 0.3, k * 1.3 - n);
	ALBEDO = hue * (0.05 + 0.30 * l + 0.55 * foot) * high * gone + vec3(1.0, 0.8, 0.9) * smoothstep(0.12, 0.0, abs(k * 1.3 - n - 0.05)) * step(k, 0.98) * high;
}
