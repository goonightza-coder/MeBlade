shader_type spatial;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = vec3(0.022, 0.022, 0.030);
	float k = 0.0;  
	vec3 e = vec3(0.0);
	for (int i = 0; i < 3; i++) { vec3 ti = i == 0 ? vec3(0.30, 0.32, 0.37) : (i == 1 ? vec3(0.05, 0.16, 0.50) : vec3(0.62, 0.27, 0.05)); float r = length((w.xz - vec2(float(i - 1) * 1.45, 0.0)) * vec2(1.0, 1.0)); e += ti * (0.55 * smoothstep(0.012, 0.0, abs(r - 0.72)) + 0.25 * smoothstep(0.008, 0.0, abs(r - 0.66)) + 0.10 * smoothstep(0.75, 0.0, r)); }
	ALBEDO = c; ROUGHNESS = 0.75; SPECULAR = 0.08; EMISSION = e * 1.6;
	float f = smoothstep(7.0, 2.0, length(w.xz)); ALBEDO *= f; SPECULAR *= f;
}
