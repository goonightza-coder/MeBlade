shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;
uniform sampler2D puff : filter_linear_mipmap;
varying vec4 tint; varying float dd;
void vertex(){
	vec3 c=MODEL_MATRIX[3].xyz; float sx=length(MODEL_MATRIX[0].xyz), sy=length(MODEL_MATRIX[1].xyz);
	vec3 p=c+INV_VIEW_MATRIX[0].xyz*VERTEX.x*sx+vec3(0,1,0)*VERTEX.y*sy;
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.0); tint=COLOR; dd=distance(CAMERA_POSITION_WORLD,c);
}
void fragment(){ vec4 t=texture(puff,UV); ALBEDO=tint.rgb*mix(0.55,1.25,1.0-UV.y); ALPHA=min(1.0,t.a*1.5)*tint.a*smoothstep(14.0,60.0,dd); }
