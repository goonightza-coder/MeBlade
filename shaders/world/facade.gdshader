shader_type spatial;
// Every hard surface of the modern city. The windows are drawn here, so a tower is only a few triangles.
// COLOR.rgb = paint. COLOR.a = kind: 0 plain, 0.2 windows, 0.45 bands, 0.7 glass, 1 light.
// UV = window cells, UV2 = metres along the wall and height.
#include "res://shaders/world/toon.gdshaderinc"
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float night = 0.85;
uniform float alarm = 0.0;
varying vec4 cc;
varying vec3 wn;

float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	cc = COLOR;
	wn = NORMAL;
}

void fragment() {
	float n = texture(noise, UV2 * 0.021).r;
	vec3 wall = cc.rgb * (0.80 + 0.30 * n) * brush(texture(noise, UV2 * 0.047 + cc.rg).r);
	ALBEDO = wall;
	ROUGHNESS = 0.86;
	SPECULAR = 0.35;
	float side = step(abs(wn.y), 0.5);
	if (cc.a > 0.9) {
		ALBEDO = vec3(0.0);
		EMISSION = cc.rgb * mix(0.75, 1.7, night);
	} else if (cc.a > 0.1 && side > 0.5) {
		vec2 i = floor(UV), f = fract(UV);
		vec2 m = cc.a < 0.3 ? vec2(0.20, 0.23) : (cc.a < 0.6 ? vec2(0.03, 0.29) : vec2(0.055, 0.07));
		vec2 fw = fwidth(UV) * 0.75;
		vec2 a = smoothstep(m - fw, m + fw, f) * (1.0 - smoothstep(1.0 - m - fw, 1.0 - m + fw, f));
		float far = clamp(max(fw.x, fw.y) * 1.3 - 0.3, 0.0, 1.0);
		float w = mix(a.x * a.y, (1.0 - 2.0 * m.x) * (1.0 - 2.0 * m.y), far);
		vec2 seed = i + floor(cc.rg * 91.0);
		float lit = mix(step(1.0 - 0.33 * night, h(seed)), 0.33 * night, far);
		vec3 warm = mix(vec3(1.0, 0.50, 0.18), vec3(0.45, 0.72, 1.0), step(0.72, h(seed * 1.7 + 3.1)));
		vec3 glow = warm * lit * w * (0.22 + 0.95 * pow(h(seed + 7.7), 1.6)) * night * 1.15;
		// the ground floor: shop windows and a strip of light over them
		if (UV2.y < 5.2) {
			float u = UV2.x / 7.5;
			float open = step(0.05, fract(u)) * step(1.0, UV2.y) * step(UV2.y, 3.9);
			vec3 sc = 0.5 + 0.5 * cos(6.28 * (h(vec2(floor(u), floor(cc.r * 91.0))) + vec3(0.0, 0.33, 0.67)));
			float b = 0.10 + 0.5 * pow(h(vec2(floor(u), 3.0)), 2.0);
			// goods on the shelves, lamps under the ceiling
			float goods = step(h(floor(vec2(UV2.x * 1.7, UV2.y * 2.4)) + 5.0), 0.42) * step(UV2.y, 2.9) * step(0.12, fract(UV2.y * 2.4));
			b *= (0.45 + 0.35 * UV2.y) * (1.0 - 0.72 * goods) * (1.0 - 0.8 * step(0.94, fract(u * 3.0)));
			glow = mix(vec3(1.0, 0.62, 0.30), sc, 0.45) * open * b + mix(sc, vec3(1.0, 0.12, 0.08), alarm) * 0.8 * step(4.2, UV2.y) * step(UV2.y, 4.9);
			w = open;
		}
		ALBEDO = mix(wall, mix(vec3(0.16, 0.24, 0.34), vec3(0.035, 0.055, 0.085), smoothstep(0.1, 0.7, night)), w);
		ROUGHNESS = mix(0.86, 0.12, w);
		METALLIC = w * 0.55;
		EMISSION = glow;
	}
}
