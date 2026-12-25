shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = vec3(0.006, 0.006, 0.010);
	for (int i = 0; i < 3; i++) { vec3 ti = i == 0 ? vec3(0.13, 0.14, 0.17) : (i == 1 ? vec3(0.03, 0.09, 0.30) : vec3(0.24, 0.095, 0.02)); float r = length((w.xy - vec2(float(i - 1) * 3.3, 1.3)) * vec2(1.0, 0.75)); c += ti * 0.75 * exp(-r * r * 0.75); }
	ALBEDO = c;
}
