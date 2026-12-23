class_name Salamin
extends MeshInstance3D
## Totoong salamin: isang camera sa likod ng salamin na eksaktong tinatapatan ang mata ng player.
## Nakikita rito ang layer 11, kaya may makikita sa salamin na wala sa paligid mo.

@export var size := Vector2(1.2, 1.3)
var eye: Camera3D
var active := false:
	set(v):
		active = v
		if _view:
			_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if v else SubViewport.UPDATE_DISABLED

var _view: SubViewport
var _cam: Camera3D

func _ready() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(int(size.x * 560), int(size.y * 560))
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.positional_shadow_atlas_size = 1024
	add_child(_view)
	_cam = Camera3D.new()
	_view.add_child(_cam)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = _view.get_texture()
	m.albedo_color = Color(0.86, 0.9, 0.88)
	m.uv1_scale = Vector3(-1, 1, 1)
	m.uv1_offset = Vector3(1, 0, 0)
	material_override = m
	if Settings.mobile:
		_view.size = _view.size * 7 / 10
		layers = 1 << 11
		_cam.cull_mask &= ~(1 << 11)

func use_environment(e: Environment) -> void:
	var c: Environment = e.duplicate()
	c.ssr_enabled = false
	c.ssil_enabled = false
	c.sdfgi_enabled = false
	c.volumetric_fog_enabled = false
	c.glow_enabled = false
	_cam.environment = c

func _process(_dt: float) -> void:
	if not active or eye == null:
		return
	# sa lokal na espasyo ng salamin, ang +Z ay palabas
	var l := to_local(eye.global_position)
	if l.z < 0.06:
		return
	_cam.global_transform = global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(l.x, l.y, -l.z))
	_cam.set_frustum(size.y, Vector2(l.x, -l.y), l.z, l.z + 30.0)
