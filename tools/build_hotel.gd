extends Node
## Nagtatayo ng buong hotel at sine-save sa scenes/hotel.tscn.
##   godot --headless --path . res://tools/build_hotel.tscn
## PAALALA: kapag inedit mo na ang hotel.tscn sa editor, huwag na itong patakbuhin ulit. Papatungan nito ang gawa mo.
##
## Mapa (metro, tanaw mula sa itaas, -Z ay pahilaga):
##   Lobby      x -6..6     z 0..10
##   Security   x -5.8..-1.2  z -4.2..-0.2
##   Hallway    x 3..5.2    z -22..0
##   D106       x 5.4..10.6 z -20.2..-15.2

const TEX := "res://assets/textures/"
const MATS := "res://assets/materials/"
var root: Node3D        # ang buong hotel
var at: Node3D          # kung saan idinadagdag ang mga bagong node
var M := {}

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(MATS)
	materials()
	root = Node3D.new()
	root.name = "Hotel"
	root.set_script(load("res://scripts/hotel.gd"))
	lobby()
	front_desk()
	hallway()
	security()
	d106()
	exterior()
	probes()
	own(root)
	var ps := PackedScene.new()
	ps.pack(root)
	print("save: ", error_string(ResourceSaver.save(ps, "res://scenes/hotel.tscn")), "  nodes: ", ps.get_state().get_node_count())
	root.free()
	environments()
	get_tree().quit()

func environments() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.012, 0.015, 0.024)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.3, 0.26, 0.24)
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.2
	e.ssao_enabled = true
	e.ssao_radius = 0.9
	e.ssao_intensity = 2.6
	e.ssil_enabled = true
	e.ssil_radius = 4.0
	e.ssil_intensity = 1.1
	e.ssr_enabled = true
	e.ssr_max_steps = 56
	e.ssr_fade_in = 0.1
	e.glow_enabled = true
	e.glow_intensity = 0.4
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.1
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = 0.012
	e.volumetric_fog_albedo = Color(0.8, 0.76, 0.7)
	e.volumetric_fog_length = 28.0
	e.volumetric_fog_ambient_inject = 0.0
	e.sdfgi_use_occlusion = true
	e.sdfgi_min_cell_size = 0.1
	e.sdfgi_cascades = 4
	e.sdfgi_energy = 1.0
	e.sdfgi_read_sky_light = false
	ResourceSaver.save(e, "res://assets/environment.tres")
	var c := Environment.new()
	c.background_mode = Environment.BG_COLOR
	c.background_color = Color(0.01, 0.01, 0.012)
	c.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	c.ambient_light_color = Color(0.5, 0.55, 0.55)
	c.ambient_light_energy = 0.7
	c.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	c.tonemap_exposure = 1.3
	ResourceSaver.save(c, "res://assets/environment_cctv.tres")

func own(n: Node) -> void:
	for c in n.get_children():
		c.owner = root
		if c.scene_file_path == "":
			own(c)

# ---------------------------------------------------------------- materials
func mat(n: String, tex := "", metres := 1.0, props := {}) -> void:
	var m := StandardMaterial3D.new()
	if tex != "":
		for k in [["albedo_texture", "_albedo.jpg"], ["normal_texture", "_normal.png"], ["roughness_texture", "_rough.jpg"]]:
			if ResourceLoader.exists(TEX + tex + k[1]):
				m.set(k[0], load(TEX + tex + k[1]))
		m.normal_enabled = m.normal_texture != null
		if m.roughness_texture:
			m.roughness = 1.0
		m.uv1_scale = Vector3.ONE / metres
	for k in props:
		m.set(k, props[k])
	ResourceSaver.save(m, MATS + n + ".tres")
	M[n] = load(MATS + n + ".tres")

func glow(n: String, c: Color, e: float, a := Color.BLACK) -> void:
	mat(n, "", 1.0, {albedo_color = a if a != Color.BLACK else c, emission_enabled = true, emission = c, emission_energy_multiplier = e, roughness = 0.6})

func materials() -> void:
	mat("marble", "marble", 1.6)
	mat("blackmarble", "blackmarble", 1.7)
	mat("carpet", "carpet", 1.1, {metallic_specular = 0.2})
	mat("wallpaper", "wallpaper", 1.7, {metallic_specular = 0.3})
	mat("walnut", "walnut", 1.0)
	mat("walnut_dark", "walnut", 1.3, {albedo_color = Color(0.55, 0.5, 0.48)})
	mat("plaster", "plaster", 2.2)
	mat("trim", "plaster", 2.0, {albedo_color = Color(1.0, 0.97, 0.9), roughness = 0.7})
	mat("vinyl", "vinyl", 1.2)
	mat("paint_low", "plaster", 2.0, {albedo_color = Color(0.32, 0.4, 0.4), roughness = 0.55})
	mat("linen", "linen", 0.35, {albedo_color = Color(0.66, 0.63, 0.57), cull_mode = BaseMaterial3D.CULL_DISABLED})
	mat("curtain", "linen", 0.3, {albedo_color = Color(0.2, 0.23, 0.34), cull_mode = BaseMaterial3D.CULL_DISABLED})
	mat("navy_fabric", "linen", 0.2, {albedo_color = Color(0.1, 0.14, 0.27)})
	mat("room_carpet", "plaster", 1.3, {albedo_color = Color(0.36, 0.28, 0.2), metallic_specular = 0.15})
	mat("brass", "brushed", 0.3, {albedo_color = Color(0.83, 0.62, 0.32), metallic = 1.0, roughness = 0.75})
	mat("steel", "brushed", 0.5, {albedo_color = Color(0.55, 0.56, 0.58), metallic = 1.0})
	mat("grey_metal", "", 1.0, {albedo_color = Color(0.34, 0.36, 0.36), metallic = 0.4, roughness = 0.5})
	mat("dark_metal", "", 1.0, {albedo_color = Color(0.035, 0.035, 0.04), metallic = 0.6, roughness = 0.4})
	mat("plastic_black", "", 1.0, {albedo_color = Color(0.02, 0.02, 0.022), roughness = 0.42})
	mat("plastic_white", "", 1.0, {albedo_color = Color(0.76, 0.75, 0.7), roughness = 0.4})
	mat("screen_off", "", 1.0, {albedo_color = Color(0.006, 0.006, 0.008), roughness = 0.08})
	mat("red", "", 1.0, {albedo_color = Color(0.5, 0.03, 0.02), roughness = 0.3})
	mat("paper", "", 1.0, {albedo_color = Color(0.82, 0.78, 0.68), roughness = 0.95})
	mat("glass", "", 1.0, {transparency = BaseMaterial3D.TRANSPARENCY_ALPHA, albedo_color = Color(0.55, 0.65, 0.68, 0.1), roughness = 0.04, metallic_specular = 0.9})
	mat("asphalt", "plaster", 1.4, {albedo_color = Color(0.09, 0.1, 0.11), roughness_texture = null, roughness = 0.18})
	mat("puddle", "", 1.0, {albedo_texture = load(TEX + "puddle.png"), transparency = BaseMaterial3D.TRANSPARENCY_ALPHA, roughness = 0.03, metallic_specular = 0.8})
	for i in 2:
		mat("foot%d" % i, "", 1.0, {albedo_texture = load(TEX + "footprints.png"), albedo_color = Color(1, 1, 1, 0.75), transparency = BaseMaterial3D.TRANSPARENCY_ALPHA, uv1_scale = Vector3(0.5, 1, 1), uv1_offset = Vector3(0.5 * i, 0, 0), roughness = 0.06, metallic_specular = 0.8})
	for i in 3:
		mat("painting%d" % (i + 1), "", 1.0, {albedo_texture = load(TEX + "painting%d.jpg" % (i + 1)), roughness = 0.5})
	mat("logo", "", 1.0, {albedo_texture = load("res://assets/brand/atiera-logo.png"), transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR, alpha_scissor_threshold = 0.4, emission_enabled = true, emission_texture = load("res://assets/brand/atiera-logo.png"), emission = Color.BLACK, emission_energy_multiplier = 1.1, roughness = 0.35, metallic = 0.3})
	glow("bulb", Color(1.0, 0.72, 0.42), 7.0)
	glow("shade", Color(1.0, 0.66, 0.34), 1.5, Color(0.8, 0.7, 0.55))
	glow("strip", Color(1.0, 0.62, 0.28), 3.2)
	glow("tube", Color(0.8, 0.95, 1.0), 5.0)
	glow("exit", Color(0.08, 0.85, 0.3), 2.2)
	glow("redlight", Color(1.0, 0.1, 0.04), 4.0)
	glow("led_green", Color(0.1, 1.0, 0.3), 2.5)
	glow("led_blue", Color(0.15, 0.45, 1.0), 2.5)
	glow("window_far", Color(1.0, 0.75, 0.45), 0.7)
	glow("streetlamp", Color(1.0, 0.7, 0.36), 9.0)

