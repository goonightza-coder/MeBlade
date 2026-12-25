shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// the light of a strengthened weapon: rim, and light that runs along the blade
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
instance uniform vec4 c1 : source_color = vec4(0.0);
instance uniform float k = 0.0;
varying vec3 q;
void vertex() { q = VERTEX; VERTEX += NORMAL * 0.0035; }
void fragment() {
	float f = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float n = texture(noise, vec2(q.x * 1.3 + q.z * 1.3, q.y * 0.9 - TIME * 0.55)).r;
	float run = smoothstep(0.86, 1.0, sin(q.y * 4.2 - TIME * 3.4) * 0.5 + 0.5);
	ALBEDO = c1.rgb * k * (f * f * 1.25 + smoothstep(0.45, 0.85, n) * 0.55 + run * 0.75);
}
