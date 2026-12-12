shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

void fragment() {
	ALBEDO = vec3(0.019, 0.020, 0.024);
	vec2 p = UV - vec2(0.5);
	float ambient = 1.0 - smoothstep(0.02, 0.50, length(p));
	float core = 1.0 - smoothstep(0.0, 0.28, length(p * vec2(1.0, 1.4)));
	ALPHA = 0.42 * ambient + 0.31 * core;
}
