shader_type spatial;
render_mode depth_draw_never, shadows_disabled, blend_mix;
// What a fight leaves on the road. INSTANCE_CUSTOM: r = 0 cracks, 0.5 burnt, 1 a long cut; g = which one.
#define REAL
#include "res://shaders/world/soft.gdshaderinc"
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying flat vec2 k;
void vertex() { k = INSTANCE_CUSTOM.rg; }
float h1(float x) { return fract(sin(x * 91.7 + k.y * 47.0) * 43758.5); }
void fragment() {
	vec2 u = UV * 2.0 - 1.0;
	float r = length(u);
	float n = texture(noise, UV * 0.6 + k.y * 5.0).r - 0.5, f = texture(noise, UV * 2.6 + k.y * 3.0).r - 0.5;
	float a = 0.0;
	vec3 c = vec3(0.012);
	if (k.x < 0.25) {
		float w = (atan(u.x, u.y) / TAU + 0.5 + (n * 0.30 + f * 0.06) * smoothstep(0.0, 0.5, r)) * 11.0;
		float i = floor(w), d = abs(fract(w) - 0.5) * r * 0.57; // rays that wander
		float far = 0.45 + 0.55 * h1(mod(i, 11.0));
		a = (1.0 - smoothstep(0.004, 0.016, d - 0.016 * (1.0 - r / far))) * step(r, far) * 0.92;
		float ring = abs(r + n * 0.35 - 0.30 - 0.05 * h1(mod(i, 11.0)));
		a = max(a, (1.0 - smoothstep(0.004, 0.014, ring)) * step(0.35, h1(mod(i, 11.0) + 3.0)) * 0.8);
		float pit = smoothstep(0.24, 0.10, r + f * 0.22);
		a = max(a, pit * 0.75);
		c = mix(c, vec3(0.10, 0.092, 0.08) * (0.6 + 1.6 * (f + 0.5)), pit * 0.7);
	} else if (k.x < 0.75) {
		a = smoothstep(1.0, 0.2, r + n * 1.0) * 0.88;
	} else {
		float x = abs(u.x + n * 0.16) , t = 1.0 - abs(u.y);
		a = (1.0 - smoothstep(0.10 * t, 0.10 * t + 0.10, x)) * step(0.0, t) * 0.95;
		c = mix(c, vec3(0.16, 0.15, 0.135), smoothstep(0.05, 0.16, x) * 0.8);
	}
	if (a < 0.02) discard;
	ALBEDO = c;
	ALPHA = a;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
