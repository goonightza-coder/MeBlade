shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
#include "res://shaders/people/people.gdshaderinc"
#include "res://shaders/people/flow.gdshaderinc"
uniform vec3 hc0; uniform vec3 hc1; uniform sampler2D strands : repeat_enable, filter_linear_mipmap;
instance uniform vec3 hit : instance_index(2) = vec3(0.0);
instance uniform float tuck : instance_index(3) = 0.0; // short hair stays inside a standing collar
varying vec3 along; varying float fine;
void vertex() { flow(VERTEX, NORMAL, UV2); }
void fragment() {
	if (tuck > 0.5 && COLOR.a < 0.5) discard;
	THIN
	float f = texture(strands, vec2(UV.x * 1.1 + COLOR.g * 3.7, UV.y * 0.06 + COLOR.g)).r; fine = f;
	vec3 k = mix(hc0, hc1, clamp(0.16 + 0.42 * f + 0.34 * COLOR.r, 0.0, 1.0)) * mix(0.80, 1.12, COLOR.g) * mix(0.86, 1.06, f);
	k = mix(k, hc0 * 0.8, COLOR.b * 0.8); if (!FRONT_FACING) k *= 0.45;
	vec3 n = ok3(NORMAL, VIEW); along = ok3(BINORMAL, vec3(0.0, 1.0, 0.0));
	k = calm(k); ALBEDO = k; ROUGHNESS = 0.8; SPECULAR = 0.0; NORMAL = n; EMISSION = (k + 0.05) * rimc * rim(n, VIEW, 0.60, 0.72) * 0.8 + hit;
}
void light() {
	vec3 t = normalize(along + NORMAL * (fine - 0.5) * 0.10); float dt = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float at = LIGHT_IS_DIRECTIONAL ? smoothstep(0.30, 0.62, ATTENUATION) : 1.0;
	float lit = smoothstep(0.42, 0.47, dt + (fine - 0.5) * 0.14) * at;
	vec3 c = LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
	DIFFUSE_LIGHT += mix(vec3(0.24, 0.20, 0.31), vec3(1.0), lit) * c;
	if (LIGHT_IS_DIRECTIONAL) SPECULAR_LIGHT += back(NORMAL, VIEW, LIGHT, at) * (ALBEDO * 1.3 + 0.08) * c;
	float h = dot(t, normalize(LIGHT + VIEW)); float s = sqrt(max(1.0 - h * h, 0.0));
	SPECULAR_LIGHT += smoothstep(0.962, 0.975, s + (fine - 0.5) * 0.030) * lit * (ALBEDO * 0.55 + 0.03) * c * 1.3;
}