# ---------------------------------------------------------------- mga gamit sa pagtayo
func group(n: String, parent: Node = null, pos := Vector3.ZERO, roty := 0.0) -> Node3D:
	var g := Node3D.new()
	g.name = n
	(parent if parent else root).add_child(g)
	g.position = pos
	g.rotation_degrees.y = roty
	at = g
	return g

func put(node: Node3D, n: String, pos: Vector3) -> Node3D:
	node.name = n
	at.add_child(node, true)
	node.position = pos
	return node

func box(n: String, pos: Vector3, size: Vector3, m: String, uv := 0, bevel := 0.004, solid := true) -> BevelBox:
	var b := BevelBox.new()
	b.size = size
	b.bevel = bevel
	b.uv_mode = uv
	b.solid = solid
	b.material_override = M[m]
	put(b, n, pos)
	return b

## Kahon mula sa dalawang sulok.
func span(n: String, a: Vector3, b: Vector3, m: String, uv := 1, bevel := 0.0, solid := true) -> BevelBox:
	return box(n, (a + b) * 0.5, (b - a).abs(), m, uv, bevel, solid)

func cyl(n: String, pos: Vector3, r: float, h: float, m: String, rot := Vector3.ZERO, r2 := -1.0, sides := 28) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r if r2 < 0 else r2
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return mesh(n, pos, c, m, rot)

func mesh(n: String, pos: Vector3, res: Mesh, m: String, rot := Vector3.ZERO) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = res
	i.material_override = M[m]
	put(i, n, pos)
	i.rotation_degrees = rot
	return i

func ball(n: String, pos: Vector3, r: float, m: String) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = 24
	s.rings = 12
	return mesh(n, pos, s, m)

func quad(n: String, pos: Vector3, size: Vector2, m: String, rot := Vector3.ZERO) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = size
	return mesh(n, pos, q, m, rot)

func model(n: String, file: String, pos: Vector3, roty := 0.0, s := Vector3.ONE, m := "") -> Node3D:
	var i: Node3D = load("res://assets/models/" + file + ".glb").instantiate()
	put(i, n, pos)
	i.rotation_degrees.y = roty
	i.scale = s
	if m != "":
		i.set_meta("material", MATS + m + ".tres")
	return i

func blocker(n: String, pos: Vector3, size: Vector3) -> void:
	var b := StaticBody3D.new()
	put(b, n, pos)
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	c.name = "Hugis"
	b.add_child(c)

func label(n: String, pos: Vector3, text: String, size: float, c: Color, rot := Vector3.ZERO, font := "marcellus") -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = load("res://assets/fonts/%s.woff2" % font)
	l.font_size = 96
	l.pixel_size = size / 96.0
	l.modulate = c
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	put(l, n, pos)
	l.rotation_degrees = rot
	return l

func use(id: String, prompt: String, pos: Vector3, size: Vector3, enabled := true, hold := 0.0) -> Interactable:
	var i := Interactable.new()
	i.id = id
	i.prompt = prompt
	i.enabled = enabled
	i.hold_time = hold
	put(i, "Gamitin_" + id, pos)
	var c := CollisionShape3D.new()
	c.name = "Hugis"
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	i.add_child(c)
	return i

func fixture(n: String, zone: String, pos: Vector3, roty := 0.0) -> LightFixture:
	var f := LightFixture.new()
	f.zone = zone
	put(f, n, pos)
	f.rotation_degrees.y = roty
	at = f
	return f

func omni(pos: Vector3, c: Color, e: float, r: float, shadow := false, size := 0.05) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = e
	l.omni_range = r
	l.omni_attenuation = 1.4
	l.shadow_enabled = shadow
	l.shadow_bias = 0.06
	l.shadow_normal_bias = 2.2
	l.light_size = size if shadow else 0.0
	l.light_volumetric_fog_energy = 0.6
	put(l, "Ilaw", pos)
	return l

func spot(pos: Vector3, c: Color, e: float, r: float, angle: float, shadow := true, rot := Vector3(-90, 0, 0)) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = c
	l.light_energy = e
	l.spot_range = r
	l.spot_angle = angle
	l.spot_attenuation = 1.1
	l.spot_angle_attenuation = 0.8
	l.light_specular = 0.35
	l.shadow_enabled = shadow
	l.shadow_bias = 0.03
	l.light_size = 0.04 if shadow else 0.0
	put(l, "Ilaw", pos)
	l.rotation_degrees = rot
	return l

const WARM := Color(1.0, 0.74, 0.46)

func downlight(zone: String, pos: Vector3, e := 2.4, angle := 38.0, shadow := true) -> void:
	var back := at
	fixture("Downlight", zone, pos)
	cyl("Singsing", Vector3(0, -0.006, 0), 0.07, 0.012, "brass")
	cyl("Glow", Vector3(0, -0.013, 0), 0.052, 0.004, "bulb")
	spot(Vector3(0, -0.03, 0), WARM, e, 5.5, angle, shadow).light_specular = 0.06
	at = back

func sconce(zone: String, pos: Vector3, roty: float, e := 1.2, shadow := false) -> void:
	var back := at
	fixture("Sconce", zone, pos, roty)   # lokal na +Z ang palabas sa pader
	box("Likod", Vector3(0, 0, 0.012), Vector3(0.09, 0.3, 0.024), "brass", 0, 0.006, false)
	cyl("Braso", Vector3(0, -0.08, 0.06), 0.009, 0.09, "brass", Vector3(90, 0, 0))
	cyl("Tasa", Vector3(0, -0.085, 0.11), 0.024, 0.03, "brass")
	cyl("GlowShade", Vector3(0, 0.03, 0.11), 0.062, 0.19, "shade", Vector3.ZERO, 0.045)
	omni(Vector3(0, 0.04, 0.2), WARM, e * 0.42, 3.6, shadow)
	at = back

## Pader na may mga butas para sa pinto. axis "x" = pahalang (z = pos), "z" = patayo (x = pos).
func wall(axis: String, pos: float, a: float, b: float, h: float, holes := []) -> void:
	for r in runs(a, b, h, holes):
		seg("Pader", axis, pos, r[0], r[1], r[2], r[3], 0.2, "plaster", 0.0, true)

func runs(a: float, b: float, h: float, holes: Array) -> Array:
	var out := []
	var x := a
	for o in holes:
		if o[0] > x:
			out.append([x, o[0], 0.0, h])
		if o[2] < h:
			out.append([o[0], o[1], o[2], h])
		x = o[1]
	if x < b:
		out.append([x, b, 0.0, h])
	return out

func seg(n: String, axis: String, pos: float, a: float, b: float, y0: float, y1: float, thick: float, m: String, bevel := 0.0, solid := false, uv := 1) -> void:
	if b - a < 0.005 or y1 - y0 < 0.005:
		return
	var c := Vector3((a + b) / 2, (y0 + y1) / 2, pos) if axis == "x" else Vector3(pos, (y0 + y1) / 2, (a + b) / 2)
	var s := Vector3(b - a, y1 - y0, thick) if axis == "x" else Vector3(thick, y1 - y0, b - a)
	box(n, c, s, m, uv, bevel, solid)

