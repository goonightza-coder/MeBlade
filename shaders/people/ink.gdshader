shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
// the drawn line round a figure: the same mesh once more, a little bigger and inside out
uniform float w = 0.0020; uniform vec3 col = vec3(0.012, 0.008, 0.020); uniform float near_fade = 0.0;
uniform float face = 0.0; // 1 = green says where a line may be: none round the open edges of eyes and mouth
instance uniform float tuck : instance_index(3) = 0.0;
instance uniform vec4 cut : instance_index(5) = vec4(0.0);
varying float keep; varying float out_;
#include "res://shaders/people/flow.gdshaderinc"
void vertex() { flow(VERTEX, NORMAL, UV2); keep = COLOR.a; float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); VERTEX += NORMAL * w * mix(1.0, COLOR.g, face) * clamp(d * 0.42, 0.45, 3.2); out_ = dot(cut.xyz, (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz) - cut.w; }
void fragment() { if (out_ < 0.0) discard; if (tuck > 0.5 && keep < 0.5) discard; if (near_fade > 0.0) discard; ALBEDO = col; }
