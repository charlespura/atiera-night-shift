class_name Night3
extends Night2
## Huling gabi, may dalawang wakas. Ginagamit ang elevator at mga pantulong ng Night2.

const DESK_SPOT := Vector3(-2.2, 0, 1.05)

var doble: Kahalili
var _ring_id := ""
var _light_behind := false
var _live_water := false
var _breath_t := 0.0
var _spark_t := 0.0

func setup() -> void:
	super()
	doble.player = player
	doble.caught.connect(func() -> void: flag("caught"))
	hud.pms.remove_pressed.connect(func() -> void: flag("removed"))
	flags.clear()
	hud.pms.rooms = Kuwento.ROOMS3.duplicate(true)
	hud.pms.sensor = {}
	hud.pms.floors = [1]
	hud.pms.page = "rooms"
	hud.pms.refresh()
	hotel.part("Labas").visible = false        # walang kalye sa labas ngayong gabi
	hotel.part("Telepono205").visible = true
	hotel.part("MusicBox").visible = false
	hotel.item("nightlog").enabled = false
	if Settings.mobile:
		# mas kaunting hakbang sa repleksiyon ng tubig, para sa telepono
		for k in ["BahaHall", "BahaD106"]:
			var w: ShaderMaterial = (hotel.part(k) as MeshInstance3D).get_active_material(0)
			w.set_shader_parameter("steps", [9, 13, 18][Settings.quality])
			w.set_shader_parameter("first", 0.2)
			w.set_shader_parameter("grow", [1.4, 1.28, 1.2][Settings.quality])
	hotel.item("note").enabled = true

func normal_lights() -> void:
	super()
	hotel.lights("pasko", 1.0)

func threat() -> Node3D:
	return doble if doble.mode == Kahalili.Mode.NAGHIHINTAY and doble._stare > 0.0 else null

func _process(dt: float) -> void:
	super(dt)
	if player == null:
		return
	if doble.mode == Kahalili.Mode.NAGHIHINTAY:
		if doble._stare > 0.6 and not flags.has("told"):
			flag("told")
			hud.say("Gumagalaw lang siya kapag tinitingnan ko.", 3.0)
		# naririnig siyang humihinga kapag malapit pero hindi mo tinitingnan
		_breath_t -= dt
		if _breath_t < 0.0 and doble._stare <= 0.0 and doble.global_position.distance_to(player.global_position) < 5.0:
			_breath_t = 4.6
			Sfx.at(doble, "breath", -4.0, 0.9)
	if _light_behind:
		for f: LightFixture in hotel.fixtures("hall"):
			if f.level <= 0.0 and f.global_position.z < player.global_position.z - 2.6:
				f.fade(0.75, 0.8)
				Sfx.at(f, "click", 0.0, 0.7)
	if _live_water:
		_spark_t -= dt
		if _spark_t < 0.0:
			_spark_t = randf_range(0.5, 1.9)
			var lamp: LightFixture = hotel.fixtures("d106")[0]
			lamp.flicker(0.18, 0.0)
			Sfx.at(lamp, "spark", 2.0, randf_range(0.8, 1.2))
		if player.global_position.x > 6.7:
			player.global_position.x = 6.7
			if hud.subtitle() == "":
				hud.say("Huwag muna. May kuryente ang tubig.")

# ---------------------------------------------------------------- pantulong
## Ipinapakita o itinatago ang D106 (pader na lang ang nasa lugar niya kapag nakatago).
func show_106(on: bool) -> void:
	hotel.part("Pinto_D106").visible = on
	hotel.part("Takip106").visible = not on
	hotel.item("door_D106").enabled = on

func ring_on(node: String, id: String) -> void:
	flags.erase(id)
	hotel.item(id).enabled = true
	_ring_id = id
	while _ring_id == id and not flags.has(id):
		Sfx.at(hotel.part(node), "phone_ring", 3.0)
		await wait(3.6)

func ring_off() -> void:
	if _ring_id != "":
		hotel.item(_ring_id).enabled = false
	_ring_id = ""

