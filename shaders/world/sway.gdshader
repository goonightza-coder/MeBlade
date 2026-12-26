shader_type spatial;
render_mode cull_disabled;
// Ferns, seaweed, corals, palms and crowns. COLOR.rgb = paint, COLOR.a = how strongly it glows; UV.y = how loosely it hangs.
// INSTANCE_CUSTOM.rgb = tint of this one.
#include "res://shaders/world/toon.gdshaderinc"
uniform float wind = 0.12;
uniform float slow = 1.4;
uniform float shy = 0.0; // low plants duck when the camera comes nearer than this many metres
uniform float through = 0.35; // light that shines through leaves
varying vec4 cc;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	cc = vec4(COLOR.rgb * INSTANCE_CUSTOM.rgb, COLOR.a);
	if (shy > 0.0) VERTEX *= smoothstep(shy * 0.72, shy, distance(o, CAMERA_POSITION_WORLD));
	float t = TIME * slow + o.x * 0.31 + o.z * 0.23;
	VERTEX.x += (sin(t + VERTEX.y * 0.5) + 0.4 * sin(t * 2.3 + VERTEX.y)) * wind * UV.y * UV.y;
	VERTEX.z += cos(t * 0.8 + VERTEX.y * 0.6) * wind * 0.7 * UV.y * UV.y;
}

void fragment() {
	ALBEDO = cc.rgb;
	EMISSION = cc.rgb * (cc.a * 2.2 + through * 0.22);
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
