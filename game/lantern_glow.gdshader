shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

varying float warmth;
void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float phase = origin.x * 3.3 + origin.z * 8.7;
	warmth = .90 + .07*sin(TIME*4.1 + phase) + .03*sin(TIME*13.7 + phase);
	vec4 eye = VIEW_MATRIX * vec4(origin,1.);
	eye.xy += VERTEX.xy * length(MODEL_MATRIX[0].xyz) * warmth;
	eye.z += .19;
	POSITION = PROJECTION_MATRIX * eye;
}
void fragment() {
	float falloff = max(0.,1.-2.*length(UV-.5));
	ALBEDO = vec3(1.,.42,.075);
	ALPHA = warmth * falloff*falloff*falloff * .74;
}
