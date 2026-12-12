shader_type canvas_item;
render_mode unshaded;

uniform vec3 accent : source_color = vec3(.22, .48, .58);

void fragment() {
	vec4 hero = texture(TEXTURE, UV);
	vec2 p = UV - vec2(.5, .46);
	float d = length(p);
	float width = fwidth(d);
	vec3 base = vec3(.043, .078, .115);
	vec3 ground = mix(base, accent, .55 * (1.0 - smoothstep(.06, .57, d)));
	float rim = 1.0 - smoothstep(.003, .003 + width, abs(d - .39));
	float marks = pow(max(0.0001, cos((length(p) > 0.0001 ? atan(p.y, p.x) : 0.0) * 12.0)), 24.0);
	ground += vec3(.68, .50, .23) * (.34 * rim + marks * smoothstep(.39, .405, d) * (1.0 - smoothstep(.412, .43, d)));
	COLOR = vec4(mix(ground, hero.rgb, hero.a), 1.0);
}
