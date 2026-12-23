extends Node
## Robot na naglalaro ng buong gabi gamit ang totoong galaw, tingin, E, at mouse click.
##   godot --headless --fixed-fps 60 --path . res://tests/playthrough.tscn
## May litrato:  idagdag ang  -- --shots=/path/ng/folder  (kailangan ng display)

var main: Node
var p: Player
var n: Night
var hud: HUD
var shots := ""
var fails := 0
var t := 0.0
var last_sub := ""
var only: PackedStringArray = []
var seen_text := {}
var night_no := 1
var ending := 2
## Sa telepono, ang pangalan ng button na katapat ng pinipindot sa PC.
const PHONE_BUTTONS := {
	Vector2(640, 584): "Clock in", Vector2(740, 576): "CardD106", Vector2(1088, 603): "Check out",
	Vector2(416, 703): "Clock out", Vector2(414, 203): "Floor 2", Vector2(420, 556): "Isumite ang audit",
	Vector2(420, 498): "Isumite ang audit", Vector2(450, 482): "Tanggalin sa system",
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.trim_prefix("--shots=")
		if a.begins_with("--lang="):
			Settings.language = a.trim_prefix("--lang=")
			TranslationServer.set_locale(Settings.language)
		if a.begins_with("--night="):
			night_no = int(a.trim_prefix("--night="))
		if a.begins_with("--ending="):
			ending = int(a.trim_prefix("--ending="))
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
		if a.begins_with("--quality="):
			Settings.quality = int(a.trim_prefix("--quality="))
	# sariling save ng test, para hindi magalaw ang totoong progress
	Progress.path = "user://test_progress.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Progress.path))
	if night_no > 1:
		Progress.finish(night_no - 1)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	p = main.player
	n = main.night
	hud = main.hud
	if shots != "":
		RenderingServer.render_loop_enabled = false
	if night_no == 3:
		play3()
	elif night_no == 2:
		play2()
	else:
		play()

## Kinokolekta ang lahat ng tekstong lumabas sa screen para malaman kung may kulang na salin.
func _collect(root_: Node) -> void:
	for c in root_.get_children():
		if c is Label or c is Button:
			if c.is_visible_in_tree() and c.text != "" and c.auto_translate_mode != AUTO_TRANSLATE_MODE_DISABLED:
				seen_text[c.text] = c.tr(c.text)
		elif c is Label3D:
			seen_text[c.text] = c.tr(c.text)
		_collect(c)

func _check_translation() -> void:
	# salitang Filipino lang ang mayroon; kapag lumabas ito sa English, may nakaligtaan
	var re := RegEx.create_from_string("(?i)\\b(ang|mga|ng|sa|na|ko|ka|po|ay|hindi|walang|bukas|aalis|naka-\\w+|tingnan|buksan|gamitin|isara|kunin|lumabas|ibaba|wika|gagawin)\\b")
	for s: String in seen_text:
		if Settings.language == "en" and re.search(seen_text[s]):
			fail("walang English: " + seen_text[s].left(70).replace("\n", " / "))
		if Settings.language == "fil" and seen_text[s] != s:
			fail("napalitan ang Filipino: " + s.left(60))
	log_("%d teksto ang na-check sa wikang '%s'" % [seen_text.size(), Settings.language])

func _process(dt: float) -> void:
	t += dt
	if Engine.get_process_frames() % 12 == 0:
		_collect(main)
	var s := hud.subtitle()
	if s != last_sub:
		last_sub = s
		if s != "":
			print("   %5.0fs  %s" % [t, tr(s)])

func log_(s: String) -> void:
	print("[%5.0fs] %s" % [t, s])

func fail(s: String) -> void:
	fails += 1
	print("[%5.0fs] BAGSAK: %s  (nasa %s, eksena %s)" % [t, s, p.global_position.snapped(Vector3.ONE * 0.1), n.scene_name])

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func until(cond: Callable, what: String, limit := 60.0) -> bool:
	var t0 := t
	while not cond.call():
		await get_tree().process_frame
		if t - t0 > limit:
			fail("hindi nangyari: " + what)
			return false
	return true

func shot(name_: String, frames := 11) -> void:
	if shots == "" or (not only.is_empty() and not only.has(name_.left(2))):
		return
	get_tree().paused = true
	RenderingServer.render_loop_enabled = true
	for i in frames:
		if n.cctv.active:
			for v in n.cctv.views:
				v.render_target_update_mode = SubViewport.UPDATE_ONCE
			for o in n.cctv.osds:
				o.queue_redraw()
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots + "/" + name_ + ".png")
	RenderingServer.render_loop_enabled = false
	get_tree().paused = false
	print("   litrato: ", name_)

