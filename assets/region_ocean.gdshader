shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec2 shore;

void vertex() {
	shore = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float phase = TIME * 1.15;
	float bands = sin(shore.x * 6.4 + sin(shore.y * 1.6 + phase) * 0.9 + phase * 2.1);
	float current = sin(shore.y * 3.5 + shore.x * 5.0 - phase);
	float foam = pow(max(0.0, bands * 0.68 + current * 0.32), 12.0);
	float margin = exp(-abs(shore.x + 14.8) * 1.4);
	float moon = pow(max(0.0, sin(shore.y * 10.7 + current * 1.8 - phase)), 9.0);
	vec3 water = mix(vec3(0.012, 0.026, 0.046), vec3(0.045, 0.101, 0.135), 0.52 + bands * 0.22);
	ALBEDO = water + vec3(0.39, 0.55, 0.56) * foam * (0.14 + margin * 0.47) + vec3(0.13, 0.17, 0.23) * moon * exp(-abs(shore.y + 2.0) * 0.44) * 0.55;
}
