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
uniform float wound = 0.0;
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
	float n = fb(EYEDIR.xz / (max(y, 0.0) + 0.16) * 0.075 + 0.13);
	c = mix(c, mix(cloud_lit, cloud_dark, smoothstep(0.45, 0.66, n)), smoothstep(0.46, 0.66, n) * smoothstep(0.0, 0.10, y) * 0.8);
	bad = mix(bad, mix(vec3(0.26, 0.05, 0.04), vec3(0.016, 0.012, 0.028), smoothstep(0.48, 0.68, n)), smoothstep(0.38, 0.6, n) * smoothstep(0.0, 0.12, y) * 0.9);
	float a = acos(clamp(dot(EYEDIR, normalize(vec3(-0.75, 0.32, -0.55))), -1.0, 1.0));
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
	c += sun * exp(-a * 4.0) * 0.5;
	COLOR = mix(c, bad * wound_tint, wound);
}
