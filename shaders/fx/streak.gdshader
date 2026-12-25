shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/fx/fx.gdshaderinc"
// a long tapered line of light along -z, 1 long, turned to the eye. p.x = 1: keeps still and burns, 0: shoots through; p.y wide
varying float u_;
void vertex() {
	vec3 a = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; vec3 b = (MODELVIEW_MATRIX * vec4(0.0, 0.0, -1.0, 1.0)).xyz; vec3 c = mix(a, b, UV.x);
	vec3 s = normalize(cross(b - a, c)); u_ = UV.x; POSITION = PROJECTION_MATRIX * vec4(c + s * (UV.y - 0.5) * p.y, 1.0);
}
void fragment() {
	float x = abs(UV.y - 0.5) * 2.0; float n = texture(noise, vec2(u_ * 1.2 - t * 1.6 + seed, UV.y * 0.6)).r;
	float h = mix(ez(t * 3.0) * 1.15, 1.0, p.x); float len = step(u_, h) * mix(exp(-(h - u_) * mix(1.2, 5.0, t)), u_ * u_, p.x);
	float w = mix(1.0, 0.15, u_ * (1.0 - p.x)) ; float g = smoothstep(w, 0.0, x + (n - 0.4) * 0.5 * (0.3 + t));
	float m = g * len * smoothstep(1.0, 0.5, t); float core = smoothstep(0.30 * w, 0.05, x) * len;
	LAY(hot(m * 0.75 + core * 0.6 * (1.0 - t), c1.rgb, c2.rgb), m)
}
