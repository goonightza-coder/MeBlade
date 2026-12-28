shader_type spatial;
#include "res://shaders/people/people.gdshaderinc"
// The painted face. tone against ref lets the player choose another skin; the neck (vertex colour red 0) is plain skin.
uniform sampler2D a : source_color, filter_linear_mipmap;
uniform vec3 ref; uniform vec3 tone; uniform float bright = 0.60;
instance uniform vec3 hit : instance_index(2) = vec3(0.0);
varying float plain;
void vertex() { plain = COLOR.a * (1.0 - COLOR.r); }
void light() { // two flat tones with a warm seam between them
	float dt = dot(NORMAL, LIGHT) * 0.5 + 0.5; float at = LIGHT_IS_DIRECTIONAL ? smoothstep(0.30, 0.62, ATTENUATION) : 1.0;
	float lit = smoothstep(0.40, 0.47, dt) * at; float seam = lit * (1.0 - lit) * 4.0;
	DIFFUSE_LIGHT += (mix(vec3(0.40, 0.25, 0.32), vec3(1.0), lit) + vec3(0.16, 0.03, 0.01) * seam) * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
}
void fragment() {
	THIN
	vec3 n = ok3(NORMAL, VIEW); vec3 c = tone * mix(texture(a, UV).rgb / ref, vec3(1.0), plain) * bright * vec3(1.0, 0.95, 0.91);
	ALBEDO = c; ROUGHNESS = 0.8; SPECULAR = 0.1; EMISSION = c * rimc * rim(n, VIEW, 0.62, 0.72) * 0.4 + hit;
}
