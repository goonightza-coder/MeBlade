shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/fx/fx.gdshaderinc"
// thrown sparks drawn along their flight. p = distance, length, fall, width
varying float ti;
void vertex() {
	float rd = INSTANCE_CUSTOM.w; ti = clamp((t - rd * 0.10) / 0.9, 0.0, 1.0); vec3 v = INSTANCE_CUSTOM.xyz * (0.5 + rd);
	vec3 o = v * p.x * (1.0 - exp(-3.0 * ti)) - vec3(0.0, p.z * ti * ti, 0.0); vec3 d = v * p.x * 3.0 * exp(-3.0 * ti) - vec3(0.0, 2.0 * p.z * ti, 0.0);
	vec3 A = (MODELVIEW_MATRIX * vec4(o, 1.0)).xyz; vec3 D = mat3(MODELVIEW_MATRIX) * d; vec3 n = normalize(D + vec3(0.0001)); vec3 s = normalize(cross(n, normalize(A)));
	POSITION = PROJECTION_MATRIX * vec4(A + n * (UV.x - 1.0) * p.y * clamp(length(D) * 0.25, 0.15, 1.6) + s * (UV.y - 0.5) * p.w * (1.0 - ti), 1.0);
}
void fragment() { float x = abs(UV.y - 0.5) * 2.0; float m = smoothstep(1.0, 0.2, x) * UV.x * smoothstep(1.0, 0.6, ti); LAY(hot(m * 1.15 - ti * 0.4, c1.rgb, c2.rgb), m) }
