shader_type spatial;
// The houses and towers of the home city: real materials by the metre, windows with a depth and rooms behind the glass.
// The lists come from form.gd. COLOR.rgb = paint, COLOR.a = kind, UV2 = metres along the wall and up.
// Everything deep (frames, sills, rooms) is found by one ray into the wall: no triangle and no second picture is needed.
#define REAL
#include "res://shaders/world/soft.gdshaderinc"
uniform sampler2DArray surf : repeat_enable, filter_linear_mipmap; // 0 plaster 1 brick 2 limestone 3 concrete 4 asphalt 5 pavers 6 granite 7 turf 8 bark 9 rock
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float night = 0.0;
uniform vec3 sky_low = vec3(0.70, 0.84, 0.96);
uniform vec3 sky_high = vec3(0.12, 0.34, 0.74);
uniform vec3 sky_cloud = vec3(1.0, 0.98, 0.96);
uniform vec3 sun_at = vec3(-0.6, 0.7, -0.3);
varying flat vec4 cc;
varying vec3 wn;
varying vec3 wp;

float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float bar(float x, float a, float b, float w) { return smoothstep(a - w, a + w, x) * (1.0 - smoothstep(b - w, b + w, x)); }
float box(vec2 q, vec4 r, vec2 w) { return bar(q.x, r.x, r.z, w.x) * bar(q.y, r.y, r.w, w.y); }

