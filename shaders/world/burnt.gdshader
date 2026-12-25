shader_type spatial;
render_mode shadows_disabled, depth_draw_never, blend_mix;
// Soot and glowing cracks on the ground or a wall.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float n = texture(noise, UV * 0.7).r, m = texture(noise, UV * 1.9 + 0.4).r;
	ALPHA = smoothstep(1.0, 0.25, r + (n - 0.5) * 0.9) * 0.9;
	ALBEDO = vec3(0.012, 0.010, 0.010);
	EMISSION = vec3(1.0, 0.22, 0.03) * (1.0 - smoothstep(0.0, 0.03, abs(m - 0.5))) * smoothstep(0.62, 0.1, r) * 1.3;
	ROUGHNESS = 1.0;
}