## Balat ng pader sa isang gilid: side = +1 o -1 (kung saan nakaharap).
func finish(axis: String, face: float, side: float, a: float, b: float, h: float, style: String, holes := []) -> void:
	for r in runs(a, b, h, holes):
		var low: bool = r[2] == 0.0
		match style:
			"hotel":
				seg("Wallpaper", axis, face + side * 0.004, r[0], r[1], 0.9 if low else r[2], r[3], 0.008, "wallpaper")
				if low:
					var len_: float = r[1] - r[0]
					seg("Panel", axis, face + side * 0.008, r[0], r[1], 0.0, 0.92, 0.016, "walnut_dark", 0.0, false, 2)
					var n := maxi(1, roundi(len_ / 0.62))
					for i in n + 1:
						var x: float = r[0] + len_ * i / n
						seg("Stile", axis, face + side * 0.014, maxf(r[0], x - 0.04), minf(r[1], x + 0.04), 0.14, 0.86, 0.028, "walnut", 0.006, false, 2)
					seg("Riles", axis, face + side * 0.0145, r[0], r[1], 0.78, 0.9, 0.029, "walnut", 0.005, false, 2)
					seg("Chairrail", axis, face + side * 0.024, r[0], r[1], 0.9, 0.95, 0.048, "walnut", 0.012, false, 2)
					seg("Baseboard", axis, face + side * 0.018, r[0], r[1], 0.0, 0.15, 0.036, "walnut", 0.008, false, 2)
			"room":
				seg("Wallpaper", axis, face + side * 0.004, r[0], r[1], r[2], r[3], 0.008, "wallpaper")
				if low:
					seg("Baseboard", axis, face + side * 0.012, r[0], r[1], 0.0, 0.11, 0.024, "walnut", 0.006, false, 2)
			"security":
				if low:
					seg("Pintura", axis, face + side * 0.003, r[0], r[1], 0.0, 1.2, 0.006, "paint_low")
					seg("Skirting", axis, face + side * 0.006, r[0], r[1], 0.0, 0.1, 0.012, "plastic_black", 0.003)
	if style != "security":
		seg("Crown", axis, face + side * 0.03, a, b, h - 0.1, h, 0.06, "trim", 0.02)
		seg("Crown2", axis, face + side * 0.015, a, b, h - 0.15, h - 0.1, 0.03, "trim", 0.008)

## Pinto. Lokal na ayos: ang pader ay nasa kahabaan ng Z, ang hallway ay nasa -X.
func door(room: String, pos: Vector3, roty: float, plate := true, locked := true) -> void:
	var back := at
	group("Pinto_" + room, back, pos, roty)
	var w := 0.9
	var h := 2.1
	for s in [-1, 1]:
		box("Hamba", Vector3(0, h / 2 + 0.02, s * (w / 2 + 0.035)), Vector3(0.25, h + 0.04, 0.07), "walnut", 2, 0.008)
		box("Casing", Vector3(-0.112, h / 2 + 0.03, s * (w / 2 + 0.07)), Vector3(0.03, h + 0.06, 0.1), "walnut", 2, 0.01, false)
	box("Ibabaw", Vector3(0, h + 0.035, 0), Vector3(0.25, 0.07, w + 0.14), "walnut", 2, 0.008)
	box("CasingTop", Vector3(-0.112, h + 0.085, 0), Vector3(0.032, 0.12, w + 0.28), "walnut", 2, 0.012, false)
	var frame := at
	var d := HotelDoor.new()
	d.room = room
	d.locked = locked
	put(d, "Dahon", Vector3(0.0, 0, w / 2))
	at = d
	box("Kahoy", Vector3(0, h / 2 + 0.005, -w / 2), Vector3(0.045, h - 0.015, w - 0.012), "walnut", 2, 0.004)
	for y in [[0.52, 0.72], [1.45, 0.96]]:
		for s in [-1, 1]:
			box("Moldura", Vector3(s * 0.024, y[0], -w / 2), Vector3(0.014, y[1], 0.62), "walnut", 2, 0.007, false)
			box("Panel", Vector3(s * 0.027, y[0], -w / 2), Vector3(0.014, y[1] - 0.09, 0.53), "walnut_dark", 2, 0.007, false)
	for s in [-1, 1]:
		box("Lock", Vector3(s * 0.03, 1.04, -w + 0.075), Vector3(0.022, 0.25, 0.066), "brass", 0, 0.008, false)
		cyl("Baras", Vector3(s * 0.056, 0.98, -w + 0.075), 0.01, 0.045, "brass", Vector3(0, 0, 90))
		box("Hawakan", Vector3(s * 0.078, 0.98, -w + 0.135), Vector3(0.016, 0.022, 0.135), "brass", 0, 0.007, false)
	box("Reader", Vector3(-0.044, 1.115, -w + 0.075), Vector3(0.008, 0.06, 0.05), "plastic_black", 0, 0.003, false)
	box("LED", Vector3(-0.049, 1.135, -w + 0.075), Vector3(0.004, 0.006, 0.022), "led_green", 0, 0.001, false)
	cyl("Silipan", Vector3(-0.026, 1.52, -w / 2), 0.009, 0.01, "brass", Vector3(0, 0, 90))
	at = frame
	if plate:
		box("Plaka", Vector3(-0.118, 1.55, -w / 2 - 0.29), Vector3(0.012, 0.13, 0.2), "brass", 0, 0.005, false)
		box("PlakaLoob", Vector3(-0.124, 1.55, -w / 2 - 0.29), Vector3(0.006, 0.11, 0.18), "plastic_black", 0, 0.002, false)
		label("Numero", Vector3(-0.1315, 1.55, -w / 2 - 0.29), room, 0.08, Color(0.95, 0.76, 0.42), Vector3(0, -90, 0))
	use("door_" + room, "Buksan", Vector3(0, 1.05, 0), Vector3(0.34, 2.1, 0.9))
	at = back

func painting(k: int, pos: Vector3, roty: float, w := 0.9) -> void:
	var back := at
	group("Painting", back, pos, roty)
	var h := w * 0.667
	for s in [-1, 1]:
		box("FrameV", Vector3(s * (w / 2 + 0.02), 0, 0.02), Vector3(0.05, h + 0.09, 0.04), "brass", 0, 0.012, false)
		box("FrameH", Vector3(0, s * (h / 2 + 0.02), 0.02), Vector3(w + 0.09, 0.05, 0.04), "brass", 0, 0.012, false)
	quad("Larawan", Vector3(0, 0, 0.012), Vector2(w, h), "painting%d" % k)
	at = back

func cctv(n: String, pos: Vector3, target: Vector3, fov: float) -> void:
	var back := at
	var m := Marker3D.new()
	put(m, n, pos)
	m.look_at_from_position(pos, target)
	m.add_to_group("cctv_marker", true)
	m.set_meta("fov", fov)
	at = back
	cyl("CCTVBase", pos + Vector3(0, 0.13, 0), 0.075, 0.05, "plastic_white")
	ball("CCTVDome", pos + Vector3(0, 0.105, 0), 0.06, "screen_off")

