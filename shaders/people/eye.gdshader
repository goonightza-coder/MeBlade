shader_type spatial;
render_mode specular_disabled, shadows_disabled;
// Eyes and mouth with their own painting. Vertex colour: r height over the middle of the eye, b 0 white, 0.5 iris, 1 inside of the mouth
#include "res://shaders/people/people.gdshaderinc"
uniform sampler2D t : source_color, filter_linear_mipmap; uniform vec3 col = vec3(0.3, 0.2, 0.1); uniform float dye = 0.0; uniform float mid = 0.2;
instance uniform vec3 hit : instance_index(2) = vec3(0.0);
void light() { DIFFUSE_LIGHT += (0.62 + 0.38 * clamp(dot(NORMAL, LIGHT) + 0.4, 0.0, 1.0)) * LIGHT_COLOR / PI * ATTENUATION; }
void fragment() {
	THIN
	vec4 q = texture(t, UV); if (q.a < 0.5) discard;
	bool iris = COLOR.b > 0.25 && COLOR.b < 0.75;
	vec3 c = q.rgb;
	if (iris) { c = mix(c, col * dot(c, vec3(0.30, 0.50, 0.20)) / mid, dye); EMISSION = c * 0.22; }
	else if (COLOR.b < 0.25) c *= vec3(0.86, 0.87, 0.92);
	ALBEDO = c * 0.72; EMISSION += hit;
}
