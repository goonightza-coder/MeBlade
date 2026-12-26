shader_type spatial;
// Rooms. COLOR.rgb = paint, COLOR.a = kind: 0 plain, 0.2 polished tiles, 0.4 planks, 0.5 small wall tiles, 0.6 panelled wall, 0.7 bricks, 0.8 screen, 0.9 paper window, 1 light.
// UV = 0..1 over the face, UV2 = its size in metres. Corners are darkened here, so few lamps are needed.
#include "res://shaders/world/soft.gdshaderinc"
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 own = vec3(0.0); // light that fills a room of the city by itself, whatever the hour outside
varying vec4 cc;

float ln(float x, float w) {
	float f = fwidth(x);
	return 1.0 - smoothstep(w - f, w + f, abs(x));
}

float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	cc = COLOR;
}

void fragment() {
	vec2 m = UV * UV2;
	vec2 e = min(m, UV2 - m);
	float n = texture(noise, m * 0.06 + cc.rg).r;
	vec3 c = cc.rgb * (0.86 + 0.28 * n);
	float big = step(3.0, min(UV2.x, UV2.y));
	float ao = mix(1.0, 0.45 + 0.55 * smoothstep(0.0, 1.6, min(e.x, e.y)), big);
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
	if (cc.a > 0.95) {
		c = vec3(0.0);
		EMISSION = cc.rgb * 1.9;
	} else if (cc.a > 0.86) {
		vec2 g = fract(m / vec2(0.62, 0.78)) - 0.5;
		float bar = max(ln(abs(g.x) - 0.5, 0.035), ln(abs(g.y) - 0.5, 0.03));
		bar = max(bar, 1.0 - smoothstep(0.10, 0.12, min(e.x, e.y)));
		EMISSION = cc.rgb * (1.0 - bar) * (0.55 + 0.35 * UV.y) * (0.85 + 0.3 * n);
		c = mix(vec3(0.3), vec3(0.10, 0.055, 0.035), bar);
	} else if (cc.a > 0.75) {
		vec2 q = m * vec2(2.2, 4.0);
		float word = step(h(floor(q)), 0.62) * step(0.25, fract(q.y)) * step(fract(q.y), 0.7) * step(0.35, e.x) * step(0.35, e.y);
		float frame = ln(min(e.x, e.y) - 0.12, 0.03);
		float scan = 0.8 + 0.2 * sin(m.y * 40.0 - TIME * 3.0);
		EMISSION = cc.rgb * (0.10 + 0.55 * word * step(h(floor(q) + floor(TIME * 0.25)), 0.93) + 1.4 * frame) * scan;
		c = vec3(0.01);
		ROUGHNESS = 0.15;
	} else if (cc.a > 0.65) {
		vec2 q = m / vec2(0.62, 0.30);
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 g = abs(fract(q) - 0.5);
		float gap = max(smoothstep(0.44, 0.48, g.x), smoothstep(0.40, 0.46, g.y));
		c *= mix(0.65 + 0.6 * h(floor(q)), 0.35, gap) * ao;
	} else if (cc.a > 0.45 && cc.a < 0.55) {
		vec2 g = abs(fract(m / vec2(0.40, 0.20)) - 0.5);
		vec2 i = floor(m / vec2(0.40, 0.20));
		float far = clamp(fwidth(m.y) * 6.0, 0.0, 1.0);
		float dirt = smoothstep(0.40, 0.62, texture(noise, vec2(m.x * 0.11, m.y * 0.023)).r + 0.25 * (1.0 - clamp(m.y / 2.5, 0.0, 1.0)));
		c *= mix(0.84 + 0.24 * h(i), 0.95, far) * (1.0 - 0.55 * (1.0 - far) * max(smoothstep(0.455, 0.475, g.x), smoothstep(0.42, 0.45, g.y)));
		c = mix(c, vec3(0.05, 0.15, 0.30), step(2.6, m.y) * step(m.y, 3.0)); // the coloured line of the station
		c *= (1.0 - 0.72 * dirt) * step(0.035, h(i + 7.0)) * ao + 0.02;
		ROUGHNESS = 0.32 + 0.5 * dirt;
	} else if (cc.a > 0.5) {
		c *= m.y < 1.2 ? 0.45 : 1.0;
		c *= 1.0 - 0.45 * max(ln(fract(m.x / 2.4) - 0.5, 0.008), ln(m.y - 1.2, 0.03));
		c *= ao;
	} else if (cc.a > 0.3) {
		float row = floor(m.x / 0.26);
		float cut = fract(m.y / 3.1 + h(vec2(row, 1.0)));
		c *= (0.70 + 0.45 * h(vec2(row, floor(m.y / 3.1 + h(vec2(row, 1.0)))))) * (0.8 + 0.4 * texture(noise, vec2(m.x * 1.4, m.y * 0.09)).r);
		c *= 1.0 - 0.6 * max(ln(abs(fract(m.x / 0.26) - 0.5) - 0.5, 0.03), ln(cut - 0.01, 0.004));
		c *= ao;
		ROUGHNESS = 0.42;
	} else if (cc.a > 0.1) {
		vec2 g = abs(fract(m / 1.5) - 0.5);
		c *= (0.88 + 0.2 * h(floor(m / 1.5))) * (1.0 - 0.5 * smoothstep(0.486, 0.494, max(g.x, g.y))) * ao;
		ROUGHNESS = 0.18 + 0.2 * n;
		SPECULAR = 0.5;
	} else {
		c *= ao;
	}
	if (cc.a < 0.75) {
		c *= brush(texture(noise, m * 0.083 + cc.gb).r);
		if (max(UV2.x, UV2.y) < 14.0 && UV.x >= 0.0 && UV.x <= 1.0) {
			c = ink(c, min(e.x, e.y), texture(noise, m * 0.31).r);
		}
	}
	ALBEDO = c;
	EMISSION += c * own;
}
