shader_type spatial;
render_mode cull_back;
#include "res://shaders/fx/fx.gdshaderinc"
// crystals or rock teeth that shoot out of the floor. custom.x = when; p.x = glow, p.y = 1: rock with fire in it
varying float y; varying float g;
void vertex() { float d = INSTANCE_CUSTOM.x; g = ez((t - d) * 9.0) * smoothstep(1.0, 0.86, t) * smoothstep(3.4, 4.8, distance((MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz, CAMERA_POSITION_WORLD)); y = VERTEX.y; VERTEX.y = VERTEX.y * g * (1.0 + 0.12 * sin(clamp((t - d) * 9.0, 0.0, 1.0) * 3.14)) - (1.0 - g) * 0.05; VERTEX.xz *= 0.35 + 0.65 * g; }
void fragment() {
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.0); float n = texture(noise, UV * vec2(1.0, 0.6) + seed).r;
	vec3 ice = mix(c2.rgb, c1.rgb, clamp(0.15 + 0.55 * y + (n - 0.5) * 0.9, 0.0, 1.0)); vec3 rock = vec3(0.075, 0.055, 0.05) * (0.6 + n);
	ALBEDO = mix(ice, rock, p.y); METALLIC = 0.0; ROUGHNESS = mix(0.10, 0.85, p.y); SPECULAR = 0.8;
	EMISSION = mix(c1.rgb * (f * 1.1 + 0.18 * n) + c2.rgb * 0.22, hot(smoothstep(0.55, 0.75, n + (0.55 - y) * 0.5), c1.rgb, c2.rgb) * smoothstep(0.50, 0.62, n + (0.55 - y) * 0.5) * (1.0 - t), p.y) * p.x;
}
