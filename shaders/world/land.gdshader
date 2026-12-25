shader_type spatial;
// Open ground: forest floor, dunes or the bed of the sea. COLOR.r = trodden path, COLOR.g = the second kind of ground.
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 one = vec3(0.10, 0.14, 0.07);
uniform vec3 two = vec3(0.20, 0.24, 0.10);
uniform vec3 path = vec3(0.30, 0.22, 0.15);
uniform float ripple = 0.0; // wind marks in sand
uniform float caustic = 0.0; // light through water
uniform float paved = 0.0;
varying vec3 p;
varying vec4 cc;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	cc = COLOR;
}

void fragment() {
	float n = texture(noise, p.xz * 0.017).r, m = texture(noise, p.xz * 0.093).r, f = texture(noise, p.xz * 0.51).r;
	vec3 c = mix(one, two, smoothstep(0.38, 0.62, n * 0.6 + m * 0.4 + (cc.g - 0.5) * 0.5)) * (0.58 + 0.84 * f);
	if (ripple > 0.0) {
		float w = sin(p.x * 3.1 + p.z * 1.7 + m * 11.0 + n * 16.0);
		c *= 1.0 + 0.13 * w * ripple * (1.0 - clamp(fwidth(p.x * 3.1) * 0.6, 0.0, 1.0));
	}
	float t = smoothstep(0.35, 0.62, cc.r + (m - 0.5) * 0.45);
	vec3 way = mix(path * (0.62 + 0.76 * f), texture(stone, p.xz * 0.16).rgb * path * 2.6, paved);
	c = mix(c, way, t);
	if (caustic > 0.0) {
		float a = texture(noise, p.xz * 0.055 + vec2(TIME * 0.011, TIME * 0.007)).r, b = texture(noise, p.xz * 0.071 - vec2(TIME * 0.009, -TIME * 0.012)).r;
		float s = 1.0 - smoothstep(0.0, 0.055, abs(a - b));
		c *= 1.0 + s * 1.7 * caustic;
		EMISSION = vec3(0.10, 0.34, 0.36) * s * 0.20 * caustic;
	}
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
