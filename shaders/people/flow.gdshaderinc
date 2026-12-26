// Loose cloth and long hair in the wind. UV2 comes from tools/art/flow.gd: x how far down it hangs, y the side of the body it hangs on.
// gust: how far it is blown up (radians), how the body is turned against the wind, height and depth of the place it hangs from. The wind blows to +z.
instance uniform vec4 gust : instance_index(4) = vec4(0.0);
// Gives back 1 on the lining while the wind has it: it is left out then, or it would come through the outer cloth. 0.5 on that cloth.
float flow(inout vec3 p, inout vec3 n, vec2 h) {
	if (h.x <= 0.0 || gust.x <= 0.0) return 0.0;
	float back = 0.5 - 0.5 * cos(h.y * 6.2832 - gust.y); // 0 against the wind: pressed to the legs, 1 behind them: free
	float in_ = step(1.0, h.y); // the lining stays inside
	float side = sin(h.y * 6.2832 - gust.y);
	float loose = mix(0.10, 1.0, smoothstep(0.10, 0.80, back));
	float beat = sin(TIME * 9.0 - h.x * 4.2 + side * 1.3) * 0.60 + sin(TIME * 13.7 - h.x * 6.0 + side * 2.0) * 0.40;
	float a = loose * (1.0 - 0.09 * in_) * (gust.x * mix(0.55, 1.0, h.x) + beat * 0.16 * h.x * min(gust.x * 1.6, 1.0));
	vec2 o = p.yz - gust.zw;
	float c = cos(a), s = sin(a);
	p.yz = gust.zw + vec2(o.x * c + o.y * s, o.y * c - o.x * s);
	n.yz = vec2(n.y * c + n.z * s, n.z * c - n.y * s);
	p.x *= 1.0 - 0.07 * in_ * h.x;
	p.x += side * back * 0.10 * h.x * min(gust.x, 1.0) + sin(TIME * 5.3 - h.x * 3.0) * 0.045 * h.x * loose * min(gust.x, 1.0);
	return 0.5 + 0.5 * in_;
}
