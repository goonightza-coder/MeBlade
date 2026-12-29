shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
// The dark where something stands on the ground. INSTANCE_CUSTOM: r = how dark, g = 0 round, 1 a car.
varying flat vec2 k;
void vertex() { k = INSTANCE_CUSTOM.rg; }
void fragment() {
	vec2 u = abs(UV * 2.0 - 1.0);
	float a = k.y > 0.5 ? smoothstep(1.0, 0.52, length(max(u - vec2(0.35, 0.55), 0.0) / vec2(0.65, 0.45))) : smoothstep(1.0, 0.1, length(u));
	ALBEDO = vec3(0.006, 0.007, 0.010);
	ALPHA = a * k.x;
}
