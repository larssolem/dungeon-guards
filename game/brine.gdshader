shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 position;
void vertex() {
	position = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}

void fragment() {
	float ripples = texture(grain,position * vec2(.7,1.6) + vec2(.016,.026)*TIME).r;
	float rim = length(2.*UV-1.) + .19*(texture(grain,position*.42).g-.5);
	if (rim>1.) discard;
	float crust = smoothstep(.82,1.,rim+.12*ripples);
	vec3 brine = mix(vec3(.025,.24,.29),vec3(.14,.59,.61),smoothstep(.25,.95,rim));
	ALBEDO = mix(brine*(.8+.43*ripples),vec3(.84,.90,.87),crust);
	NORMAL_MAP = vec3(.5+.07*(ripples-.5),.5+.18*(ripples-.5),1.);
	ROUGHNESS = mix(.21,.86,crust);
	EMISSION = vec3(.01,.075,.105)*(1.-crust);
}
