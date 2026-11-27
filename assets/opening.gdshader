shader_type canvas_item;
render_mode unshaded;

uniform int shot = 0;
uniform float clock = 0.0;
uniform float beat = 0.0;
uniform float strength = 0.65;
uniform vec2 focus_point = vec2(0.58, 0.62);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(27.17, 91.53))) * 41857.17);
}

float flakes(vec2 p, float scale, float pace) {
	vec2 grid = p * scale + vec2(clock * pace, clock * pace * 0.37);
	grid.x += sin(grid.y * 0.82 + clock) * 0.25;
	vec2 point = floor(grid);
	float n = hash(point);
	vec2 d = fract(grid) - vec2(n, hash(point + 4.3)) * 0.72 - 0.14;
	return (1.0 - smoothstep(0.015, 0.10, length(d))) * smoothstep(0.38, 1.0, n);
}

void fragment() {
	vec2 p = UV;
	vec2 screen = (p - 0.5) * vec2(1.55, 1.0);
	float vignette = smoothstep(0.31, 0.96, length(screen)) * 0.60;
	float waves = sin(p.y * 20.0 + sin(p.x * 8.0 - clock * 0.33) * 1.2 + clock * 0.26);
	float mist = (0.35 + waves * 0.23) * exp(-pow((p.y - 0.71) * 3.7, 2.0)) * 0.37;
	float dust = (flakes(p, 39.0, 0.52) + flakes(p + 0.21, 21.0, 0.98) * 0.65) * strength;
	vec3 lit = shot == 0 || shot == 2 ? vec3(0.95, 0.55, 0.25) : vec3(0.62, 0.54, 0.80);
	float beams = 0.0;
	if (shot == 1) {
		float tilt = p.x + p.y * 0.19 + sin(clock * 0.33) * 0.07;
		beams = pow(0.5 + 0.5 * sin(tilt * 38.0), 10.0) * (1.0 - p.y) * 0.35;
		lit = vec3(1.0, 0.76, 0.36);
	}
	vec3 magic_color = vec3(0.0);
	float magic_alpha = 0.0;
	if (shot == 4 || shot == 5) {
		vec2 f = shot == 4 ? focus_point : vec2(0.515, 0.57);
		float travel = smoothstep(8.0, 9.15, beat);
		float birth = shot == 4 ? smoothstep(1.1, 6.7, beat) : smoothstep(1.9, 4.8, beat);
		if (shot == 4) f += vec2(travel * 0.46, travel * -0.21);
		vec2 v = (p - f) * vec2(1.78, 1.0);
		float angle = atan(v.y, v.x);
		float dist = length(v);
		float rim = (shot == 4 ? 0.080 : 0.255) * birth * (1.0 - travel * 0.4);
		float wave = sin(angle * 11.0 - clock * 5.9) * sin(angle * 4.0 + clock * 3.1);
		float edge = exp(-abs(dist - rim * (1.0 + wave * 0.15)) * 82.0);
		float tendrils = pow(0.5 + 0.5 * cos(angle * 19.0 - clock * 3.9 + dist * 22.0), 14.0) * exp(-dist * 9.5);
		float interior = (1.0 - smoothstep(rim * 0.6, rim + 0.005, dist)) * (shot == 4 ? 0.93 : 0.11);
		float burst = shot == 4 ? exp(-pow((beat - 9.0) * 3.8, 2.0)) : exp(-pow((beat - 4.0) * 3.1, 2.0));
		vec3 spectrum = mix(vec3(0.49, 0.075, 0.95), vec3(0.98, 0.19, 0.35), 0.3 + 0.25 * wave);
		magic_color = mix(spectrum, vec3(0.035, 0.005, 0.06), interior * 0.85);
		magic_alpha = (edge * 0.63 + tendrils * 0.54 + interior + burst * exp(-dist * 4.0) * 0.74) * birth * strength;
	}
	if (shot == 2 || shot == 6) {
		float strike = exp(-pow((beat - 3.3) * 6.0, 2.0)) * strength;
		float slash = exp(-abs(p.y - p.x * 0.46 - 0.19) * 74.0) * exp(-pow((p.x - 0.52) * 3.8, 2.0));
		magic_color = vec3(1.0, 0.64, 0.48);
		magic_alpha = strike * (0.12 + slash * 0.67);
	}
	float light = clamp((mist + beams) * strength + dust * 0.84, 0.0, 1.0);
	float alpha = clamp(vignette + light + magic_alpha, 0.0, 0.97);
	vec3 color = (vec3(0.020, 0.012, 0.027) * vignette + lit * light + magic_color * magic_alpha) / max(0.001, vignette + light + magic_alpha);
	COLOR = vec4(color, alpha);
}
