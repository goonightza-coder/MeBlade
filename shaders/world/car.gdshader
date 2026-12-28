shader_type spatial;
// A car as one sees it from close by: seams of the doors, handles, grille, plate, spokes, lamps. Further off prop.gdshader does.
// The nose is at -z. UV.x = 1 takes the lacquer of the single copy (INSTANCE_CUSTOM), COLOR.a = 1 is a lamp.
#define REAL
#include "res://shaders/world/soft.gdshaderinc"
uniform float night = 0.0;
varying vec4 cc;
varying vec3 p;
varying vec2 uv_;
varying flat vec3 lack;

void vertex() {
	cc = COLOR;
	p = VERTEX;
	uv_ = UV;
	lack = INSTANCE_CUSTOM.rgb;
}
float seam(float x, float at, float w) { return 1.0 - smoothstep(0.004, 0.004 + w, abs(x - at)); }
float slab(vec2 q, vec2 at, vec2 h, float w) { vec2 d = abs(q - at) - h; return 1.0 - smoothstep(-w, w, max(d.x, d.y)); }

void fragment() {
	float w = max(length(fwidth(p)) * 0.7, 0.002);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float gloss = uv_.y;
	vec3 c = cc.rgb * (uv_.x > 0.5 ? lack : vec3(1.0));
	vec3 e = vec3(0.0);
	if (cc.a > 0.9) { // lamps: a bright line in a clear glass
		float line = smoothstep(0.03, 0.0, abs(p.y - (p.z < 0.0 ? 0.68 : 0.80)));
		c = cc.rgb * 0.35;
		e = cc.rgb * mix(0.20 + 0.6 * line, 2.2 + 3.0 * line, smoothstep(0.4, 0.95, night));
		gloss = 1.0;
	} else if (uv_.x > 0.5 && p.y < 1.08) { // the body
		float side = smoothstep(0.70, 0.80, abs(p.x));
		float s = max(max(seam(p.z, -0.92, w), seam(p.z, 0.28, w)), seam(p.z, 1.22, w)) * step(0.42, p.y) * step(p.y, 0.99);
		s = max(s, seam(p.y, 0.42, w) * step(-0.92, p.z) * step(p.z, 1.22));
		c *= 1.0 - 0.75 * s * side;
		float grip = max(slab(p.zy, vec2(0.12, 0.84), vec2(0.085, 0.012), w), slab(p.zy, vec2(1.06, 0.84), vec2(0.085, 0.012), w)) * side;
		c = mix(c, vec3(0.42), grip);
		c *= 1.0 - 0.55 * smoothstep(0.40, 0.33, p.y); // dirt and shade along the sill
		if (p.z < -1.95) { // the face: a grille of thin bars, air below it
			float g = slab(p.xy, vec2(0.0, 0.60), vec2(0.36, 0.075), w), low = slab(p.xy, vec2(0.0, 0.40), vec2(0.55, 0.035), w);
			c = mix(c, mix(vec3(0.012), vec3(0.30), step(0.62, fract(p.y * 26.0)) * step(w, 0.02)), g);
			c = mix(c, vec3(0.010), low);
			gloss = mix(gloss, 0.5, max(g, low));
		} else if (p.z > 1.95) {
			c = mix(c, vec3(0.012), slab(p.xy, vec2(0.0, 0.44), vec2(0.60, 0.05), w));
			c *= 1.0 - 0.7 * seam(p.y, 0.92, w);
			c = mix(c, vec3(0.62, 0.62, 0.58), slab(p.xy, vec2(0.0, 0.68), vec2(0.21, 0.050), w));
		}
		if (p.z < -0.95 && n.y > 0.5) { c *= 1.0 - 0.6 * seam(abs(p.x), 0.74, w); } // the edge of the bonnet
	} else if (uv_.x < 0.5 && gloss > 0.9) { // the glass: pillars of lacquer between the panes
		float side = smoothstep(0.50, 0.60, abs(p.x));
		float post = max(slab(vec2(p.z, 0.0), vec2(0.36, 0.0), vec2(0.045, 1.0), w), slab(vec2(p.z - (p.y - 1.0) * -1.1, 0.0), vec2(1.42, 0.0), vec2(0.07, 1.0), w));
		c = mix(c, lack * 0.8, post * side);
		c = mix(c, vec3(0.20), seam(p.y, 1.015, w) * side);
	} else if (gloss > 0.4 && p.y < 0.70) { // wheels: five spokes, a hub, a brake behind
		vec2 q = vec2(abs(p.z) - 1.36, p.y - 0.34);
		float r = length(q);
		if (r < 0.222) {
			float a = atan(q.y, q.x) / TAU * 5.0;
			float spoke = smoothstep(0.10 + w * 2.0, 0.10 - w * 2.0, abs(fract(a) - 0.5) * r * 1.6);
			c = mix(vec3(0.020), vec3(0.34, 0.35, 0.37), max(max(spoke, step(r, 0.045)), smoothstep(0.185, 0.195, r)));
		}
	}
	ALBEDO = c;
	EMISSION = e;
	ROUGHNESS = mix(0.72, 0.14, gloss);
	SPECULAR = mix(0.35, 0.75, gloss);
	METALLIC = gloss * 0.12;
}
