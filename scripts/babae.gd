class_name Babae
extends Tao
## Ang bisita sa D106. Gumagalaw lang siya kapag hindi mo tinitingnan.

signal caught

## SUMASAMA: kasama mo siya palabas (Gabi 3), kaya hindi ka niya huhulihin.
enum Mode { NAKATAGO, NAKATAYO, SUMUSUNOD, SUMASAMA }

@export var speed := 1.75

var mode := Mode.NAKATAGO
var player: Player
var path := Tao.paths()
var _grace := 0.0

func _ready() -> void:
	dress()
	visible = false

func stand(pos: Vector3, look: Vector3, only_cctv := false) -> void:
	mode = Mode.NAKATAYO
	global_position = pos
	turn_to(look)
	still()
	cctv_only(only_cctv)
	visible = true

func hide_away() -> void:
	mode = Mode.NAKATAGO
	visible = false

func stalk(pos: Vector3) -> void:
	stand(pos, player.global_position)
	mode = Mode.SUMUSUNOD
	_grace = 1.5
	pose("tilt", 0.0)

func follow(pos: Vector3) -> void:
	stand(pos, player.global_position)
	mode = Mode.SUMASAMA
	_grace = 0.5

func seen() -> bool:
	var c := player.cam
	var eye := c.global_position
	for h in [0.5, 1.1, 1.55]:
		var p: Vector3 = global_position + Vector3.UP * h
		if not c.is_position_in_frustum(p):
			continue
		var q := PhysicsRayQueryParameters3D.create(eye, p, 1)
		if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			return true
	return false

func _physics_process(dt: float) -> void:
	if mode != Mode.SUMUSUNOD and mode != Mode.SUMASAMA:
		return
	_grace -= dt
	var d := player.global_position - global_position
	d.y = 0.0
	if mode == Mode.SUMUSUNOD and d.length() < 0.95 and _grace < 0.0:
		mode = Mode.NAKATAYO
		caught.emit()
		return
	if seen() or _grace > 0.0:
		return  # naiiwan siya sa gitna ng hakbang
	if mode == Mode.SUMASAMA and d.length() < 1.7:
		animate(dt)
		return
	var goal := next_step(path, player.global_position)
	turn_to(player.global_position)
	var move := goal - global_position
	move.y = 0.0
	var v := speed if mode == Mode.SUMUSUNOD else (2.2 if d.length() < 3.5 else 3.2)
	global_position += move.limit_length(v * dt)
	global_position.y = 0.0
	if animate(dt):
		Sfx.at(self, "step_wet%d" % randi_range(1, 4), -4.0 if mode == Mode.SUMUSUNOD else -9.0, randf_range(0.85, 1.0))
		pose("tilt", randf_range(-0.35, 0.35) if mode == Mode.SUMUSUNOD else 0.0)
