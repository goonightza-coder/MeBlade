shader_type spatial;
// cut stones and eyes. A stone has no real refraction: the bent view ray is bounced off made-up back facets and looks up a small studio.
// Vertex colour: r light, g row of the table, b tint
//NEAR
#include "res://shaders/fig.gdshaderinc"
uniform sampler2D pal : filter_nearest, repeat_disable;
instance uniform float heat : instance_index(0) = 1.0;
instance uniform vec3 iris : instance_index(5) = vec3(0.1, 0.04, 0.01);
varying flat vec4 col; varying flat vec4 kk;
void vertex() { int r = int(COLOR.g * 255.0 + 0.5); col = texelFetch(pal, ivec2(0, r), 0); kk = texelFetch(pal, ivec2(1, r), 0); if (col.a < -0.5) col = vec4(iris, 0.0); }
float studio(vec3 d) {
	float k = 0.10 + 0.22 * smoothstep(-0.2, 1.0, d.y);
	k += 2.6 * smoothstep(0.80, 0.92, dot(d, normalize(vec3(-0.45, 0.75, 0.55)))) + 1.6 * smoothstep(0.86, 0.95, dot(d, normalize(vec3(0.8, 0.25, 0.5)))) + 1.0 * smoothstep(0.88, 0.95, dot(d, normalize(vec3(0.1, -0.75, 0.65))));
	return k;
}
vec3 facet(vec3 d, float n) { // snaps a direction to the nearest of many back facets
	float a = atan(d.x, d.z); float e = asin(clamp(d.y, -1.0, 1.0));
	a = (floor(a * n / 6.2832) + 0.5) * 6.2832 / n; e = (floor(e * n / 6.2832 + 0.5 * mod(floor(a * n / 6.2832), 2.0)) + 0.5) * 6.2832 / n;
	return vec3(sin(a) * cos(e), sin(e), cos(a) * cos(e));
}
void fragment() {
	THIN
	NORMAL = okn(NORMAL, VIEW); vec2 uv = UV;
	if (kk.y > 0.5) {
		float r = length(uv); float a = atan(uv.y, uv.x);
		float f = 0.72 + 0.28 * sin(a * 23.0 + sin(a * 7.0) * 2.0) * smoothstep(0.12, 0.35, r);
		vec3 w = mix(vec3(0.74, 0.69, 0.66), vec3(0.66, 0.52, 0.49), smoothstep(0.65, 1.0, r));
		vec3 c = mix(col.rgb * f * (0.7 + 1.6 * smoothstep(0.25, 0.40, r) * step(uv.y, 1.0)), col.rgb * 0.12, smoothstep(0.40, 0.47, r));
		c = mix(c, vec3(0.004), 1.0 - smoothstep(0.17, 0.20, r));
		c = mix(c, w, smoothstep(0.455, 0.50, r));
		ALBEDO = c * mix(0.45, 1.0, smoothstep(-0.42, 0.05, uv.y)) * mix(0.35, 1.0, COLOR.r);
		ROUGHNESS = 0.06; SPECULAR = 0.6; NORMAL = normalize(NORMAL);
	} else {
		vec3 n = normalize(NORMAL); vec3 v = normalize(VIEW);
		vec3 r = refract(-v, n, 0.52);
		vec3 s = vec3(0.0);
		for (int i = 0; i < 3; i++) {
			vec3 w = normalize((INV_VIEW_MATRIX * vec4(r + vec3(uv * 0.85, 0.0) + vec3(0.02, -0.015, 0.0) * float(i - 1), 0.0)).xyz);
			vec3 b = facet(w, 11.0);
			vec3 q = reflect(w, b); vec3 b2 = facet(normalize(q + vec3(uv.y, uv.x, 0.0) * 0.5), 8.0); vec3 q2 = reflect(q, b2);
			s[i] = studio(q) * 0.45 + studio(q2) * 0.85;
		}
		float g = dot(s, vec3(0.333));
		float dep = 1.0 - 0.55 * dot(uv, uv);
		vec3 deep = col.rgb * col.rgb * 0.35 + col.rgb * 0.05;
		vec3 c = mix(deep, col.rgb * 1.5, smoothstep(0.12, 1.1, g) * dep) + smoothstep(1.5, 2.8, g) * mix(col.rgb, vec3(1.0), 0.55) * 1.6;
		c = mix(c, col.rgb * (0.05 + s * 0.95), kk.x);
		float fr = pow(1.0 - max(dot(n, v), 0.0), 4.0);
		ALBEDO = col.rgb * 0.03; METALLIC = 0.0; ROUGHNESS = 0.03; SPECULAR = 0.8;
		EMISSION = c * (1.0 - 0.6 * fr) * mix(0.75, 1.0, COLOR.r) + col.rgb * col.a * (0.35 + 0.65 * dep);
		EMISSION *= COLOR.b * heat;
	}
}
