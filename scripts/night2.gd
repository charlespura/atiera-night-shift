class_name Night2
extends Night
## Ikalawang gabi. Minamana ang lahat ng pantulong ng Night; ibang eksena lang ang nasa run().

const F2 := 60.0
const LANE := 5.95
const CLOCK_AT := Vector3(46.95, 0, 5.42)

var auditor: Auditor
var wala: Node3D            # walang katawan, pero binibilang ng CCTV
var lift_ok := false
var lift_no := ""           # sasabihin kapag hindi puwedeng mag-elevator
var _lift_at := 1
var _riding := false
var _hold_open := false
var _hunt := false
var _wind_t := 0.0
var _music: AudioStreamPlayer3D

func lift(n: int) -> Elevator:
	return hotel.part("Elevator%d" % n)

func mirror(n: int) -> Salamin:
	return hotel.part("SalaminElev%d" % n)

func setup() -> void:
	for k in ["Pasko", "Floor2", "D205"]:
		hotel.part(k).visible = true
	super()
	cctv.setup(hotel, 6)
	wala = Node3D.new()
	wala.visible = false
	hotel.add_child(wala)
	auditor.player = player
	auditor.caught.connect(func() -> void: flag("caught"))
	auditor.heard.connect(func() -> void:
		Sfx.at(auditor, "breath", 4.0, 1.25)
		if not flags.has("warned"):
			flag("warned")
			hud.say("Narinig niya. Lumayo ka roon, tapos tumayo ka lang.", 2.6))
	cctv.people = [babae, bantay, auditor, wala]
	hud.pms.rooms = Kuwento.ROOMS2.duplicate(true)
	hud.pms.floors = [1, 2]
	hud.pms.sensor = {1: 2, 2: 4}
	hud.pms.page = "clock"
	hud.pms.refresh()
	hud.pms.floor_opened.connect(func(n: int) -> void: flag("floor_%d" % n))
	hud.pms.audit_pressed.connect(func() -> void: flag("audit"))
	player.step.connect(func(_s: String) -> void:
		auditor.hear(player.global_position, 14.0 if player.noise > 0.9 else (5.0 if player.noise > 0.4 else 1.0)))
	for i in [1, 2]:
		mirror(i).eye = player.cam
		mirror(i).use_environment(world_env.environment)
	flag("sealed")
	set_hands(2.0 * 60 + 58)

func normal_lights() -> void:
	super()
	for z in ["f2", "f2pasko", "f2clock"]:
		hotel.lights(z, 1.0)
	for z in ["f2emer", "f2sira", "d205", "pasko"]:
		hotel.lights(z, 0.0)

func threat() -> Node3D:
	return auditor if _hunt else null

## Itinuturo ang mga kamay ng punch clock (minuto mula alas-dose).
func set_hands(m: float) -> void:
	hotel.part("KamayMinuto").rotation.z = -m / 60.0 * TAU
	hotel.part("KamayOras").rotation.z = -m / 720.0 * TAU

func _process(dt: float) -> void:
	super(dt)
	if player == null:
		return
	var here := 2 if player.global_position.x > 40.0 else 1
	for i in [1, 2]:
		var l := lift(i)
		mirror(i).active = here == i and (l.is_open or player.global_position.x > l.global_position.x)
		if l.is_open and not _riding and not _hold_open and player.global_position.distance_to(l.global_position) > 4.6:
			l.slide(false)
	if _hunt and player.holding("punch"):
		var p := player.target.progress / player.target.hold_time
		set_hands(lerpf(178.0, 360.0, p))
		hotel.part("Susi").rotation.x += dt * 5.0
		_wind_t -= dt
		if _wind_t < 0.0:
			_wind_t = 0.9
			Sfx.at(hotel.part("PunchClock"), "wind", 0.0, randf_range(0.96, 1.04))
			auditor.hear(player.global_position, 7.5)