## Pag-uusap sa telepono. Bawat linya ay [sino, sabi]: "siya", "ako", o "boses".
func talk(node: String, lines: Array) -> void:
	player.can_move = false
	ring_off()
	hud.todo("")
	Sfx.play("phone_pickup", -4.0)
	player.face_smooth(hotel.part(node).global_position + Vector3.UP * 0.05, 0.6)
	await wait(0.9)
	Sfx.play("phone_line", -7.0)
	for l: Array in lines:
		match l[0]:
			"siya":
				Sfx.play("murmur", -13.0, randf_range(1.5, 1.65))
			"boses":
				Sfx.play("murmur", -9.0, randf_range(0.95, 1.05))
		await say(l[1], 0.5)
	Sfx.play("phone_pickup", -6.0, 0.8)
	player.can_move = true

## Isang yugto na may humahabol. Inuulit mula sa `back` kapag nahuli, hanggang mangyari ang `goal`.
func stretch(goal: String, place: Callable, back: Vector3, look: Vector3) -> void:
	while true:
		flags.erase("caught")
		place.call()
		while not flags.has(goal) and not flags.has("caught"):
			await get_tree().process_frame
		if flags.has(goal):
			doble.mode = Kahalili.Mode.NAKATAYO
			return
		await _taken(back, look)

func _taken(back: Vector3, look: Vector3) -> void:
	player.can_move = false
	var f := -player.cam.global_basis.z
	f.y = 0.0
	doble.stand(player.global_position + f.normalized() * 0.56, player.global_position)
	doble.pose("lean", 0.45)
	player.face(doble.global_position + Vector3.UP * 1.62)
	player.torch.visible = true
	player.torch_aim = doble.global_position + Vector3.UP * 1.58
	hud.say("")
	Sfx.play("stinger", 1.0, 0.92)
	player.shake(0.04)
	hud.fear(1.0)
	await wait(1.0)
	hud.blackout(true)
	doble.hide_away()
	doble.pose("lean", 0.0)
	await wait(1.2)
	hud.say("“Ako na ang bahala rito.”", 2.0)
	await wait(2.8)
	player.global_position = back
	player.face(look)
	player.torch.visible = false
	player.torch_aim = Vector3.ZERO
	hud.fear(0.0)
	hud.fade(0.0, 1.2)
	player.can_move = true

func _on_used(i: Interactable) -> void:
	match i.id:
		"phone_106":
			i.enabled = false
			flag("dial")
		"phone", "phone_hall", "phone_2f", "phone_205":
			ring_off()
			i.enabled = false
			flag(i.id)
		"my_id":
			i.enabled = false
			hotel.part("MyID").visible = false
			Sfx.play("door_latch", -6.0, 1.5)
			flag("my_id")
		"door_D106":
			_door_106()
		"room_breaker":
			i.enabled = false
			flag("room_breaker")
		"terminal":
			if flags.has("desk_free") or flags.has("choice"):
				open_pms()
			else:
				Sfx.play("card_bad", -6.0)
				hud.say("“In use: Charles Pura.” Ako raw ang gumagamit.")
		"note":
			if flags.has("write_note"):
				i.enabled = false
				await read(Kuwento.NOTE_END)
				flag("note_left")
			else:
				await read(Kuwento.NOTE3)
				hud.say("Sulat-kamay ko ito. Pero hindi ako ang sumulat.")
		"entrance":
			if flags.has("escort") and babae.global_position.distance_to(player.global_position) > 4.2:
				hud.say("Hihintayin ko muna siya. Hindi ako lilingon.")
			elif flags.has("escort") or flags.has("may_leave"):
				i.enabled = false
				flag("go_home")
			else:
				Sfx.at(i, "door_locked", -4.0)
				hud.say("Madilim sa labas. Wala akong makitang kalye.")
		"cctv":
			hud.say("Ako lang ang nakikita sa lahat ng camera.")
		"elev_go1":
			if not _riding:
				flag("up")
				ride(2)
		"elev_go2":
			if not _riding:
				flag("down")
				ride(1, _reflection)
		"door_D205":
			var d := hotel.door("D205")
			if not d.is_open:
				Sfx.at(d, "door_latch")
			d.swing(not d.is_open, 1.6)
			i.prompt = "Isara" if d.is_open else "Buksan"
			hud.show_prompt(player.target)
		"elev_call1", "elev_call2", "door_Security", "bell", "fire_exit":
			super(i)
		_:
			if i.id.begins_with("door_"):
				Sfx.at(i, "door_locked", -4.0)
				hud.say("Naka-lock. Walang tao sa loob.")

