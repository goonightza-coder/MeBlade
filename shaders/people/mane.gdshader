shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// Hair with its own painting. Vertex colour: r how far down the strand, g a number of the strand, b 1 the scalp, 0.5 a jewel (never dyed), a 0 what a collar hides
#include "res://shaders/people/people.gdshaderinc"
#include "res://shaders/people/flow.gdshaderinc"
uniform sampler2D h : source_color, filter_linear_mipmap;
uniform vec3 hc0; uniform vec3 hc1; uniform float dye = 0.0; uniform float mid = 0.3; // mid: how bright the painting is on the whole
instance uniform vec3 hit : instance_index(2) = vec3(0.0);
instance uniform float tuck : instance_index(3) = 0.0; // short hair stays inside a standing collar
varying vec3 along;
void vertex() { flow(VERTEX, NORMAL, UV2); }
void fragment() {
	if (tuck > 0.5 && COLOR.a < 0.5) discard;
	THIN
	vec4 q = texture(h, UV); if (q.a < 0.5) discard;
	vec3 k = q.rgb; float l = dot(k, vec3(0.30, 0.55, 0.15)) / mid;
	float jewel = step(0.25, COLOR.b) * step(COLOR.b, 0.75);
	k = mix(k, mix(hc0, hc1, clamp(l * 0.62, 0.0, 1.0)) * (0.55 + 0.45 * l), dye * (1.0 - jewel));
	k *= mix(0.90, 1.08, COLOR.g); if (!FRONT_FACING) k *= 0.55;
	vec3 n = ok3(NORMAL, VIEW); along = ok3(BINORMAL, vec3(0.0, 1.0, 0.0));
	k = calm(k * 0.80); ALBEDO = k; ROUGHNESS = 0.8; SPECULAR = 0.0; NORMAL = n; EMISSION = (k + 0.04) * rimc * rim(n, VIEW, 0.60, 0.72) * 0.7 + hit;
}
void light() {
	float dt = dot(NORMAL, LIGHT) * 0.5 + 0.5; float at = LIGHT_IS_DIRECTIONAL ? smoothstep(0.30, 0.62, ATTENUATION) : 1.0;
	float lit = smoothstep(0.36, 0.50, dt) * at; vec3 c = LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
	DIFFUSE_LIGHT += mix(vec3(0.34, 0.29, 0.40), vec3(1.0), lit) * c;
	if (LIGHT_IS_DIRECTIONAL) SPECULAR_LIGHT += back(NORMAL, VIEW, LIGHT, at) * (ALBEDO * 1.3 + 0.08) * c;
	float s = dot(normalize(along), normalize(LIGHT + VIEW)); s = sqrt(max(1.0 - s * s, 0.0));
	SPECULAR_LIGHT += smoothstep(0.950, 0.990, s) * lit * (ALBEDO * 0.25 + 0.012) * c;
}