# ---------------------------------------------------------------- LOBBY
func lobby() -> void:
	group("Lobby")
	var L := at
	span("Sahig", Vector3(-6, -0.1, 0), Vector3(6, 0, 10), "marble")
	span("Kisame", Vector3(-6, 3.8, 0), Vector3(6, 3.9, 10), "plaster")
	for x in [-2.0, 2.0]:
		span("BigaZ", Vector3(x - 0.14, 3.62, 0), Vector3(x + 0.14, 3.8, 10), "trim", 1, 0.015, false)
	for z in [3.35, 6.7]:
		span("BigaX", Vector3(-6, 3.63, z - 0.14), Vector3(6, 3.8, z + 0.14), "trim", 1, 0.015, false)
	var north := [[-5.565, -4.535, 2.165], [3.0, 5.2, 2.6]]
	wall("x", -0.1, -6.2, 6.2, 3.8, north)
	finish("x", 0.0, 1, -6, 6, 3.8, "hotel", [[-5.64, -4.46, 2.22], [2.86, 5.34, 2.74]])
	wall("z", -6.1, -0.2, 10.2, 3.8)
	finish("z", -6.0, 1, 0, 10, 3.8, "hotel")
	wall("z", 6.1, -0.2, 10.2, 3.8, [[5.2, 6.7, 2.3]])
	finish("z", 6.0, -1, 0, 10, 3.8, "hotel", [[5.0, 6.9, 2.5]])
	wall("x", 10.1, -6.2, 6.2, 3.8, [[-3, 3, 3.0]])
	finish("x", 10.0, -1, -6, 6, 3.8, "hotel", [[-3.1, 3.1, 3.1]])
	# arko papuntang hallway
	for x in [2.93, 5.27]:
		box("Arko", Vector3(x, 1.35, -0.1), Vector3(0.16, 2.7, 0.34), "walnut", 2, 0.012)
	box("ArkoTop", Vector3(4.1, 2.69, -0.1), Vector3(2.5, 0.18, 0.34), "walnut", 2, 0.012, false)
	box("Signage", Vector3(4.1, 2.95, 0.03), Vector3(1.3, 0.22, 0.03), "plastic_black", 0, 0.006, false)
	label("SignText", Vector3(4.1, 2.95, 0.054), "D101 – D106", 0.16, Color(1.0, 0.8, 0.45)).shaded = false
	# elevator
	span("ElevLikod", Vector3(6.0, 0, 5.2), Vector3(6.2, 2.3, 6.7), "dark_metal")
	for s in [-1, 1]:
		box("ElevPinto", Vector3(6.0, 1.12, 5.95 + s * 0.372), Vector3(0.05, 2.24, 0.735), "steel", 0, 0.004)
		box("ElevCasing", Vector3(5.98, 1.2, 5.95 + s * 0.85), Vector3(0.1, 2.4, 0.2), "blackmarble", 1, 0.008)
	box("ElevTop", Vector3(5.98, 2.4, 5.95), Vector3(0.1, 0.22, 1.9), "blackmarble", 1, 0.008, false)
	box("ElevPanel", Vector3(5.92, 1.15, 4.88), Vector3(0.02, 0.2, 0.09), "steel", 0, 0.004, false)
	label("ElevNum", Vector3(5.925, 2.4, 5.95), "1", 0.12, Color(1, 0.25, 0.1), Vector3(0, -90, 0), "share-tech-mono").shaded = false
	# salamin na entrada
	for x in [-3.0, -1.5, 0.0, 1.5, 3.0]:
		box("Poste", Vector3(x, 1.5, 10.08), Vector3(0.07, 3.0, 0.1), "dark_metal", 0, 0.006)
	for y in [0.05, 2.35, 2.97]:
		box("Tawid", Vector3(0, y, 10.08), Vector3(6.0, 0.08, 0.09), "dark_metal", 0, 0.006, false)
	for i in 4:
		box("Salamin", Vector3(-2.25 + i * 1.5, 1.5, 10.08), Vector3(1.44, 2.9, 0.012), "glass", 0, 0.0)
	for x in [-0.12, 0.12]:
		cyl("Pull", Vector3(x, 1.15, 9.96), 0.014, 0.7, "brass")
	use("entrance", "Lumabas sa pinto", Vector3(0, 1.2, 10.0), Vector3(1.4, 2.0, 0.3))
	box("Doormat", Vector3(0, 0.008, 8.9), Vector3(2.6, 0.016, 1.5), "navy_fabric", 0, 0.004, false)
	# haligi
	for x in [-3.55, 3.55]:
		box("Haligi", Vector3(x, 1.9, 9.1), Vector3(0.5, 3.8, 0.5), "blackmarble", 1, 0.02)
		box("HaligiBase", Vector3(x, 0.1, 9.1), Vector3(0.6, 0.2, 0.6), "brass", 0, 0.015, false)
	# upuan
	box("Rug", Vector3(-3.6, 0.007, 6.2), Vector3(3.6, 0.014, 3.6), "carpet", 1, 0.004, false)
	model("Sofa", "GlamVelvetSofa", Vector3(-5.2, 0, 6.2), 90)
	blocker("SofaBlock", Vector3(-5.2, 0.4, 6.2), Vector3(1.1, 0.8, 2.6))
	model("Silya1", "SheenChair", Vector3(-2.5, 0, 5.4), -65)
	model("Silya2", "SheenChair", Vector3(-2.5, 0, 7.1), -115)
	for z in [5.4, 7.1]:
		blocker("SilyaBlock", Vector3(-2.5, 0.4, z), Vector3(0.7, 0.8, 0.8))
	box("Mesa", Vector3(-3.85, 0.4, 6.2), Vector3(0.7, 0.035, 1.15), "blackmarble", 0, 0.008)
	for x in [-0.28, 0.28]:
		for z in [-0.5, 0.5]:
			cyl("Paa", Vector3(-3.85 + x, 0.19, 6.2 + z), 0.014, 0.385, "brass")
	model("Vase", "GlassVaseFlowers", Vector3(-3.85, 0.418, 6.3))
	box("Magazine", Vector3(-3.78, 0.424, 5.85), Vector3(0.21, 0.008, 0.29), "navy_fabric", 0, 0.002, false).rotation_degrees.y = 18
	model("Halaman1", "DiffuseTransmissionPlant", Vector3(-5.35, 0, 9.3), 30)
	model("Halaman2", "DiffuseTransmissionPlant", Vector3(5.3, 0, 8.6), 160)
	model("Halaman3", "DiffuseTransmissionPlant", Vector3(5.6, 0, 0.6), 250)
	painting(1, Vector3(-5.99, 2.05, 6.2), 90, 1.5)
	painting(2, Vector3(5.99, 1.9, 2.8), -90, 1.1)
	painting(3, Vector3(-4.6, 2.0, 9.99), 180, 1.0)
	box("SideTable", Vector3(-5.5, 0.52, 4.2), Vector3(0.5, 0.03, 0.5), "walnut", 2, 0.006)
	cyl("SideLeg", Vector3(-5.5, 0.26, 4.2), 0.025, 0.5, "brass")
	cyl("SideBase", Vector3(-5.5, 0.012, 4.2), 0.17, 0.024, "brass")
	fixture("LamparaLobby", "lobby", Vector3(-5.5, 0.535, 4.2))
	model("Lampara", "IridescenceLamp", Vector3.ZERO)
	ball("GlowBulb", Vector3(0, 0.4, 0), 0.035, "bulb")
	omni(Vector3(0, 0.46, 0), WARM, 1.6, 4.5, true)
	at = L
	# chandelier
	fixture("Chandelier", "lobby", Vector3(0.2, 2.85, 6.0))
	for r in [[0.95, 0.0], [0.6, 0.32]]:
		var tm := TorusMesh.new()
		tm.inner_radius = r[0] - 0.022
		tm.outer_radius = r[0] + 0.022
		tm.rings = 64
		tm.ring_segments = 12
		mesh("Singsing", Vector3(0, r[1], 0), tm, "brass")
		var n := 14 if r[0] > 0.8 else 9
		for i in n:
			var a := TAU * i / n
			cyl("Kandila", Vector3(cos(a) * r[0], r[1] + 0.06, sin(a) * r[0]), 0.014, 0.08, "brass", Vector3.ZERO, -1, 10)
			ball("GlowBulb", Vector3(cos(a) * r[0], r[1] + 0.125, sin(a) * r[0]), 0.027, "bulb")
	for i in 3:
		var a := TAU * i / 3
		var p := Vector3(cos(a) * 0.95, 0, sin(a) * 0.95)
		var rod := cyl("Kable", p * 0.5 + Vector3(0, 0.4, 0), 0.005, 1.24, "brass", Vector3.ZERO, -1, 8)
		rod.rotation_degrees = Vector3(0, -rad_to_deg(a), 50)
	cyl("Tangkay", Vector3(0, 0.86, 0), 0.012, 0.3, "brass")
	omni(Vector3(0, -0.12, 0), WARM, 2.0, 9.0, true, 0.25).light_specular = 0.0
	at = L
	downlight("lobby", Vector3(4.1, 3.79, 1.4), 3.2, 34)
	downlight("lobby", Vector3(-4.0, 3.79, 8.3), 2.6, 36, false)
	downlight("lobby", Vector3(0.0, 3.79, 9.0), 3.0, 40)
	downlight("lobby", Vector3(5.0, 3.79, 5.95), 2.6, 34, false)
	sconce("lobby", Vector3(2.35, 1.85, 0.0), 0, 0.9)
	cctv("CAM1", Vector3(5.6, 3.3, 8.2), Vector3(-1.6, 0.5, 2.4), 70)
	emergency(Vector3(1.9, 3.2, 0.03), 0)

