shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

varying vec2 shore;

void vertex() {
	shore = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float phase = TIME * 1.2;
	vec2 tide = vec2(sin(shore.x * 1.9 + shore.y * 1.1 + phase),
		sin(shore.x * 2.7 - shore.y * 0.8 - phase));
	float ridge = sin(shore.x * 6.0 + tide.x * 1.6 + tide.y * 0.7 + phase * 0.9);
	float crosswind = sin(shore.y * 8.1 + shore.x * 2.33 + tide.x * 2.0 - phase * 1.2);
	float shallows = exp(-max(0.0, -shore.x - 14.37) * 0.56);
	float glint = pow(max(0.0, ridge * .62 + crosswind * .38), 9.0);
	float wake = exp(-abs(shore.x + 14.51 + .095 * tide.x) * 11.0);
	wake *= smoothstep(.52, .96, sin(shore.y * 3.5 + tide.y * 1.8));
	vec3 tint = mix(vec3(.046,.116,.144), vec3(.066,.23,.219), shallows*.59 + (tide.x+1.0)*.11);
	ALBEDO = tint + wake * vec3(.24,.31,.29);
	ROUGHNESS = .28 + tide.x * .04;
	SPECULAR = .66;
	METALLIC = .21;
	NORMAL_MAP = vec3(.5 + ridge*.055,.5 + crosswind*.032,1.0);
	EMISSION = tint * .17 + glint * vec3(.064,.081,.078);
}
