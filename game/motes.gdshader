shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec3 tint : source_color;
varying float flicker;
void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float phase = origin.x * 3.3 + origin.z * 8.7;
	float t = TIME * .8 + phase;
	vec3 pos = origin + vec3(.26*sin(t), .19*cos(t*1.3), .28*cos(t));
	float radius = length(MODEL_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(pos,1.) + vec4(VERTEX.xy * radius,0.,0.));
	flicker = .12 + .8*pow(max(.0001,.5+.5*sin(t*2.38)),2.);
}
void fragment() {
	float d = length(UV-.5)*2.;
	ALBEDO = tint;
	ALPHA = flicker * (1.-smoothstep(.02,.22,d)+.42*pow(max(.0001,1.-d),2.));
}
