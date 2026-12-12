shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 uv = UV;
	float plume = texture(noise_map,uv*vec2(1.2,.54)+vec2(.02*TIME,.45*TIME)).r;
	float heat = smoothstep(.15,.98,uv.y + .62*plume - .16);
	vec3 ember = mix(vec3(.25,.025,.009),vec3(1.,.24,.015),smoothstep(.0,.45,heat));
	ALBEDO = mix(ember,vec3(1.,.86,.32),smoothstep(.52,.97,heat));
}
