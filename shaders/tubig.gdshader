shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Mababaw na baha: madilim na tubig na sumasalamin sa nakikita sa screen, may mahinang alon.
uniform float level : hint_range(0.0, 1.0) = 1.0;
uniform int steps = 30;          // mas kaunti sa telepono
uniform float first = 0.12;
uniform float grow = 1.13;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 wave(vec2 p, vec2 d, float f, float s, float h) {
	return d * cos(dot(p, d) * f + TIME * s) * f * h;
}

float scene_depth(vec2 uv, mat4 inv) {
	vec4 v = inv * vec4(uv * 2.0 - 1.0, texture(depth_map, uv).x, 1.0);
	return -v.z / v.w;
}

void fragment() {
	vec2 p = world.xz + 0.05 * vec2(sin(world.z * 3.1 + TIME * 0.4), cos(world.x * 2.7 - TIME * 0.3));
	vec2 g = wave(p, vec2(0.8, 0.6), 6.0, 1.1, 0.0022) + wave(p, vec2(-0.5, 0.87), 11.0, -1.7, 0.0011)
		+ wave(p, vec2(0.2, -0.98), 19.0, 2.3, 0.0005) + wave(p, vec2(-0.95, -0.3), 37.0, 3.1, 0.00018);
	vec3 up = normalize((VIEW_MATRIX * vec4(-g.x, 1.0, -g.y, 0.0)).xyz);
	NORMAL = up;
	float f = 0.06 + 0.94 * pow(1.0 - clamp(dot(up, VIEW), 0.0, 1.0), 4.0);
	// lakad sa screen para hanapin ang sinasalamin
	vec3 dir = reflect(-VIEW, up);
	vec3 pos = VERTEX;
	vec3 hit = vec3(0.0);
	float found = 0.0;
	float stp = first;
	for (int i = 0; i < steps; i++) {
		pos += dir * stp;
		stp *= grow;
		vec4 c = PROJECTION_MATRIX * vec4(pos, 1.0);
		vec2 uv = c.xy / c.w * 0.5 + 0.5;
		if (c.w <= 0.0 || uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
			break;
		}
		float gap = -pos.z - scene_depth(uv, INV_PROJECTION_MATRIX);
		if (gap > 0.0 && gap < stp * 2.5 + 0.1) {
			vec2 e = smoothstep(vec2(0.0), vec2(0.12), uv) * smoothstep(vec2(1.0), vec2(0.88), uv);
			hit = textureLod(screen, uv, 1.5).rgb;
			found = e.x * e.y;
			break;
		}
	}
	ALBEDO = vec3(0.01, 0.014, 0.016);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
	EMISSION = hit * found * f * 0.9;
	ALPHA = clamp(mix(0.58, 0.96, f), 0.0, 1.0) * level;
}
