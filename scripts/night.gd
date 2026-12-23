class_name Night
extends Node
## Ang direktor ng gabi: sunod-sunod na eksena mula clock-in hanggang umaga.
## Bawat eksena ay isang function. Para magdagdag ng gabi o event, gumawa ng bagong function at tawagin sa run().

signal finished

const DESK := Vector3(-2.0, 0, 1.0)

var hotel: Hotel
var player: Player
var babae: Babae
var bantay: Tao
var hud: HUD
var cctv: CCTVSystem
var world_env: WorldEnvironment

var clock := 23.0 * 60 + 54     # minuto mula hatinggabi
var flags := {}
var scene_name := ""
var _tv: ShaderMaterial
var _tv_on := false
var _ringing := false
var _drip_t := 0.0
var _hb := 0.0
var _chase_off := false
var _night_env := []

# ---------------------------------------------------------------- pantulong
func flag(f: String) -> void:
	flags[f] = true

func until(f: String) -> void:
	while not flags.has(f):
		await get_tree().process_frame

func wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout

## Hinihintay ang susunod na frame at ibinabalik ang tagal nito. Hindi umuusad habang naka-pause.
func tick() -> float:
	await get_tree().process_frame
	while get_tree().paused:
		await get_tree().process_frame
	return get_process_delta_time()

func say(s: String, extra := 0.4) -> void:
	hud.say(s)
	await wait(2.0 + tr(s).length() * 0.055 + extra)

func time_text() -> String:
	var m := int(clock) % 1440
	var h := m / 60
	return "%d:%02d %s" % [12 if h % 12 == 0 else h % 12, m % 60, "AM" if h < 12 else "PM"]

func set_clock(h: int, m: int) -> void:
	clock = h * 60.0 + m
	hud.pms.set_time(time_text())

func setup() -> void:
	for i: Interactable in get_tree().get_nodes_in_group("interactable"):
		i.used.connect(_on_used)
	if not player.target_changed.is_connected(hud.show_prompt):
		player.target_changed.connect(hud.show_prompt)
	player.step.connect(func(s: String) -> void: Sfx.play("step_%s%d" % [s, randi_range(1, 4)], (-13.0 if s == "marble" else -9.0) - (9.0 if player.noise < 0.4 else 0.0), randf_range(0.92, 1.08)))
	babae.caught.connect(func() -> void: flag("caught"))
	hud.pms.clock_in_pressed.connect(func() -> void: flag("clocked_in"))
	hud.pms.clock_out_pressed.connect(func() -> void: flag("clock_out"))
	hud.pms.check_out_pressed.connect(func() -> void: flag("check_out"))
	hud.pms.room_opened.connect(func(no: String) -> void: flag("open_" + no))
	hud.overlay_closed.connect(func() -> void: player.can_move = true)
	hud.note_closed.connect(func() -> void:
		player.can_move = true
		flag("note_closed"))
	_tv = ShaderMaterial.new()
	_tv.shader = load("res://shaders/tv_static.gdshader")
	(hotel.part("TVScreen") as MeshInstance3D).material_override = _tv
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.albedo_texture = hud.pms_view.get_texture()
	pm.albedo_color = Color(0.62, 0.62, 0.62)
	(hotel.part("PMSScreen") as MeshInstance3D).material_override = pm
	cctv.people = [babae, bantay]
	normal_lights()

func normal_lights() -> void:
	for z in ["lobby", "hall", "security", "d106", "exit"]:
		hotel.lights(z, 1.0)
	hotel.lights("emergency", 0.0)
	hotel.lights("sira", 0.0)
	hotel.lights("elev", 1.0)
	hotel.probes(1.0)
	Settings.ambient = 1.0

func dark() -> void:
	for z in ["lobby", "hall", "security", "d106"]:
		hotel.lights(z, 0.0)
	hotel.probes(0.04)
	Settings.ambient = 0.16

func tv(on: bool) -> void:
	_tv_on = on
	_tv.set_shader_parameter("power", 1.0 if on else 0.0)
	var l: OmniLight3D = hotel.part("TVLight")
	l.visible = on

func open_pms() -> void:
	player.can_move = false
	hud.open_overlay("pms")
	Sfx.play("typing", -8.0)

func read(text: String) -> void:
	flags.erase("note_closed")
	player.can_move = false
	hud.note(text)
	await until("note_closed")

