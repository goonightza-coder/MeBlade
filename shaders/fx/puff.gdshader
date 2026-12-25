shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/fx/fx.gdshaderinc"
// fire, smoke and dust: many small clouds. custom = way it flies and a dice roll; p = distance, size, lift, 1: smoke only
varying float ti; varying float rd; varying float wy;
void vertex() {
	rd = INSTANCE_CUSTOM.w; ti = clamp((t - rd * 0.22) / 0.78, 0.0, 1.0); vec3 v = INSTANCE_CUSTOM.xyz;
	vec3 o = v * p.x * (1.0 - exp(-3.2 * ti)) + vec3(0.0, p.z * ti * ti, 0.0); vec3 w = (MODEL_MATRIX * vec4(o, 1.0)).xyz;
	float s = p.y * (0.35 + 0.9 * sqrt(ti)) * (0.65 + 0.7 * hs(rd * 7.0)) * step(0.001, ti); float a = rd * 6.28 + ti * (rd - 0.5) * 2.5; vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * s;
	vec4 e = VIEW_MATRIX * vec4(w, 1.0) + vec4(q, 0.0, 0.0); wy = (INV_VIEW_MATRIX * e).y; POSITION = PROJECTION_MATRIX * e;
}
void fragment() {
	vec2 q = (UV - 0.5) * 2.0; float r = length(q); float n = texture(noise, UV * 0.45 + rd * 7.0 + vec2(0.0, ti * 0.25)).r; float n2 = texture(noise, UV * 1.1 + rd * 3.0).r;
	float b = (1.0 - r) * 1.25 + (n - 0.5) * 1.5 + (n2 - 0.5) * 0.5 - ti * ti * 0.9; float m = smoothstep(0.12, 0.55, b) * smoothstep(1.0, 0.8, r);
	float heat = clamp(0.86 - ti * 1.45 + (b - 0.55) * 0.60 + (n2 - 0.5) * 1.1, 0.0, 0.98); vec3 smoke = c2.rgb * (0.45 + 0.75 * n + 0.35 * (0.5 - UV.y));
	vec3 c = mix(mix(smoke, hot(heat, c1.rgb, c1.rgb * vec3(0.80, 0.24, 0.20)) * (0.62 + 0.70 * n), smoothstep(0.05, 0.5, heat)), smoke, p.w);
	LAY(c, m * mix(0.95, 0.70, p.w) * smoothstep(1.0, 0.55, ti) * smoothstep(0.02, 0.45, wy))
}
