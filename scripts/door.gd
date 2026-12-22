class_name HotelDoor
extends Node3D
## Pintong may bisagra. Ang node na ito mismo ang iniikot, kaya nasa gilid ang origin.

@export var room := ""
@export var locked := true
@export var open_angle := -100.0

var is_open := false
var _tween: Tween

@onready var led: MeshInstance3D = get_node_or_null("LED")

func _ready() -> void:
	set_led(Color(0.9, 0.08, 0.04))

func set_led(c: Color, energy := 3.0) -> void:
	if led:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = energy
		led.material_override = m

func swing(open: bool, time := 1.5, angle := open_angle) -> void:
	is_open = open
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "rotation_degrees:y", angle if open else 0.0, time)
	if open:
		Sfx.at(self, "door_creak", -6.0)

func slam() -> void:
	is_open = false
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(self, "rotation_degrees:y", 0.0, 0.16)
	await _tween.finished
	Sfx.at(self, "door_slam", 4.0)