func ring(on: bool) -> void:
	_ringing = on
	hotel.item("phone").enabled = on
	while _ringing:
		Sfx.at(hotel.part("Telepono"), "phone_ring", 2.0)
		await wait(3.6)

## Ang humahabol sa player ngayon, kung mayroon. Dito nakabase ang tibok ng puso at takot sa screen.
func threat() -> Node3D:
	return babae if babae.mode == Babae.Mode.SUMUSUNOD else null

# ---------------------------------------------------------------- bawat frame
func _process(dt: float) -> void:
	if player == null:
		return
	bantay.global_position = player.global_position
	bantay.rotation.y = player.rotation.y + PI
	bantay.animate(dt)
	cctv.clock_text = time_text()
	cctv.active = hud.overlay == "cctv" or (player.global_position.z < 1.0 and player.global_position.x < -1.0)
	hud.show_hold(player.hold / player.target.hold_time if player.target and player.target.hold_time > 0.0 else 0.0)
	if _tv_on:
		(hotel.part("TVLight") as OmniLight3D).light_energy = randf_range(0.5, 1.1)
	_drip_t -= dt
	if _drip_t < 0.0:
		_drip_t = randf_range(0.9, 2.3)
		Sfx.at(hotel.part("DripPoint"), "drip%d" % randi_range(1, 3), -7.0)
	var near := 0.0
	var him := threat()
	if him:
		near = clampf(1.0 - (him.global_position.distance_to(player.global_position) - 1.0) / 11.0, 0.0, 1.0)
		_hb -= dt
		if _hb < 0.0:
			_hb = lerpf(1.25, 0.55, near)
			Sfx.play("heartbeat", lerpf(-22.0, -4.0, near))
		if near > 0.45 and randf() < dt * 5.0 * near and player.torch.visible:
			player.torch.light_energy = 0.5
	hud.fear(lerpf(hud.lens.get_shader_parameter("fear") if hud.lens.get_shader_parameter("fear") != null else 0.0, near, dt * 3.0))
	player.torch.light_energy = move_toward(player.torch.light_energy, 2.6, dt * 8.0)
	if _chase_off:
		for f: LightFixture in hotel.fixtures("hall"):
			if f.level > 0.0 and f.global_position.z < player.global_position.z - 4.5:
				f.level = 0.0
				Sfx.at(f, "click", 8.0, 0.5)

func _on_used(i: Interactable) -> void:
	match i.id:
		"terminal":
			open_pms()
		"note":
			flag("read_note")
			await read(Kuwento.NOTE)
			flag("done_note")
		"phone":
			_ringing = false
			i.enabled = false
			flag("phone")
		"keycard":
			i.enabled = false
			hotel.part("KeyCard").visible = false
			Sfx.play("door_latch", -6.0, 1.5)
			flag("card")
		"regcard":
			i.enabled = false
			hotel.part("RegCard").visible = false
			flag("regcard")
			await read(Kuwento.REGCARD)
			flag("read_regcard")
		"door_D106":
			_door_106()
		"door_Security":
			var d := hotel.door("Security")
			d.swing(not d.is_open, 1.1)
			_update_door_prompts()
		"cctv":
			if flags.has("cctv_ready") and not flags.has("cctv_done"):
				player.can_move = false
				hud.can_close = false
				hud.open_overlay("cctv")
				flag("cctv_open")
			elif flags.has("cctv_done"):
				hud.say("Patay ang mga monitor.")
			else:
				hud.say("Tahimik lahat ng camera.")
		"breaker":
			i.enabled = false
			flag("breaker")
		"bell":
			Sfx.at(i, "card_ok", -4.0, 1.7)
		"entrance":
			hud.say("Malakas pa ang ulan. At hindi ko puwedeng iwan ang front desk.")
		"elev_call1":
			hud.say("Wala akong gagawin sa taas ngayong gabi.")
		"fire_exit":
			Sfx.at(i, "door_locked")
			hud.say("Ayaw bumukas.")
		_:
			if i.id.begins_with("door_"):
				Sfx.at(i, "door_locked", -4.0)
				hud.say(Kuwento.LOCKED.get(i.id, "Naka-lock."))