# ---------------------------------------------------------------- elevator
func call_lift(n: int) -> void:
	var l := lift(n)
	if l.is_open or _riding:
		return
	Sfx.at(l, "click", 0.0, 0.8)
	if not lift_ok:
		hud.say(lift_no if lift_no != "" else "Mamaya na. May gagawin pa ako rito.")
		return
	_riding = true
	if _lift_at != n:
		await wait(0.9)
		l.show_floor(str(n))
		await wait(0.9)
	_lift_at = n
	Sfx.at(l, "elev_ding", 0.0)
	await wait(0.4)
	l.slide(true)
	_riding = false

## Isinasara ang pinto, inililipat ang player sa kaparehong elevator sa kabilang palapag, at binubuksan ulit.
func ride(to: int, during := Callable()) -> void:
	_riding = true
	var a := lift(3 - to)
	var b := lift(to)
	Sfx.at(a, "click", 0.0)
	await wait(0.4)
	if player.global_position.x < a.global_position.x + 0.45:
		player.global_position.x = a.global_position.x + 0.45
	a.slide(false)
	await wait(1.5)
	Sfx.loop("elev_hum", -13.0, 0.5)
	player.shake(0.006)
	await wait(1.5)
	b.show_floor(str(3 - to))
	player.global_position.x += b.global_position.x - a.global_position.x
	_lift_at = to
	await wait(0.8)
	if during.is_valid():
		await during.call()
	b.show_floor(str(to))
	a.show_floor(str(to))
	await wait(0.9)
	Sfx.stop_loop("elev_hum", 0.4)
	player.shake(0.006)
	Sfx.at(b, "elev_ding", 0.0)
	await wait(0.5)
	b.slide(true)
	await wait(0.9)
	_riding = false
	flag("at_%d" % to)

# ---------------------------------------------------------------- mga gamit
func _on_used(i: Interactable) -> void:
	match i.id:
		"parol_switch":
			i.enabled = false
			Sfx.at(i, "click", 0.0, 0.7)
			flag("parol")
		"note":
			flag("read_note")
			await read(Kuwento.NOTE2)
			flag("done_note")
		"cctv":
			if flags.has("cctv_ready"):
				player.can_move = false
				hud.open_overlay("cctv")
				flag("cctv_open")
			else:
				hud.say("Uunahin ko muna ang nasa mesa.")
		"elev_call1":
			call_lift(1)
		"elev_call2":
			call_lift(2)
		"elev_go1":
			if not _riding:
				ride(2)
		"elev_go2":
			if _riding:
				pass
			elif flags.has("my_card") and not flags.has("read_my_card"):
				hud.say("May time card sa sahig.")
			else:
				ride(1, _in_the_mirror if flags.has("read_my_card") else Callable())
		"towels":
			i.enabled = false
			hotel.part("Tuwalya").visible = false
			Sfx.play("step_carpet2", -4.0, 1.5)
			flag("towels")
		"door_D202", "door_D203", "door_D204":
			_guest(i)
		"door_D205":
			_door_205()
		"timecard":
			i.enabled = false
			await read(Kuwento.TIMECARD)
			flag("read_card")
		"nightlog":
			i.enabled = false
			await read(Kuwento.NIGHTLOG)
			flag("read_log")
		"punch":
			i.enabled = false
			flag("wound")
		"my_card":
			i.enabled = false
			hotel.part("IyongCard").visible = false
			await read(Kuwento.TIMECARD_MINE)
			flag("read_my_card")
		_:
			if Kuwento.LOCKED2.has(i.id):
				Sfx.at(i, "door_locked", -4.0)
				hud.say(Kuwento.LOCKED2[i.id])
			else:
				super(i)

