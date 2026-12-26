shader_type spatial;
// Every built thing of the newer worlds: smooth shapes, clean paint, details drawn by the metre.
// COLOR.rgb = paint. COLOR.a = kind: 0 plain, .1 masonry, .2 curtain of glass, .3 floors with gardens, .4 house with shops,
// .5 tiles, .6 gold, .7 wood, .8 cottage wall, .9 stained window, 1 light.   UV2 = metres along the wall and up.
#include "res://shaders/world/soft.gdshaderinc"
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float night = 0.0;
uniform float alarm = 0.0;
uniform vec3 sky_low = vec3(0.70, 0.84, 0.96);
uniform vec3 sky_high = vec3(0.12, 0.34, 0.74);
uniform vec3 sky_cloud = vec3(1.0, 0.98, 0.96);
uniform vec3 dust = vec3(0.58, 0.41, 0.24);
uniform vec3 mossy = vec3(0.20, 0.34, 0.08);
uniform vec3 lapis = vec3(0.05, 0.28, 0.50);
uniform float caustic = 0.0; // light through water
uniform float ruin = 0.0; // 1 = nobody lives here: dark windows, cracks, sand in the corners
uniform float snow = 0.0; // lies on everything that looks up
varying flat vec4 cc;
varying vec3 wn;
varying vec3 wp;

float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float bar(float x, float a, float b, float w) { return smoothstep(a - w, a + w, x) * (1.0 - smoothstep(b - w, b + w, x)); }

