shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
void fragment(){
	float r=length((UV-vec2(.5))*2.);
	ALBEDO=vec3(0.024,0.020,0.016);
	ALPHA=(1.-smoothstep(.12,.94,r))*.63;
}