## Kausap ang guest sa likod ng pinto.
func _guest(i: Interactable) -> void:
	var no := i.id.trim_prefix("door_")
	if not flags.has("rounds") or flags.has("met_" + no) or (no == "D203" and not flags.has("towels")):
		hud.say("Kukunin ko muna ang mga tuwalya." if flags.has("rounds") and no == "D203" and not flags.has("met_D203") else "Tulog na sila. Hindi ko na dapat istorbohin.")
		return
	flag("met_" + no)
	i.enabled = false
	player.can_walk = false
	Sfx.at(i, "knock", 0.0)
	await wait(1.7)
	match no:
		"D203":
			await say("“Front desk po. Dala ko na po ang mga tuwalya.”")
			await voice(i, "“Salamat. Pakiiwan na lang diyan sa tapat.”")
			hotel.part("TuwalyaD203").visible = true
			Sfx.at(i, "step_carpet3", 0.0, 1.3)
			await voice(i, "“At pakisabi sa kasama mo, tama na ang katok. Kanina pa siya.”")
			await say("Kasama? Mag-isa lang akong naka-duty.")
		"D202":
			await voice(i, "“’Yung matandang naka-uniporme? Pabalik-balik siya rito.”")
			await voice(i, "“Tumitigil siya sa bawat pinto. Parang nakikinig.”")
		"D204":
			await voice(i, "“Tinanong ko kung sino ang hinahanap niya. D106 daw.”")
			await voice(i, "“Tapos humarap siya sa akin. Wala siyang mata.”")
	player.can_walk = true
	i.enabled = true
	flag("done_" + no)

func voice(where: Node3D, s: String) -> void:
	Sfx.at(where, "murmur", 2.0, randf_range(0.9, 1.25))
	await say(s, 0.6)

func _door_205() -> void:
	var d := hotel.door("D205")
	if not flags.has("music"):
		Sfx.at(d, "door_locked", -4.0)
		hud.say("Bodega na lang ito ngayon. Naka-lock.")
		return
	if not d.is_open and not flags.has("opened_205"):
		Sfx.at(d, "card_ok")
		d.set_led(Color(0.1, 1.0, 0.3))
		Sfx.at(d, "door_latch")
		await wait(0.35)
	d.swing(not d.is_open, 2.0)
	if _hunt:
		auditor.hear(d.global_position, 7.0)
	flag("opened_205")
	hotel.item("door_D205").prompt = "Isara" if d.is_open else "Buksan"
	hud.show_prompt(player.target)

## Naglalakad ang isang tauhan papunta sa punto, may hakbang at tunog.
func stroll(who: Tao, to: Vector3, speed: float, steps := "step_shoe") -> void:
	while who.global_position.distance_to(to) > 0.08:
		var dt := get_process_delta_time()
		who.turn_slowly(to, dt, 5.0)
		who.global_position = who.global_position.move_toward(to, speed * dt)
		if who.animate(dt) and steps != "":
			Sfx.at(who, "%s%d" % [steps, randi_range(1, 4)], 0.0, randf_range(0.94, 1.04))
		await get_tree().process_frame
	who.still()

func looking_at(p: Vector3) -> bool:
	return player.cam.is_position_in_frustum(p) and (p - player.cam.global_position).normalized().dot(-player.cam.global_basis.z) > 0.86

# ---------------------------------------------------------------- ANG GABI
func run() -> void:
	await arrive()
	await headcount()
	await rounds()
	await the_clock()
	await old_log()
	while true:
		if await listen():
			break
	await let_him_go()
	await audit()
	finished.emit()

func arrive() -> void:
	scene_name = "arrive"
	set_clock(23, 52)
	player.global_position = Vector3(0.3, 0.02, 7.9)
	player.face(Vector3(-1.6, 1.5, 0))
	hotel.lights("lobby", 0.8)
	hotel.item("parol_switch").enabled = true
	lift_no = "Mag-clock in muna ako."
	Sfx.loop("amb_rain", -22.0, 3.0)
	Sfx.loop("amb_hotel", -16.0, 3.0)
	hud.fade(0.0, 3.0)
	player.can_move = true
	await wait(1.5)
	hud.todo("Buksan ang mga parol. Nasa tabi ng hallway ang switch.")
	await say("Noche Buena. Nasa bahay na ang lahat. Ako, nandito ulit.")
	await until("parol")
	hotel.flicker("pasko", 0.6, 1.0)
	hud.say("Ayan. Pasko na rin, kahit papaano.")
	hud.todo("Mag-clock in sa front desk")
	await until("clocked_in")
	set_clock(0, 0)
	hud.pms.page = "rooms"
	hud.pms.message = "Paalala: naka-check in ka pa bilang guest sa D106."
	hud.pms.refresh()
	Sfx.play("card_bad", -8.0)
	hud.todo("Basahin ang endorsement ni Mika")
	await until("done_note")
	hud.pms.message = ""
	hud.pms.refresh()

