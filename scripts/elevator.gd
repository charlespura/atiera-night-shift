class_name Elevator
extends Node3D
## Dalawang pintong dumudulas. May magkaparehong cab sa bawat palapag; night2.gd ang naglilipat sa player.

@export var floor_no := 1
var is_open := false
var _t: Tween

@onready var a: Node3D = $PintoA
@onready var b: Node3D = $PintoB
@onready var num: Label3D = $Numero

var _a0 := 0.0
var _b0 := 0.0

func _ready() -> void:
	_a0 = a.position.z
	_b0 = b.position.z

func slide(open: bool, time := 1.25) -> void:
	is_open = open
	if _t:
		_t.kill()
	_t = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_t.tween_property(a, "position:z", _a0 - (0.7 if open else 0.0), time)
	_t.tween_property(b, "position:z", _b0 + (0.7 if open else 0.0), time)
	Sfx.at(self, "elev_door", -2.0)

func show_floor(s: String) -> void:
	num.text = s
	var inside := get_node_or_null("NumeroLoob") as Label3D
	if inside:
		inside.text = s
