shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled;
// A torn archway that stands on the ground, as wide at the foot as in the middle: one walks in.
// The other side is only a picture, so an open gate costs two triangles.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D view : source_color, filter_linear;
uniform vec3 deep = vec3(0.10, 0.004, 0.02);
uniform vec3 fire = vec3(1.3, 0.13, 0.05);
uniform vec3 rim = vec3(3.0, 0.75, 0.22);
uniform float grow = 1.0; // 0 closed, 1 wide open

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	const float SPRING = 0.10; // below this the sides go straight down
	float low = p.y - SPRING;
	float a, r;
	if (low < 0.0) {
		vec2 q = vec2(p.x, low / (1.0 + SPRING));
		a = atan(q.y, q.x); r = length(q);
	} else { // the rim runs on without a seam
		a = p.x > 0.0 ? low * 1.3 : -3.14159 - low * 1.3;
		r = abs(p.x) * (1.0 - 0.06 * low);
	}
	float e = texture(noise, vec2(a * 0.32, TIME * 0.03)).r * 0.20 + texture(noise, vec2(a * 0.95 + 0.4, TIME * 0.05)).r * 0.10;
	float k = r / max(grow, 0.02) + e; // 1 at the torn rim
	if (k > 1.0) discard;
	float s = smoothstep(0.66, 1.0, k) * 1.6;
	s *= 1.0 - smoothstep(-0.2, 0.7, p.y); // the picture stands upright where one walks in
	vec2 q = mat2(vec2(cos(s), sin(s)), vec2(-sin(s), cos(s))) * p;
	vec3 c = texture(view, 0.5 + q * 0.5).rgb * 1.25;
	float sw = texture(noise, vec2(a * 0.48 + r * 0.9 - TIME * 0.05, r * 0.7 - TIME * 0.10)).r;
	c = mix(c, mix(deep, fire, smoothstep(0.40, 0.72, sw)), smoothstep(0.66, 0.92, k));
	c += rim * smoothstep(0.90, 0.995, k);
	c += rim * 0.55 * smoothstep(0.90, 1.0, p.y) * (0.6 + 0.8 * sw); // light spills over the threshold
	ALBEDO = c;
}
