extends Node3D
## Pinagdudugtong ang hotel, player, at kuwento.

@onready var hotel: Hotel = $Hotel
@onready var player: Player = $Player
@onready var babae: Babae = $Babae
@onready var auditor: Auditor = $Auditor
@onready var doble: Kahalili = $Kahalili
@onready var bantay: Tao = $Bantay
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
	hud.world_env = env
	if hud.touch:
		player.touch = hud.touch
		hud.touch.player = player
	bantay.dress()
	bantay.cctv_only(true)
	for m: MeshInstance3D in bantay.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	player.cam.cull_mask &= ~(1 << 10)
	title_cam.cull_mask &= ~(1 << 10)
	cctv.setup(hotel)
	hud.cctv = cctv
	babae.player = player
	# nakikita lang ang Pasko at 2nd floor sa ikalawang gabi
	for k in ["Pasko", "Floor2", "D205"]:
		hotel.part(k).visible = false
	_ready_night(night)
	hud.playing(false)
	hud.start_pressed.connect(start)
	title_cam.make_current()
	hud.mouse(true)
	Sfx.loop("amb_rain", -20.0, 2.0)
	hud.fade(0.0, 2.5)

func _process(dt: float) -> void:
	if hud.in_title:
		title_cam.rotation.y = -0.02 + sin(Time.get_ticks_msec() * 0.00012) * 0.05

func _ready_night(n: Night, no := 1) -> void:
	night = n
	for k in ["hotel", "player", "babae", "bantay", "hud", "cctv"]:
		n.set(k, get(k))
	if n is Night2:
		n.auditor = auditor
	if n is Night3:
		n.doble = doble
	n.world_env = env
	n.setup()
	n.finished.connect(func() -> void:
		Progress.finish(no)
		if get_tree().current_scene == self:
			get_tree().reload_current_scene())

func start(no := 1) -> void:
	if not hud.in_title:
		return
	hud.hide_title()
	await hud.fade(1.0, 1.0)
	if no > 1:
		night.free()
		var n: Night = Night2.new() if no == 2 else Night3.new()
		n.name = "Night"
		add_child(n)
		_ready_night(n, no)
	player.cam.make_current()
	hud.playing(true)
	night.run()
