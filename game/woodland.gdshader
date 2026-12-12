shader_type spatial;
render_mode cull_disabled, specular_disabled;

varying vec2 field;
varying float trail;
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * .1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}
void vertex() {
	field = VERTEX.xz;
	trail = UV.x;
}
void fragment() {
	float broad = noise(field * 0.51);
	float fine = noise(field * 4.8);
	float grain = noise(field * 24.0);
	float edge = trail + 0.92*(broad-0.5) + 0.5*(fine-0.5) + 0.23*(grain-0.5);
	float path = 1.0-smoothstep(-1.25, -0.20, edge);
	vec3 undergrowth = mix(vec3(.105,.22,.16),vec3(.32,.43,.22),broad);
	undergrowth = mix(undergrowth, vec3(.072,.145,.12), smoothstep(-.4,3.3,edge));
	vec3 soil = mix(vec3(.31,.247,.175),vec3(.55,.43,.285), broad*.80 + fine*.20);
	vec3 ground = mix(undergrowth,soil,path);
	float sun = noise(field*.94 + vec2(.17,-.33) + .17*sin(vec2(.44,.66)*TIME))*.58 + noise(field*2.25)*.30 + fine*.12;
	float shafts = smoothstep(.45,.68,sun);
	ground *= mix(vec3(.62,.78,.88),vec3(1.22,1.14,.97),shafts);
	ALBEDO = ground * (.84 + .16*grain + .13*fine);
	ROUGHNESS = 1.0;
}