func emergency(pos: Vector3, roty: float) -> void:
	var back := at
	fixture("Emergency", "emergency", pos, roty)
	box("Kahon", Vector3(0, 0, 0.04), Vector3(0.28, 0.12, 0.07), "plastic_white", 0, 0.01, false)
	for s in [-1, 1]:
		cyl("Glow", Vector3(s * 0.09, -0.08, 0.07), 0.032, 0.035, "redlight", Vector3(60, 0, 0))
	spot(Vector3(0, -0.08, 0.12), Color(1.0, 0.14, 0.06), 1.3, 7.5, 62, true, Vector3(-35, 180, 0))
	at = back

# ---------------------------------------------------------------- FRONT DESK
func front_desk() -> void:
	group("FrontDesk")
	var D := at
	var x0 := -4.2
	var x1 := 1.2
	span("Harap", Vector3(x0, 0, 2.36), Vector3(x1, 1.08, 2.58), "walnut_dark", 2, 0.004)
	var n := 54
	for i in n:
		box("Slat", Vector3(x0 + 0.05 + (x1 - x0 - 0.1) * i / (n - 1), 0.56, 2.592), Vector3(0.045, 0.9, 0.03), "walnut", 2, 0.006, false)
	span("Kick", Vector3(x0, 0, 2.55), Vector3(x1, 0.1, 2.61), "brass", 0, 0.004, false)
	span("Marmol", Vector3(x0 - 0.04, 1.08, 2.18), Vector3(x1 + 0.04, 1.13, 2.7), "blackmarble", 1, 0.008)
	span("Trabahuan", Vector3(x0, 0.73, 1.7), Vector3(x1, 0.77, 2.36), "walnut", 2, 0.005)
	for x in [x0 + 0.03, x1 - 0.03]:
		span("Gilid", Vector3(x - 0.03, 0, 1.7), Vector3(x + 0.03, 1.08, 2.58), "walnut", 2, 0.005)
	for x in [-3.1, 0.2]:
		span("Drawer", Vector3(x - 0.3, 0.05, 1.76), Vector3(x + 0.3, 0.73, 2.34), "walnut_dark", 2, 0.005)
		for y in [0.2, 0.42, 0.62]:
			box("DrawerPull", Vector3(x, y, 1.75), Vector3(0.14, 0.014, 0.02), "brass", 0, 0.005, false)
	fixture("DeskStrip", "lobby", Vector3((x0 + x1) / 2, 1.062, 2.615))
	box("GlowStrip", Vector3.ZERO, Vector3(x1 - x0 - 0.1, 0.012, 0.012), "strip", 0, 0.0, false)
	for x in [-1.8, 0.0, 1.8]:
		omni(Vector3(x, -0.05, 0.12), Color(1.0, 0.6, 0.28), 0.35, 1.6)
	at = D
	# likod na pader at logo
	span("BackPanel", Vector3(-3.95, 0, 0.0), Vector3(0.95, 3.3, 0.05), "walnut_dark", 2, 0.004)
	for i in 41:
		box("BackSlat", Vector3(-3.9 + 4.8 * i / 40.0, 1.65, 0.065), Vector3(0.05, 3.3, 0.035), "walnut", 2, 0.006, false)
	fixture("Logo", "lobby", Vector3(-1.5, 2.25, 0.1))
	box("LogoBoard", Vector3(0, 0, 0.03), Vector3(2.5, 1.0, 0.04), "plastic_black", 0, 0.01, false)
	quad("GlowLogo", Vector3(0, 0, 0.054), Vector2(1.85, 0.917), "logo")
	for s in [-1, 1]:
		box("GlowHalo", Vector3(0, s * 0.51, 0.02), Vector3(2.48, 0.012, 0.012), "strip", 0, 0.0, false)
		omni(Vector3(0, s * 0.62, 0.1), Color(1.0, 0.62, 0.3), 0.4, 2.0)
	at = D
	downlight("lobby", Vector3(-3.1, 3.79, 2.0), 3.0, 30)
	downlight("lobby", Vector3(0.2, 3.79, 2.0), 3.0, 30)
	# monitor ng PMS
	group("Terminal", D, Vector3(-2.2, 0.77, 2.14), 180)   # nakaharap sa hilaga
	box("Paa", Vector3(0, 0.008, 0), Vector3(0.24, 0.016, 0.17), "plastic_black", 0, 0.005, false)
	box("Leeg", Vector3(0, 0.1, -0.03), Vector3(0.05, 0.2, 0.025), "plastic_black", 0, 0.004, false)
	box("Kaha", Vector3(0, 0.3, 0), Vector3(0.56, 0.36, 0.03), "plastic_black", 0, 0.008, false)
	quad("PMSScreen", Vector3(0, 0.303, 0.0158), Vector2(0.532, 0.3325), "screen_off")
	omni(Vector3(0, 0.3, 0.25), Color(0.7, 0.82, 1.0), 0.28, 1.4).name = "ScreenLight"
	box("Keyboard", Vector3(0, 0.012, 0.24), Vector3(0.42, 0.018, 0.13), "plastic_black", 0, 0.006, false)
	for r in 4:
		for k in 13:
			box("Key", Vector3(-0.186 + k * 0.031, 0.024, 0.2 + r * 0.028), Vector3(0.026, 0.008, 0.023), "grey_metal", 0, 0.003, false)
	box("Mouse", Vector3(0.29, 0.016, 0.24), Vector3(0.055, 0.028, 0.095), "plastic_black", 0, 0.012, false)
	use("terminal", "Gamitin ang ATIÉRA system", Vector3(0, 0.25, 0.08), Vector3(0.6, 0.5, 0.45))
	at = D
	model("Telepono", "telepono", Vector3(-1.35, 0.77, 2.02), 180)
	use("phone", "Sagutin ang telepono", Vector3(-1.35, 0.85, 2.02), Vector3(0.3, 0.22, 0.32), false)
	box("Endorsement", Vector3(-2.95, 0.772, 1.92), Vector3(0.15, 0.002, 0.21), "paper", 0, 0.0, false).rotation_degrees.y = -14
	use("note", "Basahin ang endorsement", Vector3(-2.95, 0.8, 1.92), Vector3(0.26, 0.12, 0.3))
	var kc := box("KeyCard", Vector3(-0.35, 0.774, 1.95), Vector3(0.086, 0.003, 0.054), "navy_fabric", 0, 0.001, false)
	kc.rotation_degrees.y = 22
	use("keycard", "Kunin ang master key card", Vector3(-0.35, 0.8, 1.95), Vector3(0.24, 0.12, 0.22), false)
	# bell sa ibabaw
	cyl("BellBase", Vector3(-0.6, 1.137, 2.5), 0.045, 0.014, "plastic_black")
	var hs := SphereMesh.new()
	hs.radius = 0.042
	hs.height = 0.042
	hs.is_hemisphere = true
	mesh("Bell", Vector3(-0.6, 1.146, 2.5), hs, "brass")
	cyl("BellPin", Vector3(-0.6, 1.193, 2.5), 0.006, 0.014, "brass")
	use("bell", "Pindutin ang bell", Vector3(-0.6, 1.17, 2.5), Vector3(0.14, 0.14, 0.14))
	model("DeskVase", "GlassVaseFlowers", Vector3(0.75, 1.13, 2.42), 40)
	# paskil ng mga susi
	box("KeyBoard", Vector3(-4.2, 1.55, 0.03), Vector3(0.36, 0.44, 0.03), "walnut_dark", 2, 0.006, false)
	for i in 6:
		var p := Vector3(-4.3 + (i % 2) * 0.2, 1.68 - (i / 2) * 0.13, 0.05)
		cyl("Kawit", p + Vector3(0, 0.035, 0.008), 0.004, 0.03, "brass", Vector3(90, 0, 0), -1, 8)
		if i != 5:
			box("Tag", p + Vector3(0, -0.01, 0.006), Vector3(0.05, 0.07, 0.005), "brass", 0, 0.002, false)
		label("Tag%d" % i, p + Vector3(0, -0.065, 0.004), "D10%d" % (i + 1), 0.022, Color(0.9, 0.8, 0.6))

