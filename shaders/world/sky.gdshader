shader_type sky;
// One sky for every map: colours come from outside, "wound" is the red light of an open gate.
uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec3 low = vec3(0.85, 0.36, 0.16);
uniform vec3 mid = vec3(0.20, 0.17, 0.36);
uniform vec3 high = vec3(0.018, 0.035, 0.13);
uniform vec3 cloud_lit = vec3(0.80, 0.33, 0.22);
uniform vec3 cloud_dark = vec3(0.07, 0.07, 0.15);
uniform vec3 sun = vec3(1.0, 0.45, 0.15);
uniform vec4 moon = vec4(0.0, 0.4, -1.0, 0.0); // where it hangs and how big it is; 0 = none
uniform vec3 moon_tint = vec3(1.0, 0.22, 0.10);
uniform float stars = 0.0;
uniform float heap = 0.0; // clouds piled up on the horizon, 0 = none
uniform float tidy = 0.0;
uniform float real = 0.0; // 1 = clouds as they are: ragged, thin at the rim, dark below
uniform float wound = 0.0;
uniform vec3 sun_at = vec3(-0.75, 0.32, -0.55); // where the sun stands
uniform vec3 wound_tint = vec3(1.0, 1.0, 1.0);

float fb(vec2 p) {
	return texture(noise, p).r * 0.62 + texture(noise, p * 2.7 + 0.31).r * 0.38;
}