func _door_106() -> void:
	var d := hotel.door("D106")
	if d.is_open:
		return
	if not flags.has("my_id"):
		Sfx.at(d, "door_locked", 2.0)
		hud.say("Naka-lock. Mula sa labas.")
		flag("tried_door")
		return
	hotel.item("door_D106").enabled = false
	Sfx.at(d, "card_ok")
	d.set_led(Color(0.1, 1.0, 0.3))
	Sfx.at(d, "door_latch")
	await wait(0.35)
	d.swing(true, 1.6)
	flag("opened_106")

# ---------------------------------------------------------------- ANG GABI
func run() -> void:
	await wake()
	await no_door()
	await first_call()
	await hall_call()
	await upstairs()
	await old_room()
	await going_down()
	if await choose():
		await ending_one()
	else:
		await go_to_her()
		await walk_her_out()
		await ending_two()
	finished.emit()

func wake() -> void:
	scene_name = "wake"
	set_clock(23, 46)
	player.global_position = Vector3(9.6, 0.02, -17.0)
	player.face(Vector3(5.6, 1.2, -17.6))
	hotel.lights("d106", 0.7)
	hotel.lights("sira", 0.35)
	lift_no = "Hindi tumutugon ang elevator."
	Sfx.stop_loop("amb_rain", 1.0)
	Sfx.loop("amb_hotel", -18.0, 3.0)
	hud.fade(0.0, 4.0)
	await wait(1.2)
	player.can_move = true
	await say("Nasa loob ako ng D106. Hindi ko maalala kung paano ako napunta rito.")
	hud.todo("Lumabas ng kuwarto")
	await until("tried_door")
	await wait(1.6)
	hotel.item("phone_106").enabled = true
	hud.todo("Tumawag sa front desk")
	await until("dial")
	await _dial([["boses", "“Front desk, good evening po.”"], ["ako", "“Hello? Naka-lock ako sa D106. At tumutulo ang aircon.”"], ["boses", "“Sige po, sir. Pagkatapos ng audit.”"]])
	set_clock(0, 41)
	hotel.flicker("d106", 0.7, 0.55)
	Sfx.play("light_buzz", -8.0)
	hotel.part("BahaD106").visible = true
	player.flooded = true
	Sfx.loop("amb_water", -14.0, 3.0)
	await wait(1.0)
	hud.say("Umaapaw na ang tubig.")
	await _again()
	await _dial([["boses", "“Front desk, good evening po.”"], ["ako", "“Sa D106 ulit. Kumakalat na ang tubig sa sahig.”"], ["boses", "“Opo. Pagkatapos ng audit.”"]])
	set_clock(1, 15)
	await say("Kilala ko ang boses na ’yon. Boses ko.")
	await _again()
	player.can_move = false
	Sfx.play("dial", -5.0)
	player.face_smooth(hotel.part("Telepono106").global_position, 0.5)
	await wait(5.0)
	Sfx.play("dial", -9.0)
	await wait(2.6)
	hud.say("Hindi na siya sumasagot.")
	await wait(2.2)
	player.can_move = true
	# may nakaharap sa aparador
	hotel.lights("d106", 0.0)
	hotel.lights("sira", 0.0)
	hotel.probes(0.05)
	Settings.ambient = 0.2
	Sfx.play("power_down", -6.0)
	hud.todo("")
	await wait(1.1)
	babae.stand(Vector3(6.72, 0, -16.02), Vector3(6.0, 0, -15.9))
	tv(true)
	Sfx.at(hotel.part("TVScreen"), "tv_static", -8.0)
	var t := 0.0
	var seen := 0.0
	while t < 9.0 and seen < 2.2:
		var dt: float = await tick()
		t += dt
		if looking_at(babae.global_position + Vector3.UP * 1.3):
			seen += dt
	tv(false)
	Sfx.play("whisper", -8.0)
	await wait(0.7)
	babae.hide_away()
	hotel.probes(1.0)
	Settings.ambient = 0.9
	hotel.flicker("d106", 0.6, 0.6)
	hotel.part("MyID").visible = true
	hotel.item("my_id").enabled = true
	await wait(0.7)
	hud.todo("Tingnan ang aparador")
	await say("Nakaharap siya sa aparador. May nakasabit doon.")
	await until("my_id")
	hud.todo("Gamitin ang ID sa pinto")
	await say("Ang ID ko. Night auditor ako rito. Hindi ako guest.")
	await until("opened_106")

