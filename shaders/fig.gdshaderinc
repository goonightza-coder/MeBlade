// shared by the four figure materials
vec3 okn(vec3 x_, vec3 y_) { return dot(x_, x_) > 0.25 && dot(x_, x_) < 4.0 ? x_ : y_; }
// whoever stands right in front of the camera thins out, so the fight stays in view
#ifdef NEAR
#define THIN if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) > smoothstep(2.0, 3.6, length(VERTEX))) discard;
#else
#define THIN
#endif
vec3 bend(vec2 q, float a_, vec3 t, vec3 b, vec3 n) { return normalize(okn(t * q.x * a_ + b * q.y * a_ + n * sqrt(max(1.0 - dot(q, q), 0.05)), n)); }
