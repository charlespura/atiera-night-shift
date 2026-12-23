extends Node
## Mga setting ng player. Naka-save sa user://settings.cfg

signal changed

var quality := 1  # 0 mababa, 1 katamtaman, 2 mataas
var sensitivity := 1.0
var volume := 0.9
var fullscreen := false
var brightness := 1.0  # 0.7 madilim, 1.6 maliwanag
var language := "en"
## Telepono ba ito? Puwedeng subukan sa PC: idagdag ang  -- --mobile
var mobile := OS.has_feature("mobile") or "--mobile" in OS.get_cmdline_user_args()
var fps := 60            # pinakamabilis na frame rate sa telepono
var show_fps := false
## Liwanag ng paligid; binababa ng night.gd kapag brownout.
var ambient := 1.0:
	set(v):
		ambient = v
		changed.emit()

## Mga wikang mapipili. Filipino ang nakasulat sa code; ang iba ay galing sa lang/*.po
const LANGS := {"en": "English", "fil": "Filipino"}

const PATH := "user://settings.cfg"

## Ilang guhit pababa ang iguguhit sa 3D ng telepono, kada quality. Buong linaw pa rin ang mga sulat at button.
const LINES := [540, 720, 960]
var _scale := 1.0        # kasalukuyang bawas para hindi bumagal
var _slow := 0
var _fast := 0
var _clock := 0.0

func _ready() -> void:
	var memory: int = OS.get_memory_info().get("physical", 0)
	if mobile and memory > 0 and memory < 5 << 30:
		quality = 0  # telepono na 4 GB pababa
	var c := ConfigFile.new()
	if c.load(PATH) == OK:
		quality = clampi(int(c.get_value("v", "quality", quality)), 0, 2)
		sensitivity = clampf(float(c.get_value("v", "sensitivity", sensitivity)), 0.2, 3.0)
		volume = clampf(float(c.get_value("v", "volume", volume)), 0.0, 1.0)
		language = str(c.get_value("v", "language", language))
		if not LANGS.has(language):
			language = "en"
		brightness = clampf(float(c.get_value("v", "brightness", brightness)), 0.7, 1.6)
		fullscreen = bool(c.get_value("v", "fullscreen", fullscreen))
		fps = 30 if int(c.get_value("v", "fps", fps)) == 30 else 60
		show_fps = bool(c.get_value("v", "show_fps", show_fps))
	TranslationServer.set_locale(language)
	apply.call_deferred()

func set_language(l: String) -> void:
	language = l
	TranslationServer.set_locale(l)
	save()
	changed.emit()

func save() -> void:
	var c := ConfigFile.new()
	for k in ["quality", "sensitivity", "volume", "fullscreen", "language", "brightness", "fps", "show_fps"]:
		c.set_value("v", k, get(k))
	c.save(PATH)

func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	if mobile:
		_apply_mobile()
		changed.emit()
		return
	if DisplayServer.get_name() != "headless":
		var is_full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		if fullscreen != is_full:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	var vp := get_viewport()
	vp.scaling_3d_scale = [0.67, 0.85, 1.0][quality]
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if quality < 2 else Viewport.SCALING_3D_MODE_BILINEAR
	changed.emit()

func _apply_mobile() -> void:
	Engine.max_fps = fps
	_scale = 1.0
	_slow = 0
	_fast = 0
	var vp := get_viewport()
	# mura ang MSAA sa telepono kaya iyon ang gamit imbes na SMAA
	vp.msaa_3d = Viewport.MSAA_DISABLED if quality == 0 else Viewport.MSAA_2X
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if quality == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if quality == 2 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.positional_shadow_atlas_size = [1024, 2048, 2048][quality]
	RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW][quality])
	_rescale()

func _rescale() -> void:
	var vp := get_viewport()
	var h := float(mini(vp.size.x, vp.size.y)) if vp is Window else 720.0
	vp.scaling_3d_scale = clampf(LINES[quality] * _scale / maxf(h, 1.0), 0.25, 1.0)

## Kapag bumabagal ang telepono, unti-unting binabawasan ang linaw ng 3D; ibinabalik kapag maluwag na.
func _process(dt: float) -> void:
	if not mobile or get_tree().paused:
		return
	_clock += dt
	if _clock < 1.0:
		return
	_clock = 0.0
	var now := Engine.get_frames_per_second()
	_slow = _slow + 1 if now < fps * 0.8 else 0
	_fast = _fast + 1 if now > fps * 0.95 else 0
	if _slow >= 3 and _scale > 0.6:
		_scale = maxf(0.6, _scale - 0.1)
		_slow = 0
		_rescale()
	elif _fast >= 20 and _scale < 1.0:
		_scale = minf(1.0, _scale + 0.05)
		_fast = 0
		_rescale()

## Isinasalin ang quality sa mga effect ng ilaw.
func apply_environment(env: Environment) -> void:
	if mobile:
		# hindi kaya ng telepono ang mga ito, kaya simpleng hamog at glow lang
		env.ssao_enabled = false
		env.ssil_enabled = false
		env.ssr_enabled = false
		env.volumetric_fog_enabled = false
		env.sdfgi_enabled = false
		env.glow_enabled = quality >= 1
		env.ambient_light_energy = 0.92 * ambient
		return
	env.ssao_enabled = true
	env.ssil_enabled = quality >= 1
	env.ssr_enabled = quality >= 1
	env.volumetric_fog_enabled = quality >= 1
	env.sdfgi_enabled = quality >= 2
	env.ambient_light_energy = (0.55 if quality >= 2 else 1.0) * ambient
