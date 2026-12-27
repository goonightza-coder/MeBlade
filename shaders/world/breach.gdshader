shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// The broken air of a break. COLOR.a: 0 a plate of air, 0.5 the depth behind it, 1 a line of light.
// UV.y = 0 in the middle, 1 at the edge. UV2 = the point it grows from.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
instance uniform float grow = 1.0;
varying vec3 o;
varying float kind;

void vertex() {
	kind = COLOR.a;
	o = VERTEX;
	float g = clamp(grow, 0.0, 1.0);
	if (kind < 0.25) { // plates are thrown out of the wound and then hang there
		float k = smoothstep(0.15 + 0.35 * UV.x, 0.60 + 0.40 * UV.x, g);
		vec3 mid = vec3(UV2, 0.0);
		vec3 e = VERTEX - mid;
		float a = (1.0 - k) * 4.0 + 0.16 * sin(TIME * 0.7 + UV.x * 40.0);
		e.xy = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * e.xy;
		mid.x *= k;
		mid.y += 0.16 * sin(TIME * 0.9 + UV.x * 25.0);
		VERTEX = mid + e * k;
	} else {
		float k = kind > 0.75 ? smoothstep(UV.x * 0.55, UV.x * 0.55 + 0.45, g) : smoothstep(0.0, 0.55, g);
		VERTEX = mix(vec3(UV2.x, UV2.y * k, 0.0), VERTEX, k);
	}
}

void fragment() {
	vec3 c;
	if (kind > 0.75) {
		float p = texture(noise, vec2(o.x + o.z, o.y) * 0.09 - vec2(0.0, TIME * 0.22)).r;
		c = mix(vec3(0.85, 0.02, 0.03), vec3(2.5, 0.26, 0.17), smoothstep(0.30, 0.66, p)) * (1.0 - 0.45 * UV.x);
	} else if (kind > 0.25) { // two veils of ember light, the farther one moves less as one walks past
		vec3 v = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
		float side = dot(normalize(vec3(MODEL_MATRIX[0].xyz)), v);
		float a = texture(noise, vec2(o.x - side * 0.9, o.y) * 0.13 + vec2(TIME * 0.02, -TIME * 0.05)).r;
		float b = texture(noise, vec2(o.x - side * 2.6, o.y) * 0.075 + vec2(-TIME * 0.015, -TIME * 0.03)).r;
		c = mix(vec3(0.010, 0.0, 0.005), vec3(0.15, 0.002, 0.012), smoothstep(0.42, 0.72, a));
		c += vec3(0.62, 0.03, 0.02) * smoothstep(0.62, 0.80, b) * 0.55;
		c += vec3(1.5, 0.07, 0.05) * pow(UV.y, 5.0) + vec3(0.20, 0.004, 0.012) * UV.y * UV.y;
	} else {
		float f = texture(noise, o.xy * 0.21 + UV.x).r;
		c = mix(vec3(0.030, 0.006, 0.016), vec3(0.13, 0.010, 0.026), f) + vec3(0.17, 0.05, 0.075) * smoothstep(0.60, 0.64, fract(o.x * 0.35 + o.y * 0.5 + UV.x));
		c += vec3(1.7, 0.10, 0.07) * smoothstep(0.88, 0.97, UV.y);
	}
	ALBEDO = c;
}
