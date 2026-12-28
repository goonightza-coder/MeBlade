shader_type spatial;
// People of the city. The legs and arms swing here, so a whole crowd is one draw.
// UV.x = which colour: 0 as painted, 1 coat, 2 trousers, 3 hair, 4 skin, 5 a head with a face (REAL: those near by). UV.y = limb: 0 body, 1 2 legs, 3 4 arms.
// INSTANCE_CUSTOM.rgb = coat, .a = 0 stands, 1 walks, 2 runs + a part of its own (0..0.99) for step and looks.
#include "res://shaders/world/soft.gdshaderinc"
varying vec3 cc;
#ifdef REAL
varying vec3 vp;
varying flat vec4 k; // which paint, looks, skin or cloth
#endif

float h(float x) { return fract(sin(x * 91.17) * 4375.85); }

void vertex() {
	vec4 me = INSTANCE_CUSTOM;
	float mode = floor(me.a), own = fract(me.a);
	cc = COLOR.rgb;
#ifdef REAL
	vp = VERTEX;
	k = vec4(UV.x, own, h(own + 0.55), UV.y);
	if (UV.x > 2.5 && UV.x < 3.5 && k.z > 0.52 && VERTEX.z > 0.0) { // long hair
		float low = smoothstep(1.70, 1.58, VERTEX.y);
		VERTEX.y -= low * (0.08 + 0.12 * h(own + 0.9));
		VERTEX.z += low * 0.018;
	}
#endif
	if (UV.x > 3.5) cc *= mix(vec3(0.42, 0.36, 0.33), vec3(1.16, 1.18, 1.20), sqrt(h(own + 0.15)));
	else if (UV.x > 2.5) cc *= mix(vec3(0.03, 0.022, 0.02), vec3(0.30, 0.16, 0.07), pow(h(own + 0.3), 3.0));
	else if (UV.x > 1.5) cc *= mix(vec3(0.05, 0.06, 0.10), vec3(0.30, 0.27, 0.24), h(own + 0.7));
	else if (UV.x > 0.5) cc *= mix(vec3(dot(me.rgb, vec3(0.3, 0.6, 0.1))), me.rgb, 0.68) * 0.86; // cloth, not paint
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

#ifdef REAL
float oval(vec2 q, vec2 at, vec2 r, float w) { return 1.0 - smoothstep(1.0 - w, 1.0 + w, length((q - at) / r)); }
float line(float x, float at, float half_, float w) { return 1.0 - smoothstep(half_ - w, half_ + w, abs(x - at)); }
#endif

void fragment() {
	vec3 c = cc;
	ROUGHNESS = 0.85;
#ifdef REAL
	float w = max(length(fwidth(vp)) * 0.6, 0.0008);
	if (k.x > 4.5 && vp.z < -0.015) { // eyes, brows and a mouth, a little warmth on the cheeks
		vec2 q = vec2(abs(vp.x), vp.y);
		c *= 1.0 - 0.20 * oval(q, vec2(0.031, 1.628), vec2(0.021, 0.015), 0.6); // the hollow the eye lies in
		c *= mix(vec3(1.0), vec3(1.10, 0.86, 0.82), 0.7 * oval(q, vec2(0.040, 1.588), vec2(0.020, 0.018), 0.7));
		float e = oval(q, vec2(0.030, 1.625), vec2(0.0135, 0.0070), w / 0.007);
		c = mix(c, vec3(0.62, 0.61, 0.59), e);
		vec3 iris = mix(vec3(0.030, 0.018, 0.010), vec3(0.06, 0.10, 0.12), step(0.8, h(k.y + 0.4)));
		c = mix(c, iris, e * oval(q, vec2(0.030, 1.6255), vec2(0.0066), w / 0.0066));
		c = mix(c, vec3(0.015, 0.010, 0.008), oval(q, vec2(0.0305, 1.6325), vec2(0.0160, 0.0022), w / 0.0022) * 0.9); // lashes
		c = mix(c, vec3(0.045, 0.028, 0.018), oval(q + vec2(0.0, (q.x - 0.030) * (q.x - 0.030) * 9.0), vec2(0.031, 1.6470), vec2(0.0180, 0.0032), w / 0.0032) * 0.8); // brows
		vec3 lip = mix(vec3(0.30, 0.13, 0.10), vec3(0.42, 0.10, 0.09), step(0.52, k.z));
		c = mix(c, lip, oval(q, vec2(0.0, 1.5625), vec2(0.0215, 0.0056), w / 0.0056) * 0.75);
		c = mix(c, vec3(0.08, 0.03, 0.025), oval(q, vec2(0.0, 1.5632), vec2(0.0200, 0.0011), w / 0.0011) * 0.8);
		c *= 1.0 - 0.28 * smoothstep(1.545, 1.518, vp.y); // under the chin
		ROUGHNESS = 0.6;
	} else if (k.x > 0.5 && k.x < 1.5 && k.w < 0.5) { // the coat: a closing down the front, pockets, a belt or bands
		float front = step(vp.z, -0.02);
		c *= 1.0 - 0.55 * line(vp.x, 0.012, 0.003, w) * front;
		c *= 1.0 - 0.45 * line(vp.y, 0.985, 0.003, w) * line(abs(vp.x), 0.100, 0.040, w) * front;
		float kind = h(k.y + 0.21);
		if (kind > 0.72) { c = mix(c, c * 0.45 + 0.10, step(0.5, fract(vp.y * 9.0)) * step(vp.y, 1.42)); }
		else if (kind > 0.45) { c = mix(c, vec3(0.04, 0.03, 0.025), line(vp.y, 1.085, 0.020, w)); }
		c *= 1.0 - 0.35 * line(vp.y, 0.825, 0.004, w);
		c *= 0.80 + 0.20 * smoothstep(0.80, 1.15, vp.y);
	} else if (k.x > 1.5 && k.x < 2.5) {
		c *= 1.0 - 0.25 * line(vp.x, 0.092 * sign(vp.x), 0.002, w); // a crease
		c *= 0.72 + 0.28 * smoothstep(0.85, 0.55, vp.y);
	} else if (k.x > 2.5 && k.x < 3.5) {
		c *= 0.75 + 0.5 * h(floor(atan(vp.x, vp.z) * 14.0) * 0.13 + k.y); // strands
		ROUGHNESS = 0.5;
	}
#endif
	ALBEDO = c;
	SPECULAR = 0.25;
}