func _again() -> void:
	flags.erase("dial")
	hotel.item("phone_106").enabled = true
	hud.todo("Tumawag ulit")
	await until("dial")
	hud.todo("")

func _dial(lines: Array) -> void:
	player.can_move = false
	hud.todo("")
	player.face_smooth(hotel.part("Telepono106").global_position, 0.6)
	Sfx.play("dial", -5.0)
	await wait(4.4)
	await talk("Telepono106", lines)

func no_door() -> void:
	scene_name = "no_door"
	set_clock(1, 48)
	hotel.part("BahaHall").visible = true
	hotel.lights("hall", 0.5)
	hotel.lights("lobby", 0.6)
	hud.todo("Pumunta sa front desk")
	doble.stand(DESK_SPOT, DESK_SPOT + Vector3.BACK)
	while player.global_position.x > 5.0 or player.global_position.z < -12.6 or looking_at(Vector3(5.2, 1.3, -17.5)):
		await get_tree().process_frame
	hotel.door("D106").swing(false, 0.05)
	show_106(false)
	Sfx.at(hotel.part("Takip106").get_child(0), "door_slam", 4.0, 0.8)
	player.shake(0.015)
	await wait(1.3)
	hud.say("Nawala ang pinto ng D106.")

func first_call() -> void:
	scene_name = "first_call"
	var typing := 0.0
	var seen := 0.0
	while seen < 0.8 and not (player.global_position.z > 2.4 and player.global_position.x < 4.0):
		var dt: float = await tick()
		typing -= dt
		if typing < 0.0:
			typing = 2.4
			Sfx.at(hotel.part("Terminal"), "typing", 0.0)
		if player.global_position.z > -1.2 and looking_at(doble.global_position + Vector3.UP * 1.45):
			seen += dt
	await say("May tao na sa front desk. Kamukha ko.")
	doble.turn_to(player.global_position)
	hotel.flicker("lobby", 0.6, 0.45)
	Sfx.play("light_buzz", -8.0)
	set_clock(1, 50)
	await wait(0.8)
	ring_on("Telepono", "phone")
	hud.todo("Sagutin ang telepono sa front desk. Huwag mo siyang titingnan.")
	await stretch("phone", func() -> void: doble.hunt(DESK_SPOT, 0.8), Vector3(4.1, 0.02, 0.4), Vector3(4.1, 1.2, 6))
	await talk("Telepono", [["siya", "“Hello? …May sumagot.”"], ["ako", "“Front desk po. Nandito po ako.”"], ["siya", "“Akala ko po wala nang tao diyan.”"]])
	await say("Ikapitong tawag. Ito ang una sa mga hindi niya sinagot.")

func hall_call() -> void:
	scene_name = "hall_call"
	set_clock(2, 10)
	ring_on("TeleponoHall", "phone_hall")
	hud.todo("Sagutin ang ikawalong tawag, sa hallway")
	await stretch("phone_hall", func() -> void: doble.hunt(Vector3(4.75, 0, -11.4)), Vector3(1.7, 0.02, 1.4), Vector3(4.1, 1.2, 0))
	await talk("TeleponoHall", [["siya", "“Basa na po ang sahig. Nakasaksak pa ang lampara.”"], ["siya", "“Natatakot po akong bumaba sa kama.”"], ["ako", "“Huwag po muna kayong bababa. Pupunta po ako.”"]])

