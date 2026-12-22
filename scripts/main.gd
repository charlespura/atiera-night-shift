extends Node3D
## Pinagdudugtong ang hotel, player, at kuwento.

@onready var hotel: Hotel = $Hotel
@onready var player: Player = $Player
@onready var babae: Babae = $Babae
@onready var bantay: Node3D = $Bantay
@onready var hud: HUD = $HUD
@onready var cctv: CCTVSystem = $CCTV
@onready var night: Night = $Night
@onready var env: WorldEnvironment = $WorldEnvironment
@onready var title_cam: Camera3D = $TitleCamera

func _ready() -> void:
	randomize()
	env.environment = env.environment.duplicate()
	Settings.apply_environment(env.environment)
	Settings.changed.connect(func() -> void: Settings.apply_environment(env.environment))
	for root in [bantay, babae]:
		_vertex_colors(root)
	for m: MeshInstance3D in bantay.find_children("*", "MeshInstance3D", true, false):
		m.layers = 1 << 10
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	player.cam.cull_mask &= ~(1 << 10)
	title_cam.cull_mask &= ~(1 << 10)
	cctv.setup(hotel)
	hud.cctv = cctv
	babae.player = player
	for k in ["hotel", "player", "babae", "bantay", "hud", "cctv"]:
		night.set(k, get(k))
	night.world_env = env
	night.setup()
	hud.playing(false)
	hud.start_pressed.connect(start)
	night.finished.connect(func() -> void: get_tree().reload_current_scene())
	title_cam.make_current()
	hud.mouse(true)
	Sfx.loop("amb_rain", -20.0, 2.0)
	hud.fade(0.0, 2.5)

func _vertex_colors(root: Node) -> void:
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var s := StandardMaterial3D.new()
		s.vertex_color_use_as_albedo = true
		s.vertex_color_is_srgb = true
		s.roughness = 0.92
		if m.name.begins_with("Buhok"):
			s.cull_mode = BaseMaterial3D.CULL_DISABLED
			s.roughness = 0.5
			s.metallic_specular = 0.22
		elif m.name.begins_with("Balat"):
			s.roughness = 0.5
			s.subsurf_scatter_enabled = true
			s.subsurf_scatter_strength = 0.2
		elif m.name.begins_with("Bestida"):
			s.normal_enabled = true
			s.normal_texture = load("res://assets/textures/linen_normal.png")
			s.uv1_triplanar = true
			s.uv1_scale = Vector3.ONE * 4.0
			s.backlight_enabled = true
			s.backlight = Color(0.12, 0.12, 0.11)
		m.material_override = s

func _process(dt: float) -> void:
	if hud.in_title:
		title_cam.rotation.y = -0.02 + sin(Time.get_ticks_msec() * 0.00012) * 0.05

func start() -> void:
	if not hud.in_title:
		return
	hud.hide_title()
	await hud.fade(1.0, 1.0)
	player.cam.make_current()
	hud.playing(true)
	night.run()