func headcount() -> void:
	scene_name = "headcount"
	set_clock(0, 24)
	hud.todo("Tingnan ang Floor 2 sa ATIÉRA system")
	if not flags.has("floor_2"):
		await until("floor_2")
	await wait(1.0)
	await say("Tatlo ang guest sa listahan. Apat ang bilang ng sensor.")
	await until_closed()
	flag("cctv_ready")
	hotel.item("door_Security").enabled = true
	hud.todo("Tingnan ang 2nd floor sa CCTV, sa security room")
	auditor.stand(CLOCK_AT, CLOCK_AT + Vector3.LEFT, true)
	await until("cctv_open")
	hud.todo("Tingnan ang camera 5 at 6")
	await watch(4, 2.4)
	hud.say("May tao sa dulo. Naka-uniporme siya. Pero ako lang ang naka-duty.", 2.6)
	await watch(4, 3.4)
	cctv.glitch(4)
	Sfx.play("light_buzz", -6.0, 1.4)
	await wait(0.15)
	auditor.hide_away()
	await wait(1.6)
	hud.todo("Tingnan ang camera 6")
	await watch(5, 1.4)
	Sfx.play("elev_ding", -14.0, 0.9)
	_hold_open = true
	lift(2).slide(true)
	await watch(5, 1.6)
	cctv.sure = 0.41
	wala.global_position = Vector3(F2 + 6.4, 0, LANE)
	wala.visible = true
	hud.say("Walang tao. Pero may binibilang ang camera.", 2.4)
	await watch(5, 1.0)
	while wala.global_position.x > F2 - 0.7:
		await get_tree().process_frame
		if hud.overlay == "cctv" and hud.cam_index == 5:
			wala.global_position.x -= get_process_delta_time() * 1.5
	await watch(5, 0.7)
	Sfx.play("light_buzz", 0.0, 0.7)
	cctv.loss(5, 1.0)
	await wait(0.5)
	wala.visible = false
	cctv.sure = 0.97
	_hold_open = false
	lift(2).slide(false)
	cctv.loss(5, 0.0, 0.6)
	await wait(0.9)
	await say("Kailangan kong umakyat. Dadalhin ko na rin ang mga tuwalya.")
	lift_ok = true
	hud.todo("Sumakay ng elevator papunta sa 2nd floor")
	await until("at_2")

func rounds() -> void:
	scene_name = "rounds"
	set_clock(1, 12)
	lift_ok = false
	flag("rounds")
	hotel.item("towels").enabled = true
	hud.todo("Kunin ang mga tuwalya sa housekeeping cart")
	await until("towels")
	hud.todo("Ihatid ang mga tuwalya sa D203")
	await until("done_D203")
	hud.todo("Kausapin ang mga guest sa D202 at D204")
	await until("done_D202")
	await until("done_D204")
	await say("Tatlong guest. Kumpleto. Kanino ang pang-apat na bilang?")

