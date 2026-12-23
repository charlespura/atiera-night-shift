shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Mababaw na baha: halos salamin, may mahinang alon.
uniform float level : hint_range(0.0, 1.0) = 1.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float wave(vec2 p, vec2 d, float f, float s) {
	return cos(dot(p, d) * f + TIME * s) * f;
}

void fragment() {
	vec2 p = world.xz + 0.05 * vec2(sin(world.z * 3.1 + TIME * 0.4), cos(world.x * 2.7 - TIME * 0.3));
	vec2 g = vec2(0.0);
	g += vec2(0.8, 0.6) * wave(p, vec2(0.8, 0.6), 7.0, 1.1) * 0.0011;
	g += vec2(-0.5, 0.87) * wave(p, vec2(-0.5, 0.87), 13.0, -1.7) * 0.0006;
	g += vec2(0.2, -0.98) * wave(p, vec2(0.2, -0.98), 23.0, 2.3) * 0.00028;
	g += vec2(-0.95, -0.3) * wave(p, vec2(-0.95, -0.3), 41.0, 3.1) * 0.00012;
	NORMAL = normalize((VIEW_MATRIX * vec4(-g.x, 1.0, -g.y, 0.0)).xyz);
	ALBEDO = vec3(0.012, 0.018, 0.02);
	ROUGHNESS = 0.05;
	SPECULAR = 0.75;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALPHA = mix(0.42, 0.92, f) * level;
}
