shader_type spatial;
render_mode cull_disabled;
// Lakad na walang kalansay: ginagalaw ng shader ang mga paa, braso, at buhok ayon sa `phase`.
// amount = 0 ay nakatayo lang. Kapag tumigil sa gitna ng hakbang, naiiwan ang tindig.
uniform float phase = 0.0;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float legs : hint_range(0.0, 1.0) = 0.0;   // 0 = mahabang bestida, 1 = pantalon
uniform float tilt = 0.0;                            // kiling ng ulo
uniform float lean = 0.0;                            // yuko pasulong
uniform float rough = 0.9;
uniform float spec = 0.5;
uniform bool hair = false;
uniform bool flip_back = true;
uniform float weave = 0.0;
uniform sampler2D weave_normal : hint_normal, repeat_enable, filter_linear_mipmap;
// Uniporme: dito ipinipinta para malinis ang gilid ng vest, tie, at pantalon.
uniform bool uniporme = false;
uniform vec3 shirt : source_color = vec3(0.8);
uniform vec3 vest : source_color = vec3(0.1);
uniform vec3 pants : source_color = vec3(0.05);
uniform vec3 tie : source_color = vec3(0.4);
uniform float luma : hint_range(0.0, 1.0) = 0.0;   // gaano kaluma at karumi ang damit
varying vec3 local_pos;

float under(float edge, float v) {
	return smoothstep(edge + 0.0014, edge - 0.0014, v);
}

float noise3(vec3 p) {
	return (sin(p.x * 23.0 + p.y * 9.0) + sin(p.y * 19.0 + p.z * 27.0 + 1.3) + sin(p.z * 21.0 - p.x * 31.0 + 2.1)) / 6.0 + 0.5;
}

vec3 paint(vec3 p) {
	float ax = abs(p.x);
	float front = step(0.0, p.z);
	float arm = 1.0 - under(0.178 + 0.05 * clamp((1.3 - p.y) / 0.3, 0.0, 1.0), ax);
	vec3 c = shirt;
	// manggas at kuwelyo
	c *= 1.0 - 0.35 * arm * under(0.006, abs(p.y - 0.925));
	c *= 1.0 - 0.4 * front * under(0.0025, abs(ax - 0.018 - (1.455 - p.y) * 0.95)) * step(1.395, p.y);
	float body = 1.0 - arm;
	float v = body * under(mix(0.2, 0.14, smoothstep(1.16, 1.36, p.y)), ax) * under(1.52, p.y) * under(-0.965, -p.y);
	float open = front * under(clamp((p.y - 1.165) * 0.4, 0.0, 0.085), ax) * step(1.165, p.y);
	v *= 1.0 - open;
	c = mix(c, vest * (1.0 - 0.45 * under(0.0018, abs(p.x)) * front * step(p.y, 1.17)), v);
	float knot = under(0.017, abs(p.y - 1.418));
	c = mix(c, tie * (1.0 - 0.3 * knot), open * under(mix(0.021, 0.011, smoothstep(1.17, 1.39, p.y)) + 0.004 * knot, ax));
	for (int i = 0; i < 4; i++) {
		c = mix(c, vec3(0.32, 0.27, 0.16), v * front * under(0.0058, distance(p.xy, vec2(0.012, 1.135 - float(i) * 0.043))));
	}
	// bulsa at name tag
	c *= 1.0 - 0.5 * v * front * under(0.0016, abs(p.y - 1.262 - (p.x - 0.09) * 0.1)) * under(0.03, abs(p.x - 0.095));
	float tag = v * front * under(0.03, abs(p.x - 0.092)) * under(0.0085, abs(p.y - 1.292));
	c = mix(c, vec3(0.62, 0.5, 0.24), tag);
	c = mix(c, vec3(0.05), tag * under(0.022, abs(p.x - 0.092)) * under(0.0028, abs(p.y - 1.292)) * step(0.35, fract(p.x * 210.0)));
	c = mix(c, pants, body * under(0.975, p.y));
	c = mix(c, vec3(0.014), under(0.082, p.y));
	float dirt = smoothstep(0.5, 0.85, noise3(p) + 0.25 * noise3(p * 3.1) - 0.1);
	return c * mix(1.0, 0.45, luma * dirt) * mix(vec3(1.0), vec3(0.8, 0.78, 0.68), luma);
}

void vertex() {
	vec3 p = VERTEX;
	local_pos = p;
	float side = smoothstep(-0.05, 0.05, p.x) * 2.0 - 1.0;
	float s = sin(phase) * side;
	float c = cos(phase) * side;
	float arm = smoothstep(0.17, 0.215, abs(p.x)) * smoothstep(0.62, 0.72, p.y) * smoothstep(1.42, 1.3, p.y);
	float low = smoothstep(0.98, 0.55, p.y) * (1.0 - arm);
	// bestida: umaalon ang laylayan
	vec3 gown = vec3(0.0, max(0.0, c) * 0.035 * smoothstep(0.12, 0.0, p.y), s * 0.17 * low);
	// pantalon: umiikot sa balakang at tuhod
	float hip = smoothstep(1.0, 0.84, p.y) * (1.0 - arm);
	float a = s * 0.5;
	float bend = max(0.0, c) * 0.75 * smoothstep(0.56, 0.44, p.y);
	vec3 leg = vec3(0.0, (0.95 - p.y) * (1.0 - cos(a)) + bend * 0.12, (0.95 - p.y) * sin(a) - bend * max(0.0, 0.5 - p.y) * 0.8);
	p += mix(gown, leg * hip, legs) * amount;
	p.z -= s * arm * (1.36 - local_pos.y) * mix(0.28, 0.5, legs) * amount;
	// katawan
	float up = smoothstep(0.85, 1.4, local_pos.y);
	float tw = -sin(phase) * 0.07 * amount * up;
	p.xz = mat2(vec2(cos(tw), sin(tw)), vec2(-sin(tw), cos(tw))) * p.xz;
	p.x += sin(phase) * 0.014 * amount * up;
	p.y -= abs(sin(phase)) * 0.02 * amount;
	p.z += (local_pos.y * local_pos.y) * 0.1 * lean;
	p.z += sin(TIME * 1.3) * 0.0025 * up;
	if (hair) {
		p.z -= smoothstep(1.35, 0.7, local_pos.y) * (0.035 * amount + sin(phase * 0.5) * 0.02 * amount);
		p.x += smoothstep(1.35, 0.7, local_pos.y) * sin(phase + 0.8) * 0.02 * amount;
	}
	float head = smoothstep(1.4, 1.52, local_pos.y);
	float t = tilt * head;
	vec2 q = p.xy - vec2(0.0, 1.47);
	p.xy = vec2(0.0, 1.47) + mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * q;
	VERTEX = p;
}

void fragment() {
	ALBEDO = uniporme ? paint(local_pos) : pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	if (!FRONT_FACING && flip_back) {
		NORMAL = -NORMAL;
	}
	if (weave > 0.0) {
		vec3 w = texture(weave_normal, local_pos.xy * 4.0 + local_pos.zy * 4.0).xyz * 2.0 - 1.0;
		NORMAL = normalize(NORMAL + (vec3(w.xy, 0.0)) * weave);
	}
	if (uniporme) {
		// mga lukot
		float k = sin(local_pos.y * 58.0 + sin(local_pos.x * 26.0) * 2.2 + local_pos.z * 17.0) * sin(local_pos.y * 23.0 + local_pos.x * 31.0);
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(0.0, k * 0.16, 0.0, 0.0)).xyz);
	}
}