void sky() {
	float y = EYEDIR.y;
	vec3 c = mix(low, mid, smoothstep(-0.02, 0.22, y));
	c = mix(c, high, smoothstep(0.14, 0.6, y));
	vec3 bad = mix(vec3(0.27, 0.060, 0.045), vec3(0.055, 0.028, 0.085), smoothstep(-0.02, 0.30, y));
	bad = mix(bad, vec3(0.010, 0.010, 0.040), smoothstep(0.2, 0.7, y));
	float a = acos(clamp(dot(EYEDIR, normalize(sun_at)), -1.0, 1.0));
	float lit = exp(-a * 2.2);
	vec2 cp = EYEDIR.xz / (max(y, 0.0) + 0.16) * 0.075 + 0.13;
	float n = fb(cp);
	if (real > 0.5) {
		vec2 u = EYEDIR.xz / (max(y, 0.0) + 0.11) * 0.050 + vec2(0.31, 0.12) + TIME * vec2(0.00030, 0.00012);
		vec2 s = normalize(sun_at.xz + 0.0001) * 0.014;
		float far = smoothstep(0.02, 0.30, y);
		float big = texture(noise, u * 0.62).r;
		float a1 = texture(noise, u * 1.7 + 0.2).r, a2 = texture(noise, u * 4.3 + 0.5).r, a3 = texture(noise, u * 10.7).r;
		float m = big * 0.52 + a1 * 0.27 + a2 * 0.14 * (0.4 + 0.6 * far) + a3 * 0.07 * far;
		float t = texture(noise, (u + s) * 0.62).r * 0.52 + texture(noise, (u + s) * 1.7 + 0.2).r * 0.27 + texture(noise, (u + s * 0.6) * 4.3 + 0.5).r * 0.14 + 0.035;
		float body = smoothstep(0.540, 0.640, m);
		float light_ = clamp(0.62 + (m - t) * 5.5 - 0.55 * smoothstep(0.56, 0.70, m), 0.0, 1.0);
		vec3 cl = mix(cloud_dark, cloud_lit, light_);
		cl += sun * lit * (1.0 - body) * 0.8; // thin rims let the sun through
		cl = mix(low, cl, smoothstep(0.0, 0.22, y) * 0.85 + 0.15);
		c = mix(c, cl, body * smoothstep(0.015, 0.13, y) * 0.95);
		float veil_ = texture(noise, vec2(u.x * 0.9 + u.y * 0.5, u.y * 3.1 - u.x) * 0.5 + 0.7).r; // high ice clouds
		c = mix(c, cloud_lit, smoothstep(0.55, 0.82, veil_) * 0.10 * smoothstep(0.10, 0.40, y) * (1.0 - body));
	} else if (tidy > 0.5) { // small bright clouds with crisp upper rims
		float big = texture(noise, cp * 0.55 + 0.2).r;
		float m = big * 0.55 + texture(noise, cp * 1.9).r * 0.30 + texture(noise, cp * 5.3 + 0.6).r * 0.15;
		float t = texture(noise, (cp + vec2(-0.02, -0.014)) * 1.9).r * 0.30 + texture(noise, (cp + vec2(-0.02, -0.014)) * 5.3 + 0.6).r * 0.15 + texture(noise, (cp + vec2(-0.02, -0.014)) * 0.55 + 0.2).r * 0.55;
		vec3 cl = mix(cloud_dark, cloud_lit, clamp(0.72 + (m - t) * 8.0, 0.0, 1.0));
		cl += sun * lit * (0.25 + 0.9 * smoothstep(0.66, 0.56, m)) * 0.55; // rims burn near the sun
		c = mix(c, cl, smoothstep(0.545, 0.60, m) * smoothstep(0.05, 0.25, y) * 0.92);
	} else {
		float toward = fb(cp + vec2(-0.012, -0.009)); // the same cloud a step nearer to the sun
		vec3 cl = mix(cloud_dark, cloud_lit, clamp(0.62 + (n - toward) * 9.0 - smoothstep(0.55, 0.75, n) * 0.35, 0.0, 1.0));
		c = mix(c, cl, smoothstep(0.50, 0.56, n) * smoothstep(0.02, 0.16, y) * 0.88);
	}
	if (heap > 0.0 && y < heap * 1.35) {
		float az = atan(EYEDIR.x, EYEDIR.z) / 6.2831853;
		for (int i = 0; i < 2; i++) { // the far row first
			float k = float(i);
			float puff = texture(noise, vec2(az * (13.0 + 5.0 * k), y * 2.2 + 0.4 * k)).r;
			float fine = texture(noise, vec2(az * (31.0 + 8.0 * k), y * 7.0 - 0.2)).r;
			float an = az * 6.2831853;
			float hill = 0.46 + 0.25 * sin(an * 3.0 + 1.0 + k * 2.1) + 0.17 * sin(an * 7.0 + 2.3 - k) + 0.13 * sin(an * 13.0 + k * 4.0);
			float rise = heap * (1.0 - 0.45 * k) * clamp(hill, 0.0, 1.0);
			float d = rise + (puff - 0.5) * 0.26 * smoothstep(0.0, 0.12, rise) + (fine - 0.5) * 0.030 - y;
			float m = smoothstep(0.0, 0.010, d) * step(0.02, rise);
			vec3 body = mix(cloud_lit * (1.06 - 0.10 * k), cloud_dark, smoothstep(0.03, 0.16, d + (puff - 0.5) * 0.12));
			body += sun * lit * smoothstep(0.05, 0.0, d) * 0.5;
			body = mix(body, low, smoothstep(0.10, -0.01, y) * 0.75);
			c = mix(c, body, m * 0.94);
		}
	}
	bad = mix(bad, mix(vec3(0.26, 0.05, 0.04), vec3(0.016, 0.012, 0.028), smoothstep(0.48, 0.68, n)), smoothstep(0.38, 0.6, n) * smoothstep(0.0, 0.12, y) * 0.9);
	if (stars > 0.0 && y > 0.02) {
		vec3 e = EYEDIR * 70.0;
		vec3 i = floor(e);
		float s = fract(sin(dot(i, vec3(12.99, 78.23, 37.72))) * 43758.55);
		c += vec3(0.8, 0.9, 1.0) * step(0.965, s) * smoothstep(0.42, 0.05, length(fract(e) - 0.5)) * (s - 0.955) * 26.0 * stars * smoothstep(0.62, 0.45, n) * smoothstep(0.02, 0.25, y);
	}
	if (moon.w > 0.0) {
		vec3 m = normalize(moon.xyz);
		float d = acos(clamp(dot(EYEDIR, m), -1.0, 1.0));
		vec3 mx = normalize(cross(vec3(0.0, 1.0, 0.0), m));
		vec2 u = vec2(dot(EYEDIR, mx), dot(EYEDIR, cross(m, mx)));
		float disc = 1.0 - smoothstep(moon.w - 0.003, moon.w + 0.002, d);
		c += moon_tint * exp(-max(d - moon.w, 0.0) * 6.0) * 0.26 * (1.0 - disc);
		c = mix(c, mix(moon_tint * 0.40, moon_tint * vec3(0.95, 1.1, 1.0), smoothstep(0.35, 0.62, fb(u * 0.9 + 0.2))) * (0.75 + 0.5 * smoothstep(-moon.w, moon.w, u.y)), disc);
	}
	c += sun * (exp(-a * 3.2) * 0.42 + exp(-a * 14.0) * 0.7 + smoothstep(0.050, 0.040, a) * 2.2);
	COLOR = mix(c, bad * wound_tint, wound);
}
