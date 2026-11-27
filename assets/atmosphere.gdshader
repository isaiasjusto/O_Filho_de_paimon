shader_type canvas_item;
render_mode unshaded;
uniform int mode = 0;
uniform float intensity = 0.65;
uniform vec2 lantern = vec2(0.49, 0.66);
uniform float release_amount = 0.0;

float rand2(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}
float dust(vec2 uv) {
	vec2 moving = uv * vec2(33.0, 19.0) + vec2(-TIME * 0.27, TIME * 0.32);
	vec2 cell = floor(moving);
	float seed = rand2(cell);
	vec2 center = vec2(seed, rand2(cell + 4.0)) * 0.74 + 0.13;
	return smoothstep(0.057, 0.0, length(fract(moving) - center)) * (0.25 + 0.65 * seed);
}
void fragment() {
	vec2 p = UV;
	float flicker = 0.82 + sin(TIME * 6.9) * 0.11 + sin(TIME * 13.0) * 0.07;
	if (mode == 1) {
		vec2 d = (p - lantern) * vec2(1.78, 1.0);
		float beam = exp(-dot(d,d) * 29.0);
		COLOR = vec4(mix(vec3(0.012,0.015,0.028),vec3(0.85,0.39,0.10),beam * 0.32),
			intensity * mix(0.79, 0.04, beam * flicker));
	} else {
		float bands = sin(20.0 * p.y + sin(p.x * 6.5 - TIME * 0.21) + TIME * 0.26);
		float fog = pow(0.5 + 0.5 * bands, 4.0) * smoothstep(0.36,0.95,p.y) * 0.14;
		float sparks = dust(p) * smoothstep(0.20,0.85,p.y);
		float glow = exp(-length((p - lantern) * vec2(1.8,1.0)) * 18.0) * flicker;
		float shadow = release_amount * smoothstep(0.04,0.55,length(p - vec2(0.63,0.43)));
		float flash = release_amount * pow(max(0.0,sin(TIME * 37.0)), 6.0) * 0.31;
		float alpha = (fog + sparks * 0.65 + glow * 0.18 + flash) * intensity;
		vec3 tint = mix(vec3(0.50,0.65,0.80),vec3(1.0,0.57,0.23),clamp(sparks + glow + flash,0.0,1.0));
		COLOR = vec4(mix(tint, vec3(0.047,0.021,0.092), shadow), clamp(alpha + shadow * 0.77,0.0,1.0));
	}
}