func _door_106() -> void:
	var d := hotel.door("D106")
	if flags.has("trapped"):
		Sfx.at(d, "door_locked", 2.0)
		hud.say("Ayaw bumukas!")
	elif flags.has("sealed"):
		Sfx.at(d, "door_locked")
		hud.say("Hindi na ako babalik doon.")
	elif not flags.has("card"):
		Sfx.at(d, "card_bad")
		hud.say("Kailangan ng master key card.")
	elif not d.is_open:
		Sfx.at(d, "card_ok")
		d.set_led(Color(0.1, 1.0, 0.3))
		Sfx.at(d, "door_latch")
		await wait(0.35)
		d.swing(true, 2.2)
		flag("opened_106")
	else:
		d.swing(false, 1.2)
	_update_door_prompts()

func _update_door_prompts() -> void:
	for r in ["D106", "Security"]:
		hotel.item("door_" + r).prompt = "Isara" if hotel.door(r).is_open else "Buksan"
	hud.show_prompt(player.target)

# ---------------------------------------------------------------- ANG GABI
func run() -> void:
	await clock_in()
	await phone_call()
	await room_106()
	await cameras()
	while true:
		if await blackout():
			break
	await check_out()
	await morning()
	finished.emit()

func clock_in() -> void:
	scene_name = "clock_in"
	set_clock(23, 54)
	player.global_position = Vector3(0.3, 0.02, 7.9)
	player.face(Vector3(-1.6, 1.5, 0))
	Sfx.loop("amb_rain", -17.0, 3.0)
	Sfx.loop("amb_hotel", -16.0, 3.0)
	hud.fade(0.0, 3.0)
	player.can_move = true
	await wait(1.5)
	hud.todo("Mag-clock in sa front desk")
	await say("Malakas ang ulan. Ako lang ang naka-duty hanggang umaga.")
	await until("clocked_in")
	set_clock(0, 0)
	hud.pms.page = "rooms"
	hud.pms.refresh()
	hud.todo("Tingnan sa ATIÉRA system kung bakit walang guest sa D106")
	await until("open_D106")
	await wait(1.6)
	if hud.overlay == "pms":
		await until_closed()
	if not flags.has("read_note"):
		hud.todo("Basahin ang endorsement ng PM shift sa mesa")
		await until("read_note")
	await until("done_note")
	hud.todo("")
	await wait(3.0)

func until_closed() -> void:
	while hud.overlay != "":
		await get_tree().process_frame

func phone_call() -> void:
	scene_name = "phone_call"
	set_clock(0, 13)
	hotel.flicker("lobby", 1.1, 1.0)
	Sfx.play("light_buzz", -8.0)
	await wait(1.6)
	ring(true)
	hud.todo("Sagutin ang telepono")
	await wait(1.2)
	hud.say("Tumatawag ang… D106.")
	await until("phone")
	player.can_move = false
	Sfx.play("phone_pickup", -4.0)
	player.face_smooth(hotel.part("Telepono").global_position, 0.6)
	hud.todo("")
	await wait(0.5)
	Sfx.play("phone_line", -5.0)
	hud.say("“Front desk, good evening po.”", 1.6)
	await wait(3.0)
	hud.say("“…Tumutulo pa rin po.”", 1.9)
	await wait(3.0)
	hud.say("“Pakiayos naman. Hindi po ako makatulog.”", 2.2)
	await wait(3.0)
	Sfx.play("phone_pickup", -6.0, 0.8)
	player.can_move = true
	hotel.item("keycard").enabled = true
	hud.todo("Kunin ang master key card at puntahan ang D106")
	await say("Walang tao sa D106. Dapat walang tao sa D106.")
	await until("card")
	hud.todo("Puntahan ang D106 sa dulo ng hallway")

