class_name Babae
extends Node3D
## Ang bisita sa D106. Gumagalaw lang siya kapag hindi mo tinitingnan.

signal caught

enum Mode { NAKATAGO, NAKATAYO, SUMUSUNOD }

@export var speed := 1.75

var mode := Mode.NAKATAGO
var player: Player
var path := AStar3D.new()
var _grace := 0.0
var _drip := 0.0

func _ready() -> void:
	visible = false
	# mga puntong dadaanan (tingnan ang mapa sa tools/build_hotel.gd)
	var pts := [Vector3(-5.05, 0, -1.2), Vector3(-5.05, 0, 0.9), Vector3(-5.05, 0, 3.4), Vector3(1.9, 0, 3.4), Vector3(4.1, 0, 1.6), Vector3(4.1, 0, -4), Vector3(4.1, 0, -10), Vector3(4.1, 0, -17.5), Vector3(4.1, 0, -20.8)]
	for i in pts.size():
		path.add_point(i, pts[i])
		if i > 0:
			path.connect_points(i - 1, i)

## Ginagawang CCTV lang ang makakakita sa kanya (layer 11).
func cctv_only(on: bool) -> void:
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		m.layers = 1 << 10 if on else 1

func stand(pos: Vector3, look: Vector3, only_cctv := false) -> void:
	mode = Mode.NAKATAYO
	global_position = pos
	_turn_to(look)
	cctv_only(only_cctv)
	visible = true

func hide_away() -> void:
	mode = Mode.NAKATAGO
	visible = false

func stalk(pos: Vector3) -> void:
	stand(pos, player.global_position)
	mode = Mode.SUMUSUNOD
	_grace = 1.5

func _turn_to(p: Vector3) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() > 0.05:
		rotation.y = atan2(d.x, d.z)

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
	if mode != Mode.SUMUSUNOD:
		return
	_grace -= dt
	var d := player.global_position - global_position
	d.y = 0.0
	if d.length() < 0.95 and _grace < 0.0:
		mode = Mode.NAKATAYO
		caught.emit()
		return
	if seen() or _grace > 0.0:
		return
	var goal := player.global_position
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.6, goal + Vector3.UP * 0.6, 1)
	if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		var ids := path.get_id_path(path.get_closest_point(global_position), path.get_closest_point(goal))
		for i in ids:
			var p := path.get_point_position(i)
			if p.distance_to(global_position) > 0.35:
				goal = p
				break
	_turn_to(player.global_position)
	var move := goal - global_position
	move.y = 0.0
	global_position += move.limit_length(speed * dt)
	global_position.y = 0.0
	_drip -= dt
	if _drip < 0.0:
		_drip = 0.62
		Sfx.at(self, "step_wet%d" % randi_range(1, 4), -4.0, randf_range(0.85, 1.0))
