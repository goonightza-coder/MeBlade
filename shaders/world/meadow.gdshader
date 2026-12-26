shader_type spatial;
// Soft hills: grass in two greens with drifts of flowers, cobbled ways, sand at the water, warm rock where it is steep.
// COLOR.r = trodden path
#include "res://shaders/world/soft.gdshaderinc"
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 one = vec3(0.105, 0.235, 0.045);
uniform vec3 two = vec3(0.255, 0.385, 0.070);
uniform vec3 path = vec3(0.45, 0.38, 0.33);
uniform vec3 rock = vec3(0.42, 0.36, 0.36);
uniform vec3 sand = vec3(0.56, 0.47, 0.34);
uniform vec3 bloom_a = vec3(0.95, 0.55, 0.66);
uniform vec3 bloom_b = vec3(0.92, 0.80, 0.45);
uniform float shore = 1.0;
uniform float trail = 0.0; // 1 = the way is trodden snow, not cobbles
uniform vec3 oasis = vec3(0.0); // x, z, radius: green in the middle of the sand
uniform vec3 lush = vec3(0.21, 0.33, 0.07);
uniform float caustic = 0.0; // light through water
uniform float snow = 0.0; // 1 = snow: ripples and drifts of the wind, a glitter in the sun
varying vec3 p;
varying vec4 cc;

float h1(vec2 q) { return fract(sin(dot(q, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	cc = COLOR;
}

// How high the wind has heaped the snow: long drifts across the wind, small ripples on them.
float heaped(vec2 q, float bend, float lod) {
	vec2 w = vec2(q.x * 0.80 + q.y * 0.60, q.y * 0.80 - q.x * 0.60);
	return textureLod(noise, vec2(w.x * 0.075 + bend * 0.25, w.y * 0.030), max(lod - 2.5, 0.0)).r * 0.44 + textureLod(noise, vec2(w.x * 0.42 + bend * 0.9, w.y * 0.15), lod).r * 0.17;
}

void fragment() {
	float n = texture(noise, p.xz * 0.011).r, m = texture(noise, p.xz * 0.060).r, f = texture(noise, p.xz * 0.43).r;
	vec3 up = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 c = mix(one, two, smoothstep(0.32, 0.68, n * 0.65 + m * 0.35)) * (0.86 + 0.28 * f);
	if (oasis.z > 0.0) c = mix(c, lush * (0.80 + 0.40 * f), smoothstep(oasis.z + 7.0, oasis.z - 5.0, length(p.xz - oasis.xy) + (n - 0.5) * 40.0 + (m - 0.5) * 16.0));
	// drifts of small flowers, seen from afar as a tint
	float drift = smoothstep(0.54, 0.64, texture(noise, p.xz * 0.019 + 0.37).r);
	vec2 q = p.xz * 2.3, i = floor(q);
	vec2 o = fract(q) - 0.5 - (vec2(h1(i), h1(i + 7.1)) - 0.5) * 0.6;
	float fine = clamp(1.5 - fwidth(q.x) * 2.2, 0.0, 1.0);
	float dot_ = mix(0.20, smoothstep(0.17, 0.12, length(o)) * step(0.30, h1(i + 3.3)), fine) * drift;
	c = mix(c, mix(bloom_a, bloom_b, step(0.5, texture(noise, p.xz * 0.008 + 0.7).r)), dot_ * 0.85);
	// cobbles: rounded stones, no two alike
	float on = smoothstep(0.40, 0.56, cc.r + (m - 0.5) * 0.25);
	vec2 u = p.xz / vec2(0.62, 0.50);
	u.x += 0.5 * mod(floor(u.y), 2.0) + (f - 0.5) * 0.25;
	float far = clamp(fwidth(p.z) * 3.6 - 0.2, 0.0, 1.0);
	if (on > 0.0) { // worked out only where there is a way
		vec2 g = abs(fract(u) - 0.5);
		float gap = smoothstep(0.36, 0.48, length(max(g - 0.22, 0.0)) + 0.22);
		vec3 way = path * mix((0.82 + 0.34 * h1(floor(u))) * (1.0 - 0.42 * gap), 0.93, far) * (0.92 + 0.16 * n);
		way = mix(way, path * (0.90 + 0.22 * f) * (0.86 + 0.20 * m), trail);
		c = mix(c, way, on);
	}
	// rock, only where it is steep. The level of detail is given by hand: inside an "if" the card cannot find it.
	float steep = smoothstep(0.80, 0.66, up.y + (m - 0.5) * 0.16);
	float lod = log2(max(length(fwidth(p)) * 0.085 * float(textureSize(noise, 0).x), 1.0));
	if (steep > 0.0) {
		float band = textureLod(noise, vec2(p.x * 0.010 + p.z * 0.012, p.y * 0.085 + n * 0.25), lod).r;
		vec3 r = rock * mix(0.66, 1.22, smoothstep(0.36, 0.62, band)) * (0.88 + 0.24 * f);
		r = mix(r, two * 0.9, smoothstep(0.58, 0.66, textureLod(noise, vec2(p.x + p.z, p.y * 0.5) * 0.05, lod).r) * 0.55);
		c = mix(c, r, steep);
	}
	if (snow > 0.0) { // the ground itself stays smooth; its slope is bent here, and the hollows are a little deeper in colour
		float l = log2(max(length(fwidth(p)) * 0.42 * float(textureSize(noise, 0).x), 1.0));
		float h = heaped(p.xz, n, l), e = 0.22;
		vec2 s = vec2(h - heaped(p.xz + vec2(e, 0.0), n, l), h - heaped(p.xz + vec2(0.0, e), n, l)) / e;
		float k = snow * (1.0 - steep) * (1.0 - 0.45 * on);
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(s.x, 0.0, s.y, 0.0)).xyz * 1.15 * k);
		c *= mix(vec3(1.0), mix(vec3(0.80, 0.87, 0.95), vec3(1.10, 1.07, 1.04), smoothstep(0.20, 0.40, h)) * (0.90 + 0.20 * textureLod(noise, p.xz * 1.7, l + 2.0).r), k);
		c *= 1.0 + clamp(dot(s, vec2(-0.75, -0.55)) * 0.55, -0.20, 0.20) * k; // seen in the shade too, where no sun shows the slope
		vec2 a = p.xz * 9.0;
		float star = step(0.985, h1(floor(a))) * smoothstep(0.32, 0.10, length(fract(a) - 0.5)) * clamp(1.3 - fwidth(a.x) * 1.6, 0.0, 1.0);
		c += star * step(0.45, fract(h1(floor(a) + 5.0) + dot(VIEW, vec3(2.1, 3.3, 1.7)))) * 0.75 * k;
	}
	c = mix(c, sand * (0.92 + 0.16 * f), smoothstep(shore + 0.7, shore - 0.4, p.y + (m - 0.5) * 1.2) * (1.0 - steep));
	c = mix(c, vec3(0.05, 0.20, 0.22), smoothstep(-0.5, -4.0, p.y));
	if (caustic > 0.0) {
		vec2 z = p.xz + p.y * 0.6;
		float w = 1.0 - smoothstep(0.0, 0.05, abs(texture(noise, z * 0.045 + vec2(TIME * 0.010, TIME * 0.006)).r - texture(noise, z * 0.060 - vec2(TIME * 0.008, -TIME * 0.010)).r));
		c *= 1.0 + w * caustic;
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
}