# ---------------------------------------------------------------- mga daliri (telepono)
func finger(i: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = get_viewport().get_screen_transform() * at
	e.pressed = down
	Input.parse_input_event(e)

func slide(i: int, from: Vector2, to: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = get_viewport().get_screen_transform() * to
	e.relative = get_viewport().get_screen_transform().basis_xform(to - from)
	Input.parse_input_event(e)

func tap(at: Vector2) -> void:
	finger(0, at, true)
	await wait(0.06)
	finger(0, at, false)
	await wait(0.06)

## Pindutin ang button na may ganitong nakasulat (Filipino) o pangalan.
func press(b: Button) -> void:
	if b == null or not b.is_visible_in_tree():
		fail("walang mapindot na button")
		return
	await tap(b.get_global_transform_with_canvas() * (b.size * 0.5))

func button(where: Node, what: String) -> Button:
	for b: Button in where.find_children("*", "Button", true, false):
		if (b.text == what or b.name == what) and b.is_visible_in_tree():
			return b
	fail("walang button na '%s'" % what)
	return null

func thumb(id: String, down: bool) -> void:
	finger(3, hud.touch.buttons[id][1], down)

## Subok sa mismong kontrol: tingin, dalawang daliri, pause, at mga setting.
func check_touch() -> void:
	var tc := hud.touch
	if not tc.visible:
		fail("hindi lumabas ang kontrol sa telepono")
	var yaw := p._yaw
	var mid := Vector2(tc.size.x * 0.62, tc.size.y * 0.4)
	finger(1, mid, true)
	await wait(0.05)
	for i in 10:
		slide(1, mid + Vector2(i * 20, 0), mid + Vector2(i * 20 + 20, 0))
		await wait(0.03)
	if absf(p._yaw - yaw) < 0.2:
		fail("hindi lumingon sa hila ng daliri")
	# naglalakad ang kaliwa habang nakapindot pa ang kanan
	var from := p.global_position
	finger(0, Vector2(200, tc.size.y - 200), true)
	await wait(0.05)
	slide(0, Vector2(200, tc.size.y - 200), Vector2(200, tc.size.y - 290))
	await wait(0.5)
	if p.global_position.distance_to(from) < 0.5 or p.noise != 0.6:
		fail("hindi naglakad ang joystick (%.2f m, ingay %.1f)" % [p.global_position.distance_to(from), p.noise])
	slide(0, Vector2(200, tc.size.y - 290), Vector2(200, tc.size.y - 235))
	await wait(0.4)
	if p.noise != 0.2:
		fail("dapat tahimik ang mahinang tulak, ingay %.1f" % p.noise)
	finger(0, Vector2.ZERO, false)
	finger(1, Vector2.ZERO, false)
	await wait(0.4)
	if p.noise != 0.0 or tc.stick != Vector2.ZERO:
		fail("gumagalaw pa rin kahit bumitaw na")
	await tap(tc.buttons["pause"][1])
	if not get_tree().paused:
		fail("hindi nag-pause")
	await press(button(hud._pause, "Settings"))
	var q := Settings.quality
	await press(button(hud._settings_box, ["Mababa (mabilis)", "Katamtaman", "Mataas (maganda)"][q]))
	if Settings.quality == q:
		fail("hindi nagpalit ang graphics")
	Settings.quality = q
	Settings.apply()
	await press(button(hud._settings_box, "Isara"))
	await press(button(hud._pause, "Ituloy"))
	if get_tree().paused:
		fail("naka-pause pa rin")
	p.global_position = from
	log_("gumagana ang kontrol sa telepono")

func walk(pts: Array, run := false) -> void:
	if hud.touch and not run and hud.touch.can_walk():
		await _walk_touch(pts)
		return
	for q: Vector2 in pts:
		var goal := Vector3(q.x, 0, q.y)
		var t0 := t
		while true:
			var d := goal - p.global_position
			d.y = 0
			if d.length() < 0.16:
				break
			if t - t0 > 25.0:
				fail("naipit papunta sa %s" % q)
				break
			p.auto_dir = d.normalized()
			p.auto_run = run
			p.face(p.global_position + d.normalized() * 3.0 + Vector3.UP * 1.5)
			await get_tree().physics_frame
			if n.flags.has("caught"):
				p.auto_dir = Vector3.ZERO
				return
	p.auto_dir = Vector3.ZERO
	await wait(0.3)

## Lakad gamit ang joystick: nakaharap sa pupuntahan, itinutulak pataas ang hinlalaki.
func _walk_touch(pts: Array) -> void:
	var base := Vector2(200, hud.touch.size.y - 200)
	finger(2, base, true)
	await get_tree().process_frame
	slide(2, base, base + Vector2(0, -92))
	for q: Vector2 in pts:
		var goal := Vector3(q.x, 0, q.y)
		var t0 := t
		while true:
			var d := goal - p.global_position
			d.y = 0
			if d.length() < 0.16:
				break
			if t - t0 > 25.0:
				fail("naipit papunta sa %s" % q)
				break
			p.face(p.global_position + d.normalized() * 3.0 + Vector3.UP * 1.5)
			await get_tree().physics_frame
			if n.flags.has("caught"):
				finger(2, base, false)
				return
	finger(2, base, false)
	await wait(0.3)

func use(id: String) -> void:
	var it: Interactable = n.hotel.item(id)
	p.face(it.global_position)
	await wait(0.2)
	if p.target != it:
		fail("hindi maabot ang '%s' (tinatamaan: %s, enabled %s)" % [id, p.target.id if p.target else "wala", it.enabled])
		return
	if hud.touch:
		thumb("use", true)
		await wait(it.hold_time + 0.15)
		thumb("use", false)
	else:
		p.auto_use = true
		await wait(it.hold_time + 0.15)
		p.auto_use = false
	await wait(0.1)

func click(pos_in_pms: Vector2) -> void:
	var c: SubViewportContainer = hud.pms_view.get_parent()
	if hud.touch:
		# iba ang ayos ng system sa telepono: hanapin ang button na katapat ng posisyon sa PC
		var want: String = PHONE_BUTTONS[pos_in_pms]
		var b := button(hud.pms, want)
		if b:
			var k := Vector2(hud.pms_view.size) / hud.pms_view.get_visible_rect().size
			await tap(c.get_global_transform_with_canvas() * (b.get_global_rect().get_center() * k))
		return
	var at := c.get_global_transform_with_canvas() * pos_in_pms
	at = get_viewport().get_screen_transform() * at
	for down in [true, false]:
		var m := InputEventMouseMotion.new()
		m.position = at
		m.global_position = at
		Input.parse_input_event(m)
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)
		await wait(0.06)

func key(k: Key) -> void:
	if hud.touch:
		if k >= KEY_1 and k <= KEY_9 and hud.overlay == "cctv":
			await press(button(hud._cams, "Cam%d" % (k - KEY_1 + 1)))
			return
		if k == KEY_ESCAPE and hud.overlay != "":
			await press(hud._close)
			return
		if k == KEY_E and hud._note.visible:
			await press(button(hud._note, "Ibaba"))
			return
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		await wait(0.05)

func play() -> void:
	await wait(2.6)
	check_menu("Simulan ang shift")
	await shot("00_title", 16)
	hud.start_pressed.emit(1)
	await until(func() -> bool: return n.scene_name == "clock_in", "simula")
	await wait(3.6)
	log_("nagsimula ang shift")
	await shot("01_lobby")
	if hud.touch:
		await check_touch()
	# pinto ng D106 nang walang card, at isang naka-lock
	await walk([Vector2(1.9, 5.0), Vector2(1.9, 1.0), Vector2(-2.2, 1.05)])
	await use("terminal")
	await until(func() -> bool: return hud.overlay == "pms", "bukas ang system")
	await shot("02_clockin", 6)
	await click(Vector2(640, 584))
	if not await until(func() -> bool: return n.flags.has("clocked_in"), "clock in", 5):
		await done()
		return
	await wait(0.3)
	await click(Vector2(740, 576))
	if not await until(func() -> bool: return n.flags.has("open_D106"), "buksan ang D106 card", 5):
		await done()
		return
	await wait(0.3)
	await shot("03_rooms", 6)
	await key(KEY_ESCAPE)
	await until(func() -> bool: return hud.overlay == "", "isara ang system", 5)
	await wait(1.9)
	await walk([Vector2(-2.9, 1.1)])
	await use("note")
	await shot("04_note", 8)
	await key(KEY_E)
	await until(func() -> bool: return n.hotel.item("phone").enabled, "tumunog ang telepono", 20)
	await wait(1.6)
	await walk([Vector2(-1.35, 1.1)])
	p.face(n.hotel.part("Telepono").global_position)
	await wait(0.2)
	await shot("05_phone")
	await use("phone")
	await until(func() -> bool: return n.hotel.item("keycard").enabled, "key card", 30)
	await wait(0.5)
	await walk([Vector2(-0.4, 1.1)])
	await use("keycard")
	await walk([Vector2(1.9, 1.0), Vector2(4.1, 1.0), Vector2(4.1, -3.4), Vector2(4.4, -4.5)])
	await use("door_D102")
	await walk([Vector2(4.1, -6.5)])
	p.face(Vector3(4.1, 1.35, -16))
	await wait(0.4)
	await shot("06_hallway")
	await walk([Vector2(4.1, -12), Vector2(4.2, -17.5)])
	await use("door_D106")
	await wait(1.7)
	await shot("07_door106")
	await wait(1.0)
	await walk([Vector2(5.6, -17.5), Vector2(6.9, -17.3)])
	p.face(Vector3(9.3, 0.9, -18.6))
	await wait(0.5)
	await shot("08_d106")
	await walk([Vector2(7.6, -17.45), Vector2(8.25, -17.5)])
	await use("regcard")
	await shot("09_regcard", 8)
	await key(KEY_E)
	await until(func() -> bool: return n.flags.has("trapped"), "sumara ang pinto", 5)
	await until(func() -> bool: return n.scene_name == "cameras", "nakalabas sa D106", 40)
	await walk([Vector2(6.9, -17.4), Vector2(5.6, -17.5), Vector2(4.1, -17.3), Vector2(4.1, -15.5)])
	p.face(Vector3(4.1, 0.2, -11.5))
	await wait(0.4)
	await shot("10_footprints")
	await walk([Vector2(4.1, 1.0), Vector2(4.1, 3.5), Vector2(-5.0, 3.4), Vector2(-5.05, 1.0)])
	await use("door_Security")
	await wait(1.3)
	await walk([Vector2(-5.05, -0.9), Vector2(-3.55, -2.5)])
	p.face(Vector3(-3.55, 1.4, -4.1))
	await wait(0.4)
	await shot("11_security")
	await use("cctv")
	await until(func() -> bool: return hud.overlay == "cctv", "bukas ang CCTV", 5)
	await wait(0.6)
	await key(KEY_2)
	await wait(1.0)
	await shot("12_cam2_far", 10)
	await until(func() -> bool: return n.babae.global_position.z > -3.3, "palapit siya sa CAM 2", 30)
	await wait(0.9)
	await shot("13_cam2_near", 10)
	await until(func() -> bool: return n.babae.global_position.x < 0, "lumipat sa lobby", 20)
	await key(KEY_1)
	await wait(0.8)
	await shot("14_cam1", 10)
	await until(func() -> bool: return n.cctv.osds[3].alert != "", "motion alert", 20)
	await key(KEY_4)
	await wait(0.8)
	if n.cctv.osds[3].boxes().size() != 2:
		fail("CAM 4 dapat may 2 tao, nakita: %d" % n.cctv.osds[3].boxes().size())
	await shot("15_cam4", 10)
	await until(func() -> bool: return n.scene_name == "blackout", "brownout", 20)
	await wait(1.6)
	p.toggle_torch()
	await wait(0.3)
	# unang subok: tumayo lang at magpahuli
	await walk([Vector2(-5.05, -0.9), Vector2(-5.05, 3.3), Vector2(4.1, 3.3), Vector2(4.1, 0.6)])
	p.face(Vector3(4.1, 1.3, -14))
	await wait(0.6)
	await shot("16_blackout")
	await walk([Vector2(4.1, -7.5)])
	p.face(Vector3(4.1, 1.5, 6))
	await wait(1.7)
	var held := n.babae.global_position
	await shot("17_she_is_there")
	await wait(2.0)
	if n.babae.global_position.distance_to(held) > 0.02:
		fail("gumalaw siya kahit tinitingnan")
	p.face(Vector3(4.1, 1.5, -20))
	await until(func() -> bool: return n.flags.has("caught"), "nahuli kapag nakatalikod", 25)
	await wait(0.35)
	await shot("18_caught")
	log_("nahuli; susubukan ulit")
	await until(func() -> bool: return not n.flags.has("caught") and p.can_move, "checkpoint", 15)
	await wait(1.0)
	p.torch.visible = true
	await walk([Vector2(-5.05, -0.9), Vector2(-5.05, 3.3), Vector2(4.1, 3.3), Vector2(4.1, -10), Vector2(4.1, -20.4)])
	await use("breaker")
	await until(func() -> bool: return n.scene_name == "check_out", "bumalik ang kuryente", 15)
	log_("naka-on ang breaker, layo niya noon: %.1f m" % n.babae.global_position.distance_to(p.global_position))
	p.torch.visible = false
	await wait(1.4)
	await walk([Vector2(4.1, -4.0)])
	p.face(Vector3(4.3, 1.2, -21))
	await wait(0.4)
	await shot("19_exit_sign")
	if n.babae.visible == false:
		fail("dapat nakatayo siya sa ilalim ng EXIT sign")
	await walk([Vector2(4.1, 1.0), Vector2(1.9, 1.0), Vector2(-1.35, 1.1)])
	if n.flags.has("phone"):
		fail("nasagot ang telepono kahit hindi pa hinahawakan")
	await use("phone")
	await until(func() -> bool: return p.can_move, "pagkatapos ng tawag", 15)
	await wait(0.4)
	await walk([Vector2(-2.2, 1.05)])
	await use("terminal")
	await until(func() -> bool: return hud.overlay == "pms", "bukas ang system", 5)
	await click(Vector2(740, 576))
	await wait(0.4)
	await shot("20_checkout", 6)
	await click(Vector2(1088, 603))
	if not await until(func() -> bool: return n.flags.has("check_out"), "check out", 5):
		await done()
		return
	await until(func() -> bool: return hud.overlay == "", "isinara ang system", 10)
	await wait(1.0)
	await shot("21_counter")
	await until(func() -> bool: return n.scene_name == "morning" and p.can_move, "umaga", 30)
	await wait(3.0)
	await shot("22_morning")
	await use("terminal")
	await until(func() -> bool: return hud.overlay == "pms", "bukas ang system", 5)
	await click(Vector2(416, 703))
	await wait(3.2)
	await shot("23_twist", 6)
	await until(func() -> bool: return hud._card != null, "ending", 25)
	await wait(2.6)
	await shot("24_end", 6)
	done()

# ---------------------------------------------------------------- IKALAWANG GABI
func ride(to: int) -> void:
	await until(func() -> bool: return n.lift(3 - to).is_open, "bumukas ang elevator", 12)
	await wait(1.2)
	var x: float = n.lift(3 - to).global_position.x
	await walk([Vector2(x - 1.2, 5.95), Vector2(x + 0.85, 6.1)])

## Naglalakad nang tahimik at humihinto kapag malapit siya.
func sneak(pts: Array) -> void:
	p.auto_quiet = true
	for q: Vector2 in pts:
		var goal := Vector3(q.x, 0, q.y)
		var t0 := t
		while true:
			var d := goal - p.global_position
			d.y = 0
			if d.length() < 0.16 or n.flags.has("caught"):
				break
			if t - t0 > 70.0:
				fail("naipit (tahimik) papunta sa %s" % q)
				break
			var gap: float = main.auditor.global_position.distance_to(p.global_position)
			p.auto_dir = Vector3.ZERO if gap < 2.4 else d.normalized()
			p.face(p.global_position + d.normalized() * 3.0 + Vector3.UP * 1.5)
			await get_tree().physics_frame
	p.auto_dir = Vector3.ZERO
	p.auto_quiet = false

func play2() -> void:
	await wait(2.6)
	check_menu("Ituloy sa ikalawang gabi")
	check_menu("Ulitin ang unang gabi")
	await shot("28_title", 16)
	hud._settings_box.visible = true
	await shot("29_settings", 8)
	hud._settings_box.visible = false
	hud.start_pressed.emit(2)
	await until(func() -> bool: return main.night.scene_name == "arrive", "simula")
	n = main.night
	var aud: Auditor = main.auditor
	await wait(3.6)
	log_("nagsimula ang ikalawang gabi")
	await walk([Vector2(2.3, 5.0), Vector2(2.4, 1.0)])
	await use("parol_switch")
	await wait(1.2)
	p.face(Vector3(0.6, 1.9, 8))
	await wait(0.2)
	await shot("30_pasko")
	await walk([Vector2(1.9, 1.0), Vector2(-2.2, 1.05)])
	await use("terminal")
	await until(func() -> bool: return hud.overlay == "pms", "bukas ang system")
	await click(Vector2(640, 584))
	if not await until(func() -> bool: return n.flags.has("clocked_in"), "clock in", 5):
		await done()
		return
	await wait(0.4)
	await shot("31_guest_d106", 6)
	await key(KEY_ESCAPE)
	await until(func() -> bool: return hud.overlay == "", "isara ang system", 5)
	await walk([Vector2(-2.9, 1.1)])
	await use("note")
	await shot("32_note2", 8)
	await key(KEY_E)
	await until(func() -> bool: return n.scene_name == "headcount", "headcount", 5)
	await walk([Vector2(-2.2, 1.05)])
	await use("terminal")
	await until(func() -> bool: return hud.overlay == "pms", "bukas ang system")
	await click(Vector2(414, 203))
	if not await until(func() -> bool: return n.flags.has("floor_2"), "Floor 2 tab", 5):
		await done()
		return
	await wait(0.4)
	await shot("33_floor2", 6)
	await until(func() -> bool: return hud.subtitle() != "", "sabi tungkol sa bilang", 5)
	await key(KEY_ESCAPE)
	await until(func() -> bool: return n.flags.has("cctv_ready"), "CCTV", 12)
	await walk([Vector2(-5.05, 1.05)])
	await use("door_Security")
	await wait(1.3)
	await walk([Vector2(-5.05, -0.9), Vector2(-3.55, -2.5)])
	await use("cctv")
	await until(func() -> bool: return hud.overlay == "cctv", "bukas ang CCTV", 5)
	await key(KEY_5)
	await wait(1.4)
	if n.cctv.osds[4].boxes().size() != 1:
		fail("CAM 5 dapat may 1 tao, nakita: %d" % n.cctv.osds[4].boxes().size())
	await shot("34_cam5", 10)
	await until(func() -> bool: return not aud.visible, "nawala siya sa CAM 5", 20)
	await wait(1.8)
	await key(KEY_6)
	await until(func() -> bool: return n.wala.visible and n.wala.global_position.x < 62.5, "may binibilang ang CAM 6", 20)
	if n.cctv.osds[5].boxes().size() != 1:
		fail("CAM 6 dapat may 1 kahon, nakita: %d" % n.cctv.osds[5].boxes().size())
	await shot("35_cam6", 10)
	await until(func() -> bool: return n.lift_ok, "puwede nang umakyat", 25)
	await key(KEY_ESCAPE)
	await wait(0.5)
	await walk([Vector2(-5.05, -0.9), Vector2(-5.05, 3.4), Vector2(1.9, 3.4), Vector2(4.9, 4.7)])
	await use("elev_call1")
	await ride(2)
	p.face(Vector3(7.95, 1.5, 5.95))
	await wait(0.3)
	await shot("36_mirror", 10)
	await use("elev_go1")
	if not await until(func() -> bool: return n.flags.has("at_2"), "nakarating sa 2nd floor", 20):
		await done()
		return
	await until(func() -> bool: return n.scene_name == "rounds", "rounds", 5)
	p.face(Vector3(56, 1.3, 5.95))
	await wait(0.3)
	await shot("37_floor2")
	await walk([Vector2(65.0, 5.95), Vector2(63.8, 5.75)])
	await use("towels")
	await walk([Vector2(58.0, 5.8), Vector2(56.0, 5.75)])
	await use("door_D203")
	await until(func() -> bool: return n.flags.has("done_D203"), "D203", 40)
	await walk([Vector2(58.8, 6.1)])
	await use("door_D202")
	await until(func() -> bool: return n.flags.has("done_D202"), "D202", 30)
	await walk([Vector2(56.0, 5.95), Vector2(53.0, 6.1)])
	await use("door_D204")
	await until(func() -> bool: return n.scene_name == "the_clock", "the_clock", 40)
	await wait(0.3)
	p.face(Vector3(47, 1.3, 5.7))
	await wait(0.5)
	await shot("38_far_end")
	await until(func() -> bool: return not aud.visible, "nawala siya", 15)
	await until(func() -> bool: return n.hotel.item("timecard").enabled, "time card", 10)
	await walk([Vector2(50, 5.95), Vector2(47.4, 6.2)])
	p.face(Vector3(46.0, 1.45, 5.8))
	await wait(0.2)
	await shot("39_punch_clock")
	await use("timecard")
	await shot("40_timecard", 8)
	await key(KEY_E)
	await until(func() -> bool: return n.flags.has("music"), "music box", 15)
	await wait(1.6)
	await walk([Vector2(49.5, 5.75)])
	await use("door_D205")
	await wait(2.3)
	await walk([Vector2(49.5, 4.2), Vector2(49.6, 1.45)])
	p.face(Vector3(49.6, 0.9, 0.3))
	await wait(0.2)
	await shot("41_d205")
	await use("nightlog")
	await shot("42_log", 8)
	await key(KEY_E)
	await wait(3.6)
	p.face(Vector3(49.5, 1.45, 5.3))
	await until(func() -> bool: return aud.global_position.x < 49.7 and aud.visible, "nasa pintuan siya", 12)
	await wait(1.8)
	await shot("43_doorway")
	if not await until(func() -> bool: return n.scene_name == "listen", "listen", 25):
		await done()
		return
	await wait(1.4)
	# unang subok: tumakbo para marinig niya
	p.toggle_torch()
	await walk([Vector2(49.5, 4.2), Vector2(49.5, 5.7)])
	p.face(Vector3(58, 1.4, 5.95))
	await wait(3.0)
	await shot("44_he_walks")
	await walk([Vector2(47.5, 5.6)], true)
	var t1 := t
	while not n.flags.has("caught") and t - t1 < 30.0:
		p.auto_dir = Vector3(1 if int(t * 1.5) % 2 else -1, 0, 0)
		p.auto_run = true
		await get_tree().physics_frame
	p.auto_dir = Vector3.ZERO
	p.auto_run = false
	if not n.flags.has("caught"):
		fail("hindi niya narinig ang pagtakbo")
	await wait(0.4)
	await shot("45_heard")
	await until(func() -> bool: return not n.flags.has("caught") and p.can_move, "checkpoint", 15)
	log_("nahuli; susubukan ulit nang tahimik")
	p.torch.visible = true
	await wait(0.6)
	# tumayo lang sa gilid habang dumadaan siya
	await sneak([Vector2(49.5, 4.2), Vector2(49.5, 5.3)])
	var near := 99.0
	t1 = t
	while t - t1 < 26.0:
		near = minf(near, aud.global_position.distance_to(p.global_position))
		await get_tree().physics_frame
	log_("pinakamalapit niyang daan habang nakatayo: %.2f m" % near)
	if n.flags.has("caught"):
		fail("nahuli kahit nakatayo lang nang tahimik")
	await sneak([Vector2(47.62, 5.5)])
	t1 = t
	var tries := 0
	while not n.flags.has("wound") and t - t1 < 260.0 and not n.flags.has("caught"):
		var gap: float = aud.global_position.distance_to(p.global_position)
		var safe: bool = gap > 7.8
		if safe:
			p.face(n.hotel.item("punch").global_position)
			await wait(0.2)
			p.auto_use = true
			tries += 1
			while not n.flags.has("wound") and aud.mode != Auditor.Mode.PUMUPUNTA and not (aud.global_position.distance_to(p.global_position) < 7.6 and aud._dir < 0.0):
				await get_tree().physics_frame
			p.auto_use = false
			if n.flags.has("wound"):
				break
			await sneak([Vector2(47.0, 6.76)])
			await wait(1.0)
			if tries == 1:
				await shot("46_waiting")
		else:
			await get_tree().physics_frame
			if p.global_position.z > 6.2 and gap > 5.0:
				await sneak([Vector2(47.62, 5.5)])
	log_("naikot ang orasan sa %d subok, %.0f segundo" % [tries, t - t1])
	if not await until(func() -> bool: return n.scene_name == "let_him_go", "naikot ang orasan", 5):
		await done()
		return
	await until(func() -> bool: return hud.subtitle().contains("Alas-sais"), "nag-usap sila", 20)
	await shot("47_face_to_face")
	await until(func() -> bool: return n.flags.has("my_card"), "nakauwi na siya", 70)
	p.torch.visible = false
	await wait(4.0)
	await walk([Vector2(52, 5.95), Vector2(63.8, 5.6), Vector2(65.0, 5.2)])
	await use("elev_call2")
	await ride(1)
	await use("elev_go2")
	await wait(0.4)
	if n._riding:
		fail("umandar ang elevator kahit hindi pa nababasa ang time card")
	await use("my_card")
	await shot("48_my_card", 8)
	await key(KEY_E)
	await wait(0.4)
	await use("elev_go2")
	await until(func() -> bool: return main.babae.visible, "sa salamin", 15)
	await wait(2.2)
	if (main.babae.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).layers != 1 << 10:
		fail("dapat sa salamin lang siya makikita")
	await shot("49_in_the_mirror", 10)
	if not await until(func() -> bool: return n.scene_name == "audit", "pababa", 20):
		await done()
		return
	await wait(1.2)
	await walk([Vector2(4.9, 4.4), Vector2(1.9, 3.4), Vector2(1.9, 1.0), Vector2(-2.2, 1.05)])
	await use("terminal")
	await until(func() -> bool: return hud.overlay == "pms", "bukas ang system", 5)
	await shot("50_audit", 6)
	await click(Vector2(420, 556))
	if not await until(func() -> bool: return n.flags.has("audit"), "isumite ang audit", 5):
		await done()
		return
	await wait(2.6)
	await shot("51_audit_done", 6)
	await until(func() -> bool: return n.hotel.item("phone").enabled, "tumunog ang telepono", 20)
	await wait(0.5)
	await walk([Vector2(-1.35, 1.1)])
	await use("phone")
	await until(func() -> bool: return hud._card != null, "ending", 25)
	await wait(2.6)
	await shot("52_end", 6)
	done()

# ---------------------------------------------------------------- HULING GABI
## Naglalakad nang hindi tinitingnan ang kahalili (at ang nasa likod, kung may inihahatid).
func slip(pts: Array, run := false) -> void:
	var k: Kahalili = main.doble
	for q: Vector2 in pts:
		var goal := Vector3(q.x, 0, q.y)
		var t0 := t
		while true:
			var d := goal - p.global_position
			d.y = 0
			if d.length() < 0.18 or n.flags.has("caught"):
				break
			if t - t0 > 30.0:
				fail("naipit (hindi nakatingin) papunta sa %s" % q)
				break
			var look := d.normalized()
			if k.visible:
				var to := k.global_position - p.global_position
				to.y = 0
				var a := look.signed_angle_to(to.normalized(), Vector3.UP)
				if absf(a) < 1.0:
					look = to.normalized().rotated(Vector3.UP, -1.05 * (signf(a) if a != 0.0 else 1.0))
			p.face(p.global_position + look * 3.0 + Vector3.UP * 1.5)
			p.auto_dir = d.normalized()
			p.auto_run = run
			await get_tree().physics_frame
	p.auto_dir = Vector3.ZERO
	p.auto_run = false
	await get_tree().physics_frame

func answer(id: String, next_scene: String, limit := 60.0) -> bool:
	await use(id)
	return await until(func() -> bool: return n.scene_name == next_scene, next_scene, limit)

func play3() -> void:
	await wait(2.6)
	check_menu("Ituloy sa huling gabi")
	hud.start_pressed.emit(3)
	if not await until(func() -> bool: return main.night.scene_name == "wake", "simula"):
		await done()
		return
	n = main.night
	var k: Kahalili = main.doble
	await until(func() -> bool: return p.can_move, "gising na", 10)
	await wait(2.0)
	await shot("60_wake")
	await walk([Vector2(7.2, -17.3), Vector2(6.3, -17.45)])
	await use("door_D106")
	await until(func() -> bool: return n.hotel.item("phone_106").enabled, "telepono sa D106", 10)
	for i in 3:
		await walk([Vector2(7.6, -16.4)])
		await use("phone_106")
		if i < 2:
			await until(func() -> bool: return n.hotel.item("phone_106").enabled, "puwedeng tumawag ulit (%d)" % i, 60)
	await until(func() -> bool: return main.babae.visible, "sa tabi ng aparador", 30)
	p.face(main.babae.global_position + Vector3.UP * 1.3)
	await wait(1.0)
	await shot("61_wardrobe")
	await until(func() -> bool: return n.hotel.item("my_id").enabled, "ID", 20)
	await wait(1.4)
	await walk([Vector2(6.9, -16.3)])
	p.face(Vector3(6.05, 1.05, -15.9))
	await wait(0.2)
	await shot("62_id")
	await use("my_id")
	await walk([Vector2(6.4, -17.45)])
	await use("door_D106")
	await wait(2.2)
	await walk([Vector2(4.2, -17.5), Vector2(4.1, -11.0)])
	await until(func() -> bool: return not n.hotel.part("Pinto_D106").visible, "nawala ang pinto", 5)
	p.face(Vector3(4.9, 1.2, -17.5))
	await wait(0.3)
	await shot("63_no_door")
	await walk([Vector2(4.1, -1.0), Vector2(4.1, 1.2)])
	p.face(k.global_position + Vector3.UP * 1.4)
	await wait(0.4)
	await shot("64_front_desk")
	if not await until(func() -> bool: return n._ring_id == "phone", "tumunog ang telepono", 15):
		await done()
		return
	# titigan siya para mahuli
	var t1 := t
	while not n.flags.has("caught") and t - t1 < 25.0:
		p.face(k.global_position + Vector3.UP * 1.45)
		await get_tree().physics_frame
	if not n.flags.has("caught"):
		fail("hindi siya lumapit kahit tinitigan")
	await wait(0.4)
	await shot("65_taken")
	await until(func() -> bool: return not n.flags.has("caught") and p.can_move, "checkpoint", 15)
	log_("nahuli; susubukan nang hindi tumitingin")
	var was := k.global_position
	await slip([Vector2(4.1, 1.4), Vector2(1.9, 3.4), Vector2(-0.4, 3.2)])
	if k.global_position.distance_to(was) > 0.5:
		fail("gumalaw siya kahit hindi tinitingnan: %.2f m" % k.global_position.distance_to(was))
	await slip([Vector2(1.7, 3.0), Vector2(1.7, 1.0), Vector2(-0.7, 1.0)])
	if not await answer("phone", "hall_call"):
		await done()
		return
	await slip([Vector2(1.9, 1.0), Vector2(4.0, 0.4), Vector2(3.9, -7.3)])
	p.face(k.global_position + Vector3.UP * 1.3)
	await wait(0.1)
	await shot("66_hall")
	if not await answer("phone_hall", "upstairs"):
		await done()
		return
	await slip([Vector2(4.6, -3.0), Vector2(4.7, 0.8), Vector2(4.9, 4.7)])
	await use("elev_call1")
	await ride(2)
	await use("elev_go1")
	if not await until(func() -> bool: return n.flags.has("at_2"), "2nd floor", 20):
		await done()
		return
	await slip([Vector2(64.9, 5.95), Vector2(58.6, 5.6), Vector2(57.3, 5.8)])
	await shot("67_second_floor")
	if not await answer("phone_2f", "old_room"):
		await done()
		return
	await slip([Vector2(53.0, 5.5), Vector2(49.5, 5.6)])
	await use("door_D205")
	await wait(1.8)
	await slip([Vector2(49.5, 4.2), Vector2(50.0, 1.4)])
	if not await answer("phone_205", "going_down", 90):
		await done()
		return
	await slip([Vector2(49.5, 4.0), Vector2(49.5, 5.6), Vector2(54.0, 5.3), Vector2(58.0, 5.4), Vector2(65.0, 5.2)])
	await use("elev_call2")
	await ride(1)
	await use("elev_go2")
	await until(func() -> bool: return k.visible and not main.bantay.visible, "sa salamin", 20)
	await wait(3.4)
	await shot("68_reflection", 10)
	if not await until(func() -> bool: return n.scene_name == "choose", "choose", 30):
		await done()
		return
	await wait(1.0)
	await walk([Vector2(4.9, 4.4), Vector2(1.9, 3.4), Vector2(1.9, 1.0), Vector2(-1.6, 1.0)])
	p.face(k.global_position + Vector3.UP * 1.4)
	await wait(0.5)
	await shot("69_choice")
	if ending == 1:
		await walk([Vector2(-2.2, 1.05)])
		await use("terminal")
		await until(func() -> bool: return hud.overlay == "pms", "bukas ang system", 5)
		await shot("70_remove", 6)
		await click(Vector2(450, 482))
		if not await until(func() -> bool: return n.scene_name == "ending_one", "unang wakas", 5):
			await done()
			return
		await until(func() -> bool: return n.flags.has("may_leave") and p.can_move, "umaga", 25)
		await wait(2.5)
		await shot("71_false_morning")
		await walk([Vector2(1.9, 1.0), Vector2(1.9, 3.4), Vector2(0.3, 8.9)])
		await use("entrance")
		await until(func() -> bool: return hud.subtitle().contains("Tumutulo"), "bumalik sa D106", 40)
		await shot("72_back_again")
		await until(func() -> bool: return hud._card != null, "unang wakas", 40)
		await wait(2.6)
		await shot("73_end_one", 6)
		await done()
		return
	await use("phone")
	if not await until(func() -> bool: return n.scene_name == "go_to_her", "sinagot", 5):
		await done()
		return
	await until(func() -> bool: return n._ring_id == "" and p.can_move and k.mode == Kahalili.Mode.NAGHIHINTAY, "hallway", 25)
	p.toggle_torch()
	await slip([Vector2(1.9, 1.0), Vector2(4.0, 0.6)])
	p.face(Vector3(3.2, 1.3, -12))
	await wait(0.1)
	await shot("74_dark_hall")
	await slip([Vector2(3.6, -6.5), Vector2(3.6, -11.0), Vector2(4.1, -17.5)])
	await use("door_D106")
	await until(func() -> bool: return n.scene_name == "her_room", "D106", 8)
	await wait(1.4)
	await walk([Vector2(5.95, -17.5)])
	p.face(Vector3(8.2, 1.4, -18.7))
	await wait(0.6)
	await shot("75_her")
	await walk([Vector2(6.1, -18.1)])
	p.face(n.hotel.item("room_breaker").global_position)
	await wait(0.3)
	p.auto_use = true
	await until(func() -> bool: return n.flags.has("room_breaker"), "breaker", 8)
	p.auto_use = false
	await wait(2.8)
	await shot("76_she_waits")
	if not await until(func() -> bool: return n.scene_name == "walk_her_out", "ihatid", 40):
		await done()
		return
	await wait(0.6)
	await slip([Vector2(4.4, -17.4), Vector2(4.5, -14.0)])
	await wait(1.0)
	await shot("77_walk_out")
	await slip([Vector2(4.75, -9.0), Vector2(4.7, -5.0), Vector2(4.1, 0.8), Vector2(1.9, 3.4), Vector2(0.3, 8.8)])
	p.face(Vector3(0, 1.2, 10))
	log_("layo niya sa pinto: %.1f m" % main.babae.global_position.distance_to(p.global_position))
	t1 = t
	while not n.flags.has("go_home") and t - t1 < 25.0:
		await use("entrance")
		await wait(1.5)
	if not await until(func() -> bool: return n.scene_name == "ending_two", "umaga", 5):
		await done()
		return
	await until(func() -> bool: return hud.subtitle().contains("Uuwi na po"), "paalam", 40)
	await shot("78_goodbye")
	await until(func() -> bool: return main.babae.global_position.z > 12.0, "lumabas siya", 30)
	await shot("79_outside")
	await until(func() -> bool: return p.can_move, "tapos na", 40)
	await walk([Vector2(0.4, 6.4), Vector2(1.9, 3.4)])
	p.face(k.global_position + Vector3.UP * 1.4)
	await wait(0.4)
	await shot("80_desk_morning")
	await until(func() -> bool: return n.flags.has("desk_free"), "libre na ang desk", 20)
	await wait(1.2)
	await walk([Vector2(1.9, 1.0), Vector2(-2.2, 1.05)])
	await use("terminal")
	await until(func() -> bool: return hud.overlay == "pms", "bukas ang system", 5)
	await click(Vector2(420, 498))
	if not await until(func() -> bool: return n.flags.has("audit"), "isumite", 5):
		await done()
		return
	await wait(1.0)
	await shot("81_last_audit", 6)
	await wait(1.0)
	await key(KEY_ESCAPE)
	await until(func() -> bool: return n.flags.has("write_note"), "endorsement", 5)
	await walk([Vector2(-2.9, 1.1)])
	await use("note")
	await shot("82_last_note", 8)
	await key(KEY_E)
	await until(func() -> bool: return n.flags.has("note_left"), "naiwan ang note", 5)
	await walk([Vector2(1.9, 1.0), Vector2(1.9, 3.4), Vector2(0.1, 8.9)])
	await use("entrance")
	await until(func() -> bool: return hud._card != null, "ikalawang wakas", 20)
	await wait(2.6)
	await shot("83_end_two", 6)
	await done()

## Tama ba ang mga pagpipilian sa title ayon sa natapos nang gabi?
func check_menu(want: String) -> void:
	var texts := hud._title.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	if not texts.has(want):
		fail("wala sa title ang '%s': %s" % [want, texts])

func done() -> void:
	if hud._card != null and not await until(func() -> bool: return Progress.finished() == night_no, "na-save ang natapos na gabi", 15):
		pass
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Progress.path))
	hud._settings_box.visible = true
	hud._pause.visible = true
	await wait(0.4)
	_collect(main)
	hud._settings_box.visible = false
	_check_translation()
	log_("TAPOS. Bagsak: %d" % fails)
	get_tree().quit(1 if fails else 0)
