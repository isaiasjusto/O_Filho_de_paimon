shader_type canvas_item;
render_mode unshaded;
uniform float motion = 0.65;

void fragment() {
	vec2 p = UV;
	vec2 d = (p - vec2(0.38, 0.86)) * vec2(6.0, 5.1);
	float field = exp(-dot(d,d)) * (1.0 - smoothstep(0.43, 0.54, p.x));
	vec3 base = texture(TEXTURE, p).rgb;
	float fabric = smoothstep(0.013, 0.058, base.r - max(base.g, base.b));
	p.y += (sin(TIME * 2.6 - p.x * 29.0) * 0.012 + sin(TIME * 3.9 + p.y * 21.0) * 0.004) * field * fabric * motion;
	COLOR = texture(TEXTURE, p);
}
