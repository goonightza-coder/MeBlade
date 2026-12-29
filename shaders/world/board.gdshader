shader_type spatial;
// Boards of light over the shops: a clear colour and symbols, never a word. UV = cells of the board, COLOR.a = its first symbol.
uniform sampler2D signs : repeat_disable, filter_linear_mipmap;
uniform float night = 0.0;
varying flat vec4 cc;
void vertex() { cc = COLOR; }
void fragment() {
	vec2 f = fract(UV), i = floor(UV);
	int s = int(cc.a * 32.0 + 0.5) + int(i.y) * 2;
	int[] pick = {4, 5, 6, 7, 12, 13}; // cup, flower, bowl, book, present, houses
	int k = pick[s % 6];
	vec2 cell = vec2(float(k % 4), float(k / 4));
	vec2 u = clamp((f - 0.5) * 1.18 + 0.5, 0.02, 0.98);
	float m = textureGrad(signs, (cell + u) / 4.0, dFdx(UV) * 0.295, dFdy(UV) * 0.295).a;
	vec3 c = cc.rgb * (0.80 + 0.28 * f.y);
	c = mix(c, vec3(1.0, 0.98, 0.94), m);
	if (!FRONT_FACING) { c = vec3(0.02); }
	ALBEDO = c * 0.55;
	EMISSION = c * mix(0.22, 1.05, night);
	ROUGHNESS = 0.35;
}