# ---------------------------------------------------------------- HALLWAY
func hallway() -> void:
	group("Hallway")
	var H := at
	span("Sahig", Vector3(2.8, -0.1, -22), Vector3(5.4, 0, -0.0), "walnut_dark", 1)
	box("Carpet", Vector3(4.1, 0.006, -11.0), Vector3(2.12, 0.014, 21.9), "carpet", 1, 0.004, false)
	span("Kisame", Vector3(2.8, 2.6, -22), Vector3(5.4, 2.7, -0.2), "plaster")
	var west := [-15.5, -10.0, -4.5]
	var east := [-17.5, -10.0, -4.5]
	var hole := func(zs: Array, pad: float, top: float) -> Array: return zs.map(func(z: float) -> Array: return [z - 0.45 - pad, z + 0.45 + pad, top])
	wall("z", 2.9, -22.2, -0.2, 2.6, hole.call(west, 0.065, 2.165))
	finish("z", 3.0, 1, -22, -0.27, 2.6, "hotel", hole.call(west, 0.14, 2.24))
	wall("z", 5.3, -22.2, -0.2, 2.6, hole.call(east, 0.065, 2.165))
	finish("z", 5.2, -1, -22, -0.27, 2.6, "hotel", hole.call(east, 0.14, 2.24))
	wall("x", -22.1, 2.8, 5.4, 2.6)
	finish("x", -22.0, 1, 3, 5.2, 2.6, "hotel")
	for i in 3:
		door("D10%d" % [5, 3, 1][i], Vector3(2.9, 0, west[i]), 180)
		door("D10%d" % [6, 4, 2][i], Vector3(5.3, 0, east[i]), 0)
	# itim sa likod ng mga pintong hindi nabubuksan
	for z in west:
		span("Likod", Vector3(2.3, 0, z - 0.6), Vector3(2.78, 2.3, z + 0.6), "screen_off")
	for z in [-10.0, -4.5]:
		span("Likod", Vector3(5.42, 0, z - 0.6), Vector3(5.9, 2.3, z + 0.6), "screen_off")
	# fire exit sa dulo
	box("ExitDoor", Vector3(4.35, 1.05, -21.96), Vector3(0.95, 2.1, 0.06), "grey_metal", 0, 0.006)
	box("PushBar", Vector3(4.35, 1.0, -21.88), Vector3(0.75, 0.05, 0.05), "steel", 0, 0.01, false)
	use("fire_exit", "Itulak", Vector3(4.35, 1.05, -21.9), Vector3(0.95, 2.0, 0.24))
	fixture("ExitSign", "exit", Vector3(4.35, 2.33, -21.95))
	box("Kahon", Vector3(0, 0, 0), Vector3(0.42, 0.18, 0.06), "plastic_black", 0, 0.006, false)
	box("GlowExit", Vector3(0, 0, 0.03), Vector3(0.39, 0.15, 0.006), "exit", 0, 0.002, false)
	label("ExitText", Vector3(0, 0, 0.035), "EXIT", 0.11, Color(0.95, 1, 0.95), Vector3.ZERO, "inter-semibold").shaded = false
	omni(Vector3(0, -0.05, 0.25), Color(0.1, 0.9, 0.35), 0.7, 3.4)
	at = H
	# breaker
	group("Breaker", H, Vector3(3.03, 1.45, -20.7), 90)
	box("Kahon", Vector3(0, 0, 0.05), Vector3(0.42, 0.6, 0.1), "grey_metal", 0, 0.008)
	box("Takip", Vector3(-0.38, 0, 0.12), Vector3(0.4, 0.58, 0.012), "grey_metal", 0, 0.004, false).rotation_degrees.y = 20
	for i in 5:
		for s in [-1, 1]:
			box("Switch", Vector3(s * 0.07, 0.06 - i * 0.065, 0.105), Vector3(0.09, 0.045, 0.02), "plastic_black", 0, 0.004, false)
	box("Lever", Vector3(0, 0.19, 0.13), Vector3(0.05, 0.13, 0.035), "red", 0, 0.008, false)
	label("BreakerText", Vector3(0, 0.34, 0.03), "MAIN BREAKER", 0.045, Color(0.95, 0.85, 0.3), Vector3.ZERO, "inter-semibold")
	use("breaker", "Hawakan ang E para i-on", Vector3(0, 0, 0.12), Vector3(0.6, 0.75, 0.3), false, 3.2)
	at = H
	# fire extinguisher
	cyl("FEKatawan", Vector3(5.09, 0.98, -13.2), 0.062, 0.36, "red")
	ball("FETaas", Vector3(5.09, 1.16, -13.2), 0.062, "red")
	cyl("FELeeg", Vector3(5.09, 1.24, -13.2), 0.02, 0.05, "dark_metal")
	box("FEHawak", Vector3(5.06, 1.28, -13.2), Vector3(0.12, 0.02, 0.02), "dark_metal", 0, 0.004, false)
	# console table
	box("Console", Vector3(3.17, 0.8, -7.3), Vector3(0.3, 0.035, 1.0), "blackmarble", 0, 0.008)
	for z in [-0.42, 0.42]:
		for x in [-0.09, 0.09]:
			box("ConsolePaa", Vector3(3.17 + x, 0.39, -7.3 + z), Vector3(0.02, 0.78, 0.02), "brass", 0, 0.004, false)
	model("HallVase", "GlassVaseFlowers", Vector3(3.17, 0.818, -7.3), 80)
	painting(2, Vector3(3.01, 1.72, -7.3), 90, 0.85)
	painting(3, Vector3(5.19, 1.65, -7.3), -90, 0.8)
	painting(1, Vector3(3.01, 1.65, -12.7), 90, 0.8)
	painting(2, Vector3(3.01, 1.65, -18.6), 90, 0.7)
	for z in [-2.3, -8.6, -14.2, -19.6]:
		sconce("hall", Vector3(5.2 - 0.009, 1.75, z), -90, 1.0)
	for z in [-2.3, -8.6, -13.9, -19.4]:
		sconce("hall", Vector3(3.0 + 0.009, 1.75, z), 90, 1.0)
	for z in [-4.5, -10.0, -16.5]:
		downlight("hall", Vector3(4.1, 2.595, z), 1.7, 40)
	cctv("CAM2", Vector3(4.1, 2.38, -0.55), Vector3(4.1, 0.6, -9.0), 62)
	cctv("CAM3", Vector3(3.25, 2.38, -21.6), Vector3(4.7, 0.7, -15.5), 72)
	emergency(Vector3(4.1, 2.35, -0.24), 180)
	# mga basang bakas ng paa (nakatago hanggang sa event)
	group("Bakas", H)
	at.visible = false
	var pts := [Vector3(5.75, 0, -17.5), Vector3(4.45, 0, -17.4), Vector3(4.15, 0, -16.2), Vector3(4.1, 0, 0.6), Vector3(2.6, 0, 3.4), Vector3(-4.3, 0, 3.5), Vector3(-5.05, 0, 2.2), Vector3(-5.05, 0, 0.3)]
	var k := 0
	for i in pts.size() - 1:
		var dir: Vector3 = (pts[i + 1] - pts[i])
		var steps := int(dir.length() / 0.42)
		for s in steps:
			var pl := PlaneMesh.new()
			pl.size = Vector2(0.24, 0.24)
			var side := dir.normalized().cross(Vector3.UP) * (0.07 if k % 2 else -0.07)
			var f := mesh("Paa", pts[i].lerp(pts[i + 1], (s + 0.5) / steps) + side + Vector3(0, 0.0185, 0), pl, "foot%d" % (k % 2))
			f.rotation_degrees.y = rad_to_deg(atan2(-dir.x, -dir.z)) + randf_range(-6, 6)
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			k += 1

