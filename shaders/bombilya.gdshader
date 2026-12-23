shader_type spatial;
render_mode unshaded;
// Maliliit na Christmas lights. Isang MultiMesh, kaya magaan kahit marami.
uniform float level = 1.0;

void vertex() {
	float k = float(INSTANCE_ID % 4);
	float on = 0.25 + 0.75 * step(0.0, sin(TIME * 1.9 + k * 1.57));
	COLOR = vec4(COLOR.rgb * on, 1.0);
}

void fragment() {
	ALBEDO = COLOR.rgb * (0.06 + 2.6 * level);
}
