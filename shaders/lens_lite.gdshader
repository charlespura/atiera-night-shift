shader_type canvas_item;
render_mode blend_premul_alpha;
// Magaan na bersyon ng lens.gdshader para sa telepono: vignette at butil lang, hindi binabasa ang screen.
uniform float brightness : hint_range(0.5, 2.0) = 1.0;   // nasa exposure na ito ng Environment
uniform float fear : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 q = SCREEN_UV - 0.5;
	float v = smoothstep(0.12, 0.62, dot(q, q)) * (0.65 + fear * 0.35);
	float n = (hash(floor(FRAGCOORD.xy * 0.5) + fract(TIME * 7.3) * 113.0) - 0.5) * (0.02 + fear * 0.05);
	COLOR = vec4(vec3(max(n, 0.0)), clamp(v + max(-n, 0.0) * 3.0, 0.0, 1.0));
}
