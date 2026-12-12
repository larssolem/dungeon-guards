shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec3 tint : source_color;
uniform float speed;
uniform float wind;
uniform int kind;
varying float opacity;
varying float roll;

void vertex() {
	float seed = INSTANCE_CUSTOM.x;
	float angle = seed * 6.283185;
	float clock = TIME * speed * (0.78 + INSTANCE_CUSTOM.y * 0.42);
	float age = fract(clock + seed);
	opacity = smoothstep(0.0, 0.19, age) * (1.0 - smoothstep(0.72, 1.0, age));
	vec3 pos = MODEL_MATRIX[3].xyz;
	float sway = clock * 4.8 + angle;
	pos.x += wind * (sin(sway) * 0.4 + (age - 0.5) * 1.3);
	pos.z += 0.24 * cos(sway * 1.3);
	pos.y += (kind == 1 || kind == 3 ? 1.0 - age : age) * 2.35;
	roll = angle + sin(sway) * 1.4;
	vec2 plane = VERTEX.xy * (0.045 + INSTANCE_CUSTOM.z * 0.055);
	if (kind == 1) {
		plane.x *= 1.6;
		plane.y *= 0.35 + abs(cos(sway)) * 0.68;
	} else if (kind == 3) {
		plane *= vec2(0.23, 2.7);
		roll = 0.12;
	}
	plane = mat2(vec2(cos(roll),sin(roll)),vec2(-sin(roll),cos(roll))) * plane;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(pos,1.0) + vec4(plane,0.0,0.0));
}

void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	float r = length(p);
	float mask = 1.0 - smoothstep(0.06, 1.0, r);
	float brightness = 1.0;
	if (kind == 1) {
		mask = 1.0 - smoothstep(0.85, 1.0, p.x + p.y * p.y);
		brightness = mix(0.52, 1.15, step(0.5, UV.y));
	} else if (kind == 2) {
		brightness = 1.6 + sin(roll) * 0.48;
	} else if (kind == 4) {
		mask = max(mask * 0.6, 1.0 - smoothstep(0.03,0.14,p.x * p.y + r * 0.1));
	}
	ALBEDO = tint * brightness;
	ALPHA = opacity * mask * (kind == 0 ? 0.42 : 0.84);
}
