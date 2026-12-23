class_name Tao
extends Node3D
## Pinagsasaluhan ng lahat ng gumagalaw na tauhan: materyales, lakad, at kung sino ang nakakakita.

@export var trousers := false
## Ilang radian ng hakbang kada metro.
@export var stride := 4.6
## Lumang uniporme ba ang suot (kay Ramon) o bago (sa player)?
@export var lumang_damit := false

var mats: Array[ShaderMaterial] = []
var _phase := 0.0
var _amount := 0.0
var _last := Vector3.ZERO

func dress() -> void:
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/lakad.gdshader")
		s.set_shader_parameter("legs", 1.0 if trousers else 0.0)
		if m.name.begins_with("BuhokMaikli"):
			s.set_shader_parameter("rough", 0.55)
			s.set_shader_parameter("spec", 0.3)
		elif m.name.begins_with("Buhok"):
			s.set_shader_parameter("hair", true)
			s.set_shader_parameter("flip_back", false)
			s.set_shader_parameter("rough", 0.5)
			s.set_shader_parameter("spec", 0.22)
		elif m.name.begins_with("Balat"):
			s.set_shader_parameter("rough", 0.55)
		elif m.name.begins_with("Mata"):
			s.set_shader_parameter("rough", 0.32)
		else:
			s.set_shader_parameter("weave", 0.35)
			s.set_shader_parameter("weave_normal", load("res://assets/textures/linen_normal.png"))
			if trousers:
				s.set_shader_parameter("uniporme", true)
				s.set_shader_parameter("luma", 1.0 if lumang_damit else 0.0)
				var kulay := {"shirt": "9c988a", "vest": "24252e", "pants": "1a1b20", "tie": "5a1a1a"} if lumang_damit else {"shirt": "dedbd2", "vest": "22304f", "pants": "1b1e27", "tie": "8f6a2c"}
				for k: String in kulay:
					s.set_shader_parameter(k, Color(kulay[k]))
		m.material_override = s
		m.extra_cull_margin = 0.4
		mats.append(s)

func pose(key: String, v: float) -> void:
	for s in mats:
		s.set_shader_parameter(key, v)

## Ginagawang CCTV at salamin lang ang makakakita (layer 11).
func cctv_only(on: bool) -> void:
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		m.layers = 1 << 10 if on else 1

func turn_to(p: Vector3) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() > 0.05:
		rotation.y = atan2(d.x, d.z)

func turn_slowly(p: Vector3, dt: float, rate := 4.0) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 1.0 - exp(-dt * rate))

func still() -> void:
	_amount = 0.0
	_last = global_position
	pose("amount", 0.0)

## Tawagin bawat frame habang puwedeng maglakad. Kapag hindi tinawag, naiiwan ang tindig.
func animate(dt: float) -> bool:
	var moved := global_position.distance_to(_last)
	_last = global_position
	if moved > 1.0:
		moved = 0.0
	var before := _phase
	_phase += moved * stride
	_amount = move_toward(_amount, 1.0 if moved / maxf(dt, 0.0001) > 0.15 else 0.0, dt * 3.5)
	pose("phase", _phase)
	pose("amount", _amount)
	return floorf(before / PI) != floorf(_phase / PI)  # totoo tuwing may tumatapak na paa
