shader_type spatial;
render_mode cull_disabled;
// Ilaw ng parol: palit-palit ang kulay na papel.
uniform float level = 1.0;
uniform float blink = 1.0;

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float k = floor(COLOR.r * 7.0 + COLOR.g * 5.0 + COLOR.b * 3.0);
	float b = mix(1.0, 0.35 + 0.65 * step(0.0, sin(TIME * 2.4 + k * 1.7)), blink);
	ALBEDO = c * 0.5;
	ROUGHNESS = 0.55;
	EMISSION = c * 1.5 * level * b;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
