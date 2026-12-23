extends Node
## Mga setting ng player. Naka-save sa user://settings.cfg

signal changed

var quality := 1  # 0 mababa, 1 katamtaman, 2 mataas
var sensitivity := 1.0
var volume := 0.9
var fullscreen := false
var brightness := 1.0  # 0.7 madilim, 1.6 maliwanag
var language := "en"
## Liwanag ng paligid; binababa ng night.gd kapag brownout.
var ambient := 1.0:
	set(v):
		ambient = v
		changed.emit()

## Mga wikang mapipili. Filipino ang nakasulat sa code; ang iba ay galing sa lang/*.po
const LANGS := {"en": "English", "fil": "Filipino"}

const PATH := "user://settings.cfg"

func _ready() -> void:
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
	TranslationServer.set_locale(language)
	apply.call_deferred()

func set_language(l: String) -> void:
	language = l
	TranslationServer.set_locale(l)
	save()
	changed.emit()

func save() -> void:
	var c := ConfigFile.new()
	for k in ["quality", "sensitivity", "volume", "fullscreen", "language", "brightness"]:
		c.set_value("v", k, get(k))
	c.save(PATH)

func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	if DisplayServer.get_name() != "headless":
		var is_full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		if fullscreen != is_full:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	var vp := get_viewport()
	vp.scaling_3d_scale = [0.67, 0.85, 1.0][quality]
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if quality < 2 else Viewport.SCALING_3D_MODE_BILINEAR
	changed.emit()

## Isinasalin ang quality sa mga effect ng ilaw.
func apply_environment(env: Environment) -> void:
	env.ssao_enabled = true
	env.ssil_enabled = quality >= 1
	env.ssr_enabled = quality >= 1
	env.volumetric_fog_enabled = quality >= 1
	env.sdfgi_enabled = quality >= 2
	env.ambient_light_energy = (0.55 if quality >= 2 else 1.0) * ambient
