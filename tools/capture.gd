extends Node
## Kumukuha ng litrato at trailer mula sa mismong laro para sa landing page.
##   godot --path . res://tools/capture.tscn -- stills /out/folder
##   godot --path . res://tools/capture.tscn -- feeds /out/folder
##   godot --path . res://tools/capture.tscn -- lift /out/folder      (elevator at ang tanaw sa bawat gabi)
##   godot --path . --write-movie /out/trailer.avi --fixed-fps 24 res://tools/capture.tscn -- trailer

var main: Node
var n: Night
var hud: HUD
var hotel: Hotel
var babae: Babae
var p: Player
var cam: Camera3D
var out := ""

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[1] if a.size() > 1 else ""
	Settings.quality = 2 if a[0] == "stills" else 1
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	n = main.night
	hud = main.hud
	hotel = main.hotel
	babae = main.babae
	p = main.player
	Settings.apply()
	get_viewport().scaling_3d_scale = 1.0
	await get_tree().process_frame
	hud._title.visible = false
	hud.in_title = false
	hud.blackout(false)
	hud._fade.visible = false
	Sfx.stop_all_loops(0.01)
	cam = Camera3D.new()
	cam.near = 0.03
	cam.cull_mask &= ~(1 << 10)
	add_child(cam)
	cam.make_current()
	main.bantay.visible = false
	match a[0]:
		"stills": await stills()
		"feeds": await feeds()
		"wall": await wall()
		"door": await door()
		"lift": await lift()
		"views": await views()
		"trailer": await trailer()
	get_tree().quit()

func aim(from: Vector3, to: Vector3, fov := 65.0) -> void:
	cam.look_at_from_position(from, to)
	cam.fov = fov

func snap(name_: String, frames := 26) -> void:
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + name_ + ".png")
	print("kuha: ", name_)

func stills() -> void:
	var hall_from := Vector3(4.1, 1.2, -1.15)
	var hall_to := Vector3(4.1, 1.06, -14)
	aim(hall_from, hall_to, 58)
	await snap("hall_0", 40)
	babae.stand(Vector3(4.3, 0, -20.4), Vector3(4.1, 0, 0))
	await snap("hall_1", 14)
	babae.stand(Vector3(4.0, 0, -8.2), Vector3(4.1, 0, 0))
	await snap("hall_2", 14)
	babae.hide_away()
	aim(Vector3(-0.75, 1.42, 1.0), Vector3(-1.75, 0.86, 2.4), 52)
	hud.pms.page = "rooms"
	hud.pms.refresh()
	hud.pms_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await snap("desk", 34)
	aim(Vector3(0.9, 1.5, 9.2), Vector3(-1.3, 1.25, 1.5), 62)
	await snap("lobby", 34)

## Bukas na pinto ng D106 sa dilim, tapos ang lobby sa umaga.
func door() -> void:
	hud.visible = false
	n.dark()
	Settings.ambient = 0.6
	hotel.door("D106").rotation_degrees.y = -62
	n.tv(true)
	n._tv_on = false
	(hotel.part("TVLight") as OmniLight3D).light_energy = 2.4
	var spill := OmniLight3D.new()
	spill.light_color = Color(0.62, 0.78, 1.0)
	spill.light_energy = 1.7
	spill.omni_range = 4.6
	spill.shadow_enabled = true
	spill.light_size = 0.15
	hotel.add_child(spill)
	spill.position = Vector3(6.35, 1.35, -17.35)
	aim(Vector3(3.2, 1.5, -15.75), Vector3(5.15, 1.08, -17.85), 66)
	await snap("d106", 26)
	spill.free()
	hotel.door("D106").rotation_degrees.y = 0
	n.tv(false)
	n.normal_lights()
	n.morning()
	for i in 6:
		await get_tree().process_frame
	aim(Vector3(-3.1, 1.6, 0.9), Vector3(0.7, 1.35, 9.6), 62)
	main.env.environment.volumetric_fog_density = 0.004
	await snap("morning", 30)

