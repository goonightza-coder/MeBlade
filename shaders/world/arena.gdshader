shader_type spatial;
// The ring where a lord waits: old stone with a star of light cut into it.
#include "res://shaders/world/soft.gdshaderinc"
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 hue = vec3(1.0, 0.4, 0.1);
uniform float size = 9.0;

float ln(float x, float w) {
	float f = fwidth(x) + 0.001;
	return 1.0 - smoothstep(w - f, w + f, abs(x));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p), a = atan(p.y, p.x);
	if (r > 1.0) discard;
	float g = max(ln(r - 0.60, 0.008), max(ln(r - 0.47, 0.006), ln(r - 0.20, 0.005)));
	float s = abs(mod(a + PI / 8.0, PI / 4.0) - PI / 8.0); // eight rays
	float len = mod(floor((a + PI / 8.0) / (PI / 4.0)), 2.0) < 0.5 ? 0.46 : 0.30;
	g = max(g, ln(s * r - (len - r) * 0.10, 0.011) * step(r, len));
	float cell = fract(a / TAU * 40.0); // letters nobody can read
	g = max(g, step(0.50, r) * step(r, 0.57) * step(0.30, cell) * step(cell, 0.62) * step(0.35, fract(sin(floor(a / TAU * 40.0) * 91.7) * 43758.5)));
	vec3 c = texture(stone, p * size * 0.09).rgb * vec3(0.50, 0.46, 0.50);
	c *= 1.0 - 0.55 * max(ln(r - 0.98, 0.02), ln(r - 0.72, 0.006));
	ALBEDO = c;
	ROUGHNESS = 0.8;
	EMISSION = hue * g * 1.5 + hue * 0.035 * smoothstep(0.8, 0.0, r);
}
