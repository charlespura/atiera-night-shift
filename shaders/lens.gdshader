shader_type canvas_item;
// Huling dampi sa larawan: vignette, butil ng pelikula, at bahagyang chromatic aberration sa gilid.
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float brightness : hint_range(0.5, 2.0) = 1.0;
uniform float fear : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 q = SCREEN_UV - 0.5;
	float r2 = dot(q, q);
	vec2 off = q * r2 * (0.006 + fear * 0.03);
	vec3 c = vec3(texture(screen, SCREEN_UV - off).r, texture(screen, SCREEN_UV).g, texture(screen, SCREEN_UV + off).b);
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(g) * vec3(0.92, 0.97, 1.0), fear * 0.55);
	c *= 1.0 - smoothstep(0.12, 0.62, r2) * (0.65 + fear * 0.35);
	float n = hash(FRAGCOORD.xy * 0.71 + fract(TIME * 7.3) * 113.0) - 0.5;
	c += n * (0.022 + fear * 0.04) * (1.0 - g * 0.6);
	c = pow(max(c, vec3(0.0)), vec3(1.0 / brightness));
	COLOR = vec4(c, 1.0);
}