func upstairs() -> void:
	scene_name = "upstairs"
	set_clock(2, 24)
	lift_ok = true
	hotel.lights("f2", 0.55)
	hud.say("May tumutunog sa 2nd floor.")
	hud.todo("Sagutin ang ikasiyam na tawag, sa 2nd floor")
	await stretch("up", func() -> void: doble.hunt(Vector3(3.95, 0, -1.6)), Vector3(3.7, 0.02, -7.3), Vector3(4.1, 1.2, 0))
	doble.hide_away()
	ring_on("Telepono2F", "phone_2f")
	await until("at_2")
	lift_ok = false
	await stretch("phone_2f", func() -> void: doble.hunt(Vector3(F2 - 5.4, 0, 5.6)), Vector3(F2 + 5.0, 0.02, 5.95), Vector3(F2, 1.4, 5.95))
	await talk("Telepono2F", [["siya", "“Isang gabi lang po dapat ako rito. Na-cancel ang biyahe dahil sa bagyo.”"], ["siya", "“Hinihintay po ako ng anak ko. Magpa-Pasko na.”"], ["ako", "“Uuwi po kayo. Pangako.”"]])

func old_room() -> void:
	scene_name = "old_room"
	set_clock(2, 41)
	hotel.lights("d205", 1.0)
	hotel.item("door_D205").prompt = "Buksan"
	ring_on("Telepono205", "phone_205")
	hud.todo("Sagutin ang ikasampung tawag, sa D205")
	await stretch("phone_205", func() -> void: doble.hunt(Vector3(F2 - 8.9, 0, 6.4)), Vector3(F2 - 2.8, 0.02, 5.7), Vector3(F2 - 10, 1.3, 5.9))
	await talk("Telepono205", [["siya", "“May naglakad po sa labas ng kuwarto ko. Kumatok ako mula sa loob.”"], ["siya", "“Lumampas lang po siya.”"], ["siya", "“Kung wala pong pupunta, sabihin n’yo na lang. Para hindi na ako maghintay.”"]])

func going_down() -> void:
	scene_name = "going_down"
	set_clock(2, 52)
	lift_ok = true
	hotel.lights("d205", 0.35, 1.0)
	hotel.flicker("f2", 0.8, 0.3)
	Sfx.loop("amb_dread", -16.0, 4.0)
	hud.todo("Bumalik sa front desk bago mag-2:58")
	await stretch("down", func() -> void: doble.hunt(Vector3(F2 - 5.0, 0, LANE)), Vector3(F2 - 10.4, 0.02, 1.7), Vector3(F2 - 10.5, 1.3, 4.7))
	doble.hide_away()
	flags.erase("at_1")
	await until("at_1")
	lift_ok = false

## Sa elevator: ang nasa salamin ay hindi na ikaw.
func _reflection() -> void:
	Sfx.stop_loop("elev_hum", 0.2)
	player.shake(0.02)
	Sfx.play("light_buzz", -6.0)
	hotel.lights("elev", 0.0)
	player.can_walk = false
	var m := mirror(1).global_position
	player.face_smooth(Vector3(m.x, 1.5, m.z), 0.9)
	await wait(1.1)
	bantay.visible = false
	doble.stand(player.global_position, m, true)
	hotel.flicker("elev", 0.6, 0.5)
	await wait(1.7)
	Sfx.play("murmur", -8.0, 0.9)
	hud.say("“Isang click lang. Tugma na ulit ang lahat.”", 2.6)
	var t := 0.0
	while t < 3.4:
		t += await tick()
		doble.global_position = Vector3(player.global_position.x, 0, player.global_position.z)
		doble.pose("tilt", 0.35 * smoothstep(1.6, 3.2, t))
	Sfx.play("stinger", -14.0, 0.6)
	hotel.lights("elev", 0.0)
	await wait(0.6)
	doble.hide_away()
	doble.pose("tilt", 0.0)
	bantay.visible = true
	hotel.flicker("elev", 0.4, 1.0)
	Sfx.loop("elev_hum", -13.0, 0.3)
	player.can_walk = true