func room_106() -> void:
	scene_name = "room_106"
	tv(true)
	while player.global_position.z > -8.0:
		await get_tree().process_frame
	hotel.flicker("hall", 1.3, 1.0)
	Sfx.at(hotel.door("D103"), "knock", 0.0)
	await until("opened_106")
	Sfx.at(hotel.part("TVScreen"), "tv_static", -10.0)
	hud.todo("Tingnan kung may tao sa loob")
	while player.global_position.x < 6.6 or player.global_position.z > -15.0:
		await get_tree().process_frame
	hotel.item("regcard").enabled = true
	hud.todo("Tingnan ang papel sa ibabaw ng kama")
	hud.say("Walang tao. Pero bukas ang TV, at basa ang sahig.")
	await until("read_regcard")
	# sara ang pinto, patay ang ilaw
	flag("trapped")
	hud.todo("")
	hotel.item("door_D106").enabled = true
	hotel.door("D106").slam()
	player.shake(0.02)
	await wait(0.3)
	tv(false)
	hotel.lights("d106", 0.0)
	hotel.probes(0.08)
	Settings.ambient = 0.2
	Sfx.play("power_down", -8.0)
	hud.fear(0.8)
	await wait(2.6)
	Sfx.play("whisper", 0.0)
	hud.say("“Hindi pa po ako nagche-check out.”", 2.6)
	await wait(3.6)
	Sfx.at(hotel.door("D106"), "knock", 6.0)
	await wait(1.9)
	hotel.part("Bakas").visible = true
	hotel.probes(1.0)
	Settings.ambient = 1.0
	hotel.flicker("d106", 0.9, 0.7)
	Sfx.play("light_buzz", -8.0)
	await wait(1.0)
	flags.erase("trapped")
	hotel.door("D106").swing(true, 2.8)
	_update_door_prompts()
	hud.todo("Sundan ang basang bakas ng paa")
	await say("May mga basang bakas ng paa… palabas ng kuwarto.")
	set_clock(1, 47)

func cameras() -> void:
	scene_name = "cameras"
	flag("cctv_ready")
	hotel.item("door_Security").enabled = true
	while player.global_position.x > 2.5:
		await get_tree().process_frame
	hud.todo("Tingnan ang CCTV sa security room, sa likod ng front desk")
	babae.stand(Vector3(4.1, 0, -16.6), Vector3(4.1, 0, 0), true)
	await until("cctv_open")
	flag("sealed")
	hud.todo("Hanapin kung nasaan siya (1–4)")
	# CAM 2: papalapit siya tuwing may static
	await watch(1, 2.4)
	hud.say("May tao sa hallway.", 1.6)
	await watch(1, 1.4)
	for z in [-10.5, -5.6, -3.1]:
		cctv.glitch(1)
		Sfx.play("light_buzz", -6.0, 1.4)
		await wait(0.15)
		babae.stand(Vector3(4.1 + randf_range(-0.2, 0.2), 0, z), Vector3(4.1, 0, 0), true)
		await watch(1, 1.7)
	cctv.glitch(1)
	babae.stand(Vector3(-1.4, 0, 3.6), Vector3(5.5, 0, 9.4), true)
	hud.say("Nawala siya. Papunta sa lobby.", 1.8)
	await watch(0, 2.8)
	cctv.glitch(0)
	babae.hide_away()
	await wait(0.9)
	# CAM 4: nasa likod mo na siya
	for o in cctv.osds:
		o.alert = "MOTION: CAM 4"
	Sfx.play("card_bad", 0.0)
	hud.say("Security room? Pero nandito ako…", 2.0)
	var behind := player.global_transform.basis.z
	babae.stand(player.global_position + Vector3(behind.x, 0, behind.z).normalized() * 0.85, player.global_position, true)
	await watch(3, 2.6)
	hud.say("")
	Sfx.play("stinger", -3.0)
	player.shake(0.03)
	cctv.loss(-1, 1.0, 0.25)
	await wait(0.9)
	for o in cctv.osds:
		o.alert = ""
	flag("cctv_done")
	babae.hide_away()
	dark()
	Sfx.play("power_down", 0.0)
	hud.blackout(true)
	hud.can_close = true
	hud.close_overlay()
	player.can_move = false
	for i in range(1, 5):
		(hotel.part("Feed%d" % i) as MeshInstance3D).visible = false
	(hotel.part("FeedLight") as Light3D).visible = false
	player.face(player.global_position + behind * 2.0 + Vector3.UP * 1.5)
	await wait(1.4)

## Hinihintay na tingnan ang isang camera nang ilang segundo.
func watch(cam: int, secs: float) -> void:
	var t := 0.0
	while t < secs:
		await get_tree().process_frame
		if hud.overlay == "cctv" and hud.cam_index == cam and not get_tree().paused:
			t += get_process_delta_time()

