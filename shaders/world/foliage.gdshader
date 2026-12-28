shader_type spatial;
render_mode cull_disabled, skip_vertex_transform;
// Crowns made of cards that turn to the eye. The light falls on them as on one soft cloud.
// VERTEX = middle of a card, UV2 = its corner in metres, COLOR.rgb = leaf, COLOR.a = how much the wind moves it.
#include "res://shaders/world/soft.gdshaderinc"
uniform sampler2D leaves : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec3 bloom = vec3(1.0, 0.62, 0.74);
uniform float shine = 0.06;
#ifdef REAL // sprays of small leaves: deep shade between them, and far crowns keep their body
const float real = 1.0;
#else
const float real = 0.0;
#endif
varying vec3 cc;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = length(MODEL_MATRIX[1].xyz);
	float gust = textureLod(noise, w.xz * 0.010 + vec2(TIME * 0.03, TIME * 0.018), 0.0).r - 0.5;
	w += vec3(0.9, 0.12, 0.5) * (gust * 0.55 + 0.05 * sin(TIME * 1.9 + w.x + w.y * 1.3)) * COLOR.a * s;
	float r = 0.10 * sin(TIME * 1.3 + w.x * 2.0 + w.z) * COLOR.a;
	vec2 q = mat2(vec2(cos(r), sin(r)), vec2(-sin(r), cos(r))) * UV2 * s;
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz + vec3(q, 0.0);
	NORMAL = normalize((VIEW_MATRIX * vec4((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz, 0.0)).xyz);
	cc = COLOR.rgb * (0.92 + 0.16 * fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9, 78.2))) * 437.5));
}

void fragment() {
	vec4 t = texture(leaves, UV, -0.6);
	float far = smoothstep(0.004, 0.030, fwidth(UV.x)) * real;
	if (t.a < mix(0.42, 0.20, far)) discard;
	float v = sqrt(t.r);
	vec3 c = mix(cc * (0.42 + 0.95 * v), bloom * (0.48 + 0.62 * v), smoothstep(0.4, 0.6, sqrt(t.g)));
	if (real > 0.5) {
		float lum = mix(v, 0.62, far * 0.6);
		c = mix(cc * (0.16 + 1.55 * lum), bloom * (0.22 + 0.86 * lum), smoothstep(0.4, 0.6, sqrt(t.g)));
	}
	ALBEDO = c;
	EMISSION = c * shine;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
