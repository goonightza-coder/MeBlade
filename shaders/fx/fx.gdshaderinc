// Skill effects. Colour is laid over the picture, not only added to it, so it stays strong against the bright sky.
// t runs from 0 to 1 over the life of the effect.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
instance uniform vec4 c1 : source_color = vec4(1.0);
instance uniform vec4 c2 : source_color = vec4(1.0);
instance uniform vec4 p = vec4(1.0);
instance uniform float t = 0.0;
instance uniform float seed = 0.0;
float ez(float x) { x = clamp(x, 0.0, 1.0); return 1.0 - (1.0 - x) * (1.0 - x) * (1.0 - x); }
float hs(float n_) { return fract(sin(n_ * 91.345) * 47453.545); }
// from the outside in: deep colour, bright colour, white heat
vec3 hot(float h_, vec3 a_, vec3 b_) { return mix(mix(b_ * 0.75, a_, smoothstep(0.18, 0.72, h_)), mix(a_, vec3(1.0), 0.75) * 1.45, smoothstep(0.88, 1.20, h_)); }
#define LAY(C_, A_) { float al_ = clamp(A_, 0.0, 1.0); ALBEDO = (C_) * al_; ALPHA = al_; PREMUL_ALPHA_FACTOR = 1.0; }