func the_clock() -> void:
	scene_name = "the_clock"
	set_clock(1, 55)
	auditor.stand(CLOCK_AT, CLOCK_AT + Vector3.LEFT)
	Sfx.at(hotel.part("PunchClock"), "punch", 4.0)
	hotel.flicker("f2", 0.7, 0.75)
	Sfx.play("light_buzz", -10.0)
	hud.todo("Tingnan kung ano ang tumunog sa dulo ng hallway")
	var seen := 0.0
	while seen < 1.5 and player.global_position.x > 50.6:
		await get_tree().process_frame
		if looking_at(auditor.global_position + Vector3.UP * 1.4) and player.global_position.x < 59.0:
			seen += get_process_delta_time()
	Sfx.play("power_down", -10.0, 1.2)
	for z in ["f2", "f2pasko", "f2clock"]:
		hotel.lights(z, 0.0)
	hotel.probes(0.05)
	Settings.ambient = 0.12
	await wait(0.25)
	auditor.hide_away()
	await wait(0.7)
	hotel.probes(1.0)
	Settings.ambient = 0.85
	hotel.flicker("f2", 0.5, 0.6)
	hotel.lights("f2pasko", 1.0)
	hotel.flicker("f2clock", 0.7, 1.0)
	await wait(0.6)
	hud.say("Nandiyan lang siya kanina.")
	hotel.item("timecard").enabled = true
	hud.todo("Tingnan ang time card sa dulo ng hallway")
	await until("read_card")
	await say("Dalawampu’t limang taon. Hindi pa rin siya nakaka-clock out.")

func old_log() -> void:
	scene_name = "old_log"
	set_clock(2, 20)
	_music = Sfx.at_loop(hotel.part("MusicBox"), "music_box", 5.0)
	hotel.lights("d205", 1.0)
	flag("music")
	hud.todo("Alamin kung saan galing ang tugtog")
	await wait(1.4)
	hud.say("May tumutugtog sa D205. Bakante dapat ang D205.")
	await until("opened_205")
	hud.todo("Tingnan ang mesa sa loob ng D205")
	await until("read_log")
	# nasa pintuan na siya
	set_clock(2, 57)
	hud.todo("")
	hotel.item("door_D205").enabled = false
	hotel.item("door_D205").prompt = "Isara"
	var d := hotel.door("D205")
	if not d.is_open:
		d.swing(true, 0.6)
	_music.queue_free()
	player.can_walk = false
	Sfx.stop_loop("amb_hotel", 0.4)
	await wait(0.9)
	var gate := Vector3(F2 - 10.5, 0, 5.05)
	auditor.stand(gate + Vector3(2.6, 0, 0.75), gate)
	auditor.visible = true
	hud.say("Huwag kang gagalaw.", 2.4)
	await stroll(auditor, gate + Vector3(0, 0, 0.35), 1.25)
	Sfx.loop("breath", -9.0, 0.6)
	var t := 0.0
	var seen := 0.0
	while t < 9.0 and seen < 2.6:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		auditor.turn_slowly(Vector3(gate.x, 0, 0), dt, 3.0)
		if looking_at(auditor.global_position + Vector3.UP * 1.5):
			seen += dt
			hud.fear(minf(0.7, seen * 0.4))
		auditor.pose("tilt", 0.42 * smoothstep(0.7, 2.2, seen))
	auditor.pose("tilt", 0.0)
	Sfx.stop_loop("breath", 0.6)
	await stroll(auditor, gate + Vector3(-2.4, 0, 0.8), 1.1)
	Sfx.play("power_down", -2.0)
	auditor.hide_away()

## Nakikinig siya. Kailangang ikutin ang punch clock hanggang alas-sais.
func listen() -> bool:
	scene_name = "listen"
	set_clock(2, 58)
	flags.erase("caught")
	for z in ["f2", "f2pasko", "d205"]:
		hotel.lights(z, 0.0)
	hotel.lights("f2emer", 1.0)
	hotel.lights("f2clock", 0.55)
	hotel.probes(0.05)
	Settings.ambient = 0.2
	Sfx.loop("amb_dread", -14.0, 3.0)
	lift_no = "Hindi tumutugon ang elevator."
	hotel.item("door_D205").enabled = true
	hotel.item("punch").enabled = true
	auditor.patrol(Vector3(F2 - 3.0, 0, LANE), F2 - 1.6, F2 - 12.3, LANE, 4.0)
	_hunt = true
	hud.fear(0.0)
	hud.fade(0.0, 1.2)
	player.can_move = true
	player.can_walk = true
	hud.todo("Ikutin ang punch clock hanggang 6:00. C: tahimik na lakad. Tumayo lang kapag malapit siya.")
	if not flags.has("told"):
		flag("told")
		await say("Tumigil ang orasan sa 2:58. Hindi siya makakauwi hangga’t hindi alas-sais.")
		if not flags.has("caught"):
			hud.say("Hindi siya nakakakita. Pero naririnig niya ang bawat hakbang.", 3.6)
	while not flags.has("wound") and not flags.has("caught"):
		await get_tree().process_frame
	_hunt = false
	if flags.has("caught") and not flags.has("wound"):
		await _heard_you()
		return false
	return true

