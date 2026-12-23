class_name Player
extends CharacterBody3D
## First-person na player: WASD, Shift para tumakbo, C o Ctrl para maglakad nang tahimik, F flashlight, E gamitin.

signal target_changed(t: Interactable)
signal step(surface: String)

const WALK := 2.3
const RUN := 3.7
const QUIET := 1.05
const EYE := 1.62

var can_move := false
## Kapag false, puwedeng lumingon pero hindi puwedeng humakbang.
var can_walk := true
## Gaano kaingay ang galaw ngayon: 0 nakatayo, 0.2 tahimik, 0.6 lakad, 1 takbo.
var noise := 0.0
## Totoo kapag may baha sa ground floor (Gabi 3).
var flooded := false
var has_flashlight := true
var target: Interactable
var hold := 0.0
## Ginagamit ng automatic na test: direksyong lalakaran sa mundo.
var auto_dir := Vector3.ZERO
var auto_run := false
var auto_quiet := false
var auto_use := false
## Mga kontrol sa telepono; wala ito sa PC.
var touch: TouchControls
## Kapag may laman, dito nakatutok ang flashlight (gamit sa jumpscare).
var torch_aim := Vector3.ZERO

var _yaw := 0.0
var _pitch := 0.0
var _bob := 0.0
var _step_at := 0.0
var _shake := 0.0
var _seat: Tween

@onready var head: Node3D = $Head
@onready var cam: Camera3D = $Head/Camera
@onready var ray: RayCast3D = $Head/Camera/Ray
@onready var torch: SpotLight3D = $Head/Torch

func _ready() -> void:
	torch.visible = false
	head.top_level = false

func face(point: Vector3) -> void:
	var d := point - (global_position + Vector3.UP * EYE)
	_yaw = atan2(-d.x, -d.z)
	_pitch = atan2(d.y, Vector2(d.x, d.z).length())
	rotation.y = _yaw
	head.rotation.x = _pitch

func face_smooth(point: Vector3, time: float) -> void:
	var d := point - (global_position + Vector3.UP * EYE)
	var y := _yaw + wrapf(atan2(-d.x, -d.z) - _yaw, -PI, PI)
	var p := atan2(d.y, Vector2(d.x, d.z).length())
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(self, "_yaw", y, time)
	t.tween_property(self, "_pitch", p, time)
	await t.finished

func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)
	if Settings.mobile and amount >= 0.015:
		Input.vibrate_handheld(int(amount * 6000.0))

## Lumingon nang ganito karami (sukat ng galaw ng mouse o daliri).
func look(d: Vector2) -> void:
	_yaw -= d.x * 0.0021 * Settings.sensitivity
	_pitch = clampf(_pitch - d.y * 0.0021 * Settings.sensitivity, -1.45, 1.45)

func _unhandled_input(e: InputEvent) -> void:
	if not can_move:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(e.relative)
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F:
		toggle_torch()

func toggle_torch() -> void:
	if has_flashlight:
		torch.visible = not torch.visible
		Sfx.play("flashlight", -8.0)

