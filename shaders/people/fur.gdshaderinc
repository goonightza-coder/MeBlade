// Fur of the servants: soft light that wraps round, a cold edge, no hard steps
#include "res://shaders/people/people.gdshaderinc"
instance uniform vec3 hit : instance_index(2) = vec3(0.0);
uniform vec3 fire = vec3(0.18, 0.62, 1.0); // what shines at the tips
uniform float shine = 1.0;
void light() {
	float d = dot(NORMAL, LIGHT); float at = LIGHT_IS_DIRECTIONAL ? smoothstep(0.15, 0.85, ATTENUATION) : ATTENUATION;
	float lit = smoothstep(-0.35, 0.95, d) * (LIGHT_IS_DIRECTIONAL ? at : 1.0);
	float back = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 3.0) * pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0); // light that comes through the outline
	vec3 c = LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
	DIFFUSE_LIGHT += (mix(vec3(0.15, 0.16, 0.25), vec3(1.0), lit) + back * at * 1.6) * c;
	float s = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 14.0);
	SPECULAR_LIGHT += s * lit * c * (ALBEDO * 0.35 + 0.015);
}