func blackout() -> bool:
	scene_name = "blackout"
	set_clock(2, 58)
	flags.erase("caught")
	flags.erase("breaker")
	dark()
	hotel.lights("emergency", 1.0)
	hotel.part("Bakas").visible = false
	(hotel.part("ScreenLight") as Light3D).visible = true
	babae.hide_away()
	hud.fear(0.0)
	Sfx.stop_loop("amb_hotel", 0.3)
	Sfx.loop("amb_dread", -13.0, 3.0)
	hud.fade(0.0, 1.2)
	player.can_move = true
	hotel.item("breaker").enabled = true
	hud.todo("F para sa flashlight. I-on ang main breaker sa dulo ng hallway.")
	hud.say("Nawalan ng kuryente.")
	var out := false
	while not flags.has("breaker") and not flags.has("caught"):
		await get_tree().process_frame
		if not out and player.global_position.x > 2.9 and player.global_position.z < -5.5:
			out = true
			babae.stalk(Vector3(4.1, 0, 2.4))
			Sfx.at(babae, "step_wet1", 2.0)
			hud.say("Huwag mong hayaang makalapit siya. Humihinto siya kapag tinitingnan mo.", 4.0)
	if flags.has("caught"):
		await _caught()
		return false
	# bumalik ang ilaw mula sa dulo papuntang lobby
	babae.hide_away()
	Sfx.play("breaker", 2.0)
	Sfx.stop_loop("amb_dread", 2.0)
	hotel.lights("emergency", 0.0)
	hotel.probes(1.0)
	Settings.ambient = 1.0
	var fs := hotel.fixtures("hall")
	fs.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.z < b.global_position.z)
	for f: LightFixture in fs:
		f.flicker(0.25, 1.0)
		Sfx.at(f, "click", 4.0, 0.6)
		await wait(0.13)
	hotel.lights("lobby", 0.55)
	hotel.lights("security", 1.0)
	Sfx.loop("amb_hotel", -16.0, 2.0)
	return true

func _caught() -> void:
	player.can_move = false
	var f := -player.cam.global_basis.z
	f.y = 0.0
	babae.stand(player.global_position + f.normalized() * 0.62, player.global_position)
	player.face(babae.global_position + Vector3.UP * 1.52)
	player.torch.visible = true
	player.torch_aim = babae.global_position + Vector3.UP * 1.5
	Sfx.play("stinger", 1.0)
	player.shake(0.045)
	hud.fear(1.0)
	await wait(0.95)
	hud.blackout(true)
	babae.hide_away()
	await wait(1.2)
	hud.say("“Hindi ka pa po puwedeng umuwi.”", 2.2)
	await wait(3.2)
	player.global_position = Vector3(-4.2, 0.02, -2.2)
	player.face(Vector3(-5.05, 1.3, 0))
	player.torch.visible = false
	player.torch_aim = Vector3.ZERO

func check_out() -> void:
	scene_name = "check_out"
	flags.erase("phone")     # nagamit na ito sa unang tawag
	set_clock(3, 0)
	var r := hud.pms.room("D106")
	r.status = "Occupied"
	r.guest = "Elena R."
	r.note = "Tumutulo po ang aircon"
	r.checked_in = "Disyembre 23"
	r.by = "—"
	r.nights = "9,131"
	hud.pms.can_check_out = true
	hud.pms.opened = ""
	hud.pms.refresh()
	hud.pms_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	hud.todo("Bumalik sa front desk")
	await wait(1.0)
	ring(true)
	_chase_off = true
	while player.global_position.z < -6.0:
		await get_tree().process_frame
	# nakatayo siya sa ilalim ng EXIT sign kung lilingon ka
	babae.stand(Vector3(4.35, 0, -20.9), Vector3(4.1, 0, 0))
	await until("phone")
	_chase_off = false
	babae.hide_away()
	player.can_move = false
	Sfx.play("phone_pickup", -4.0)
	await wait(0.6)
	Sfx.play("whisper", -6.0)
	hud.say("“Puwede na po ba akong mag-check out?”", 2.6)
	await wait(3.4)
	player.can_move = true
	hud.todo("I-check out ang D106 sa ATIÉRA system")
	await until("check_out")
	hud.can_close = false
	r.status = "Vacant ready"
	r.guest = ""
	r.note = "Checked out, 3:09 AM"
	r.erase("checked_in")
	r.erase("by")
	r.erase("nights")
	hud.pms.can_check_out = false
	hud.pms.refresh()
	Sfx.play("card_ok", -4.0)
	hud.todo("")
	await wait(1.8)
	# nasa kabilang gilid siya ng counter
	Sfx.stop_loop("amb_rain", 0.4)
	Sfx.stop_loop("amb_hotel", 0.4)
	babae.stand(Vector3(player.global_position.x, 0, 3.0), player.global_position)
	babae.get_node("Aninag").visible = true
	hud.can_close = true
	hud.close_overlay()
	player.can_move = false
	player.face(babae.global_position + Vector3.UP * 1.45)
	Sfx.play("heartbeat", 0.0)
	await wait(2.2)
	Sfx.play("heartbeat", 0.0)
	hud.say("“Salamat po.”", 2.0)
	await wait(2.8)
	Sfx.play("stinger", -16.0, 0.6)
	babae.get_node("Aninag").visible = false
	hotel.flicker("lobby", 0.8, 0.0)
	await wait(0.85)
	babae.hide_away()
	hud.blackout(true)
	await wait(2.5)

