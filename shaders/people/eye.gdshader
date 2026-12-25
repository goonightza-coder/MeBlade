shader_type spatial;
render_mode specular_disabled, shadows_disabled;
// vertex colour: r height over the middle of the eye, g distance from the nose, b 0 white, 0.5 iris, 1 inside of the mouth
#include "res://shaders/people/people.gdshaderinc"
uniform vec3 col = vec3(0.3, 0.2, 0.1); uniform sampler2D t : filter_linear_mipmap;
instance uniform vec3 hit : instance_index(2) = vec3(0.0);
void vertex() { if (COLOR.b > 0.25 && COLOR.b < 0.75) VERTEX += NORMAL * 0.0006; }
void light() { DIFFUSE_LIGHT += (0.50 + 0.50 * clamp(dot(NORMAL, LIGHT) + 0.4, 0.0, 1.0)) * LIGHT_COLOR / PI * ATTENUATION; }
void fragment() {
	THIN
	float y = (COLOR.r - 0.5) * 0.1; float x = COLOR.g * 0.1; float lid = smoothstep(-0.05, 0.60, (0.0135 - y) / 0.030);
	if (COLOR.b < 0.25) ALBEDO = mix(vec3(0.30, 0.22, 0.23), vec3(0.62, 0.61, 0.66), lid) * mix(vec3(0.82, 0.66, 0.64), vec3(1.0), smoothstep(1.05, 0.55, abs(x - 0.0442) / 0.026));
	else if (COLOR.b > 0.75) ALBEDO = vec3(0.10, 0.02, 0.02);
	else {
		vec2 u = vec2((UV.x - 0.25 - 0.5 * step(0.5, UV.x)) / 0.1145, (UV.y - 0.5) / 0.258); vec4 q = texture(t, u * 0.5 + vec2(0.5));
		vec3 c = mix(col * 0.30, col * 1.55 + vec3(0.03), q.r) * smoothstep(0.0, 0.12, q.r); c = mix(c, col * 0.05, q.g * 0.85);
		ALBEDO = c * mix(0.30, 1.0, lid);
		float g = 1.0 - smoothstep(0.12, 0.17, length((u - vec2(-0.30, -0.36)) * vec2(1.0, 0.82))) + 0.45 * (1.0 - smoothstep(0.06, 0.11, length(u - vec2(0.34, 0.40))));
		EMISSION = c * 0.30 * lid + vec3(0.95, 0.97, 1.0) * g * 0.8;
	}
	EMISSION += hit;
}
