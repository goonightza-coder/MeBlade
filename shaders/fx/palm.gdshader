shader_type spatial;
render_mode unshaded, blend_mix, cull_back, shadows_disabled, fog_disabled;
#include "res://shaders/fx/fx.gdshaderinc"
// a hand of light: solid, so that the fingers stand in front of each other. Three steps of light, a white-hot edge, and it burns away from the wrist. p.x = strength
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec3 n = normalize(NORMAL);
	float f = 1.0 - abs(dot(n, normalize(VIEW)));
	float l = dot(n, normalize(vec3(-0.35, 0.85, 0.45)));
	float grain = texture(noise, at.xy * 0.55 + vec2(seed, at.z * 0.3)).r;
	float gone = smoothstep(0.35, 1.0, t) * 1.25 + (at.z * 0.35 - 0.10) * smoothstep(0.1, 0.6, t);
	if (grain * 0.8 + 0.12 < gone) discard;
	vec3 c = mix(c2.rgb * 1.1, c1.rgb, 0.25 + 0.30 * step(-0.15, l) + 0.35 * step(0.45, l));
	c = mix(c, vec3(1.0, 0.98, 0.92), step(0.62, f) * 0.75);
	c += c1.rgb * smoothstep(0.10, 0.0, grain * 0.8 + 0.12 - gone); // the rim of what burns
	ALBEDO = c * p.x;
}
