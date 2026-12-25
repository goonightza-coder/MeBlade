shader_type canvas_item;
// speed lines and a coloured rim over the whole picture for the biggest moments
uniform vec4 col : source_color = vec4(1.0); uniform float k = 0.0; uniform float lines = 1.0; uniform vec2 at = vec2(0.5); uniform float asp = 1.78;
float hs(float n) { return fract(sin(n * 91.345) * 47453.545); }
void fragment() {
	vec2 q = (UV - at) * vec2(asp, 1.0); float r = length(q); float a = (atan(q.y, q.x) / 6.2832 + 0.5) * 90.0; float i = floor(a); float j = floor(TIME * 18.0);
	float s = hs(i + j * 0.7); float w = abs(fract(a) - 0.5) * 2.0; float l = step(0.62, s) * smoothstep(0.9, 0.2, w) * smoothstep(0.42 + 0.35 * hs(i + 3.0), 1.05, r) * lines;
	float v = smoothstep(0.45, 1.15, r) * 0.55; COLOR = vec4(mix(col.rgb * 0.8, vec3(1.0), l * 0.6), clamp(l * 0.75 + v, 0.0, 1.0) * k);
}