func _physics_process(dt: float) -> void:
	var dir := Vector3.ZERO
	var run := false
	var quiet := false
	if can_move and can_walk:
		var v := Vector2(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
		if touch:
			v += touch.stick.normalized()
		dir = (Basis(Vector3.UP, _yaw) * Vector3(v.x, 0, v.y)).limit_length(1.0)
		quiet = Input.is_physical_key_pressed(KEY_C) or Input.is_physical_key_pressed(KEY_CTRL)
		run = Input.is_physical_key_pressed(KEY_SHIFT)
		if touch:
			run = run or touch.run
			quiet = quiet or touch.quiet or (not run and touch.stick != Vector2.ZERO and touch.stick.length() < TouchControls.SOFT)
		run = run and not quiet
		if auto_dir != Vector3.ZERO:
			dir = auto_dir
			run = auto_run
			quiet = auto_quiet
	var speed := RUN if run else (QUIET if quiet else WALK)
	var goal := dir * speed
	velocity.x = move_toward(velocity.x, goal.x, dt * 14.0)
	velocity.z = move_toward(velocity.z, goal.z, dt * 14.0)
	velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * dt
	move_and_slide()
	noise = 0.0 if Vector2(velocity.x, velocity.z).length() < 0.25 else (1.0 if run else (0.2 if quiet else 0.6))
	rotation.y = _yaw
	head.rotation.x = _pitch
	_walk_feel(dt)
	_aim(dt)

func _walk_feel(dt: float) -> void:
	var sp := Vector2(velocity.x, velocity.z).length()
	_bob += sp * dt * 2.05
	_shake = move_toward(_shake, 0.0, dt * 0.25)
	var amp := clampf(sp / WALK, 0.0, 1.3)
	cam.position = Vector3(cos(_bob * 0.5 * PI) * 0.018, absf(sin(_bob * 0.5 * PI)) * -0.028, 0) * amp
	cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake
	cam.rotation.z = lerpf(cam.rotation.z, -velocity.dot(global_basis.x) * 0.004, dt * 6.0)
	# bahagyang nahuhuli ang flashlight sa tingin, gaya ng totoong hawak sa kamay
	if torch_aim != Vector3.ZERO:
		torch.look_at(torch_aim)
	else:
		torch.global_basis = torch.global_basis.slerp(cam.global_basis, 1.0 - exp(-dt * 11.0)).orthonormalized()
	if _bob - _step_at > 2.0:
		_step_at = _bob
		step.emit(surface())

func surface() -> String:
	var p := global_position
	if p.x > 40.0:
		return "marble" if p.x > 66.0 else "carpet"
	if p.z < -0.1 and p.x > 2.0:
		return "wet" if flooded else "carpet"
	return "marble"

func _aim(dt: float) -> void:
	var t: Interactable = null
	if can_move and ray.is_colliding():
		t = ray.get_collider() as Interactable
		if t and not t.enabled:
			t = null
	if touch and can_move and t == null:
		t = _near_aim()
	var pressed := using()
	if t != target:
		target = t
		# kung nakapindot na ang E (hal. pangsara ng papel), hintayin munang bitawan
		hold = -1.0 if pressed else (t.progress if t else 0.0)
		target_changed.emit(t)
	if target == null:
		return
	if target.hold_time <= 0.0:
		if pressed and hold >= 0.0:
			hold = -1.0  # isang gamit kada pindot
			target.use()
		elif not pressed:
			hold = 0.0
	elif hold >= 0.0:
		if pressed:
			hold += dt
		elif not target.keep:
			hold = maxf(0.0, hold - dt * 2.0)
		if target.keep:
			target.progress = hold
		if hold >= target.hold_time:
			hold = -1.0
			target.use()
	elif not pressed:
		hold = target.progress

## Hinahawakan ba ngayon ang E sa bagay na may ganitong id?
func holding(id: String) -> bool:
	return target != null and target.id == id and hold > 0.0 and using()

func using() -> bool:
	return Input.is_physical_key_pressed(KEY_E) or auto_use or (touch != null and touch.using)

## Tulong sa pagtutok sa telepono: ang pinakamalapit na magagamit sa gitna ng screen, basta walang nakaharang.
func _near_aim() -> Interactable:
	var from := cam.global_position
	var front := -cam.global_basis.z
	var best: Interactable = null
	var least := 0.16
	for i: Interactable in get_tree().get_nodes_in_group("interactable"):
		if not i.enabled or not i.is_visible_in_tree():
			continue
		var d := i.global_position - from
		if d.length() > 2.1 or front.angle_to(d) >= least:
			continue
		var q := PhysicsRayQueryParameters3D.create(from, i.global_position, 1)
		q.hit_from_inside = false
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty() or hit.position.distance_to(i.global_position) < 0.2:
			best = i
			least = front.angle_to(d)
	return best