## true = tinanggal siya sa system, false = sinagot ang telepono.
func choose() -> bool:
	scene_name = "choose"
	set_clock(2, 58)
	flag("choice")
	hotel.lights("lobby", 0.5)
	hotel.lights("hall", 0.0)
	doble.stand(Vector3(-3.35, 0, 1.2), player.global_position)
	hud.pms.page = "excess"
	hud.pms.refresh()
	hud.pms_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	ring_on("Telepono", "phone")
	hud.todo("2:58 AM. Ang panlabing-isang tawag.")
	var spoke := false
	while not flags.has("phone") and not flags.has("removed"):
		var dt: float = await tick()
		doble.turn_slowly(player.global_position, dt, 3.0)
		if not spoke and player.global_position.distance_to(Vector3(-2, 0, 1.6)) < 3.4:
			spoke = true
			Sfx.at(doble, "murmur", 2.0, 0.9)
			hud.say("“Tanggalin mo siya sa system. Makakauwi ka na.”", 3.4)
	ring_off()
	flags.erase("choice")
	return flags.has("removed")

# ---------------------------------------------------------------- UNANG WAKAS
func ending_one() -> void:
	scene_name = "ending_one"
	hud.can_close = false
	hud.todo("")
	hud.pms.audit_done = true
	hud.pms.message = "Tugma na ang audit. Naisara na ang araw."
	hud.pms.refresh()
	Sfx.play("card_ok", -4.0)
	Sfx.stop_loop("amb_dread", 1.0)
	Sfx.stop_loop("amb_water", 1.0)
	await wait(2.8)
	hud.can_close = true
	hud.close_overlay()
	player.can_move = false
	player.face_smooth(doble.global_position + Vector3.UP * 1.5, 0.8)
	await wait(1.0)
	Sfx.at(doble, "murmur", 2.0, 0.9)
	await say("“Salamat. Ako na ang bahala rito.”")
	await hud.fade(1.0, 1.6)
	# umaga na, parang walang nangyari
	doble.hide_away()
	hotel.part("BahaHall").visible = false
	hotel.part("BahaD106").visible = false
	player.flooded = false
	set_clock(6, 0)
	hotel.part("Labas").visible = true
	dawn()
	player.global_position = Vector3(-2.2, 0.02, 1.0)
	player.face(Vector3(0.4, 1.4, 10))
	Sfx.loop("morning", -10.0, 2.0)
	flag("may_leave")
	hud.fade(0.0, 3.0)
	await wait(1.4)
	player.can_move = true
	await say("Umaga na. Tahimik na ang telepono.")
	hud.todo("Umuwi na")
	await until("go_home")
	player.can_move = false
	hud.todo("")
	_front_doors(true)
	hud.fade_color(Color(1.0, 0.97, 0.9))
	await hud.fade(1.0, 1.8)
	Sfx.stop_all_loops(0.8)
	await wait(1.4)
	# bumalik sa kuwarto
	hud.fade_color(Color.BLACK)
	nightfall()
	normal_lights()
	show_106(true)
	hotel.lights("d106", 0.6)
	hotel.lights("sira", 0.35)
	hotel.part("BahaD106").visible = true
	hud.playing(false)
	player.global_position = Vector3(7.6, 0.02, -16.4)
	player.face(Vector3(7.6, 1.1, -15.2))
	Sfx.loop("amb_water", -14.0, 1.0)
	hud.fade(0.0, 2.0)
	await wait(1.4)
	await _dial([["boses", "“Front desk, good evening po.”"], ["ako", "“Hello? Sa D106 po ito. Tumutulo po ang aircon.”"], ["boses", "“Sige po, sir. Pagkatapos ng audit.”"]])
	player.can_move = false
	player.face_smooth(Vector3(5.4, 1.2, -17.5), 1.6)
	await wait(2.0)
	hotel.lights("d106", 0.0)
	hotel.lights("sira", 0.0)
	Sfx.play("power_down", -2.0)
	await wait(1.0)
	hud.blackout(true)
	Sfx.stop_all_loops(0.2)
	await wait(1.4)
	Progress.see_ending(1)
	hud.end_card("ATIÉRA: NIGHT SHIFT", "Unang wakas: Tugma ang audit", "" if Progress.endings().has(2) else "May isa pang wakas.")
	await wait(9.0)

func _front_doors(open: bool) -> void:
	Sfx.at(hotel.part("PintoLabasA"), "door_creak", -4.0, 0.8)
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(hotel.part("PintoLabasA"), "rotation_degrees:y", -96.0 if open else 0.0, 2.2)
	t.tween_property(hotel.part("PintoLabasB"), "rotation_degrees:y", 96.0 if open else 0.0, 2.2)