# ---------------------------------------------------------------- SECURITY ROOM
func security() -> void:
	group("Security")
	var S := at
	span("Sahig", Vector3(-6, -0.1, -4.4), Vector3(-1.0, 0, 0), "vinyl")
	span("Kisame", Vector3(-6, 2.6, -4.4), Vector3(-1.0, 2.7, -0.2), "plaster")
	wall("z", -5.9, -4.4, -0.2, 2.6)
	wall("z", -1.1, -4.4, -0.2, 2.6)
	wall("x", -4.3, -6.0, -1.0, 2.6)
	finish("z", -5.8, 1, -4.2, -0.2, 2.6, "security")
	finish("z", -1.2, -1, -4.2, -0.2, 2.6, "security")
	finish("x", -4.2, 1, -5.8, -1.2, 2.6, "security")
	finish("x", -0.2, -1, -5.8, -1.2, 2.6, "security", [[-5.5, -4.6, 2.14]])
	door("Security", Vector3(-5.05, 0, -0.1), 90, false, false)
	label("SecText", Vector3(-4.15, 1.95, 0.02), "SECURITY", 0.06, Color(0.95, 0.76, 0.42))
	# mesa at mga monitor
	span("Mesa", Vector3(-5.0, 0.72, -4.18), Vector3(-2.1, 0.76, -3.45), "grey_metal", 0, 0.006)
	for x in [-4.95, -2.15]:
		span("Paa", Vector3(x - 0.03, 0, -4.15), Vector3(x + 0.03, 0.72, -3.5), "dark_metal", 0, 0.004)
	span("Rack", Vector3(-4.65, 1.02, -4.19), Vector3(-2.45, 1.98, -4.14), "dark_metal", 0, 0.006, false)
	for i in 4:
		var p := Vector3(-4.05 + (i % 2) * 1.0, 1.72 - (i / 2) * 0.46, -4.09)
		box("Kaha%d" % (i + 1), p, Vector3(0.76, 0.44, 0.06), "plastic_black", 0, 0.01, false)
		quad("Feed%d" % (i + 1), p + Vector3(0, 0, 0.0315), Vector2(0.72, 0.405), "screen_off")
	omni(Vector3(-3.55, 1.45, -3.6), Color(0.6, 0.85, 0.95), 0.5, 2.6).name = "FeedLight"
	box("Panel", Vector3(-3.55, 0.785, -3.75), Vector3(0.7, 0.05, 0.26), "plastic_black", 0, 0.012, false)
	for i in 12:
		box("Buton", Vector3(-3.8 + (i % 6) * 0.05, 0.814, -3.79 + (i / 6) * 0.06), Vector3(0.034, 0.012, 0.034), "led_blue" if i == 1 else "grey_metal", 0, 0.004, false)
	cyl("Stick", Vector3(-3.36, 0.85, -3.75), 0.012, 0.09, "dark_metal")
	ball("StickTop", Vector3(-3.36, 0.9, -3.75), 0.022, "plastic_black")
	use("cctv", "Tingnan ang mga CCTV", Vector3(-3.55, 1.3, -3.95), Vector3(2.1, 1.3, 0.7))
	# upuan
	group("Chair", S, Vector3(-2.55, 0, -2.75), -140)
	box("Upo", Vector3(0, 0.47, 0), Vector3(0.48, 0.08, 0.47), "navy_fabric", 0, 0.03)
	box("Sandal", Vector3(0, 0.83, -0.24), Vector3(0.44, 0.55, 0.06), "navy_fabric", 0, 0.028)
	cyl("Poste", Vector3(0, 0.27, 0), 0.028, 0.34, "steel")
	for i in 5:
		var a := TAU * i / 5
		var b := box("Bituin", Vector3(cos(a) * 0.15, 0.09, sin(a) * 0.15), Vector3(0.3, 0.03, 0.04), "plastic_black", 0, 0.008, false)
		b.rotation.y = -a
		ball("Gulong", Vector3(cos(a) * 0.29, 0.032, sin(a) * 0.29), 0.032, "plastic_black")
	at = S
	# server rack at lockers
	span("ServerRack", Vector3(-1.85, 0, -4.1), Vector3(-1.23, 1.9, -3.3), "dark_metal", 0, 0.008)
	for i in 9:
		box("Server", Vector3(-1.86, 0.3 + i * 0.17, -3.7), Vector3(0.03, 0.14, 0.7), "plastic_black", 0, 0.004, false)
		for k in 3:
			box("LED", Vector3(-1.878, 0.3 + i * 0.17, -3.95 + k * 0.05), Vector3(0.004, 0.008, 0.012), "led_green" if (i + k) % 3 else "led_blue", 0, 0.001, false)
	for i in 3:
		span("Locker", Vector3(-5.79, 0, -3.35 + i * 0.42), Vector3(-5.35, 1.85, -2.95 + i * 0.42), "grey_metal", 0, 0.006)
		for y in [1.5, 1.55, 1.6]:
			box("Vent", Vector3(-5.347, y, -3.15 + i * 0.42), Vector3(0.006, 0.012, 0.2), "plastic_black", 0, 0.001, false)
		box("LockerPull", Vector3(-5.34, 1.0, -3.02 + i * 0.42), Vector3(0.02, 0.09, 0.02), "steel", 0, 0.005, false)
	box("Whiteboard", Vector3(-1.21, 1.5, -1.9), Vector3(0.02, 0.8, 1.2), "plastic_white", 0, 0.006, false)
	label("WB", Vector3(-1.223, 1.55, -1.9), "NIGHT SHIFT\nround: 12 / 2 / 4\n\nD106 – huwag bebentahan", 0.075, Color(0.12, 0.16, 0.4), Vector3(0, -90, 0), "inter")
	for x in [-3.6]:
		fixture("Fluorescent", "security", Vector3(x, 2.56, -2.2))
		box("Kahon", Vector3(0, 0.02, 0), Vector3(1.3, 0.05, 0.28), "plastic_white", 0, 0.01, false)
		for s in [-1, 1]:
			cyl("GlowTube", Vector3(0, -0.02, s * 0.07), 0.014, 1.2, "tube", Vector3(0, 0, 90))
		omni(Vector3(0, -0.2, 0), Color(0.82, 0.95, 1.0), 2.2, 5.5, true, 0.2)
		at = S
	cctv("CAM4", Vector3(-1.5, 2.38, -0.5), Vector3(-3.7, 0.8, -3.3), 84)