func _heard_you() -> void:
	player.can_move = false
	var f := -player.cam.global_basis.z
	f.y = 0.0
	if player.global_position.x + f.x * 0.7 < 46.4:
		f = Vector3.RIGHT
	auditor.stand(player.global_position + f.normalized() * 0.66, player.global_position)
	auditor.pose("lean", 0.55)
	auditor.pose("tilt", 0.25)
	player.face(auditor.global_position + Vector3.UP * 1.6)
	player.torch.visible = true
	player.torch_aim = auditor.global_position + Vector3.UP * 1.55
	Sfx.play("stinger", 1.0, 0.85)
	player.shake(0.045)
	hud.fear(1.0)
	await wait(1.0)
	hud.blackout(true)
	auditor.hide_away()
	auditor.pose("lean", 0.0)
	auditor.pose("tilt", 0.0)
	await wait(1.2)
	hud.say("“Naririnig kita.”", 2.0)
	await wait(2.8)
	player.global_position = Vector3(F2 - 10.4, 0.02, 1.7)
	player.face(Vector3(F2 - 10.5, 1.3, 4.7))
	player.torch.visible = false
	player.torch_aim = Vector3.ZERO

func let_him_go() -> void:
	scene_name = "let_him_go"
	set_hands(360.0)
	hud.todo("")
	player.can_move = false
	auditor.mode = Auditor.Mode.NAKATAYO
	Sfx.stop_loop("amb_dread", 1.5)
	Sfx.at(hotel.part("PunchClock"), "elev_ding", 2.0, 0.6)
	await wait(0.5)
	var stop := Vector3(player.global_position.x + 1.35, 0, LANE)
	if auditor.global_position.x < stop.x + 1.5:
		auditor.global_position = Vector3(stop.x + 3.4, 0, LANE)
		auditor.still()
	player.face_smooth(Vector3(stop.x, 1.55, stop.z), 1.0)
	hotel.lights("f2clock", 1.0, 1.0)
	await stroll(auditor, stop, 1.1)
	auditor.turn_to(player.global_position)
	await wait(1.0)
	await say("“Alas-sais na ba?”", 0.8)
	await say("“Opo. Tapos na po ang shift ninyo.”", 0.8)
	await say("“Labing-isang beses siyang tumawag.”", 0.6)
	await say("“Hindi ko siya pinuntahan.”", 1.0)
	Sfx.at(hotel.part("PunchClock"), "punch", 4.0)
	hotel.part("RamonCard").position.y += 0.05
	hotel.lights("f2emer", 0.0, 1.0)
	hotel.probes(1.0)
	Settings.ambient = 1.0
	hotel.lights("f2pasko", 1.0, 2.0)
	hotel.lights("f2", 0.8, 3.0)
	Sfx.loop("amb_hotel", -16.0, 2.0)
	await wait(1.2)
	player.can_move = true
	hud.say("“Salamat, hijo.”", 2.0)
	_hold_open = true
	_open_when_near()
	await stroll(auditor, Vector3(F2 + 4.6, 0, LANE), 1.55)
	await stroll(auditor, Vector3(F2 + 7.0, 0, LANE), 1.3)
	auditor.turn_to(Vector3(F2, 0, LANE))
	await wait(0.8)
	lift(2).slide(false)
	await wait(1.4)
	auditor.hide_away()
	_hold_open = false
	Sfx.at(lift(2), "elev_hum", -8.0)
	lift(2).show_floor("1")
	_lift_at = 1
	set_clock(5, 31)
	await wait(1.5)
	hud.pms.sensor = {1: 2, 2: 3}
	hud.pms.page = "audit"
	hud.pms.refresh()
	hotel.part("IyongCard").visible = true
	hotel.item("my_card").enabled = true
	flag("my_card")
	flags.erase("at_1")
	lift_ok = true
	hud.todo("Bumalik sa front desk para isara ang audit")
	await say("Nakauwi na siya. Tatlo na lang ang bilang dito.")
	await until("at_1")

