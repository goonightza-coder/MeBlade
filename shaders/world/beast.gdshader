shader_type spatial;
// Beasts of the snow that wander by themselves. COLOR.a = 1 glows.
// UV.y = metres below the hip on a leg, UV.x = its place in the step. INSTANCE_CUSTOM: r = walking, g = own time, b = waddles, rest = pace.
#include "res://shaders/world/soft.gdshaderinc"
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float wind = 0.0; // UV2.x = how far a lock of fur hangs free
uniform float breath = 0.012;
uniform float veins = 1.0; // light in the cracks of dark ice
uniform float frost = 0.0; // snow on the back
varying vec4 cc;
varying vec3 wn;
varying vec3 mp;

void vertex() {
	cc = COLOR;
	mp = VERTEX;
	float t = TIME * 5.0 * INSTANCE_CUSTOM.a + INSTANCE_CUSTOM.g * 40.0;
	float w = UV.y * INSTANCE_CUSTOM.r;
	VERTEX.z += sin(t + UV.x * 6.2832) * 0.36 * w;
	VERTEX.y += max(0.0, cos(t + UV.x * 6.2832)) * 0.16 * w;
	float s = sin(t) * 0.13 * INSTANCE_CUSTOM.b * INSTANCE_CUSTOM.r;
	VERTEX.xy = mat2(vec2(cos(s), sin(s)), vec2(-sin(s), cos(s))) * VERTEX.xy;
	VERTEX.y += abs(sin(t)) * 0.03 * INSTANCE_CUSTOM.r + sin(TIME * 1.4 + INSTANCE_CUSTOM.g * 40.0) * breath * step(0.6, VERTEX.y);
	VERTEX.xz += vec2(sin(TIME * 1.1 + VERTEX.z * 1.7 + VERTEX.y), cos(TIME * 0.8 + VERTEX.x * 1.9)) * UV2.x * wind;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 v = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec3 n = normalize(wn);
	float f = pow(1.0 - clamp(dot(v, n), 0.0, 1.0), 2.5);
	vec3 paint = mix(cc.rgb, vec3(0.62, 0.72, 0.84), frost * smoothstep(0.45, 0.85, n.y) * step(1.0, mp.y));
	ALBEDO = cc.a > 0.9 ? vec3(0.0) : paint * mix(0.80, 1.08, n.y * 0.5 + 0.5);
	float a = texture(noise, mp.zy * 0.16 + mp.x * 0.05).r, b = texture(noise, mp.zy * 0.31 + 0.4).r;
	float crack = (1.0 - smoothstep(0.0, 0.035, abs(a - b))) * smoothstep(0.75, 0.45, max(cc.r, cc.g)); // light in the cracks of dark ice
	EMISSION = cc.a > 0.9 ? cc.rgb * 1.6 : cc.rgb * (0.10 + 0.30 * smoothstep(0.4, 0.62, a)) + vec3(0.30, 0.75, 1.0) * (f * 0.22 + crack * 0.45 * veins);
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
