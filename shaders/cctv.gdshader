shader_type canvas_item;
// Itsura ng lumang CCTV: kupas, may guhit, may ingay. `signal_loss` = 1 ay puro static.
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float signal_loss : hint_range(0.0, 1.0) = 0.0;
uniform float seed = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float row = floor(uv.y * 180.0);
	float tear = step(0.985 - signal_loss * 0.5, hash(vec2(row, seed))) * (0.004 + signal_loss * 0.12);
	uv.x += tear * (hash(vec2(seed, row)) - 0.5) * 2.0;
	vec3 c = texture(screen, uv).rgb;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(g), c, 0.22) * vec3(0.9, 1.0, 0.97);
	float n = hash(floor(uv * vec2(640.0, 360.0)) + seed * 17.0);
	c += (n - 0.5) * 0.13;
	c = mix(c, vec3(n * 0.75), smoothstep(0.35, 1.0, signal_loss));
	c *= 0.93 + 0.07 * sin(uv.y * 360.0 * 3.14159);
	vec2 q = SCREEN_UV - 0.5;
	c *= 1.0 - dot(q, q) * 0.95;
	COLOR = vec4(c, 1.0);
}
