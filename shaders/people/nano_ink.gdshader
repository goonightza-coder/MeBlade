shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
// the drawn line round a machine: hard faces, so the way out comes from the tangent
uniform float w = 0.0014; uniform vec3 col = vec3(0.010, 0.008, 0.020); uniform float near_fade = 0.0;
#include "res://shaders/people/nano.gdshaderinc"
varying flat float lamp;
void vertex() { vec3 out_ = normalize(TANGENT); COME if (flap != 0.0) out_ = turn(out_, sign(VERTEX.x) * flap); lamp = COLOR.a * 255.0; float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); VERTEX += out_ * w * clamp(d * 0.42, 0.45, 3.2); }
void fragment() { if (here < 0.999 || lamp > 5.5 || near_fade > 0.0) discard; ALBEDO = col; }
