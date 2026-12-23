class_name CCTVSystem
extends Node
## Apat na CCTV sa unang gabi, anim sa ikalawa. Bawat isa ay may sariling SubViewport, at binibilang ang tao gaya ng CCtvmonitoring project ni Charles.

const NAMES := ["LOBBY", "HALLWAY", "HALLWAY - D106", "SECURITY", "2F HALLWAY", "2F ELEVATOR"]

var views: Array[SubViewport] = []
var osds: Array[CCTVOsd] = []
var mats: Array[ShaderMaterial] = []
var active := false      # may nanonood ba
var focus := -1          # camera na naka-fullscreen (-1 = wala)
var people: Array[Node3D] = []
var clock_text := ""
var sure := 0.97         # gaano kasigurado ang AI na tao ang nakita

var _next := 0
var _frame := 0

func setup(hotel: Hotel, count := 4) -> void:
	for i in range(views.size(), count):
		var vp := SubViewport.new()
		vp.size = Vector2i(640, 360)
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		vp.positional_shadow_atlas_size = 1024
		add_child(vp)
		var m: Marker3D = hotel.part("CAM%d" % (i + 1))
		var cam := Camera3D.new()
		cam.environment = load("res://assets/environment_cctv.tres")
		cam.fov = m.get_meta("fov")
		cam.near = 0.1
		cam.far = 40.0
		vp.add_child(cam)
		cam.global_transform = m.global_transform
		cam.make_current()
		# sa telepono, bawal makita ng camera ang sarili niyang monitor
		if Settings.mobile:
			cam.cull_mask &= ~(1 << 11)
		var layer := CanvasLayer.new()
		vp.add_child(layer)
		var fx := ColorRect.new()
		fx.set_anchors_preset(Control.PRESET_FULL_RECT)
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/cctv.gdshader")
		fx.material = sm
		layer.add_child(fx)
		var osd := CCTVOsd.new()
		osd.set_anchors_preset(Control.PRESET_FULL_RECT)
		osd.cam = cam
		osd.index = i
		osd.system = self
		layer.add_child(osd)
		views.append(vp)
		osds.append(osd)
		mats.append(sm)
		var screen: MeshInstance3D = hotel.part("Feed%d" % (i + 1))
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_texture = vp.get_texture()
		mat.albedo_color = Color(0.8, 0.8, 0.8)
		screen.material_override = mat
		if Settings.mobile:
			screen.layers = 1 << 11
	loss(-1, 0.0)

func loss(i: int, amount: float, time := 0.0) -> void:
	for k in mats.size():
		if i == -1 or k == i:
			if time > 0.0:
				create_tween().tween_property(mats[k], "shader_parameter/signal_loss", amount, time)
			else:
				mats[k].set_shader_parameter("signal_loss", amount)

## Biglang static, tapos babalik.
func glitch(i: int) -> void:
	loss(i, 1.0)
	create_tween().tween_property(mats[i], "shader_parameter/signal_loss", 0.0, 0.5).set_delay(0.18)

func _process(_dt: float) -> void:
	_frame += 1
	if not active or _frame % 3:
		return
	_next = (_next + 1) % views.size()
	var i := focus if focus >= 0 else _next
	mats[i].set_shader_parameter("seed", randf())
	osds[i].queue_redraw()
	views[i].render_target_update_mode = SubViewport.UPDATE_ONCE