# ---------------------------------------------------------------- IKALAWANG WAKAS
func go_to_her() -> void:
	scene_name = "go_to_her"
	await talk("Telepono", [["siya", "“…May pupunta po ba?”"], ["ako", "“Papunta na po ako.”"]])
	Sfx.play("power_down", 0.0)
	Sfx.play("stinger", -12.0, 0.7)
	doble.hide_away()
	dark()
	hotel.lights("pasko", 0.0)
	hotel.lights("emergency", 1.0)
	hotel.probes(0.1)
	Settings.ambient = 0.2
	show_106(true)
	hotel.door("D106").set_led(Color(0.9, 0.08, 0.04))
	for f: LightFixture in hotel.fixtures("hall"):
		if f.global_position.z < -16.0:
			f.fade(0.7, 1.5)
	flags.erase("opened_106")
	Sfx.loop("amb_dread", -12.0, 2.0)
	hud.todo("Puntahan siya sa D106. F para sa flashlight.")
	await stretch("opened_106", func() -> void: doble.hunt(Vector3(4.55, 0, -8.8)), Vector3(1.7, 0.02, 1.4), Vector3(4.1, 1.2, 0))
	doble.hide_away()
	scene_name = "her_room"
	_live_water = true
	babae.stand(Vector3(8.2, 0.6, -18.75), Vector3(6.0, 0, -17.5))
	babae.get_node("Aninag").visible = true
	while player.global_position.x < 5.75:
		await get_tree().process_frame
	hotel.item("room_breaker").enabled = true
	hud.todo("Patayin ang breaker ng D106, sa tabi ng pinto")
	hud.say("Nasa ibabaw siya ng kama. Nakababad sa tubig ang saksakan ng lampara.", 4.5)
	await until("room_breaker")
	_live_water = false
	player.can_move = false
	Sfx.play("breaker", 0.0)
	hotel.lights("d106", 0.0)
	Sfx.stop_loop("amb_dread", 2.0)
	hud.todo("")
	hud.blackout(true)
	await wait(0.9)
	player.global_position = Vector3(6.1, 0.02, -17.6)
	babae.stand(Vector3(7.75, 0, -17.35), player.global_position)
	player.face(babae.global_position + Vector3.UP * 1.4)
	player.torch.visible = true
	hud.blackout(false)
	await wait(1.6)
	Sfx.play("whisper", -10.0)
	await say("“Dumating ka.”", 0.8)
	await say("“Pasensya na po. Sobrang tagal bago may dumating.”", 0.6)
	await say("“Nakahanda na po ang gamit ko. Matagal na.”", 0.8)
	await say("“Ihahatid ko na po kayo palabas.”", 0.6)

func walk_her_out() -> void:
	scene_name = "walk_her_out"
	set_clock(5, 40)
	flag("escort")
	hotel.item("entrance").enabled = true
	hotel.item("entrance").prompt = "Buksan ang pinto"
	hotel.door("D106").swing(true, 0.1)
	hotel.lights("hall", 0.0)
	_light_behind = true
	Sfx.loop("amb_dread", -18.0, 2.0)
	hud.todo("Ihatid siya sa pinto ng lobby. Huwag kang lilingon.")
	hud.say("Nasa likod ko siya. Humihinto siya kapag tinitingnan ko.", 3.4)
	var place := func() -> void:
		for f: LightFixture in hotel.fixtures("hall"):
			f.level = 0.0
		babae.follow(Vector3(7.4, 0, -17.35))
		doble.hunt(Vector3(3.75, 0, -7.6))
	player.can_move = true
	await stretch("go_home", place, Vector3(6.1, 0.02, -17.5), Vector3(4.0, 1.3, -17.5))