void vertex() {
	cc = COLOR;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 mirror(vec3 v, float n) { // what the glass sees: sky and clouds
	vec3 r = reflect(-v, normalize(wn));
	vec3 c = mix(sky_low, sky_high, smoothstep(-0.05, 0.75, r.y));
	float k = texture(noise, r.xz / (abs(r.y) + 0.45) * 0.10 + n * 0.05).r;
	return mix(c, sky_cloud, smoothstep(0.50, 0.62, k) * 0.55 * smoothstep(-0.1, 0.25, r.y));
}

void fragment() {
	vec2 m = UV2;
	float k = cc.a;
	vec3 n3 = normalize(wn);
	float side = step(abs(n3.y), 0.72);
	float n = texture(noise, wp.xz * 0.011 + wp.y * 0.007).r;
	vec3 c = cc.rgb * (0.93 + 0.14 * n) * mix(0.84, 1.05, n3.y * 0.5 + 0.5);
	vec3 v = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float fres = pow(1.0 - clamp(dot(v, n3), 0.0, 1.0), 3.0);
	float day = 1.0 - night * 0.93;
	vec3 e = vec3(0.0);
	ROUGHNESS = 0.80;
	SPECULAR = 0.3;
	if (k > 0.95) {
		c = vec3(0.0);
		e = cc.rgb * mix(1.15, 2.2, night);
	} else if (k > 0.18 && k < 0.45 && side > 0.5) {
		float tall = k < 0.35 ? 3.6 : 3.4;
		float fy = m.y / tall, f = fract(fy), fl = floor(fy);
		float wy = fwidth(fy) * 0.8, wx = fwidth(m.x) * 0.8;
		float far = clamp(wy * 2.6 - 0.35, 0.0, 1.0);
		if (k < 0.25) { // glass from floor to floor behind thin white lines
			float slab = mix(1.0 - smoothstep(0.11, 0.11 + wy, f), 0.12, far);
			float post = mix(bar(fract(m.x / 1.7), 0.0, 0.055, wx * 0.6), 0.05, clamp(wx * 1.6 - 0.2, 0.0, 1.0));
			vec3 g = mix(cc.rgb * 0.55, mirror(v, h1(vec2(fl, floor(m.x / 1.7)))), 0.42 + 0.5 * fres);
			// at night a few whole offices, and single rooms scattered between them, each half drawn its own blind
			float room = floor(m.x / 1.7), own = h1(vec2(room, fl) + cc.rg * 60.0);
			float busy = step(0.80, h1(vec2(floor(m.x / 11.9), fl) + cc.rg * 30.0));
			float lit = step(mix(0.86, 0.35, busy), own) * night;
			lit = mix(lit * smoothstep(0.90, 0.86, f + 0.45 * h1(vec2(room + 5.0, fl)) * step(0.5, h1(vec2(fl, room)))), 0.22 * night, far * 0.7);
			g *= 0.88 + 0.12 * h1(vec2(floor(m.x / 1.7), fl));
			float line = max(slab, post);
			c = mix(cc.rgb * 0.20, vec3(0.74, 0.76, 0.79), line);
			e = (g * day * 0.62 + mix(vec3(1.0, 0.62, 0.26), vec3(1.0, 0.86, 0.62), h1(vec2(fl, room))) * lit * (0.35 + 0.60 * h1(vec2(room + 9.0, fl)))) * (1.0 - line);
			ROUGHNESS = 0.25;
		} else if (k < 0.35) { // white ribbons, deep balconies and green that spills over them
			float ribbon = mix(1.0 - smoothstep(0.30, 0.30 + wy, f), 0.30, far);
			float cell = floor(m.x / 4.2);
			float room = step(0.5, h1(vec2(cell, fl) + 3.0));
			vec3 inside = mix(mirror(v, 0.3) * 0.55, vec3(0.46, 0.31, 0.19) * 0.7, room * 0.6);
			inside *= mix(1.0, 0.42, smoothstep(0.45, 1.0, f)); // shade under the next floor
			inside *= 1.0 - 0.55 * bar(fract(m.x / 2.1), 0.0, 0.05, wx);
			float lit = step(0.70, h1(vec2(floor(m.x / 2.1), fl) + cc.rg * 40.0)) * night * (0.55 + 0.45 * h1(vec2(fl, floor(m.x / 2.1))));
			float a = texture(noise, vec2(m.x * 0.055 + fl * 0.37, fl * 0.21)).r;
			float b = texture(noise, vec2(m.x * 0.35, m.y * 0.35)).r;
			float plant = smoothstep(0.50, 0.56, a) * bar(f, 0.30 - (a - 0.45) * 1.3 * (0.5 + b), 0.32 + (a - 0.42) * 1.9 * b, wy + 0.02);
			plant = mix(plant, smoothstep(0.48, 0.60, a) * 0.22, far);
			c = mix(inside * 0.5, cc.rgb * mix(0.80, 1.05, smoothstep(0.0, 0.3, f)), ribbon);
			c = mix(c, mix(vec3(0.06, 0.17, 0.05), vec3(0.24, 0.40, 0.11), b), plant);
			e = (inside * day * 0.40 + vec3(1.0, 0.66, 0.34) * lit * 0.8) * (1.0 - ribbon) * (1.0 - plant);
		} else { // a house of the town: framed windows above, shops below
			float i = floor(m.x / 2.7), x = fract(m.x / 2.7);
			float pane = bar(x, 0.24, 0.76, wx * 0.4) * bar(f, 0.24, 0.78, wy);
			float frame = bar(x, 0.19, 0.81, wx * 0.4) * bar(f, 0.19, 0.84, wy);
			float cross_ = max(bar(x, 0.485, 0.515, wx * 0.4), bar(f, 0.60, 0.625, wy));
			float up = step(5.0, m.y);
			pane = mix(pane, 0.28, far); frame = mix(frame, 0.40, far);
			float lit = step(1.0 - 0.5 * night, h1(vec2(i, fl) + cc.rg * 40.0)) * night;
			vec3 glass = mirror(v, 0.2) * 0.62 * day + vec3(1.0, 0.68, 0.36) * lit * 0.85;
			c = mix(c, vec3(0.72, 0.71, 0.69), frame * up);
			float w = pane * (1.0 - cross_ * (1.0 - far)) * up;
			float line = bar(m.y, 4.72, 5.05, wy * tall);
			c = mix(c, vec3(0.70, 0.69, 0.67), line);
			if (m.y < 4.72) { // the ground floor
				float s = m.x / 6.5, q = fract(s), id = h1(vec2(floor(s), floor(cc.r * 91.0)));
				vec3 cloth = 0.52 + 0.36 * cos(6.28 * (id + vec3(0.0, 0.33, 0.60)));
				float open = bar(q, 0.07, 0.93, wx * 0.2) * bar(m.y, 0.55, 3.35, wy * tall);
				float awn = bar(q, 0.04, 0.96, wx * 0.2) * bar(m.y, 3.25 + 0.16 * abs(sin(m.x * 6.0)), 4.35, wy * tall);
				float shelf = step(h1(floor(vec2(m.x * 1.6, m.y * 2.2))), 0.45) * step(m.y, 2.6) * step(0.14, fract(m.y * 2.2));
				vec3 warm = mix(vec3(0.95, 0.70, 0.42), cloth, 0.25) * (0.40 + 0.16 * m.y) * (1.0 - 0.5 * shelf) * (1.0 - 0.6 * bar(fract(q * 3.0), 0.0, 0.03, wx * 0.3));
				c = mix(c, vec3(0.05), open);
				glass = warm * mix(0.62, 1.05, night) + mirror(v, 0.1) * 0.15 * day;
				w = open;
				vec3 stripe = mix(cloth, vec3(0.90, 0.88, 0.84), step(0.5, fract(m.x * 0.95)));
				stripe = mix(stripe, vec3(0.85, 0.12, 0.08), alarm * 0.7);
				c = mix(c, stripe * mix(0.72, 1.0, smoothstep(3.3, 4.3, m.y)), awn);
				w *= 1.0 - awn;
				e += stripe * awn * 0.35 * night;
			}
			c = mix(c, vec3(0.03, 0.05, 0.08), w);
			e += glass * w;
			ROUGHNESS = mix(0.8, 0.2, w);
		}
	} else if (k > 0.08 && k < 0.115) { // big smooth blocks
		vec2 q = vec2(m.x / 1.9, m.y / 0.85);
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 w = fwidth(q);
		vec2 g = min(fract(q), 1.0 - fract(q)) * vec2(1.9, 0.85);
		float fade = clamp(1.4 - max(w.x, w.y) * 3.0, 0.0, 1.0);
		c *= mix(1.0, 0.88 + 0.22 * h1(floor(q)), fade) * (1.0 - 0.38 * fade * (1.0 - smoothstep(0.02, 0.05 + w.y, min(g.x, g.y))));
	} else if (k > 0.015 && k < 0.045) { // bark: long soft folds, moss where the rain runs
		float a = texture(noise, vec2(m.x * 0.115, m.y * 0.016)).r, b = texture(noise, vec2(m.x * 0.40, m.y * 0.045) + 0.3).r;
		c *= mix(0.58, 1.24, smoothstep(0.34, 0.66, a * 0.6 + b * 0.4));
		float moss = smoothstep(0.50, 0.64, texture(noise, m * 0.045 + 0.6).r + 0.10 * exp(-max(m.y, 0.0) * 0.06) + 0.05 * n3.y);
		c = mix(c, mossy * (0.75 + 0.5 * b), moss * 0.85);
	} else if (k > 0.045 && k < 0.08) { // rock in soft layers
		float a = texture(noise, vec2(wp.x * 0.010 + wp.z * 0.012, wp.y * 0.075 + n * 0.25)).r;
		c *= mix(0.68, 1.20, smoothstep(0.36, 0.62, a)) * (0.90 + 0.20 * texture(noise, wp.xz * 0.05 + wp.y * 0.08).r);
		c = mix(c, mossy, smoothstep(0.55, 0.85, n3.y) * 0.75);
	} else if (k > 0.115 && k < 0.15) { // smooth stone with bands of old signs
		float row = floor(m.y / 1.5), y = fract(m.y / 1.5);
		vec2 q = vec2(m.x / 0.95, y * 1.6 - 0.3), i = vec2(floor(q.x), row);
		vec2 f = vec2(fract(q.x) - 0.5, y - 0.5);
		float id = h1(i), w = fwidth(q.x) * 0.9;
		vec2 u = id < 0.5 ? f : f.yx;
		float s = id < 0.2 ? abs(length(u) - 0.20) : (id < 0.45 ? max(abs(abs(u.x) - 0.14), abs(u.y) - 0.26) : (id < 0.7 ? max(abs(u.y + 0.12 * sin(u.x * 14.0)), abs(u.x) - 0.32) : (id < 0.85 ? abs(abs(u.x) + abs(u.y) - 0.24) : min(length(u) - 0.05, abs(length(u) - 0.27)))));
		float on_ = step(2.0, mod(row, 4.0)) * clamp(1.6 - w * 6.0, 0.0, 1.0);
		float cut = (1.0 - smoothstep(0.03 - w, 0.045 + w, s)) * on_;
		float line = max(1.0 - smoothstep(0.02, 0.05 + fwidth(y), min(y, 1.0 - y)), 0.0) * clamp(1.5 - fwidth(y) * 6.0, 0.0, 1.0);
		c = mix(c, c * 0.45 + lapis * 0.35, cut * 0.85);
		c *= 1.0 - 0.30 * line;
	} else if (k > 0.15 && k < 0.18) { // ice and crystal: light caught inside
		float a = texture(noise, wp.xy * 0.045 + wp.z * 0.03).r, b = texture(noise, wp.zy * 0.11 - wp.x * 0.05).r;
		float crack = 1.0 - smoothstep(0.0, 0.03, abs(a - b));
		vec3 r = mirror(v, a);
		c = cc.rgb * 0.55;
		float core = smoothstep(0.35, 0.65, a);
		e = (cc.rgb * (0.16 + 0.42 * core) + r * (0.04 + 0.50 * fres) + vec3(0.55, 0.85, 1.0) * crack * 0.22) * mix(1.0, 0.6, night);
		float lies = smoothstep(0.80, 0.97, n3.y) * snow;
		c = mix(c, mossy * 0.9, lies);
		e = mix(e, mossy * 0.22, lies);
		ROUGHNESS = 0.15;
		SPECULAR = 0.7;
	} else if (k > 0.45 && k < 0.55) { // round tiles
		float row = m.y / 0.42;
		vec2 q = vec2(m.x / 0.46 + 0.5 * mod(floor(row), 2.0), fract(row));
		float fade = clamp(1.3 - fwidth(row) * 2.2, 0.0, 1.0);
		vec2 u = vec2(fract(q.x) - 0.5, q.y);
		float edge = smoothstep(0.0, 0.18, q.y - 0.42 * u.x * u.x * 4.0 * 0.6);
		float tone = 0.86 + 0.26 * h1(vec2(floor(q.x), floor(row)));
		c *= mix(0.98, tone * (0.58 + 0.42 * edge) * (0.90 + 0.20 * q.y), fade);
		ROUGHNESS = 0.55;
	} else if (k > 0.55 && k < 0.65) {
		c = cc.rgb * (0.55 + 0.5 * n3.y * 0.5) ;
		e = cc.rgb * mix(sky_low, vec3(1.0, 0.9, 0.7), 0.6) * (0.24 + 0.40 * fres) * (0.35 + 0.65 * day);
		ROUGHNESS = 0.22;
		SPECULAR = 0.8;
	} else if (k > 0.65 && k < 0.75) {
		float b = m.y / 0.24, fade = clamp(1.3 - fwidth(b) * 2.0, 0.0, 1.0);
		c *= mix(1.0, (0.84 + 0.28 * h1(vec2(floor(b), 3.0))) * (0.72 + 0.28 * smoothstep(0.0, 0.14, fract(b))), fade);
	} else if (k > 0.75 && k < 0.85 && side > 0.5) { // plaster, a stone foot and round-topped windows
		float x = fract(m.x / 2.6) * 2.6 - 1.3, y = mod(m.y, 3.2);
		float w = fwidth(m.x) * 0.8, far = clamp(w * 3.0 - 0.3, 0.0, 1.0);
		float arch = 1.0 - smoothstep(-w, w, max(abs(x) - 0.48, length(vec2(x, max(y - 1.75, 0.0))) - 0.50));
		arch *= smoothstep(0.85 - w, 0.85 + w, y) * step(1.0, h1(vec2(floor(m.x / 2.6), floor(m.y / 3.2)) + cc.rg * 30.0) + 0.72);
		float rim = 1.0 - smoothstep(-w, w, max(abs(x) - 0.66, length(vec2(x, max(y - 1.75, 0.0))) - 0.68));
		rim *= smoothstep(0.66 - w, 0.66 + w, y) * step(1.0, h1(vec2(floor(m.x / 2.6), floor(m.y / 3.2)) + cc.rg * 30.0) + 0.72);
		float cr = max(1.0 - smoothstep(0.03, 0.03 + w, abs(x)), 1.0 - smoothstep(0.03, 0.03 + w, abs(y - 1.55)));
		c = mix(c, vec3(0.30, 0.18, 0.11), rim * (1.0 - far * 0.5));
		e = vec3(1.0, 0.66, 0.32) * arch * (1.0 - cr * 0.85) * (0.60 + 0.25 * smoothstep(2.2, 0.8, y));
		c *= 1.0 - arch;
		c *= mix(0.86, 1.0, smoothstep(0.0, 1.6, m.y));
	} else if (k > 0.85 && k < 0.95) { // coloured glass in lead
		vec2 q = vec2(m.x + m.y * 0.6, m.x - m.y * 0.6) / 0.7;
		float w = fwidth(q.x);
		float lead = 1.0 - smoothstep(0.05, 0.05 + w, min(abs(fract(q.x) - 0.5), abs(fract(q.y) - 0.5)));
		e = mix(cc.rgb, vec3(1.0, 0.86, 0.55), h1(floor(q + 0.5)) * 0.5) * (1.0 - 0.8 * lead * clamp(1.5 - w * 3.0, 0.0, 1.0)) * 0.95;
		c = vec3(0.02);
	}
	if (snow > 0.0 && k < 0.95 && !(k > 0.15 && k < 0.18)) {
		float s = smoothstep(0.42, 0.62, n3.y + (texture(noise, wp.xz * 0.09).r - 0.5) * 0.35) * snow;
		c = mix(c, vec3(0.66, 0.72, 0.82), s);
		e *= 1.0 - s;
		ROUGHNESS = mix(ROUGHNESS, 0.9, s);
	}
	if (ruin > 0.0 && k < 0.95) {
		float z = texture(noise, vec2(wp.x + wp.z, wp.y * 1.1) * 0.052).r, y = texture(noise, vec2(wp.x - wp.z, wp.y * 0.8) * 0.083 + 0.4).r;
		float crack = (1.0 - smoothstep(0.0, 0.016, abs(z - y))) * smoothstep(0.46, 0.58, n) * clamp(1.4 - fwidth(m.y) * 6.0, 0.0, 1.0);
		c *= mix(0.80, 1.06, smoothstep(0.30, 0.62, z)) * (1.0 - 0.6 * crack);
		if (k > 0.75 && k < 0.95) { c = mix(c, vec3(0.055, 0.045, 0.060), step(0.05, dot(e, vec3(1.0)))); e = vec3(0.0); }
		c = mix(c, dust, smoothstep(0.50, 0.85, n3.y + (z - 0.5) * 0.4) * 0.85 * step(k, 0.55));
	}
	if (caustic > 0.0) {
		vec2 z = wp.xz + wp.y * 0.6;
		float w = 1.0 - smoothstep(0.0, 0.05, abs(texture(noise, z * 0.045 + vec2(TIME * 0.010, TIME * 0.006)).r - texture(noise, z * 0.060 - vec2(TIME * 0.008, -TIME * 0.010)).r));
		c *= 1.0 + w * caustic;
	}
	ALBEDO = c;
	EMISSION = e;
}
