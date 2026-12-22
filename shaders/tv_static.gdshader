shader_type spatial;
render_mode unshaded;
uniform float power : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	float t = floor(TIME * 24.0);
	float n = hash(floor(UV * vec2(220.0, 124.0)) + fract(t * 0.137) * 91.0);
	float band = 0.75 + 0.25 * sin(UV.y * 9.0 - TIME * 3.0);
	ALBEDO = mix(vec3(0.004), vec3(0.55, 0.62, 0.7) * n * band * 1.3, power);
}
