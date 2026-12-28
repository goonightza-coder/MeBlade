shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Crystal full of light. Vertex colour: rgb its own colour from the dark root to the bright tip, a light that gets in
#include "res://shaders/people/people.gdshaderinc"
#include "res://shaders/people/nano.gdshaderinc"
instance uniform vec3 hit : instance_index(2) = vec3(0.0);
varying vec3 col; varying vec3 rest;
void vertex() { rest = VERTEX; COME col = COLOR.rgb; }
void light() { DIFFUSE_LIGHT += (0.35 + 0.65 * smoothstep(0.40, 0.60, dot(NORMAL, LIGHT) * 0.5 + 0.5)) * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION); }
void fragment() {
	THIN
	if (dust(rest, here)) discard;
	vec3 n = ok3(NORMAL, VIEW); vec3 w = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	float facet = 0.5 + 0.5 * sin(dot(w, vec3(5.1, 7.3, 3.7))); // every face mirrors another part of the light inside
	float edge = 1.0 - abs(dot(n, VIEW));
	ALBEDO = col * 0.35;
	EMISSION = col * (0.34 + 0.62 * facet * facet) + mix(col, vec3(1.0), 0.45) * smoothstep(0.62, 0.95, edge) * 0.5 + vec3(0.9) * smoothstep(0.97, 1.0, facet) * 0.35 * (0.3 + col) + hit + (here < 0.999 ? col * 1.5 * (1.0 - here) : vec3(0.0));
}
