shader_type spatial;
render_mode cull_disabled;
uniform bool quarry;
uniform vec3 tone : source_color = vec3(1.);
uniform float humidity = 0.;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec2 field;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * .1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	field = VERTEX.xz;
}

void fragment() {
	float grain = texture(stone, field * .19).r;
	vec3 base;
	if (quarry) {
		// Two scales of fractured bedrock. Water collects in the depressions,
		// smoothing the relief and catching long glints from the lamps.
		vec2 uv = mat2(vec2(.91,.41),vec2(-.41,.91)) * field * .165;
		float rock = texture(stone,uv).r;
		float basin = texture(stone,field*.057).g;
		float wet = 1.-smoothstep(.156,.233,basin-humidity+.36*(rock-.35));
		vec3 relief_normal = texture(relief,uv).rgb;
		relief_normal.xy = mat2(vec2(.91,-.41),vec2(.41,.91))*(relief_normal.xy-.5)+.5;
		NORMAL_MAP = relief_normal;
		NORMAL_MAP_DEPTH = mix(.49,.20,wet);
		base = mix(vec3(.264,.281,.31),vec3(.438,.454,.479),smoothstep(.14,.61,rock));
		base *= tone*(1.-.20*wet);
		ROUGHNESS = mix(.80,.27,wet);
		SPECULAR = mix(.26,.86,wet);
	} else {
		float wear = smoothstep(.27,.66,grain);
		ROUGHNESS = mix(.9,.51,wear);
		SPECULAR = mix(.12,.36,wear);
		vec2 uv = field * vec2(1.08,1.4);
		uv.x += .5*mod(floor(uv.y), 2.);
		vec2 edge = abs(fract(uv)-.5);
		float grout = smoothstep(.452,.495,max(edge.x,edge.y));
		base = mix(vec3(.26,.29,.38),vec3(.52,.54,.6),hash(floor(uv)));
		float bevel = smoothstep(.413,.456,max(edge.x,edge.y)) * (1.-grout);
		base *= 1.-grout*.65 + bevel*.18;
	}
	ALBEDO = base * (.72+.55*grain) * COLOR.rgb;
}