func feeds() -> void:
	main.bantay.visible = false
	var info := {}
	n.set_process(false)
	n.cctv.set_process(false)
	for v in n.cctv.views:
		v.size = Vector2i(960, 540)
		v.positional_shadow_atlas_size = 2048
		v.get_child(1).get_child(0).visible = false   # walang CCTV effect; sa web na idadagdag
		v.get_child(1).get_child(1).visible = false
	cam.global_position = Vector3(0, -50, 0)
	var shot := func(i: int, name_: String) -> void:
		var v: SubViewport = n.cctv.views[i]
		for k in 5:
			v.render_target_update_mode = SubViewport.UPDATE_ONCE
			await get_tree().process_frame
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_png(out + "/" + name_ + ".png")
		var bs := []
		for r: Rect2 in n.cctv.osds[i].boxes():
			bs.append([snappedf(r.position.x / 960, 0.0001), snappedf(r.position.y / 540, 0.0001), snappedf(r.size.x / 960, 0.0001), snappedf(r.size.y / 540, 0.0001)])
		info[name_] = bs
		print("feed: ", name_, " ", bs)
	await shot.call(0, "cam1_0")
	await shot.call(1, "cam2_0")
	await shot.call(2, "cam3_0")
	var k := 1
	for z in [-16.6, -10.5, -5.6, -3.1]:
		babae.stand(Vector3(4.1, 0, z), Vector3(4.1, 0, 0), true)
		await shot.call(1, "cam2_%d" % k)
		k += 1
	hotel.door("D106").rotation_degrees.y = -80
	await shot.call(2, "cam3_1")
	babae.stand(Vector3(4.45, 0, -17.3), Vector3(3.25, 0, -21.6), true)
	await shot.call(2, "cam3_2")
	babae.stand(Vector3(-1.4, 0, 3.6), Vector3(5.5, 0, 9.4), true)
	await shot.call(0, "cam1_1")
	babae.hide_away()
	main.bantay.visible = true
	main.bantay.global_position = Vector3(-3.55, 0, -2.6)
	main.bantay.rotation.y = PI
	await shot.call(3, "cam4_0")
	babae.stand(Vector3(-3.6, 0, -1.72), Vector3(-3.55, 0, -2.6), true)
	await shot.call(3, "cam4_1")
	var f := FileAccess.open(out + "/feeds.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(info))

## Tuwid na kuha ng dingding (walang perspective), para sa background ng web page.
func wall() -> void:
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.96
	cam.look_at_from_position(Vector3(4.6, 0.47, -7.6), Vector3(3.0, 0.47, -7.6))
	var table := hotel.part("Console")
	table.get_parent().visible = true
	for n_ in ["Console", "HallVase"]:
		hotel.part(n_).visible = false
	for n_: Node3D in hotel.find_children("ConsolePaa*", "Node3D", true, false):
		n_.visible = false
	await snap("wainscot", 30)
	# lampara lang, walang likod
	var lamp: LightFixture = null
	for f: LightFixture in hotel.fixtures("hall"):
		if f.name.begins_with("Sconce") and f.global_position.x < 4.0 and absf(f.global_position.z + 8.6) < 0.2:
			lamp = f
	var keep := lamp.global_transform
	lamp.reparent(main)
	hotel.visible = false
	main.env.environment.background_color = Color.BLACK
	main.env.environment.volumetric_fog_enabled = false
	main.env.environment.glow_enabled = false
	var front := OmniLight3D.new()
	main.add_child(front)
	front.position = keep.origin + Vector3(1.1, 0.7, 0.5)
	front.light_energy = 0.7
	front.light_color = Color(1, 0.85, 0.65)
	get_viewport().transparent_bg = true
	hud.lens.shader = null
	hud.get_child(0).visible = false
	cam.size = 0.44
	cam.look_at_from_position(keep.origin + Vector3(1.2, 0.0, 0), keep.origin)
	await snap("sconce", 24)

## Ipinapakita ang mga lugar na pang-ikalawang gabi pataas.
func later_nights() -> void:
	for k in ["Pasko", "Floor2", "D205"]:
		hotel.part(k).visible = true
	hotel.lights("pasko", 1.0)
	hotel.lights("f2", 1.0)
	hotel.lights("f2pasko", 1.0)
	hotel.lights("f2clock", 1.0)
	for z in ["f2emer", "f2sira", "d205"]:
		hotel.lights(z, 0.0)

## Tuwid na kuha ng elevator, sakto sa gilid ng itim na marmol: 1.90 m ang lapad, 2.51 m ang taas.
func lift() -> void:
	hud.visible = false
	hud.get_child(0).visible = false
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = 2.51
	cam.look_at_from_position(Vector3(4.6, 1.255, 5.95), Vector3(6.0, 1.255, 5.95))
	hotel.part("Elevator1").get_node("Numero").visible = false   # sa web isinusulat ang numero
	var front := OmniLight3D.new()
	hotel.add_child(front)
	front.position = Vector3(3.6, 1.9, 5.5)
	front.light_energy = 1.3
	front.light_color = Color(1, 0.86, 0.68)
	front.omni_range = 5.0
	await snap("lift", 30)

## Ang makikita kapag bumukas ang elevator, at ang lobby sa umaga.
func views() -> void:
	hud.visible = false
	later_nights()
	aim(Vector3(4.1, 1.45, -0.5), Vector3(4.1, 1.18, -14), 74)
	await snap("night_1", 34)
	aim(Vector3(65.2, 1.5, 5.95), Vector3(52, 1.12, 5.95), 74)
	await snap("night_2", 34)
	n.dark()
	hotel.lights("pasko", 0.0)
	aim(Vector3(4.1, 1.45, -9.5), Vector3(4.2, 1.2, -22), 66)
	await snap("night_3", 34)

func glide(from: Vector3, to: Vector3, look_a: Vector3, look_b: Vector3, secs: float, fov := 62.0) -> void:
	var t := 0.0
	while t < secs:
		var k := t / secs
		var bob := Vector3(cos(t * 3.6) * 0.012, absf(sin(t * 3.6)) * -0.018, 0)
		aim(from.lerp(to, k) + bob, look_a.lerp(look_b, k), fov)
		await get_tree().process_frame
		t += get_process_delta_time()

func trailer() -> void:
	Sfx.loop("amb_hotel", -14.0, 0.2)
	Sfx.loop("amb_rain", -20.0, 0.2)
	hud._fade.visible = true
	hud.blackout(true)
	hud.fade(0.0, 1.4)
	var steps := func(count: int, gap: float, surface: String) -> void:
		for i in count:
			Sfx.play("step_%s%d" % [surface, i % 4 + 1], -8.0)
			await n.wait(gap)
	steps.call(6, 0.62, "carpet")
	await glide(Vector3(4.1, 1.55, -0.9), Vector3(4.1, 1.55, -6.2), Vector3(4.1, 1.35, -14), Vector3(4.1, 1.35, -20), 4.2)
	# telepono
	hud.pms.page = "rooms"
	hud.pms.refresh()
	hud.pms_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	Sfx.play("phone_ring", -3.0)
	await glide(Vector3(-0.7, 1.5, 0.75), Vector3(-1.05, 1.22, 1.3), Vector3(-1.5, 0.84, 2.1), Vector3(-1.38, 0.82, 2.05), 3.0, 50)
	# Pasko sa lobby, tapos sakay ng elevator paakyat
	later_nights()
	await glide(Vector3(-1.2, 1.55, 3.6), Vector3(-0.5, 1.6, 4.3), Vector3(0.6, 2.1, 8.4), Vector3(1.1, 2.2, 8.6), 2.4, 60)
	var up: Elevator = hotel.part("Elevator2")
	hotel.lights("elev", 1.0)
	aim(Vector3(67.1, 1.55, 5.95), Vector3(60, 1.3, 5.95), 62)
	Sfx.play("elev_ding", -4.0)
	await n.wait(0.5)
	up.slide(true, 1.6)
	await n.wait(1.0)
	steps.call(4, 0.6, "carpet")
	await glide(Vector3(67.1, 1.55, 5.95), Vector3(64.2, 1.55, 5.95), Vector3(60, 1.3, 5.95), Vector3(55, 1.3, 5.95), 2.6)
	for f: LightFixture in hotel.fixtures("f2") + hotel.fixtures("f2pasko"):
		f.level = 0.0
	hotel.lights("f2clock", 0.6)
	Sfx.play("power_down", -4.0)
	await n.wait(0.8)
	# D106
	Sfx.stop_loop("amb_rain", 0.3)
	n.normal_lights()
	n.tv(true)
	hotel.door("D106").swing(true, 2.6)
	Sfx.at(hotel.part("TVScreen"), "tv_static", -8.0)
	await glide(Vector3(4.05, 1.55, -17.0), Vector3(4.6, 1.5, -17.35), Vector3(5.6, 1.2, -17.6), Vector3(7.6, 1.0, -18.1), 3.2)
	n.tv(false)
	# CCTV
	n.set_clock(1, 47)
	n.cctv.active = true
	hud.open_overlay("cctv")
	hud._cctv_box.get_child(2).visible = false
	hud.show_cam(1)
	babae.stand(Vector3(4.1, 0, -16.6), Vector3(4.1, 0, 0), true)
	await n.wait(1.5)
	for z in [-10.5, -5.6, -3.1]:
		n.cctv.glitch(1)
		Sfx.play("light_buzz", -5.0, 1.4)
		await n.wait(0.12)
		babae.stand(Vector3(4.1, 0, z), Vector3(4.1, 0, 0), true)
		await n.wait(0.95)
	main.bantay.visible = true
	n.set_process(true)
	p.global_position = Vector3(-3.55, 0.02, -2.6)
	p.face(Vector3(-3.55, 1.4, -4.1))
	babae.stand(Vector3(-3.6, 0, -1.72), Vector3(-3.55, 0, -2.6), true)
	n.cctv.glitch(3)
	hud.show_cam(3)
	await n.wait(1.9)
	n.cctv.loss(-1, 1.0, 0.2)
	Sfx.play("stinger", -6.0)
	await n.wait(0.35)
	hud.close_overlay()
	hud.playing(false)
	main.bantay.visible = false
	cam.make_current()
	# brownout
	babae.hide_away()
	n.dark()
	hotel.lights("emergency", 1.0)
	Sfx.play("power_down", 0.0)
	Sfx.loop("amb_dread", -10.0, 0.4)
	p.torch.reparent(cam)
	p.torch.transform = Transform3D(Basis(), Vector3(0.16, -0.2, 0))
	p.set_physics_process(false)
	p.torch.visible = true
	steps.call(4, 0.6, "carpet")
	await glide(Vector3(4.1, 1.55, -5.0), Vector3(4.1, 1.55, -8.4), Vector3(4.1, 1.3, -16), Vector3(4.1, 1.3, -20), 2.5)
	babae.stand(Vector3(4.1, 0, -5.9), Vector3(4.1, 0, -9))
	Sfx.play("step_wet2", 2.0)
	await glide(Vector3(4.1, 1.55, -8.4), Vector3(4.1, 1.55, -8.5), Vector3(4.1, 1.3, -20), Vector3(4.1, 1.3, -20), 0.6)
	# lilingon
	var t := 0.0
	while t < 0.55:
		var a := lerpf(0.0, PI, smoothstep(0.0, 0.55, t))
		aim(Vector3(4.1, 1.55, -8.5), Vector3(4.1 + sin(a) * 5.0, 1.45, -8.5 - cos(a) * 5.0))
		await get_tree().process_frame
		t += get_process_delta_time()
	aim(Vector3(4.1, 1.55, -8.5), Vector3(4.1, 1.4, -5.9))
	Sfx.play("stinger", 0.0)
	await n.wait(0.95)
	hud.blackout(true)
	Sfx.stop_all_loops(0.2)
	await n.wait(0.7)
	hud.end_card("ATIÉRA: NIGHT SHIFT", "")
	Sfx.play("phone_ring", -10.0)
	await n.wait(3.4)
