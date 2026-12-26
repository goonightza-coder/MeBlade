shader_type spatial;
// Every hard surface of the fairy-tale city. Beams, windows, doors and tiles are drawn, not modelled.
// COLOR.rgb = paint. COLOR.a = kind: 0 stone, 0.2 upper wall, 0.3 bare wall, 0.4 wall with a door, 0.55 roof, 0.7 wood, 1 light.
// UV = 0..1 over the face, UV2 = its size in metres.
#include "res://shaders/world/toon.gdshaderinc"
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float bright = 1.0;
uniform float caustic = 0.0; // light through water
varying vec4 cc;
varying vec3 wp;

float band(float x, float a, float b) {
	float f = fwidth(x);
	return smoothstep(a - f, a + f, x) * (1.0 - smoothstep(b - f, b + f, x));
}

void vertex() {
	cc = COLOR;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 m = UV * UV2;
	vec2 e = min(m, UV2 - m); // metres to the nearest edge
	float n = texture(noise, m * 0.045 + cc.rg).r;
	vec3 c = cc.rgb;
	vec3 wood = vec3(0.085, 0.045, 0.040);
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
	if (cc.a > 0.9) {
		c = vec3(0.0);
		EMISSION = cc.rgb * 1.8;
		if (min(UV2.x, UV2.y) > 0.4 && max(UV2.x, UV2.y) > 0.9 && UV.x <= 1.0) { // a window, not a lamp: small panes in lead
			vec2 g = vec2(m.x + m.y * 0.7, m.x - m.y * 0.7) / 0.36;
			float w = fwidth(g.x);
			float lead = min(abs(fract(g.x) - 0.5), abs(fract(g.y) - 0.5));
			float bar = (1.0 - smoothstep(0.045, 0.045 + w, lead)) * (1.0 - smoothstep(0.12, 0.4, w));
			bar = max(bar, 1.0 - smoothstep(0.07, 0.07 + fwidth(m.x), min(e.x, e.y)));
			EMISSION *= (1.0 - 0.88 * bar) * (0.62 + 0.30 * n + 0.25 * smoothstep(0.0, 0.8, min(e.x, e.y)));
		}
	} else if (cc.a < 0.1) {
		c *= texture(stone, m * 0.13).rgb;
	} else if (cc.a < 0.48) {
		c *= 0.82 + 0.35 * n;
		if (cc.a < 0.25) {
			float side = abs(UV.x - 0.5) * UV2.x; // metres from the middle
			float w = UV2.x * 0.25;
			float frame = band(side, w - 0.62, w + 0.62) * band(m.y, UV2.y * 0.26, UV2.y * 0.80);
			float pane = band(side, w - 0.47, w + 0.47) * band(m.y, UV2.y * 0.26 + 0.14, UV2.y * 0.80 - 0.14) * (1.0 - band(side, w - 0.04, w + 0.04));
			float beam = max(max(1.0 - step(0.20, e.x), 1.0 - step(0.17, e.y)), 1.0 - step(0.12, side));
			c = mix(c, wood, max(beam, frame));
			c = mix(c, vec3(0.05, 0.03, 0.05), pane);
			EMISSION = vec3(1.0, 0.56, 0.22) * pane * (0.55 + 0.4 * n);
		} else if (cc.a > 0.35) {
			float side = abs(UV.x - 0.5) * UV2.x;
			float door = band(side, -1.0, 0.75) * (1.0 - smoothstep(2.15, 2.25, m.y));
			c = mix(c, wood * 1.5, door);
			c = mix(c, wood * 0.6, door * (1.0 - step(0.035, abs(fract(side * 2.2) - 0.5))));
		}
	} else if (cc.a < 0.6) {
		float row = m.y / 0.55;
		float t = fract(row);
		float col = fract(m.x / 0.5 + 0.5 * mod(floor(row), 2.0));
		float far = clamp(fwidth(row) * 1.6, 0.0, 1.0);
		c *= mix((0.55 + 0.55 * t) * (0.78 + 0.22 * smoothstep(0.0, 0.16, min(col, 1.0 - col))), 0.78, far) * (0.8 + 0.45 * n);
		ROUGHNESS = 0.7;
	} else if (cc.a > 0.75) { // stone with rows of old carvings, 0.8
		c *= texture(stone, m * 0.13).rgb;
		vec2 g = m / vec2(0.55, 0.62);
		vec2 i = floor(g), f = fract(g) - 0.5;
		float a = fract(sin(dot(i, vec2(12.9898, 78.233))) * 43758.5453);
		vec2 u = a < 0.5 ? f : f.yx;
		float s = a < 0.25 ? abs(length(u) - 0.22) : (a < 0.6 ? max(abs(abs(u.x) - 0.16), abs(u.y) - 0.28) : (a < 0.85 ? max(abs(u.y + 0.2 * sin(u.x * 12.0)) , abs(u.x) - 0.32) : abs(abs(u.x) + abs(u.y) - 0.26)));
		float w = fwidth(g.x) * 0.8;
		float cut = (1.0 - smoothstep(0.045 - w, 0.045 + w, s)) * (1.0 - clamp(w * 5.0 - 0.6, 0.0, 1.0));
		cut *= step(0.5, min(e.x, UV2.y)) * step(0.35, fract(floor(m.y / 0.62) / 8.0 + 0.4));
		cut = max(cut, 0.7 * (1.0 - smoothstep(0.03, 0.06, abs(fract(m.y / 4.96 + 0.05) - 0.5) * 4.96)));
		c *= 1.0 - 0.55 * cut;
	} else {
		c *= 0.7 + 0.6 * n;
	}
	if (caustic > 0.0) {
		vec2 q = wp.xz + wp.y * 0.6;
		float s = 1.0 - smoothstep(0.0, 0.055, abs(texture(noise, q * 0.055 + vec2(TIME * 0.011, TIME * 0.007)).r - texture(noise, q * 0.071 - vec2(TIME * 0.009, -TIME * 0.012)).r));
		c *= 1.0 + s * 1.3 * caustic;
	}
	if (cc.a < 0.9) {
		c *= mix(1.0, brush(texture(noise, m * 0.071 + cc.gb).r), (cc.a > 0.1 && cc.a < 0.48) ? 0.35 : 1.0);
		if (UV.x >= 0.0 && UV.x <= 1.0) {
			c = ink(c, min(e.x, e.y), texture(noise, m * 0.31).r);
		}
	}
	ALBEDO = c * bright;
}
