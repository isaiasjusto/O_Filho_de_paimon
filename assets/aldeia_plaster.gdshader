shader_type spatial;
uniform vec4 base : source_color = vec4(.70,.60,.46,1.);
varying vec3 masonry_position;
float grain(vec3 p) {
	vec3 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	vec4 k=vec4(0.,57.,113.,170.)+dot(i,vec3(1.,57.,113.));
	vec4 a=fract(sin(k)*43758.5453);
	vec4 b=fract(sin(k+1.)*43758.5453);
	vec4 x=mix(a,b,f.x);
	return mix(mix(x.x,x.y,f.y),mix(x.z,x.w,f.y),f.z);
}
void vertex(){ masonry_position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
	vec3 p=masonry_position;
	float patches=grain(p*3.5)*.40+grain(p*12.3)*.38+grain(p*72.)*.22;
	float damp=(1.-smoothstep(.23,1.05+grain(p*2.)*.30,p.y))*.24;
	ALBEDO=base.rgb*(.77+patches*.40-damp)+vec3(.043,.026,.007)*(patches-.50);
	ROUGHNESS=.91;
}
