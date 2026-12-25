shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 hot=vec3(0.75,0.09,0.04);
void fragment(){
	vec2 p=(UV-0.5)*2.0; float r=length(p), a=atan(p.y,p.x);
	float t=a/TAU*3.0+log(r+0.05)*1.25-TIME*0.03;
	float n=texture(noise,vec2(t,r*0.6)).r*0.6+texture(noise,vec2(t*2.0,r*1.7+0.3)).r*0.4;
	float d=smoothstep(0.36,0.62,n);
	ALBEDO=mix(vec3(0.06,0.025,0.07),hot,pow(1.0-clamp(r*1.25,0.0,1.0),1.5)*(1.2-d*0.6))+vec3(1.6,0.45,0.15)*smoothstep(0.16,0.0,r);
	ALPHA=smoothstep(1.0,0.45,r)*mix(0.35,0.95,d);
}
