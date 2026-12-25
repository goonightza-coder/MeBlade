shader_type spatial;
// People of the city. The legs and arms swing here, so a whole crowd is one draw.
// UV.x = which colour: 0 as painted, 1 coat, 2 trousers, 3 hair. UV.y = limb: 0 body, 1 2 legs, 3 4 arms.
// INSTANCE_CUSTOM.rgb = coat, .a = 0 stands, 1 walks, 2 runs + a part of its own (0..0.99) for step and looks.
#include "res://shaders/world/toon.gdshaderinc"
varying vec3 cc;

float h(float x) { return fract(sin(x * 91.17) * 4375.85); }

void vertex() {
	vec4 me = INSTANCE_CUSTOM;
	float mode = floor(me.a), own = fract(me.a);
	cc = COLOR.rgb;
	if (UV.x > 2.5) cc *= mix(vec3(0.03, 0.022, 0.02), vec3(0.30, 0.16, 0.07), pow(h(own + 0.3), 3.0));
	else if (UV.x > 1.5) cc *= mix(vec3(0.05, 0.06, 0.10), vec3(0.30, 0.27, 0.24), h(own + 0.7));
	else if (UV.x > 0.5) cc *= me.rgb;
	float w = mode < 0.5 ? 0.0 : (mode < 1.5 ? 0.52 : 1.0);
	float t = TIME * (mode < 1.5 ? 7.6 : 13.0) + own * 40.0;
	float s = sin(t) * w;
	if (UV.y > 0.5) {
		bool leg = UV.y < 2.5;
		float side = (UV.y < 1.5 || UV.y > 3.5) ? 1.0 : -1.0;
		float a = s * side * (leg ? 1.0 : 0.85);
		if (!leg && mode < 0.5) a = 0.08 * sin(TIME * 1.3 + own * 9.0) * side;
		float o = leg ? 0.88 : 1.40;
		vec2 p = vec2(VERTEX.y - o, VERTEX.z);
		VERTEX.y = o + p.x * cos(a) - p.y * sin(a);
		VERTEX.z = p.x * sin(a) + p.y * cos(a);
	}
	VERTEX.y += abs(cos(t)) * 0.045 * w;
	if (mode > 1.5) VERTEX.z -= max(VERTEX.y - 0.9, 0.0) * 0.22;
}

void fragment() {
	ALBEDO = cc;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
}