void vertex() {
	cc = COLOR;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// What the glass sees: sky, clouds and the dark row of houses across the street.
vec3 mirror(vec3 r) {
	vec3 c = mix(sky_low, sky_high, smoothstep(-0.02, 0.75, r.y));
	float k = texture(noise, r.xz / (abs(r.y) + 0.45) * 0.10).r;
	c = mix(c, sky_cloud, smoothstep(0.46, 0.66, k) * 0.45 * smoothstep(0.0, 0.3, r.y));
	float az = r.x / (abs(r.x) + abs(r.z)) * sign(r.z + 0.0001);
	float roof = 0.16 + 0.34 * h1(vec2(floor(az * 9.0), sign(r.z)));
	vec3 town = mix(vec3(0.13, 0.13, 0.14), sky_low * 0.35, 0.35) * (0.75 + 0.5 * step(0.5, fract(r.y * 26.0)) * step(0.4, fract(az * 60.0)));
	return mix(town * (1.0 - 0.85 * night), c, smoothstep(roof - 0.012, roof + 0.012, r.y));
}

// A room behind a window. p = where the ray enters, s = width and height, deep = how deep, d = the ray (z goes in).
vec3 room(vec2 p, vec2 s, float deep, vec3 d, float id, float goods, float lamp) {
	vec3 t = (step(vec3(0.0), d) * vec3(s, deep) - vec3(p, 0.0)) / (d + 0.00001);
	float k = min(t.x, min(t.y, t.z));
	vec3 h = vec3(p, 0.0) + d * k;
	vec3 wall = mix(vec3(0.62, 0.56, 0.47), mix(vec3(0.42, 0.47, 0.47), vec3(0.58, 0.44, 0.34), fract(id * 7.3)), step(0.45, fract(id * 3.7)));
	vec3 c = wall;
	if (k == t.y) {
		c = d.y > 0.0 ? vec3(0.70, 0.68, 0.64) : vec3(0.26, 0.17, 0.10) * (0.8 + 0.3 * step(0.5, fract(h.x * 3.0)));
	} else {
		float along = k == t.z ? h.x : h.z + 3.0;
		if (goods > 0.5) { // shelves
			float row = h.y / 0.46, x = along * 3.2 + floor(row) * 0.37;
			float hue = h1(vec2(floor(x), floor(row) + id * 50.0));
			vec3 thing = mix(vec3(0.50, 0.44, 0.35), 0.30 + 0.24 * cos(6.28 * (hue * 0.45 + fract(id * 3.0) * 0.5 + vec3(0.0, 0.14, 0.28))), 0.65) * (0.6 + 0.6 * fract(hue * 17.0));
			float is = step(0.10, fract(row)) * step(fract(row), 0.45 + 0.45 * h1(vec2(floor(x) + 9.0, floor(row)))) * step(0.10, fract(x)) * step(h.y, 2.5);
			c = mix(mix(wall * 0.8, vec3(0.22, 0.14, 0.09), step(h.y, 2.5) * 0.8), thing, is);
		} else {
			float high = 0.7 + 1.3 * fract(id * 5.1), x = along - s.x * (0.2 + 0.4 * fract(id * 9.7));
			c = mix(c, vec3(0.24, 0.16, 0.10) * (0.7 + 0.5 * step(0.5, fract(h.y * 2.6))), step(h.y, high) * step(abs(x), 0.55));
			c = mix(c, 0.35 + 0.25 * cos(6.28 * (id + vec3(0.1, 0.3, 0.6))), step(abs(h.y - 1.75), 0.32) * step(abs(x - 1.05), 0.28));
		}
	}
	vec3 e = min(h, vec3(s, deep) - h);
	float corner = 0.55 + 0.45 * smoothstep(0.0, 0.7, min(max(e.x, e.y), min(max(e.y, e.z), max(e.x, e.z))));
	vec3 l = h - vec3(s.x * 0.5, s.y - 0.4, deep * 0.45);
	vec3 warm = mix(vec3(1.0, 0.70, 0.40), vec3(1.0, 0.86, 0.68), fract(id * 11.0));
	return c * corner * (vec3(0.34, 0.37, 0.42) * (1.0 - night) * exp(-h.z * 0.42) + warm * lamp * 1.9 / (1.0 + dot(l, l) * 0.42));
}

void fragment() {
	vec2 m = UV2;
	float k = cc.a;
	vec3 n3 = normalize(wn);
	vec3 v = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float up = abs(n3.y);
	bool side = up < 0.72;
	// the frame of the wall: T runs along it, B climbs it
	vec3 T = side ? normalize(cross(vec3(0.0, 1.0, 0.0), n3)) : vec3(1.0, 0.0, 0.0);
	vec3 B = side ? cross(n3, T) : vec3(0.0, 0.0, 1.0);
	float run = dot(wp, T);
	bool facade = side && k > 0.18 && k < 0.45;
	if (facade && dFdx(m.x) * dFdx(run) + dFdy(m.x) * dFdy(run) < 0.0) { T = -T; }
	float big = texture(noise, vec2(wp.x + wp.z, wp.y) * 0.013).r, mid = texture(noise, vec2(wp.x - wp.z, wp.y * 0.35) * 0.05).r;
	vec3 vt = vec3(dot(v, T), dot(v, B), max(dot(v, n3), 0.12));
	vec3 st = vec3(dot(sun_at, T), dot(sun_at, B), dot(sun_at, n3));
	vec2 in_ = -vt.xy / vt.z; // how far one slips along the wall for each metre into it
	float fres = 0.04 + 0.96 * pow(1.0 - clamp(dot(v, n3), 0.0, 1.0), 5.0);
	float day = 1.0 - night * 0.95;
	vec3 e = vec3(0.0);
	vec3 c = cc.rgb;
	float skin = 0.0, size = 3.0, deep = 1.0; // which surface, how many metres a picture is, how strong its relief
	vec2 at = side ? vec2(run, wp.y) : wp.xz;
	float bare = 1.0; // 1 where the wall itself is seen
	float shade = 1.0; // what the depth of things leaves of light and sky
	float rough = 0.8;
	float tilt = 0.0;
	SPECULAR = 0.35;
	if (k > 0.95) {
		c = vec3(0.0);
		e = cc.rgb * mix(1.1, 2.2, night);
		bare = 0.0;
	} else if (facade) {
		float tall = k < 0.35 ? 3.6 : 3.4;
		vec2 px = fwidth(m) * 0.7;
		float fl = floor(m.y / tall), y = m.y - fl * tall;
		float far = clamp(px.y * 1.5 - 0.25, 0.0, 1.0); // floors melt into one tone
#ifdef LITE
		const bool near = false; // weak phones see no rooms
#else
		bool near = px.y < 0.075;
#endif
		vec3 ray = vec3(-vt.xy, vt.z);
		if (k < 0.25) { // a curtain of glass: thin posts, a band at every floor, each pane hangs a little differently
			float w = 1.7, i = floor(m.x / w), x = m.x - i * w, id = h1(vec2(i, fl) + cc.rg * 60.0);
			float post = max(1.0 - bar(x, 0.035, w - 0.035, px.x), 1.0 - bar(y, 0.05, tall - 0.05, px.y));
			post = mix(post, 0.07, clamp(px.x * 1.5 - 0.2, 0.0, 1.0));
			float band = mix(1.0 - smoothstep(0.75 - px.y, 0.75 + px.y, y), 0.2, far); // painted glass before the floors
			vec3 bent = normalize(n3 + T * (id - 0.5) * 0.030 + B * (fract(id * 13.0) - 0.5) * 0.030);
			vec3 r = mirror(reflect(-v, bent));
			float busy = step(0.74, h1(vec2(floor(m.x / 11.9), fl) + cc.rg * 30.0));
			float lit = step(mix(0.88, 0.30, busy), id) * night;
			vec3 body = cc.rgb * (0.16 + 0.10 * id) * day;
			if (near) { body = mix(body, room(vec2(x + i * w - floor(m.x / 6.8) * 6.8, y), vec2(6.8, tall), 5.5, ray, h1(vec2(floor(m.x / 6.8), fl)), 0.0, lit) * (cc.rgb * 0.7 + 0.35), 0.75); }
			else { body += vec3(1.0, 0.78, 0.50) * mix(lit, 0.20 * night, far) * (0.28 + 0.4 * fract(id * 17.0)); }
			body = mix(body, cc.rgb * 0.13 * day, band);
			e = mix(body, r * mix(vec3(1.0), cc.rgb * 1.7 + 0.25, 0.45), clamp(0.30 + fres, 0.0, 1.0)) * (1.0 - post);
			c = vec3(0.24, 0.25, 0.26) * post;
			bare = post;
			skin = 3.0;
			rough = 0.4;
		} else if (k < 0.35) { // floors with deep balconies: the front edge of the slab, a rail of glass, and the wall 1.5 m behind
			float slab = mix(1.0 - smoothstep(0.62 - px.y, 0.62 + px.y, y), 0.2, far);
			vec2 q = m + in_ * 1.5;
			float qy = q.y - fl * tall;
			float cell = floor(q.x / 4.2), x = q.x - cell * 4.2, id = h1(vec2(cell, fl) + cc.rg * 40.0);
			float lit = step(0.66, id) * night;
			vec3 g;
			vec3 wall = vec3(0.52, 0.49, 0.45);
			if (qy > tall) { g = vec3(0.44, 0.42, 0.39) * 0.42 * day; } // the ceiling of the balcony
			else if (qy < 0.62) { g = vec3(0.34, 0.30, 0.26) * 0.55 * day; } // its floor
			else {
				float pane = bar(x, 0.35, 3.0, px.x) * step(qy, 3.05);
				float post = max(1.0 - bar(abs(x - 1.675), 0.03, 1.27, px.x), 1.0 - bar(qy, 0.0, 2.98, px.y)) * pane;
				vec3 in2 = near ? room(vec2(x, qy - 0.62), vec2(4.2, tall - 0.62), 4.5, ray, id, 0.0, lit) : vec3(0.07) * day + vec3(1.0, 0.72, 0.42) * lit * 0.5;
				in2 = mix(in2, mirror(reflect(-v, n3)) * 0.6, 0.10 + 0.8 * fres);
				g = mix(wall * 0.55 * day, in2, pane);
				g = mix(g, vec3(0.05), post);
			}
			float sun_in = st.z > 0.0 ? smoothstep(-0.2, 0.2, tall - (qy + st.y / max(st.z, 0.05) * 1.5)) : 0.0;
			g *= mix(0.50, 1.35, sun_in * day) * (0.62 + 0.38 * smoothstep(tall, tall - 1.8, qy));
			g += vec3(1.0, 0.70, 0.42) * lit * 0.10;
			float rail = bar(y, 0.62, 1.62, px.y) * (1.0 - far);
			g = mix(g, mirror(reflect(-v, n3)) * 0.8 + 0.02, rail * (0.16 + 0.7 * fres));
			g = mix(g, vec3(0.34) * day, bar(y, 1.60, 1.66, px.y) * (1.0 - far));
			float a = texture(noise, vec2(m.x * 0.055 + fl * 0.37, fl * 0.21)).r, b = texture(noise, m * 0.35).r;
			float plant = smoothstep(0.52, 0.56, a + (b - 0.5) * 0.10) * bar(y, 0.52 - (a - 0.45) * 4.0 * b, 0.70 + (a - 0.42) * 6.0 * b, px.y + 0.04);
			plant = mix(plant, smoothstep(0.48, 0.60, a) * 0.20, far);
			float open_ = (1.0 - slab) * (1.0 - plant);
			e = g * open_;
			c = mix(mix(cc.rgb * 0.92, mix(vec3(0.022, 0.050, 0.014), vec3(0.11, 0.18, 0.045), b * b * 1.6), plant), vec3(0.0), open_);
			bare = slab * (1.0 - plant);
			skin = 3.0; size = 4.0;
		} else { // a house of the town
			float rg = cc.r / cc.g;
			skin = rg > 1.25 ? 1.0 : (rg > 1.085 ? 2.0 : (rg > 1.02 ? 0.0 : 3.0));
			size = skin == 1.0 ? 2.0 : 3.2;
			vec3 stone = skin == 1.0 ? vec3(0.47, 0.43, 0.36) : cc.rgb * 1.12;
			float kind = h1(floor(cc.rg * 200.0));
			vec3 metal = kind < 0.35 ? vec3(0.42, 0.41, 0.38) : (kind < 0.7 ? vec3(0.030, 0.034, 0.038) : vec3(0.085, 0.055, 0.035));
			if (m.y < 4.72) { // the shops: stone piers, a dark front of glass 0.35 m behind, a board above it, sometimes a cloth
				float i = floor(m.x / 6.5), x = m.x - i * 6.5, id = h1(vec2(i, floor(cc.r * 91.0)));
				vec4 hole = vec4(0.42, 0.0, 6.08, 3.55);
				float open_ = box(vec2(x, m.y), hole, px);
				vec2 q = vec2(x, m.y) + in_ * 0.35;
				vec3 wood = mix(mix(vec3(0.028, 0.045, 0.040), vec3(0.055, 0.030, 0.022), step(0.35, id)), vec3(0.030, 0.034, 0.045), step(0.68, id));
				vec3 g; vec3 w = vec3(0.0);
				if (q.x < hole.x || q.x > hole.z || q.y > hole.w) { w = stone * 0.55; g = vec3(0.0); } // the thickness of the pier
				else {
					float d1 = 1.62 + 0.03, u = mod(q.x - hole.x, 1.415);
					float bars = max(1.0 - bar(u, 0.045, 1.37, px.x), max(1.0 - smoothstep(0.52 - px.y, 0.52 + px.y, q.y), max(bar(q.y, 2.70, 2.78, px.y), smoothstep(3.42 - px.y, 3.42 + px.y, q.y))));
					bars = mix(bars, 0.3, far);
					vec3 in2 = near ? room(vec2(q.x - 0.42, q.y), vec2(5.66, 3.9), 5.0, ray, id, 1.0, 0.45 + 0.55 * night) : mix(vec3(0.30, 0.24, 0.17), vec3(0.80, 0.56, 0.32), night) * 0.5;
					g = mix(in2, mirror(reflect(-v, n3)), clamp(0.10 * day + fres, 0.0, 1.0)) * (1.0 - bars);
					w = wood * (1.0 + 0.9 * bar(fract(q.y * 2.2), 0.1, 0.9, 0.05) * step(q.y, 0.52)) * bars;
				}
				float lit_ = st.z > 0.0 ? step(q.y + st.y / max(st.z, 0.05) * 0.35, hole.w) : 1.0;
				shade = mix(1.0, 0.35 + 0.65 * lit_, open_);
				float board = bar(m.y, 3.62, 4.30, px.y) * bar(x, 0.30, 6.20, px.x);
				c = mix(mix(c, stone, 0.65), wood * 1.7, board);
				c = mix(c, w, open_);
				e = g * open_;
				bare = (1.0 - open_) * (1.0 - board);
				float dots = bar(m.y, 3.90, 4.02, px.y) * bar(x, 0.9, 5.6, px.x) * step(0.55, id); // a thin line of light on the board
				e += vec3(1.0, 0.74, 0.45) * dots * mix(0.12, 1.1, night);
				if (fract(id * 7.0) < 0.45) { // a cloth of one colour, let down over the glass
					float sag = 2.95 + 0.03 * sin(m.x * 4.8);
					float cloth = bar(x, 0.36, 6.14, px.x) * bar(m.y, sag, 3.62, px.y);
					vec3 dye = fract(id * 23.0) < 0.35 ? vec3(0.24, 0.045, 0.040) : (fract(id * 23.0) < 0.7 ? vec3(0.035, 0.085, 0.060) : vec3(0.42, 0.38, 0.31));
					c = mix(c, dye * (0.80 + 0.22 * sin(m.x * 9.7)) * mix(0.72, 1.12, smoothstep(2.95, 3.6, m.y)), cloth);
					e *= 1.0 - cloth;
					bare *= 1.0 - cloth;
					shade = mix(shade, 1.0, cloth);
					e *= 1.0 - 0.45 * bar(m.y, 2.4, 2.95, 0.12) * open_;
				}
				shade *= 0.62 + 0.38 * smoothstep(0.0, 0.8, m.y); // where the wall meets the street
				shade *= 0.72 + 0.28 * smoothstep(4.72, 4.25, m.y);
			} else {
				float w = 2.7, i = floor(m.x / w), x = m.x - i * w, id = h1(vec2(i, fl) + cc.rg * 40.0);
				vec4 hole = kind < 0.5 ? vec4(0.70, 0.72, 2.00, 2.78) : vec4(0.48, 0.62, 2.22, 2.62);
				float open_ = mix(box(vec2(x, y), hole, px), 0.36, far);
				float rim = box(vec2(x, y), hole + vec4(-0.14, 0.0, 0.14, 0.18), px) * (1.0 - open_) * (1.0 - far);
				float sill = box(vec2(x, y), vec4(hole.x - 0.20, hole.y - 0.15, hole.z + 0.20, hole.y), px) * (1.0 - far);
				vec2 q = vec2(x, y) + in_ * 0.20;
				vec3 g = vec3(0.0); vec3 wo = vec3(0.0);
				float lit = step(1.0 - 0.45 * night, id) * night;
				if (q.x < hole.x || q.x > hole.z || q.y > hole.w || q.y < hole.y) { wo = stone * 0.62; } // the thickness of the wall
				else {
					vec2 u = (q - hole.xy) / (hole.zw - hole.xy), s = hole.zw - hole.xy;
					float bars = max(1.0 - box(u, vec4(0.055 / s.x, 0.055 / s.y, 1.0 - 0.055 / s.x, 1.0 - 0.055 / s.y), px / s), max(bar(u.x, 0.5 - 0.030 / s.x, 0.5 + 0.030 / s.x, px.x / s.x), bar(u.y, 0.70, 0.70 + 0.045 / s.y, px.y / s.y)));
					bars = mix(bars, 0.2, far);
					vec3 in2 = near ? room(vec2(q.x, q.y), vec2(w, tall - 0.3), 4.0, ray, id, 0.0, lit) : vec3(0.05, 0.055, 0.06) * day + vec3(1.0, 0.70, 0.40) * lit * 0.55;
					float drawn = step(0.45, fract(id * 31.0)); // curtains at both sides, or a blind half down
					float cloth = fract(id * 47.0) < 0.6 ? step(0.5 - 0.5 * (0.35 + 0.4 * fract(id * 19.0)), abs(u.x - 0.5)) : step(1.0 - 0.6 * fract(id * 19.0), u.y);
					vec3 dye = mix(vec3(0.44, 0.42, 0.37), vec3(0.34, 0.27, 0.21), fract(id * 71.0)) * (0.82 + 0.18 * sin(q.x * 46.0));
					in2 = mix(in2, dye * (0.42 * day + 0.75 * lit), cloth * drawn * (1.0 - far));
					vec3 bent = normalize(n3 + T * (id - 0.5) * 0.05);
					g = mix(in2, mirror(reflect(-v, bent)), clamp((0.16 + fres) * mix(1.0, 0.5, night), 0.0, 1.0)) * (1.0 - bars);
					wo = metal * bars;
				}
				vec2 sq = q + st.xy / max(st.z, 0.05) * 0.20; // does the sun reach this far in?
				float lit_ = st.z > 0.0 ? box(sq, hole, vec2(0.012)) : 1.0;
				shade = mix(1.0, 0.30 + 0.70 * lit_, open_ * (1.0 - far));
				c = mix(c, stone, max(rim * (skin == 1.0 || kind < 0.6 ? 1.0 : 0.0), sill));
				c = mix(c, wo, open_);
				e = g * open_;
				bare = (1.0 - open_) * (1.0 - 0.6 * max(rim, sill));
				shade *= 1.0 - 0.45 * box(vec2(x, y), vec4(hole.x - 0.20, hole.y - 0.34, hole.z + 0.20, hole.y - 0.15), vec2(0.03, 0.09)) * (1.0 - far);
				// rain has run down from the ends of the sill
				float streak = box(vec2(x, y), vec4(hole.x - 0.25, -0.5, hole.z + 0.25, hole.y - 0.15), vec2(0.10)) * smoothstep(0.42, 0.66, texture(noise, vec2(m.x * 0.42, m.y * 0.015)).r);
				c *= 1.0 - 0.22 * streak * bare;
				c *= mix(1.0, 0.80, bar(m.y, 4.70, 5.6, 0.5) * bare);
			}
			at = m;
		}
		c *= mix(1.0, 0.84 + 0.30 * mid, bare);
	} else if (k > 0.45 && k < 0.55) { // round tiles
		float row = m.y / 0.42;
		vec2 q = vec2(m.x / 0.46 + 0.5 * mod(floor(row), 2.0), fract(row));
		float fade = clamp(1.3 - fwidth(row) * 2.2, 0.0, 1.0);
		vec2 u = vec2(fract(q.x) - 0.5, q.y);
		float edge = smoothstep(0.0, 0.18, q.y - u.x * u.x);
		c *= mix(0.98, (0.80 + 0.34 * h1(vec2(floor(q.x), floor(row)))) * (0.50 + 0.50 * edge) * (0.88 + 0.22 * q.y), fade);
		rough = 0.6;
	} else if (k > 0.55 && k < 0.65) { // gilded metal
		c = cc.rgb * 0.30;
		vec3 r = mirror(reflect(-v, n3));
		e = cc.rgb * (r * 0.45 + 0.05) * (0.25 + 0.75 * day);
		bare = 0.0;
		rough = 0.35;
		SPECULAR = 0.8;
	} else if (k > 0.65 && k < 0.75) { // boards
		float b = m.y / 0.24, fade = clamp(1.3 - fwidth(b) * 2.0, 0.0, 1.0);
		c *= mix(1.0, (0.80 + 0.34 * h1(vec2(floor(b), 3.0))) * (0.62 + 0.38 * smoothstep(0.0, 0.10, fract(b))) * (0.85 + 0.3 * texture(noise, vec2(m.x * 0.05, m.y * 1.3)).r), fade);
	} else if (k > 0.08 && k < 0.115) { // blocks of stone
		skin = 2.0; size = 3.2; at = m;
	} else if (k > 0.015 && k < 0.045) {
		skin = 8.0; size = 1.6; at = m;
	} else { // everything plain is cast or cut stone; what looks up is granite or roofing felt
		skin = side ? 3.0 : 6.0;
		size = side ? 3.5 : 2.0;
	}
	if (bare > 0.02) {
		vec4 s = texture(surf, vec3(at / size, skin));
		vec2 g = (s.rg * 2.0 - 1.0) * bare * 1.1;
		n3 = normalize(n3 + T * g.x + B * g.y);
		c *= mix(1.0, s.b * 2.0, bare);
		rough = mix(rough, s.a, bare);
		// soot and dust gather in patches, the lower part of a wall is darker
		c *= mix(1.0, (0.82 + 0.36 * big) * (side ? 0.90 + 0.10 * smoothstep(0.0, 5.0, wp.y) : 1.0), bare);
	}
	if (side && k < 0.95) { // the lower and the narrower, the less sky
		vec2 g = abs(mod(wp.xz + 23.0, 46.0) - 23.0);
		float alley = facade && k > 0.35 ? smoothstep(13.75, 13.0, max(g.x, g.y)) : 0.0;
		float low = smoothstep(16.0, 0.0, wp.y);
		shade *= 1.0 - 0.60 * alley * (0.45 + 0.55 * low) - 0.16 * low * (1.0 - alley);
		if (night > 0.5 && wp.y < 11.0) { // the lamps at the corners reach the walls
			vec3 l = vec3(17.1, 6.6, 15.2) - vec3(g.x, wp.y, g.y);
			vec2 s = sign(mod(wp.xz + 23.0, 46.0) - 23.0);
			float d2 = dot(l, l);
			e += c * vec3(1.0, 0.66, 0.34) * max(dot(vec3(n3.x * s.x, n3.y, n3.z * s.y), l) / sqrt(d2), 0.0) * 60.0 / (10.0 + d2 * 1.4) * smoothstep(0.6, 1.0, night) * step(max(abs(wp.x), abs(wp.z)), 300.0) * shade;
		}
	}
	ALBEDO = c * mix(shade, 1.0, 0.25);
	AO = shade * mix(0.62, 1.0, n3.y * 0.5 + 0.5);
	EMISSION = e;
	ROUGHNESS = clamp(rough, 0.1, 1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(n3, 0.0)).xyz);
}
