class_name Kahalili
extends Tao
## Kabaligtaran ng babae sa unang gabi: gumagalaw lang siya kapag TINITINGNAN mo siya.

signal caught

enum Mode { NAKATAGO, NAKATAYO, NAGHIHINTAY }

var mode := Mode.NAKATAGO
var player: Player
var path := Tao.paths()
var _grace := 0.0
var _stare := 0.0      # gaano na katagal nakatingin; mas matagal, mas mabilis siya

func _ready() -> void:
	trousers = true
	stride = 4.1
	dress()
	visible = false

func stand(pos: Vector3, look: Vector3, only_cctv := false) -> void:
	mode = Mode.NAKATAYO
	global_position = pos
	turn_to(look)
	still()
	_stare = 0.0
	cctv_only(only_cctv)
	visible = true

func hide_away() -> void:
	mode = Mode.NAKATAGO
	visible = false

func hunt(pos: Vector3, grace := 1.0) -> void:
	stand(pos, player.global_position)
	mode = Mode.NAGHIHINTAY
	_grace = grace

## Nasa gitna ba siya ng paningin? Hindi kasama ang gilid ng screen, para puwede siyang lampasan.
func watched() -> bool:
	var c := player.cam
	for h in [0.9, 1.55]:
		var p: Vector3 = global_position + Vector3.UP * h
		if (p - c.global_position).normalized().dot(-c.global_basis.z) < 0.84:
			continue
		var q := PhysicsRayQueryParameters3D.create(c.global_position, p, 1)
		if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			return true
	return false

func _physics_process(dt: float) -> void:
	if mode != Mode.NAGHIHINTAY:
		return
	_grace -= dt
	if not watched():
		_stare = maxf(0.0, _stare - dt * 1.5)
		return  # naiiwan siya sa gitna ng hakbang
	if _grace > 0.0:
		return
	_stare += dt
	var d := player.global_position - global_position
	d.y = 0.0
	if d.length() < 0.9 and _stare > 0.25:
		mode = Mode.NAKATAYO
		caught.emit()
		return
	turn_slowly(player.global_position, dt, 9.0)
	if d.length() > 0.7:
		var move := next_step(path, player.global_position) - global_position
		move.y = 0.0
		global_position += move.limit_length(lerpf(1.1, 3.1, clampf(_stare / 2.2, 0.0, 1.0)) * dt)
		global_position.y = 0.0
	if animate(dt):
		Sfx.at(self, "step_shoe%d" % randi_range(1, 4), 1.0, randf_range(0.96, 1.08))
