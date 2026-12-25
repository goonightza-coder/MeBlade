shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, blend_add;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 hot=vec3(1.6,0.28,0.06);
void fragment(){
	vec2 p=(UV-0.5)*2.0; float r=length(p);
	float a=texture(noise,UV*1.1).r, b=texture(noise,UV*2.7+0.3).r;
	float s=1.0-smoothstep(0.0,0.035+0.05*(1.0-r),abs(a*0.65+b*0.35-0.5));
	ALBEDO=hot*s*smoothstep(1.0,0.35,r)+hot*vec3(0.22,0.12,0.25)*smoothstep(1.0,0.0,r)*0.7;
}
