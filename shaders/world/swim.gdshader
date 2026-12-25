shader_type spatial;
render_mode cull_disabled;
// Fish and jellyfish that move by themselves. INSTANCE_CUSTOM: r = part of the round, g = metres round, b = height swing, a = 1 for jellyfish.
#include "res://shaders/world/toon.gdshaderinc"
uniform float speed = 0.35;
varying vec4 cc;

void vertex() {
	vec4 q = INSTANCE_CUSTOM;
	cc = COLOR;
	vec3 v = VERTEX;
	float t = TIME;
	if (q.a > 0.5) {
		float beat = sin(t * 1.6 + q.r * 40.0);
		v.xz *= 1.0 + 0.16 * beat * smoothstep(-0.6, 0.4, v.y);
		v.x += sin(t * 1.3 + v.y * 1.8 + q.r * 20.0) * 0.16 * clamp(-v.y, 0.0, 3.0);
		v.y += sin(t * 0.45 + q.r * 30.0) * q.b;
	} else {
		v.x += sin(t * 9.0 + q.r * 50.0 + v.z * 3.0) * 0.10 * (v.z + 0.4);
		float a = (q.r + t * speed / max(q.g, 1.0) ) * TAU;
		float c = cos(a), s = sin(a);
		v = vec3(v.x * c + v.z * s, v.y, -v.x * s + v.z * c);
		v += vec3(-c * q.g, sin(a * 3.0 + q.r * 60.0) * q.b, s * q.g);
		NORMAL = vec3(NORMAL.x * c + NORMAL.z * s, NORMAL.y, -NORMAL.x * s + NORMAL.z * c);
	}
	VERTEX = v;
}

void fragment() {
	ALBEDO = cc.rgb * (1.0 - cc.a);
	EMISSION = cc.rgb * cc.a * 1.5;
	ROUGHNESS = 0.4;
}
