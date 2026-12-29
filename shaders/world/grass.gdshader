shader_type spatial;
#ifdef REAL
render_mode cull_disabled;
#else
render_mode cull_disabled, shadows_disabled;
#endif
// Grass that walks along with the hero. UV.y = height in the blade, UV.x = 1 on the petals of a flower.
// INSTANCE_CUSTOM: r = shade of this tuft, g = colour of its flower, b = has a flower.
#include "res://shaders/world/soft.gdshaderinc"
uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec3 root = vec3(0.06, 0.12, 0.03);
uniform vec3 tip = vec3(0.30, 0.46, 0.12);
uniform vec3 dry = vec3(0.52, 0.52, 0.18);
uniform vec3 bloom_a = vec3(1.0, 0.92, 0.85);
uniform vec3 bloom_b = vec3(1.0, 0.45, 0.62);
uniform vec3 who = vec3(0.0);
uniform float reach = 25.0;
uniform float shine = 0.0; // flowers that glow
varying vec3 cc;
varying float petal;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float d = distance(o.xz, who.xz);
	float k = smoothstep(reach, reach * 0.72, d) * smoothstep(0.7, 2.2, distance(o, CAMERA_POSITION_WORLD));
	petal = UV.x;
	if (petal > 0.5) k *= step(0.5, INSTANCE_CUSTOM.b);
	VERTEX *= k;
	float gust = textureLod(noise, o.xz * 0.012 + vec2(TIME * 0.035, TIME * 0.02), 0.0).r;
	float s = sin(TIME * 2.1 + o.x * 0.9 + o.z * 0.7) * 0.05 + (gust - 0.5) * 0.75;
	float bend = UV.y * UV.y;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w.x += s * bend * 0.8;
	w.z += s * bend * 0.45;
	vec2 away = w.xz - who.xz; // makes room for the feet
	float near = smoothstep(1.1, 0.2, length(away)) * step(abs(w.y - who.y), 1.4) * bend;
	w.xz += normalize(away + 0.001) * near * 0.55;
	w.y -= near * 0.35;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	NORMAL = normalize(vec3(0.15, 1.0, 0.1));
	vec3 g = mix(root, mix(tip, dry, INSTANCE_CUSTOM.r * 0.55), pow(UV.y, 1.2)) * (0.86 + 0.5 * smoothstep(0.45, 0.75, gust) * UV.y);
	cc = petal > 0.5 ? mix(bloom_a, bloom_b, step(0.5, INSTANCE_CUSTOM.g)) : g;
}

void fragment() {
	ALBEDO = cc;
	EMISSION = cc * (petal > 0.5 ? 0.12 + shine : 0.05);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.15, 1.0, 0.1, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
