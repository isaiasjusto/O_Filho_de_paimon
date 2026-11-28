shader_type spatial;
render_mode specular_schlick_ggx;

varying vec2 sea;

void vertex() {
	sea = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
}

void fragment() {
	float ripple = sin(sea.x*3.1 + sea.y*1.2 + TIME*.81);
	float swell = sin(sea.y*3.4 - sea.x*.61 + TIME*.50);
	float drift = sin(sea.y*.47 + sea.x*.82 - TIME*.39);
	ALBEDO = mix(vec3(.037,.106,.128), vec3(.072,.190,.200), .5 + swell*.12 + drift*.25);
	NORMAL_MAP = vec3(.5 + ripple*.035,.5 + swell*.031,1.);
	ROUGHNESS = .37;
	SPECULAR = .56;
	METALLIC = .12;
	EMISSION = ALBEDO*.13;
}
