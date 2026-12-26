shader_type spatial;
render_mode unshaded, shadows_disabled;
// A wide sheet of water: clear green at the rim, deep blue further out, the sky on it at a low angle, sparks under the sun.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 near = vec3(0.10, 0.52, 0.56);
uniform vec3 deep = vec3(0.02, 0.20, 0.40);
uniform vec3 sky = vec3(0.62, 0.80, 0.96);
uniform vec3 sun = vec3(-0.75, 0.55, 0.37);
uniform vec3 spark = vec3(1.0, 0.92, 0.78);
uniform float rim = 0.0; // distance from the middle where the shore is; 0 = none
uniform float light = 1.0;
varying vec3 p;

void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec3 v = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float d = length(p - CAMERA_POSITION_WORLD);
	vec2 a = texture(noise, p.xz * 0.030 + vec2(TIME * 0.010, TIME * 0.006)).rr - 0.5;
	a.y = texture(noise, p.zx * 0.043 - vec2(TIME * 0.008, TIME * 0.011)).r - 0.5;
	vec2 b = vec2(texture(noise, p.xz * 0.21 + TIME * 0.03).r, texture(noise, p.zx * 0.19 - TIME * 0.026).r) - 0.5;
	vec3 n = normalize(vec3((a.x * 0.55 + b.x * 0.40), 1.0, (a.y * 0.55 + b.y * 0.40)) * vec3(1.0 / (1.0 + d * 0.012), 1.0, 1.0 / (1.0 + d * 0.012)));
	float f = 0.03 + 0.92 * pow(1.0 - clamp(dot(v, n), 0.0, 1.0), 4.0);
	float off = rim > 0.0 ? smoothstep(0.0, 70.0, max(abs(p.x), abs(p.z)) - rim) : smoothstep(0.0, 1.0, v.y) * 0.5 + 0.3 + a.x * 0.6;
	vec3 c = mix(near, deep, clamp(off + a.x * 0.35, 0.0, 1.0));
	c = mix(c, sky, f);
	c += vec3(0.10, 0.16, 0.16) * smoothstep(0.02, 0.0, abs(b.x - a.x * 0.6)) * exp(-d * 0.02);
	float s = pow(max(dot(reflect(-v, n), normalize(sun)), 0.0), 160.0);
	ALBEDO = (c + spark * smoothstep(0.25, 0.8, s) * 1.2) * light;
}
