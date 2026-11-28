shader_type spatial;
render_mode cull_disabled;
uniform vec4 color : source_color = vec4(.55,.36,.28,1.);
uniform float seed = 0.;
void vertex(){
	float falloff = UV.y;
	VERTEX.y += (sin(UV.x*12.0+UV.y*9.0-TIME*2.4+seed)*0.055 + sin(UV.x*30.0-TIME*3.3)*0.016)*falloff;
	VERTEX.y -= sin(UV.y*3.14159)*0.13;
}
void fragment(){
	float stripe = smoothstep(.54,.61,abs(sin(UV.x*18.84)));
	float thread = (sin(UV.x*540.)*sin(UV.y*630.))*0.028;
	ALBEDO = mix(color.rgb,vec3(.74,.62,.43),stripe*.36)+thread;
	ROUGHNESS = .91;
}
