shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// floor mark of a blade's range: rim, wedge in front, and a fill that reaches the rim when the blow lands
uniform vec4 col : source_color = vec4(1.0);
uniform float a = 0.0; uniform float fill = 0.0; uniform float arc = 1.15;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0; float r = length(p) * 1.04;
	float an = abs(atan(p.x, -p.y));
	float w = smoothstep(arc + 0.03, arc - 0.03, an);
	float rim = exp(-pow((r - 0.965) / 0.018, 2.0)) * (0.25 + 0.95 * w);
	float edge = exp(-pow((an - arc) * r / 0.018, 2.0)) * step(r, 0.965) * smoothstep(0.1, 0.4, r);
	float body = w * step(r, 0.965) * (0.10 + 0.32 * step(r, fill * 0.965) * smoothstep(0.0, 1.0, r));
	ALBEDO = col.rgb; ALPHA = clamp((rim + edge * 0.7 + body) * a, 0.0, 1.0);
}
