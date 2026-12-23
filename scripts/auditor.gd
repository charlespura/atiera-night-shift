class_name Auditor
extends Tao
## Nakikinig siya. Hindi siya nakakakita, kaya puwede kang tumayo nang tahimik habang dumadaan siya.

signal caught
signal heard

enum Mode { NAKATAGO, NAKATAYO, NAGLILIBOT, NAKIKINIG, PUMUPUNTA }

var mode := Mode.NAKATAGO
var player: Player
var from_x := 0.0
var to_x := 0.0
var lane_z := 0.0
var half_width := 0.62
var noise_at := Vector3.ZERO
var _dir := -1.0
var _timer := 0.0
var _grace := 0.0
var _side := 1.0
var _react := 0.0     # sandaling lingon bago siya sumugod

const WALK := 0.95
const RUSH := 2.5

func _ready() -> void:
	trousers = true
	stride = 4.1
	lumang_damit = true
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

## Magsimulang maglakad pabalik-balik sa pagitan ng dalawang x, sa gitna ng hallway na nasa z.
func patrol(pos: Vector3, a: float, b: float, z: float, grace := 3.0) -> void:
	stand(pos, pos + Vector3(b - a, 0, 0))
	from_x = minf(a, b)
	to_x = maxf(a, b)
	lane_z = z
	_dir = 1.0 if absf(pos.x - a) < absf(pos.x - b) == (b > a) else -1.0
	mode = Mode.NAGLILIBOT
	_grace = grace

## Tinatawag ng night2.gd kapag may ingay. `reach` = gaano kalayo ang abot nito sa metro.
func hear(where: Vector3, reach: float) -> void:
	if mode in [Mode.NAKATAGO, Mode.NAKATAYO] or _grace > 0.0:
		return
	if global_position.distance_to(where) > reach:
		return
	if mode != Mode.PUMUPUNTA:
		_react = 0.7
		heard.emit()
	noise_at = where
	mode = Mode.PUMUPUNTA

func listening() -> bool:
	return mode == Mode.NAKIKINIG

func _physics_process(dt: float) -> void:
	_grace = maxf(0.0, _grace - dt)
	if mode in [Mode.NAKATAGO, Mode.NAKATAYO]:
		return
	var p := player.global_position
	var me := global_position
	var near := Vector2(p.x - me.x, p.z - me.z).length()
	# mahuhuli ka lang kapag gumalaw ka sa tabi niya, o kapag ikaw mismo ang tinungo niya
	if _grace <= 0.0 and ((near < 0.95 and player.noise > 0.4) or (mode == Mode.PUMUPUNTA and near < 0.72)):
		mode = Mode.NAKATAYO
		caught.emit()
		return
	match mode:
		Mode.NAGLILIBOT:
			# lumilihis siya kapag may nakatayo sa daan, na parang may nararamdaman
			var ahead := (p.x - me.x) * _dir
			if ahead > 0.0 and ahead < 2.6 and absf(p.z - lane_z) < 1.1:
				_side = -1.0 if p.z > lane_z else 1.0
			var z := lane_z + (_side * half_width if ahead > -0.9 and ahead < 2.6 else 0.0)
			var goal := Vector3(me.x + _dir * 1.2, 0, z)
			_step(goal, WALK, dt)
			_timer -= dt
			if (_dir > 0.0 and me.x >= to_x) or (_dir < 0.0 and me.x <= from_x):
				_dir = -_dir
				_listen(2.6)
			elif _timer < 0.0:
				_timer = randf_range(6.0, 9.0)
				if ahead > 0.8 or ahead < -0.9:
					_listen(2.0)
		Mode.NAKIKINIG:
			animate(dt)
			pose("tilt", lerpf(0.0, 0.42 * _side, minf(1.0, (2.0 - _timer) * 1.5)))
			_timer -= dt
			if _timer < 0.0:
				pose("tilt", 0.0)
				_timer = randf_range(6.0, 9.0)
				mode = Mode.NAGLILIBOT
		Mode.PUMUPUNTA when _react > 0.0:
			_react -= dt
			turn_slowly(noise_at, dt, 7.0)
			animate(dt)
		Mode.PUMUPUNTA:
			var goal := Vector3(noise_at.x, 0, clampf(noise_at.z, lane_z - 0.8, lane_z + 0.8))
			if Vector2(goal.x - me.x, goal.z - me.z).length() < 0.45:
				_listen(3.2)
			else:
				_step(goal, RUSH, dt)

func _listen(secs: float) -> void:
	mode = Mode.NAKIKINIG
	_timer = secs

func _step(goal: Vector3, speed: float, dt: float) -> void:
	var move := goal - global_position
	move.y = 0.0
	global_position += move.limit_length(speed * dt)
	turn_slowly(goal, dt, 6.0)
	if animate(dt):
		Sfx.at(self, "step_shoe%d" % randi_range(1, 4), 2.0 if mode == Mode.PUMUPUNTA else -2.0, randf_range(0.92, 1.05))
