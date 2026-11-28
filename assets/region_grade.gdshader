shader_type canvas_item;
render_mode unshaded;
uniform float strength = 0.75;
uniform bool room = false;

void fragment() {
	vec2 p = UV;
	vec2 centered = (p - vec2(0.50, 0.49)) * vec2(1.43, 1.0);
	float vignette = smoothstep(0.35, 0.91, length(centered)) * 0.41;
	float drift = sin(p.y * 18.0 + sin(p.x * 7.0 + TIME * 0.15) * 1.5 - TIME * 0.27);
	float fog = (0.46 + drift * 0.25) * exp(-pow((p.y - 0.35) * 3.4, 2.0)) * strength * (room ? 0.018 : 0.10);
	vec3 shadow = vec3(0.015, 0.020, 0.036);
	vec3 haze = vec3(0.40, 0.48, 0.56);
	COLOR = vec4((shadow * vignette + haze * fog) / max(0.001, vignette + fog), vignette + fog);
}
