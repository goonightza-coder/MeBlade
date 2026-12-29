shader_type spatial;
// Streets, walks, lawns and the great round square of the home city: real surfaces, worn by feet, wheels and weather.
#define REAL
#include "res://shaders/world/soft.gdshaderinc"
uniform sampler2DArray surf : repeat_enable, filter_linear_mipmap; // see city.gdshader. Not anisotropic: that was the dearest thing on the whole street
const float SHARP = -0.7; // a finer picture than the slant asks for, in its place
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float glow = 0.3;
uniform float night = 0.0;
uniform vec3 sky_low = vec3(0.62, 0.80, 1.0);
uniform vec3 sky_high = vec3(0.08, 0.28, 0.80);
varying vec2 q;

void vertex() { q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
// A line of half width w at c; f = metres to a dot of the screen along x.
float ln(float x, float c, float w, float f) { return 1.0 - smoothstep(w - f, w + f, abs(x - c)); }
float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

float bar_(float d) { return smoothstep(0.55, 0.05, d); }

void fragment() {
	const float P = 46.0;
	vec2 g = abs(mod(q + P * 0.5, P) - P * 0.5);
	float edge = max(g.x, g.y);
	vec2 cell = floor((q + P * 0.5) / P);
	float big = texture(noise, q * 0.013).r, mid = texture(noise, q * 0.071 + 0.4).r;
	float r = length(q);
	vec2 fq = fwidth(q);
	float px = length(fq);
	bool near = px < 0.16; // further off none of the small things can be seen, so they are not worked out
	bool green = (cell.x == 0.0 && cell.y > 0.0) || cell == vec2(-2.0, 1.0) || cell == vec2(2.0, -1.0) || cell == vec2(-1.0, 3.0) || cell == vec2(4.0, 2.0);
	bool square = max(abs(q.x), abs(q.y)) < 30.0;
	float rx = step(16.0, g.x), rz = step(16.0, g.y);
	bool road = max(rx, rz) > 0.5 && !square;
	vec3 c;
	vec4 s;
	float deep = 1.0, ao = 1.0;
	SPECULAR = 0.35;
	float gloss = 0.0;
	if (road) {
		float along_z = rx * (1.0 - rz), along_x = rz * (1.0 - rx);
		s = texture(surf, vec3(q / 2.3, 4.0), SHARP);
		c = vec3(0.082, 0.083, 0.087) * (s.b * 2.2) * (0.72 + 0.56 * big);
		float mk = 0.0, ir = 9.0;
		vec2 iq = vec2(0.0);
		if (near) {
		// wheels have polished two tracks in every lane, oil lies between them
		float lane = along_z > 0.5 ? abs(abs(g.x - 23.0) - 1.75) : abs(abs(g.y - 23.0) - 1.75);
		c *= mix(1.0, 1.0 + 0.16 * bar_(abs(lane - 0.75)) - 0.20 * bar_(lane * 1.4), along_z + along_x);
		// patches of newer tar, and cracks that were filled
		vec2 pc = floor(q / vec2(5.3, 7.1)), pf = fract(q / vec2(5.3, 7.1));
		float patch_ = step(0.80, h1(pc)) * step(0.18, pf.x) * step(pf.x, 0.62 + 0.3 * h1(pc + 3.0)) * step(0.22, pf.y) * step(pf.y, 0.55 + 0.35 * h1(pc + 5.0));
		c *= 1.0 - 0.26 * patch_;
		if (px < 0.10 && mid > 0.42) {
			float crack = 1.0 - smoothstep(0.0, 0.006 + px * 0.05, abs(big - textureLod(noise, q * 0.021 + 0.2, 0.0).r));
			c *= 1.0 - 0.45 * crack * smoothstep(0.42, 0.55, mid);
		}
		// iron covers
		vec2 ic = floor(q / 23.0);
		iq = q - (ic + 0.5) * 23.0 - vec2(2.6, 1.8) * (h1(ic) - 0.5) * 2.0;
		ir = length(iq);
		}
		// what is painted on it: g and fq turned so that x lies across the street
		vec2 t = along_z > 0.5 ? g : g.yx, ft = along_z > 0.5 ? fq : fq.yx;
		float run = along_z > 0.5 ? q.y : q.x, over = along_z > 0.5 ? q.x : q.y, red = 0.0, yel = 0.0;
		if (along_z + along_x > 0.5) {
			mk = ln(t.x, 23.0, 0.08, ft.x) + ln(t.x, 19.6, 0.06, ft.x) * step(0.5, fract(run / 5.0)) + ln(t.x, 16.62, 0.06, ft.x)
				+ step(11.6, t.y) * step(t.y, 15.0) * step(0.5, fract(over));
			float open_ = step(t.y, 11.4);
			red = step(16.62, t.x) * step(t.x, 18.9) * open_; // a bus lane along both kerbs, a yellow line down the middle
			yel = ln(t.x, 22.82, 0.07, ft.x) * open_;
		}
		float worn = smoothstep(0.30, 0.56, s.b + (mid - 0.5) * 0.55 + 0.05); // paint is left on the tops of the stones
		c = mix(c, vec3(0.40, 0.392, 0.370) * (0.7 + 0.6 * s.b), clamp(mk, 0.0, 1.0) * mix(worn, 0.72, smoothstep(0.02, 0.08, px)));
		c = mix(c, vec3(0.30, 0.040, 0.045) * (s.b * 1.9), red);
		c = mix(c, vec3(0.75, 0.45, 0.03), yel);
		gloss = 1.0;
		if (ir < 0.44) {
			float rib = step(0.5, fract(iq.x * 9.0)) * step(0.5, fract(iq.y * 9.0));
			c = vec3(0.085, 0.080, 0.076) * (0.65 + 0.6 * rib) * smoothstep(0.44, 0.40, ir) * mix(1.0, 0.3, ln(ir, 0.36, 0.012, px * 0.7));
			s.a = 0.5;
			SPECULAR = 0.6;
		}
		ao *= 0.55 + 0.45 * smoothstep(16.0, 16.30, edge); // the gutter
		c = mix(c, c * vec3(0.95, 0.86, 0.74) * 0.8, smoothstep(16.9, 16.05, edge) * mid);
	} else if (square) { // a flower of three granites, with brass let into the joints
		float a = atan(q.x, q.y);
		vec2 t = vec2(a / TAU * 72.0, r / 1.7);
		t.x *= r < 7.0 ? 0.3333 : (r < 15.0 ? 0.6667 : 1.0);
		t.x += 0.5 * mod(floor(t.y), 2.0);
		vec2 id = floor(t), tf = 0.5 - abs(fract(t) - 0.5);
		vec2 wide = vec2(TAU * r / (72.0 * (r < 7.0 ? 0.3333 : (r < 15.0 ? 0.6667 : 1.0))), 1.7);
		float joint = min(tf.x * wide.x, tf.y * wide.y);
		float far = smoothstep(0.03, 0.22, px);
		s = texture(surf, vec3(q / 1.9 + h1(id) * 3.7, 6.0), SHARP);
		float tone = mix(0.84 + 0.30 * h1(id + 4.0), 1.0, far);
		float p8 = abs(fract(a / TAU * 8.0) - 0.5) * 2.0;
		float petal = 7.0 + 11.5 * sqrt(max(0.0, 1.0 - pow(1.0 - p8, 2.0)));
		float inner = 5.0 + 7.5 * sqrt(max(0.0, 1.0 - pow(p8, 2.0)));
		vec3 pale = vec3(0.290, 0.278, 0.258), dark = vec3(0.110, 0.116, 0.125), rose = vec3(0.225, 0.165, 0.142);
		c = pale;
		c = mix(c, rose, step(r, 25.0) * step(22.4, r));
		c = mix(c, dark, step(r, petal) - step(r, petal - 0.9));
		c = mix(c, rose, step(r, inner) - step(r, inner - 0.7));
		c = mix(c, dark, step(r, 4.2));
		c *= tone * s.b * 2.0;
		float line = 1.0 - smoothstep(0.010, 0.022 + px * 0.7, joint);
		c *= 1.0 - 0.62 * line * (1.0 - far) - 0.05 * far;
		ao *= 1.0 - 0.4 * line * (1.0 - far);
		c *= (0.76 + 0.48 * big) * (0.90 + 0.20 * mid); // where feet go it is paler, where water stood darker
		float gold = max(max(ln(r, petal, 0.045, px), ln(r, inner, 0.04, px)), max(ln(r, 4.2, 0.05, px), max(ln(r, 22.4, 0.04, px), ln(r, 25.0, 0.04, px))));
		c = mix(c, vec3(0.36, 0.25, 0.10), gold);
		s.a = mix(s.a * 0.85, 0.35, gold);
		EMISSION = vec3(1.0, 0.72, 0.38) * gold * max(glow - 0.3, 0.0) * 0.45;
	} else {
		float lawn = 0.0;
		if (green) {
			float way = cell.x == 0.0 ? step(g.x, 6.2) : step(abs(length(g) - 7.0 - 1.5 * sin(atan(q.y, q.x) * 3.0)), 1.3);
			lawn = step(edge + (mid - 0.5) * 0.25, 13.4) * (1.0 - way);
		}
		if (lawn > 0.5) {
			s = texture(surf, vec3(q / 2.1, 7.0), SHARP);
			c = mix(vec3(0.060, 0.090, 0.022), vec3(0.130, 0.150, 0.048), smoothstep(0.35, 0.65, big * 0.5 + mid * 0.5)) * s.b * 2.1;
			deep = 0.8;
			SPECULAR = 0.12;
		} else {
			s = texture(surf, vec3(q / 3.2, 5.0), SHARP);
			c = vec3(0.270, 0.258, 0.240) * s.b * 2.0 * (0.74 + 0.52 * big) * (0.88 + 0.24 * mid);
			// gum, spots, and dirt that lies along the kerb
			if (px < 0.05) {
				vec2 gc = floor(q * 1.7);
				c *= 1.0 - 0.35 * step(0.90, h1(gc)) * smoothstep(0.045, 0.030, length(fract(q * 1.7) - 0.25 - 0.5 * vec2(h1(gc + 1.0), h1(gc + 2.0))));
			}
			// the kerb: long blocks of granite, the edge catches the light
			float kerb = step(15.68, edge);
			if (kerb > 0.5) {
				float run = (g.x > g.y ? q.y : q.x) / 1.2;
				s = texture(surf, vec3(q / 1.6, 6.0), SHARP);
				c = vec3(0.33, 0.325, 0.312) * s.b * 2.0 * (0.85 + 0.3 * h1(vec2(floor(run), cell.x + cell.y * 7.0)));
				c *= 1.0 - 0.6 * (1.0 - smoothstep(0.008, 0.012 + px * 0.4, abs(fract(run) - 0.5) * 1.2)) * smoothstep(0.1, 0.02, px);
				c *= mix(1.0, 0.45, ln(edge, 15.68, 0.012, px * 0.7)) * mix(1.0, 1.25, smoothstep(15.90, 15.97, edge));
			}
			if (!green) { ao *= 0.45 + 0.55 * smoothstep(13.9, 15.0, edge); } // where the houses stand on it
		}
	}
	if (night > 0.5 && !square) { // round pools of light under the lamps, and what the shops throw on the walk
		vec2 l = g - vec2(17.1, 15.2), l2 = g - vec2(28.9, 15.2);
		float lamp = 1.0 / (1.0 + 0.075 * dot(l, l)) , over = 1.0 / (1.0 + 0.075 * dot(l2, l2));
		float shop = green ? 0.0 : exp(-max(edge - 13.9, 0.0) * 0.55) * (0.25 + 0.75 * step(0.35, h1(floor(vec2(g.x > g.y ? q.y : q.x, cell.x + cell.y * 9.0) / vec2(6.5, 1.0)))));
		EMISSION += c * (vec3(1.0, 0.66, 0.34) * (lamp * lamp + over * over) * 5.5 + vec3(1.0, 0.72, 0.42) * shop * 1.7) * smoothstep(0.6, 1.0, night);
	}
	if (square || !road) { gloss = square ? 0.45 : 0.25; }
	if (green && !road && !square) { gloss = 0.0; }
	float pud = smoothstep(0.55, 0.66, mid);
	vec2 sl = (s.rg * 2.0 - 1.0) * deep * (1.0 - 0.9 * pud * gloss);
	NORMAL = normalize((VIEW_MATRIX * vec4(sl.x, 1.0, sl.y, 0.0)).xyz);
	ALBEDO = c * mix(ao, 1.0, 0.4);
	AO = ao;
	ROUGHNESS = clamp(s.a, 0.2, 1.0);
#ifndef LITE
	if (gloss > 0.0) { // wet: the sky and the houses stand in it
		vec3 v = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
		vec3 nw = normalize(vec3(sl.x * 0.35 + (mid - 0.5) * 0.02, 1.0, sl.y * 0.35));
		vec3 rf = reflect(-v, nw);
		float fres = 0.035 + 0.965 * pow(1.0 - clamp(dot(v, nw), 0.0, 1.0), 4.0);
		vec3 sk = mix(sky_low, sky_high, smoothstep(0.0, 0.7, rf.y));
		float az = rf.x / (abs(rf.x) + abs(rf.z)) * sign(rf.z + 0.0001) * 1.57;
		float col = floor(az * 17.0);
		float roof = 0.10 + 0.42 * h1(vec2(col, 2.0));
		vec3 town = mix(vec3(0.07, 0.08, 0.10), vec3(0.22, 0.30, 0.42), h1(vec2(col, 7.0))) * (0.7 + 0.6 * step(0.5, fract(rf.y * 21.0)));
		town *= 1.0 - 0.8 * night;
		town = mix(town, vec3(0.9, 0.55, 0.25), step(0.91, h1(vec2(floor(az * 46.0), 3.0))) * 0.5);
		vec3 ref = mix(town, sk, smoothstep(roof - 0.05, roof + 0.05, rf.y));
		float k = gloss * mix(0.14, 0.66, pud);
		ALBEDO *= 1.0 - 0.30 * k;
		EMISSION += ref * fres * k * 0.55;
		ROUGHNESS = mix(ROUGHNESS, 0.26, k);
		SPECULAR = 0.35;
	}
#else
	ALBEDO *= 1.0 - 0.16 * pud * gloss;
	EMISSION += sky_low * 0.05 * pud * gloss * (1.0 - night);
#endif
}
