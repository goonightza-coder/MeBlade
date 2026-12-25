shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/fx/fx.gdshaderinc"
// the floor breaks open and glows, then cools. p.x = how fast it opens
uniform sampler2D crack : filter_linear_mipmap;
void fragment() {
	vec2 q = (UV - 0.5) * 2.0; float r = length(q);
	float cs = cos(seed * 6.28); float sn = sin(seed * 6.28); vec3 k = texture(crack, mat2(vec2(cs, sn), vec2(-sn, cs)) * q * 0.5 + 0.5).rgb;
	float open = smoothstep(0.0, 0.16, ez(t * 5.0 * p.x) * 1.12 - r); float gone = smoothstep(1.0, 0.72, t);
	float heat = exp(-t * 2.4) * 1.15 + 0.10 * (1.0 - t); float fl = 0.8 + 0.4 * texture(noise, q * 0.4 + vec2(0.0, t * 1.4)).r;
	float line = smoothstep(0.70, 1.0, k.r) * open; float halo = k.r * k.r * open * smoothstep(1.0, 0.75, r);
	float soot = k.b * open * 0.72;
	vec3 c = mix(vec3(0.025, 0.018, 0.02), hot(clamp(line * heat * fl * 1.05, 0.0, 1.05), c1.rgb, c2.rgb), clamp(line * heat * 3.0, 0.0, 1.0));
	c += c1.rgb * halo * heat * 0.45 * fl;
	LAY(c, max(max(soot, line * 0.95), halo * heat * 0.4) * gone)
}
