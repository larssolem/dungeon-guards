shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;
uniform bool molten;
varying vec2 rock;

void vertex() {
	rock = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}

void fragment() {
	vec2 flow = vec2(.008,-.018)*TIME;
	float cloud = texture(noise_map,rock*.113+flow).r;
	float grain = texture(noise_map,rock*.37-flow).g;
	float density = smoothstep(.21,.72,cloud*.8+grain*.33);
	ALBEDO = mix(vec3(.016,.105,.16),vec3(.04,.29,.33),density);
	if (molten) {
		vec3 slag = mix(vec3(.28,.033,.008),vec3(1.,.29,.012),smoothstep(.08,.49,density));
		ALBEDO = mix(slag,vec3(1.,.77,.16),smoothstep(.44,.96,density));
	}
}