func ending_two() -> void:
	scene_name = "ending_two"
	player.can_move = false
	_light_behind = false
	hud.todo("")
	flags.erase("escort")
	doble.hide_away()
	Sfx.stop_loop("amb_dread", 1.5)
	Sfx.stop_loop("amb_water", 1.5)
	var gate := Vector3(0.75, 0, 8.9)
	if babae.global_position.z < 5.5:
		babae.global_position = Vector3(1.0, 0, 5.5)
	babae.stand(babae.global_position, player.global_position)
	babae.pose("tilt", 0.0)
	var mv := create_tween()
	mv.tween_property(player, "global_position", Vector3(-1.15, 0.02, 8.4), 1.2).set_trans(Tween.TRANS_SINE)
	hotel.lights("emergency", 0.0, 1.0)
	set_clock(6, 0)
	hotel.part("Labas").visible = true
	normal_lights()
	dawn()
	hotel.part("BahaHall").visible = false
	hotel.part("BahaD106").visible = false
	player.flooded = false
	player.torch.visible = false
	Sfx.loop("morning", -10.0, 2.0)
	_front_doors(true)
	await wait(1.3)
	player.face_smooth(babae.global_position + Vector3.UP * 1.35, 1.2)
	var music := Sfx.at_loop(hotel.part("Bell"), "music_box", -2.0)
	await say("Umaga na.")
	_follow_with_eyes(babae)
	await stroll(babae, gate, 0.85, "")
	babae.turn_to(player.global_position)
	await wait(0.9)
	await say("“Salamat. Sumagot ka.”", 0.8)
	await say("“Uuwi na po ako.”", 0.8)
	await say("“Ingat po kayo, Ms. Elena.”", 0.4)
	await stroll(babae, Vector3(0.75, 0, 12.4), 0.95, "")
	await stroll(babae, Vector3(0.2, 0, 19.0), 1.05, "")
	flag("she_left")
	babae.hide_away()
	babae.get_node("Aninag").visible = false
	await wait(1.2)
	# sarado na ang araw
	hud.pms.page = "audit"
	hud.pms.floors = [1]
	hud.pms.sensor = {1: 0}
	hud.pms.on_duty = 1
	hud.pms.audit_done = false
	hud.pms.message = ""
	hud.pms.refresh()
	hud.pms_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	doble.stand(DESK_SPOT, Vector3(0, 0, 9))
	player.can_move = true
	hud.todo("Isara ang araw sa ATIÉRA system")
	var seen := 0.0
	while seen < 0.8 and player.global_position.distance_to(DESK_SPOT) > 2.6:
		var dt: float = await tick()
		if looking_at(doble.global_position + Vector3.UP * 1.45):
			seen += dt
	doble.turn_to(player.global_position)
	Sfx.at(doble, "murmur", 2.0, 0.9)
	await say("“Ikaw na ang bahala rito.”", 0.6)
	hud.fade_color(Color(1.0, 0.97, 0.9))
	await hud.fade(0.55, 0.12)
	doble.hide_away()
	flag("desk_free")
	await hud.fade(0.0, 1.0)
	flags.erase("audit")
	await until("audit")
	hud.can_close = false
	hud.pms.audit_done = true
	hud.pms.message = "Tugma na ang audit. Naka-clock out ka na. Ingat sa pag-uwi."
	hud.pms.refresh()
	Sfx.play("card_ok", -4.0)
	hud.todo("")
	await wait(1.6)
	hud.can_close = true
	await until_closed()
	flag("write_note")
	hotel.item("note").enabled = true
	hotel.item("note").prompt = "Isulat ang endorsement"
	hud.todo("Mag-iwan ng endorsement para kay Mika")
	await until("note_left")
	flags.erase("go_home")
	flag("may_leave")
	hotel.item("entrance").enabled = true
	hotel.item("entrance").prompt = "Umuwi"
	hud.todo("Umuwi na")
	await until("go_home")
	player.can_move = false
	hud.todo("")
	hud.playing(false)
	hud.fade_color(Color(1.0, 0.96, 0.88))
	await hud.fade(1.0, 3.2)
	Progress.see_ending(2)
	hud.end_card("ATIÉRA: NIGHT SHIFT", "Ikalawang wakas: Umuwi na ang lahat", "Salamat sa paglalaro.", true)
	await wait(12.0)
	music.queue_free()

func _follow_with_eyes(who: Node3D) -> void:
	while not flags.has("she_left"):
		var eye := player.cam.global_position
		var want := (who.global_position + Vector3.UP * 1.35 - eye).normalized()
		player.face(eye + (-player.cam.global_basis.z).slerp(want, 0.06) * 3.0)
		await tick()
