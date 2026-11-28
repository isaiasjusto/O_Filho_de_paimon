shader_type spatial;
render_mode specular_schlick_ggx, cull_disabled;

uniform sampler2D coast_depth : hint_depth_texture, repeat_disable, filter_nearest;
varying vec3 ocean_position;

float wave(vec2 p, float t) {
	return .080*sin(dot(p, vec2(.73,.31))-t*.95)
		+ .041*sin(dot(p, vec2(-.41,1.47))-t*1.42)
		+ .017*sin(dot(p, vec2(2.7,.91))+t*1.10);
}

void vertex() {
	ocean_position = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	VERTEX.y += wave(ocean_position.xz, TIME);
}

void fragment() {
	vec2 p = ocean_position.xz;
	float flow = wave(p, TIME);
	float dx = wave(p + vec2(.15,0.), TIME) - flow;
	float dz = wave(p + vec2(0.,.15), TIME) - flow;
	float fine = sin(dot(p, vec2(6.6,6.1)) + TIME*2.1) * sin(dot(p,vec2(-4.4,9.6)) - TIME*2.8);
	NORMAL_MAP = vec3(.5 + dx*5.2 + fine*.062, .5 + dz*5.2 - fine*.063, 1.);
	float raw = texture(coast_depth, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, raw) * 2. - 1.;
#else
	vec3 ndc = vec3(SCREEN_UV * 2. - 1., raw);
#endif
	vec4 floor_view = INV_PROJECTION_MATRIX * vec4(ndc, 1.);
	float thickness = max(0., -floor_view.z/floor_view.w + VERTEX.z);
	float shallows = exp(-thickness*.48);
	float breaks = sin(dot(p,vec2(1.9,.38)) + sin(p.y*.79)*1.1 - TIME*1.8);
	float foam = (1. - smoothstep(.09, .65 + .17*sin(p.y*1.7), thickness))
		* smoothstep(.29,.88,breaks + .38*fine);
	float fresnel = pow(1. - max(0., dot(NORMAL, VIEW)), 4.);
	float islands = sin(p.x*.8 + sin(p.y*.65)*1.14 - TIME*.25)*sin(p.y*.38 + p.x*.57);
	vec3 deep = mix(vec3(.017,.065,.093), vec3(.046,.142,.152), clamp(.45 + flow*4.2 + islands*.20, 0.,1.));
	vec3 shallow = vec3(.076,.210,.172) + flow*.43 + fine*.012;
	vec3 base = mix(deep, shallow, shallows);
	base = mix(base, vec3(.16,.28,.30), fresnel*.45);
	ALBEDO = mix(base, vec3(.54,.72,.67), foam*.87);
	ROUGHNESS = mix(.17,.52,foam);
	SPECULAR = .55;
	METALLIC = .12;
	EMISSION = ALBEDO*(.17 + fresnel*.20);
}