## Pinapapasok ang liwanag ng umaga sa lobby.
func dawn() -> void:
	normal_lights()
	hotel.lights("lobby", 0.35)
	hotel.lights("exit", 1.0)
	var sun: DirectionalLight3D = hotel.part("Araw")
	sun.visible = true
	sun.light_energy = 7.0
	# malambot na liwanag ng langit mula sa salaming pinto
	var sky := OmniLight3D.new()
	sky.light_color = Color(0.78, 0.86, 1.0)
	sky.light_energy = 2.4
	sky.light_specular = 0.0
	sky.omni_range = 13.0
	sky.omni_attenuation = 0.9
	hotel.add_child(sky)
	sky.position = Vector3(0, 2.1, 9.0)
	sky.name = "LiwanagNgLangit"
	var env := world_env.environment
	_night_env = [env.background_color, env.background_energy_multiplier, env.ambient_light_color]
	env.background_color = Color(0.95, 0.86, 0.78)
	env.background_energy_multiplier = 1.5
	# hamog sa labas lang: nagsisimula sa pinto at nagiging purong liwanag sa malayo
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 9.0
	env.fog_depth_end = 26.0
	env.fog_depth_curve = 0.8
	env.fog_light_color = Color(1.0, 0.9, 0.78)
	env.fog_light_energy = 1.5
	env.fog_sky_affect = 0.0
	env.ambient_light_color = Color(0.56, 0.5, 0.46)
	Settings.ambient = 1.25
	hotel.part("Ulan").visible = false

## Ibinabalik ang gabi pagkatapos ng dawn().
func nightfall() -> void:
	var env := world_env.environment
	env.background_color = _night_env[0]
	env.background_energy_multiplier = _night_env[1]
	env.ambient_light_color = _night_env[2]
	env.fog_enabled = false
	(hotel.part("Araw") as Light3D).visible = false
	hotel.get_node("LiwanagNgLangit").free()

func morning() -> void:
	scene_name = "morning"
	set_clock(5, 58)
	dawn()
	player.global_position = Vector3(-2.2, 0.02, 1.0)
	player.face(Vector3(0.4, 1.4, 10))
	player.torch.visible = false
	Sfx.loop("morning", -10.0, 2.0)
	hud.pms.clock_out = true
	hud.pms.opened = ""
	hud.pms.refresh()
	hud.fade(0.0, 3.0)
	await wait(1.2)
	player.can_move = true
	await say("Umaga na. Tumigil na ang ulan.")
	hud.todo("Mag-clock out")
	await until("clock_out")
	hud.can_close = false
	await wait(0.7)
	var r := hud.pms.room("D106")
	r.status = "Occupied"
	r.guest = Kuwento.PLAYER_NAME
	r.note = "Walang check-out date"
	r.checked_in = "Kagabi, 12:00 AM"
	r.by = Kuwento.PLAYER_NAME
	hud.pms.opened = "D106"
	hud.pms.message = "Hindi ma-clock out: naka-check in ka pa sa D106."
	hud.pms.refresh()
	Sfx.play("card_bad", 0.0)
	Sfx.stop_loop("morning", 0.5)
	hud.todo("")
	await wait(4.2)
	Sfx.at(hotel.part("Telepono"), "phone_ring", 4.0)
	await wait(2.6)
	hud.blackout(true)
	hud.close_overlay()
	hud.playing(false)
	player.can_move = false
	Sfx.stop_all_loops(0.2)
	Sfx.play("door_slam", 0.0)
	await wait(1.6)
	hud.end_card("ATIÉRA: NIGHT SHIFT", "Wakas ng unang gabi")
	await wait(7.0)
