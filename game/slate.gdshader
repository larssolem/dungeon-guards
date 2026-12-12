shader_type spatial;
render_mode cull_disabled;

uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.);
uniform bool quartz = false;
varying float fracture;
uniform bool ore = false;
uniform bool molten = false;
uniform bool salt = false;
varying vec3 world;
varying vec3 facing;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	// Consecutive quartz shelves rise .65 m every .62 m along the wall.
	// Evaluate a shared fracture plane, even where their faces overlap.
	float shelf = (length(MODEL_MATRIX[1].xyz)/2.22-1.9)/.65;
	fracture = world.y - .66*(world.x-MODEL_MATRIX[3].x+.62*shelf);
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	// Project the grain along the broadest face to avoid seams on chipped edges.
	vec3 blend = facing*facing*facing*facing;
	blend /= max(dot(blend,vec3(1.)),.001);
	vec3 p = world * vec3(.37,.54,.37);
	float grain = dot(blend,vec3(texture(rock,p.zy).r,texture(rock,p.xz).r,texture(rock,p.xy).r));
	float strata = world.y * 4. + world.x * 1.6 + world.z * .75 + grain * 1.7;
	float vein = smoothstep(.89,.98,sin(strata));
	float base = .62 + .56*grain + .09*vein;
	ALBEDO = COLOR.rgb * base * tint * mix(.87,1.,smoothstep(-.17,.72,world.y));
	// Dissolve lower ledges into blue shaft haze below the playable ridge.
	float depth = smoothstep(.05,2.05,-world.y);
	EMISSION = vec3(.021,.205,.258)*depth*(.74+.48*grain);
	if (molten) {
		EMISSION = vec3(.96,.265,.019)*smoothstep(.1,.93,-world.y)*(.72+.51*grain);
	}
	ROUGHNESS = .79;
	if (salt) {
		float crust = smoothstep(.36,.75,grain+.28*facing.y+.12*vein);
		ALBEDO = mix(ALBEDO,vec3(.81,.88,.90),crust);
		EMISSION += vec3(.094,.138,.159)*crust;
		ROUGHNESS = .56;
	}
	if (quartz) {
		float fissure = fracture + .24*(grain-.37) + .071*sin(world.x*6.) - .94;
		float seam = 1.-smoothstep(.017,.082,abs(fissure));
		float glow = 1.-smoothstep(.022,.31,abs(fissure));
		EMISSION += vec3(.015,.19,.27)*glow + vec3(.09,.58,.68)*seam*(.58+grain);
		ROUGHNESS -= .38*glow;
	}
	if (ore) {
		float seam = world.y - world.x*.76 + grain*.41 + .13*sin(world.x*5.);
		float copper = smoothstep(.12,.42,cos(seam*4.));
		vec3 metal = mix(vec3(.32,.12,.07),vec3(.96,.55,.25),grain);
		vec3 stain = mix(vec3(.065,.16,.17),vec3(.19,.48,.40),grain);
		ALBEDO = mix(stain,metal,copper) * (.66+.4*grain);
		ROUGHNESS = mix(.73,.33,copper);
		METALLIC = .38*copper;
	}
}
