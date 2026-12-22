class_name LightFixture
extends Node3D
## Isang ilaw: ang mga Light3D sa loob nito at ang mga mesh na "Glow..." ay sabay na lumiliwanag at dumidilim.

@export var zone := ""

var level := 1.0:
	set(v):
		level = v
		_apply()

var _lights: Array[Light3D] = []
var _base: Array[float] = []
var _glows: Array[StandardMaterial3D] = []
var _glow_base: Array[float] = []
var _t: Tween

func _ready() -> void:
	add_to_group("fixture")
	for n in find_children("*", "Light3D", true, false):
		_lights.append(n)
		_base.append(n.light_energy)
	for n in find_children("Glow*", "MeshInstance3D", true, false):
		var m: StandardMaterial3D = n.material_override.duplicate()
		n.material_override = m
		_glows.append(m)
		_glow_base.append(m.emission_energy_multiplier)
	_apply()

func _apply() -> void:
	for i in _lights.size():
		_lights[i].light_energy = _base[i] * level
		_lights[i].visible = level > 0.004
	for i in _glows.size():
		_glows[i].emission_energy_multiplier = _glow_base[i] * level

func fade(to: float, time: float) -> void:
	if _t:
		_t.kill()
	_t = create_tween()
	_t.tween_property(self, "level", to, time)

## Kumukurap bago tumigil sa `end`.
func flicker(time: float, end: float) -> void:
	if _t:
		_t.kill()
	_t = create_tween()
	var left := time
	while left > 0.0:
		var d := randf_range(0.03, 0.14)
		_t.tween_property(self, "level", [0.0, 0.12, 0.5, 1.0, 1.15].pick_random(), 0.0)
		_t.tween_interval(d)
		left -= d
	_t.tween_property(self, "level", end, 0.0)
