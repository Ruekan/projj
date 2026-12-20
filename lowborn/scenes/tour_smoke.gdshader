shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
varying float phase;
void vertex(){
	phase=MODEL_MATRIX[3].x*1.73+MODEL_MATRIX[3].z*2.3;
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	float t=(1.0-UV.y);
	float d=UV.x-0.5-t*0.22+sin(7.5*t+phase-TIME*1.8)*t*0.11;
	float w=0.07+t*0.18;
	float rolling=0.64+0.21*sin(t*21.0-TIME*3.2+phase)+0.13*cos(d*19.0);
	ALBEDO=vec3(0.65,0.64,0.60);
	ALPHA=(1.0-smoothstep(0.0,w,abs(d)))*smoothstep(0.0,0.31,t)*(1.0-t)*rolling*0.67;
}