# ---------------------------------------------------------------- D106
func d106() -> void:
	group("D106")
	var R := at
	span("Sahig", Vector3(5.4, -0.1, -20.4), Vector3(10.8, 0.004, -15.0), "room_carpet")
	span("Kisame", Vector3(5.4, 2.6, -20.4), Vector3(10.8, 2.7, -15.0), "plaster")
	wall("x", -20.3, 5.4, 10.8, 2.6)
	wall("x", -15.1, 5.4, 10.8, 2.6)
	wall("z", 10.7, -20.2, -15.2, 2.6, [])
	finish("x", -20.2, 1, 5.4, 10.6, 2.6, "room")
	finish("x", -15.2, -1, 5.4, 10.6, 2.6, "room")
	finish("z", 10.6, -1, -20.2, -15.2, 2.6, "room")
	finish("z", 5.4, 1, -20.2, -15.2, 2.6, "room", [[-18.0, -17.0, 2.18]])
	# kama
	var bx := 8.2
	span("BedBase", Vector3(bx - 0.88, 0.08, -20.05), Vector3(bx + 0.88, 0.32, -17.98), "walnut", 2, 0.01)
	span("Mattress", Vector3(bx - 0.85, 0.32, -20.02), Vector3(bx + 0.85, 0.58, -18.02), "linen", 0, 0.06)
	model("Kumot", "kumot", Vector3(bx, 0.59, -19.45), 0, Vector3(1, 1, 0.92), "linen")
	for x in [-0.42, 0.42]:
		model("Unan", "unan", Vector3(bx + x, 0.69, -19.72), x * 14, Vector3.ONE, "linen")
	for i in 4:
		box("Headboard", Vector3(bx - 0.75 + i * 0.5, 0.95, -20.14), Vector3(0.49, 0.85, 0.09), "navy_fabric", 0, 0.03, false)
	for x in [bx - 1.25, bx + 1.25]:
		box("Nightstand", Vector3(x, 0.28, -19.92), Vector3(0.46, 0.5, 0.42), "walnut", 2, 0.008)
		box("NSPull", Vector3(x, 0.38, -19.7), Vector3(0.12, 0.014, 0.02), "brass", 0, 0.005, false)
		fixture("LamparaD106", "d106", Vector3(x, 0.53, -19.95))
		model("Lampara", "IridescenceLamp", Vector3.ZERO)
		ball("GlowBulb", Vector3(0, 0.4, 0), 0.035, "bulb")
		omni(Vector3(0, 0.46, 0), WARM, 1.3, 4.6, x < bx)
		at = R
	painting(2, Vector3(bx, 1.85, -20.19), 0, 1.1)
	# TV
	box("TVConsole", Vector3(bx, 0.32, -15.45), Vector3(1.7, 0.5, 0.42), "walnut", 2, 0.008)
	box("TV", Vector3(bx, 1.2, -15.26), Vector3(1.24, 0.72, 0.05), "plastic_black", 0, 0.008, false)
	quad("TVScreen", Vector3(bx, 1.2, -15.2865), Vector2(1.2, 0.68), "screen_off", Vector3(0, 180, 0))
	var tl := omni(Vector3(bx, 1.2, -15.8), Color(0.65, 0.78, 1.0), 0.0, 4.5, true)
	tl.name = "TVLight"
	# bintana, kurtina, aircon
	box("WindowFrame", Vector3(10.59, 1.4, -17.8), Vector3(0.05, 1.6, 2.0), "dark_metal", 0, 0.006, false)
	for s in [-1, 1]:
		box("WindowGlass", Vector3(10.562, 1.4, -17.8 + s * 0.48), Vector3(0.01, 1.48, 0.92), "screen_off", 0, 0.0, false)
	cyl("Riles", Vector3(10.48, 2.28, -17.8), 0.012, 2.8, "brass", Vector3(90, 0, 0))
	model("Kurtina1", "kurtina", Vector3(10.46, 0.03, -18.95), 90, Vector3(0.95, 2.24, 1), "curtain")
	model("Kurtina2", "kurtina", Vector3(10.46, 0.03, -16.6), 90, Vector3(0.95, 2.24, 1), "curtain")
	box("Aircon", Vector3(10.47, 2.42, -17.8), Vector3(0.22, 0.27, 0.86), "plastic_white", 0, 0.03, false)
	box("AirconVent", Vector3(10.38, 2.315, -17.8), Vector3(0.09, 0.03, 0.72), "plastic_black", 0, 0.006, false)
	var pud := PlaneMesh.new()
	pud.size = Vector2(1.5, 1.7)
	mesh("Puddle", Vector3(9.85, 0.009, -17.75), pud, "puddle").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var drip := Marker3D.new()
	put(drip, "DripPoint", Vector3(10.3, 0.4, -17.8))
	# aparador, silya, banyo
	span("Aparador", Vector3(5.42, 0, -16.5), Vector3(6.02, 2.1, -15.24), "walnut", 2, 0.008)
	for s in [-1, 1]:
		box("AparadorPinto", Vector3(6.03, 1.07, -15.87 + s * 0.31), Vector3(0.03, 1.98, 0.6), "walnut_dark", 2, 0.006, false)
		cyl("AparadorPull", Vector3(6.06, 1.05, -15.87 + s * 0.05), 0.008, 0.24, "brass")
	model("SilyaD106", "SheenChair", Vector3(9.8, 0, -15.95), -150)
	blocker("SilyaBlock", Vector3(9.8, 0.4, -15.95), Vector3(0.7, 0.8, 0.7))
	box("RegCard", Vector3(bx + 0.1, 0.685, -18.7), Vector3(0.15, 0.003, 0.21), "paper", 0, 0.0, false).rotation_degrees.y = 24
	use("regcard", "Kunin ang registration card", Vector3(bx + 0.1, 0.72, -18.7), Vector3(0.36, 0.22, 0.36), false)
	use("tv", "TV", Vector3(bx, 1.2, -15.3), Vector3(1.24, 0.72, 0.16), false)
	fixture("KisameD106", "sira", Vector3(8.0, 2.58, -17.6))
	cyl("Base", Vector3.ZERO, 0.17, 0.03, "brass")
	cyl("GlowDome", Vector3(0, -0.03, 0), 0.14, 0.04, "shade", Vector3.ZERO, 0.16)
	omni(Vector3(0, -0.2, 0), WARM, 1.0, 5.0, true, 0.15)
	at = R

# ---------------------------------------------------------------- LABAS (maulang kalye)
func exterior() -> void:
	group("Labas")
	var X := at
	span("Kalye", Vector3(-25, -0.2, 10.2), Vector3(25, -0.03, 45), "asphalt", 1, 0.0, false)
	span("Canopy", Vector3(-4, 3.2, 10.2), Vector3(4, 3.35, 13), "dark_metal", 0, 0.01, false)
	for p in [Vector3(-6, 0, 19), Vector3(8, 0, 23)]:
		cyl("Poste", p + Vector3(0, 2.6, 0), 0.05, 5.4, "dark_metal")
		box("Braso", p + Vector3(0, 5.25, -0.5), Vector3(0.06, 0.06, 1.1), "dark_metal", 0, 0.01, false)
		box("Lamp", p + Vector3(0, 5.2, -1.0), Vector3(0.24, 0.05, 0.4), "streetlamp", 0, 0.01, false)
		spot(p + Vector3(0, 5.1, -1.0), Color(1.0, 0.72, 0.4), 9.0, 11.0, 58, false)
	for i in 7:
		var bh: float = [9, 14, 7, 18, 11, 8, 15][i]
		span("Gusali", Vector3(-24 + i * 7, 0, 38), Vector3(-18.5 + i * 7, bh, 44), "plastic_black", 0, 0.0, false)
		for w in 9:
			if (w * 7 + i * 5) % 4 == 0:
				box("Bintana", Vector3(-23 + i * 7 + (w % 3) * 1.6, 1.5 + (w / 3) * 2.2, 37.98), Vector3(0.8, 1.0, 0.04), "window_far", 0, 0.0, false)
	var rain := GPUParticles3D.new()
	rain.amount = 1400
	rain.lifetime = 0.75
	rain.preprocess = 1.0
	rain.visibility_aabb = AABB(Vector3(-10, -8, -8), Vector3(20, 16, 16))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(9, 0.2, 6.5)
	pm.direction = Vector3(0.08, -1, 0)
	pm.spread = 1.5
	pm.initial_velocity_min = 10.0
	pm.initial_velocity_max = 12.0
	pm.gravity = Vector3(0, -6, 0)
	rain.process_material = pm
	var streak := QuadMesh.new()
	streak.size = Vector2(0.006, 0.42)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	sm.albedo_color = Color(0.75, 0.8, 0.9, 0.16)
	streak.material = sm
	rain.draw_pass_1 = streak
	put(rain, "Ulan", Vector3(0, 7.5, 20))
	at = X
	# umagang ilaw para sa ending
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.8, 0.6)
	sun.light_energy = 0.0
	sun.shadow_enabled = true
	sun.visible = false
	put(sun, "Araw", Vector3(0, 5, 20))
	sun.rotation_degrees = Vector3(-17, 14, 0)

func probes() -> void:
	group("Probes")
	for p in [["Lobby", Vector3(0, 1.9, 5), Vector3(12.1, 3.9, 10.2), Vector3(0, -0.2, 0.8)], ["Hall", Vector3(4.1, 1.3, -11), Vector3(2.5, 2.7, 22.2), Vector3(0, 0.1, 0)], ["D106", Vector3(8, 1.3, -17.7), Vector3(5.4, 2.7, 5.2), Vector3.ZERO], ["Security", Vector3(-3.5, 1.3, -2.2), Vector3(4.8, 2.7, 4.2), Vector3.ZERO]]:
		var r := ReflectionProbe.new()
		r.size = p[2]
		r.origin_offset = p[3]
		r.box_projection = true
		r.interior = true
		r.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		r.enable_shadows = false
		r.max_distance = 30
		put(r, "Probe" + p[0], p[1])
