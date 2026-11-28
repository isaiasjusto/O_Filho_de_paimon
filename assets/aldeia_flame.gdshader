shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;

uniform float phase = 0.0;

void fragment() {
	float y = 1.0 - UV.y;
	float wave = sin(y * 12.1 - TIME * 9.3 + phase) * y * 0.16;
	float x = abs(UV.x - 0.5 + wave);
	float head = 0.72 + sin(TIME * 8.1 + phase) * 0.13;
	float edge = (0.43 - y * 0.32) * smoothstep(head + 0.13, head - 0.13, y);
	float envelope = smoothstep(0.01, 0.20, y);
	ALPHA = smoothstep(edge + 0.025, edge - 0.065, x) * envelope;
	vec3 honey = vec3(1.0, 0.59, 0.19);
	vec3 coal = vec3(0.92, 0.15, 0.031);
	ALBEDO = mix(honey, coal, smoothstep(0.25, 0.74, y + x));
	EMISSION = ALBEDO * (1.28 - y * 0.8);
}
