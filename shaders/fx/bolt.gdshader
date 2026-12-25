shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/fx/fx.gdshaderinc"
// lightning from the origin to p.xyz, p.w wide; the strip turns to the eye and jumps to a new shape again and again
varying float k;
void vertex() {
	float u = UV.x; float j = floor(TIME * 22.0) * 0.37 + seed; vec3 A = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; vec3 B = (MODELVIEW_MATRIX * vec4(p.xyz, 1.0)).xyz; float L = length(B - A);
	vec3 d = (B - A) / max(L, 0.001); vec3 c = mix(A, B, u); vec3 sd = normalize(cross(d, normalize(c))); vec3 s2 = cross(d, sd);
	float env = sin(u * 3.1416); float i = floor(u * 24.0 + 0.5);
	float ox = (hs(i + j) - 0.5) * 0.10 + (hs(floor(i / 4.0) + j * 3.0) - 0.5) * 0.22; float oy = (hs(i * 1.7 + j) - 0.5) * 0.10;
	c += (sd * ox + s2 * oy) * L * env; k = u;
	POSITION = PROJECTION_MATRIX * vec4(c + sd * (UV.y - 0.5) * p.w * mix(1.0, 0.45, u), 1.0);
}
void fragment() {
	float x = abs(UV.y - 0.5) * 2.0; float core = smoothstep(0.26, 0.10, x); float g = exp(-x * 3.4) * smoothstep(1.0, 0.8, x);
	float on = step(k, t * 9.0) * (0.55 + 0.45 * step(0.35, hs(floor(TIME * 26.0) + seed))) * smoothstep(1.0, 0.55, t);
	LAY(mix(mix(c2.rgb, c1.rgb, g) * 1.2, vec3(1.9), core), max(core, g * 0.75) * on)
}