func _open_when_near() -> void:
	while auditor.global_position.x < F2 + 2.6:
		await get_tree().process_frame
	Sfx.at(lift(2), "elev_ding", 0.0)
	lift(2).slide(true)

## Sa loob ng elevator, pababa. Sa salamin lang siya makikita.
func _in_the_mirror() -> void:
	Sfx.stop_loop("elev_hum", 0.2)
	player.shake(0.02)
	hotel.flicker("elev", 0.7, 0.45)
	Sfx.play("light_buzz", -6.0)
	player.can_walk = false
	var m := mirror(1).global_position
	babae.stand(Vector3(m.x - 1.55, 0, m.z + (0.5 if player.global_position.z < m.z else -0.5)), m, true)
	player.face_smooth(Vector3(m.x, 1.5, m.z), 1.1)
	await wait(1.7)
	Sfx.play("whisper", -4.0)
	hud.say("“Siya ang hindi dumating.”", 2.2)
	await wait(3.2)
	hud.say("“Ikaw, dumating ka.”", 2.2)
	await wait(3.0)
	Sfx.play("stinger", -14.0, 0.6)
	hotel.lights("elev", 0.0)
	await wait(0.7)
	babae.hide_away()
	hotel.flicker("elev", 0.4, 1.0)
	Sfx.loop("elev_hum", -13.0, 0.3)
	player.can_walk = true

func audit() -> void:
	scene_name = "audit"
	set_clock(5, 48)
	lift_ok = false
	lift_no = "Tapos na ako sa taas."
	hud.todo("Isara ang araw sa ATIÉRA system")
	await until("audit")
	hud.can_close = false
	hud.pms.audit_done = true
	hud.pms.message = "Tugma na ang audit. Naisara na ang araw."
	hud.pms.refresh()
	Sfx.play("card_ok", -4.0)
	hud.todo("")
	await wait(2.0)
	hud.pms.on_duty = 0
	hud.pms.refresh()
	Sfx.play("card_bad", -2.0)
	await wait(1.4)
	await say("Walang staff na naka-duty. Kasama ako sa bilang ng guest.")
	hud.can_close = true
	Sfx.stop_loop("amb_hotel", 0.6)
	Sfx.stop_loop("amb_rain", 0.6)
	hotel.flicker("lobby", 0.8, 0.12)
	hotel.probes(0.3)
	Settings.ambient = 0.45
	Sfx.play("power_down", -8.0)
	hud.close_overlay()
	flags.erase("phone")
	await wait(1.6)
	ring(true)
	hud.todo("Sagutin ang telepono")
	await until("phone")
	player.can_move = false
	hud.todo("")
	Sfx.play("phone_pickup", -4.0)
	player.face_smooth(hotel.part("Telepono").global_position, 0.6)
	await wait(1.0)
	Sfx.play("phone_line", -5.0)
	hud.say("“Front desk po, good morning.”", 2.0)
	await wait(3.2)
	hud.say("“Si Sir Charles po ito, ’di ba? Sa D106?”", 2.6)
	await wait(3.8)
	hotel.lights("pasko", 0.0)
	hotel.lights("lobby", 0.0)
	Sfx.play("click", 2.0, 0.6)
	hud.say("“Itutuloy n’yo po ba ang check-out bukas?”", 3.0)
	await wait(3.8)
	hud.blackout(true)
	hud.playing(false)
	Sfx.stop_all_loops(0.2)
	Sfx.play("door_slam", 0.0)
	await wait(1.6)
	hud.end_card("ATIÉRA: NIGHT SHIFT", "Wakas ng ikalawang gabi")
	await wait(7.0)
