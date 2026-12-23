class_name HUD
extends CanvasLayer
## Lahat ng nakikita sa ibabaw ng laro: subtitle, gagawin, papel, monitor, CCTV, title at pause.

signal start_pressed(night: int)
signal note_closed
signal overlay_closed
signal cam_changed(i: int)

const GOLD := Color(0.93, 0.76, 0.44)
const PAPER := Color(0.86, 0.82, 0.72)
## Mga paalalang may pangalan ng key; ito ang ipinapalit sa telepono dahil walang keyboard.
const TOUCH_TEXT := {
	"Hawakan ang E para i-on": "Pindutin nang matagal para i-on",
	"Hawakan ang E para ikutin ang orasan": "Pindutin nang matagal para ikutin ang orasan",
	"Hawakan ang E para patayin ang kuryente": "Pindutin nang matagal para patayin ang kuryente",
	"F para sa flashlight. I-on ang main breaker sa dulo ng hallway.": "Buksan ang flashlight. I-on ang main breaker sa dulo ng hallway.",
	"Puntahan siya sa D106. F para sa flashlight.": "Puntahan siya sa D106. Buksan ang flashlight.",
	"Ikutin ang punch clock hanggang 6:00. C: tahimik na lakad. Tumayo lang kapag malapit siya.": "Ikutin ang punch clock hanggang 6:00. Maglakad nang tahimik. Tumayo lang kapag malapit siya.",
}
## Laki ng monitor ng front desk sa telepono: mas malaki, mas kaunti ang kasya.
const PMS_ZOOM := 1.36

var pms: PMS
var pms_view: SubViewport
var cctv: CCTVSystem
var overlay := ""            # "", "pms", "cctv"
var can_close := true
var cam_index := 0
var lens: ShaderMaterial
var in_title := true
var touch: TouchControls     # sa telepono lang
var world_env: WorldEnvironment

var _reg: Font = preload("res://assets/fonts/inter.woff2")
var _bold: Font = preload("res://assets/fonts/inter-semibold.woff2")
var _serif: Font = preload("res://assets/fonts/marcellus.woff2")
var _root: Control
var _dot: ColorRect
var _prompt: Label
var _hold: ColorRect
var _todo: Control
var _todo_text: Label
var _sub: Label
var _sub_t: Tween
var _note: Control
var _note_text: Label
var _pms_box: Control
var _cctv_box: Control
var _cctv_feed: TextureRect
var _fade: ColorRect
var _title: Control
var _pause: Control
var _card: Control
var _settings_box: Control
var _lang_buttons := {}
var _count_label: Label
var _lang_pick: OptionButton
var _cam_hint: Label
var _close: Button           # X ng monitor at CCTV sa telepono
var _cams: Control           # mga button ng camera sa telepono
var _fps: Label
var _sub_bg: Panel          # itim sa likod ng subtitle kapag maliwanag ang nasa likod
var _fear := 0.0
var _hints := {}             # label -> [unlapi, teksto] para sa mga may kasamang key

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	var fx_layer := CanvasLayer.new()
	fx_layer.layer = 1
	add_child(fx_layer)
	var fx := ColorRect.new()
	fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lens = ShaderMaterial.new()
	_grade()
	fx.material = lens
	lens.set_shader_parameter("fear", 0.0)
	Settings.changed.connect(_grade)
	fx_layer.add_child(fx)
	_root = _full(Control.new())
	add_child(_root)
	_dot = ColorRect.new()
	_dot.color = Color(1, 1, 1, 0.55)
	_place(_dot, 0.5, 0.5, Rect2(-2, -2, 4, 4) if not Settings.mobile else Rect2(-3, -3, 6, 6))
	_prompt = _label("", _pt(20, 28), Color(1, 1, 1, 0.95), _bold)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(_prompt, 0.5, 0.5, Rect2(-300, 34, 600, _pt(30, 40)))
	_hold = ColorRect.new()
	_hold.color = GOLD
	_place(_hold, 0.5, 0.5, Rect2(-90, _pt(70, 82), 0, _pt(4, 7)))
	_todo = Control.new()
	_place(_todo, 0, 0, Rect2(36, 30, 460, 80))
	var bar := ColorRect.new()
	bar.color = GOLD
	bar.size = Vector2(3, _pt(46, 58))
	_todo.add_child(bar)
	var cap := _label("GAGAWIN", _pt(13, 17), GOLD, _bold)
	cap.position = Vector2(14, -3)
	_todo.add_child(cap)
	_todo_text = _label("", _pt(19, 26), Color.WHITE, _reg)
	_todo_text.position = Vector2(14, _pt(16, 20))
	_todo_text.size = Vector2(_pt(440, 620), 60)
	if Settings.mobile:
		_todo_text.add_theme_constant_override("outline_size", 6)
		_todo_text.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	_todo_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_todo.add_child(_todo_text)
	_todo.modulate.a = 0.0
	_build_pms()
	_build_cctv()
	_build_note()
	_sub = _label("", _pt(23, 29), Color.WHITE, _reg)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub.add_theme_constant_override("outline_size", 7)
	_sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_place(_sub, 0.5, 1.0, Rect2(-430, -140, 860, 84))
	if Settings.mobile:
		_sub_bg = Panel.new()
		var dark := StyleBoxFlat.new()
		dark.bg_color = Color(0.04, 0.04, 0.05, 0.86)
		dark.set_corner_radius_all(10)
		_sub_bg.add_theme_stylebox_override("panel", dark)
		_sub_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(_sub_bg)
		_root.move_child(_sub_bg, _sub.get_index())
		touch = TouchControls.new()
		touch.hud = self
		_root.add_child(touch)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_full(_fade))
	_build_title()
	_build_pause()
	if Settings.mobile:
		_fps = _label("", 18, Color(1, 1, 1, 0.7), _bold)
		_fps.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_place(_fps, 0.5, 0, Rect2(-80, 8, 160, 24))
		get_viewport().size_changed.connect(_fit_phone)
		_fit_phone()

## Ang una ay para sa PC, ang ikalawa ay para sa telepono.
func _pt(pc: int, phone: int) -> int:
	return phone if Settings.mobile else pc

## Iniiwas ang mga sulat sa butas ng camera, at inaayos ang lapad ayon sa hugis ng telepono.
func _fit_phone() -> void:
	var m := TouchControls.safe_margins(get_viewport())
	var w := get_viewport().get_visible_rect().size.x
	_todo.offset_left = 36 + m[0]
	_todo.offset_top = 26 + m[1]
	# sa pagitan ng dalawang hinlalaki
	_sub.offset_left = -w * 0.5 + 300 + m[0]
	_sub.offset_right = w * 0.5 - 356 - m[2]
	_sub.offset_top = -150
	_sub.offset_bottom = -36
	if overlay == "cctv":
		# nasa ibaba ng larawan ang bilang ng tao at ang babala
		_sub.offset_left = -w * 0.5 + m[0] + 60
		_sub.offset_right = w * 0.5 - m[2] - _cam_side(w, m) - 60
		_sub.offset_top = -224
		_sub.offset_bottom = -96
	_close.offset_left = -96 - m[2]
	_close.offset_right = -14 - m[2]
	_fit_cctv(w, m)

## Naglalaro ba talaga ngayon (walang nakatakip na papel, monitor, o menu)?
func gameplay() -> bool:
	return not in_title and overlay == "" and not _note.visible and not _pause.visible and not _settings_box.visible and _card == null

func _process(_dt: float) -> void:
	if _fps == null:
		return
	_close.visible = overlay != "" and can_close
	_sub_bg.visible = overlay == "pms" and _sub.text != "" and _sub.modulate.a > 0.01
	if _sub_bg.visible:
		_sub_bg.modulate.a = _sub.modulate.a
		var tall := _sub.get_line_count() * _sub.get_line_height() + 18.0
		var wide := minf(_sub.size.x, _reg.get_string_size(tr(_sub.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 29).x) + 40.0
		_sub_bg.position = Vector2(_sub.position.x + (_sub.size.x - wide) * 0.5, _sub.position.y + _sub.size.y - tall + 8.0)
		_sub_bg.size = Vector2(wide, tall)
	_fps.visible = Settings.show_fps
	if _fps.visible and Engine.get_process_frames() % 20 == 0:
		_fps.text = "%d fps  %dp" % [Engine.get_frames_per_second(), int(get_viewport().scaling_3d_scale * get_viewport().size.y)]

## Liwanag at takot sa buong larawan. Sa telepono, ang Environment na ang gumagawa ng iba para mas magaan.
func _grade() -> void:
	var lite := Settings.mobile and Settings.quality < 2
	var sh: Shader = load("res://shaders/lens_lite.gdshader" if lite else "res://shaders/lens.gdshader")
	if lens.shader != sh:
		lens.shader = sh
	lens.set_shader_parameter("brightness", Settings.brightness)
	if Settings.mobile and world_env:
		var e := world_env.environment
		e.tonemap_exposure = 1.2 * (pow(Settings.brightness, 1.3) if lite else 1.0)
		e.adjustment_enabled = lite and _fear > 0.01
		e.adjustment_saturation = 1.0 - _fear * 0.55

# ---------------------------------------------------------------- pantulong
func _full(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	if c is Control and not c is ColorRect:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func _place(c: Control, ax: float, ay: float, r: Rect2, parent: Control = null) -> void:
	(parent if parent else _root).add_child(c)
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = r.position.x
	c.offset_top = r.position.y
	c.offset_right = r.end.x
	c.offset_bottom = r.end.y
	if not c is BaseButton and not c is Slider and not c is SubViewportContainer:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _label(s: String, fs: int, c: Color, f: Font) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _btn(s: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = s
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", _reg)
	b.add_theme_font_size_override("font_size", _pt(24, 31))
	b.add_theme_color_override("font_color", Color(0.86, 0.84, 0.8))
	# sa telepono, naiiwang "naka-hover" ang huling pinindot; huwag itong pakulayan
	b.add_theme_color_override("font_hover_color", Color(0.86, 0.84, 0.8) if Settings.mobile else GOLD)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	for k in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	b.pressed.connect(func() -> void:
		Sfx.play("click", -4.0)
		if cb.is_valid():
			cb.call())
	return b

# ---------------------------------------------------------------- mga gamit ng night.gd
func show_prompt(t: Interactable) -> void:
	if Settings.mobile:
		_prompt.text = "" if t == null else tr(TOUCH_TEXT.get(t.prompt, t.prompt))
	else:
		_prompt.text = "" if t == null else ("E   " + tr(t.prompt))
	_dot.color = Color(1, 1, 1, 0.5) if t == null else GOLD

func show_hold(f: float) -> void:
	_hold.offset_right = _hold.offset_left + 180.0 * clampf(f, 0.0, 1.0)

func todo(s: String) -> void:
	if Settings.mobile:
		s = TOUCH_TEXT.get(s, s)
	var t := create_tween()
	t.tween_property(_todo, "modulate:a", 0.0, 0.25)
	if s != "":
		t.tween_callback(func() -> void: _todo_text.text = s)
		t.tween_property(_todo, "modulate:a", 1.0, 0.5)

func say(s: String, time := 0.0) -> void:
	if time <= 0.0:
		time = 1.6 + tr(s).length() * 0.055
	if _sub_t:
		_sub_t.kill()
	_sub.text = s
	_sub.modulate.a = 0.0
	_sub_t = create_tween()
	_sub_t.tween_property(_sub, "modulate:a", 1.0, 0.2)
	_sub_t.tween_interval(time)
	_sub_t.tween_property(_sub, "modulate:a", 0.0, 0.4)

func subtitle() -> String:
	return _sub.text if _sub.modulate.a > 0.1 else ""

func fade(to: float, time: float) -> void:
	var t := create_tween()
	t.tween_property(_fade, "color:a", to, time)
	await t.finished

## Kulay ng pagdilim o pagliwanag ng buong screen.
func fade_color(c: Color) -> void:
	_fade.color = Color(c, _fade.color.a)

func blackout(on: bool) -> void:
	_fade.color.a = 1.0 if on else 0.0

func fear(v: float) -> void:
	lens.set_shader_parameter("fear", v)
	if Settings.mobile and absf(v - _fear) > 0.004:
		_fear = v
		_grade()

func playing(on: bool) -> void:
	_dot.visible = on
	_prompt.visible = on
	_hold.visible = on

# ---------------------------------------------------------------- papel
func _build_note() -> void:
	_note = _full(Control.new())
	_root.add_child(_note)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.add_child(_full(dim))
	var p := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = PAPER
	s.set_corner_radius_all(2)
	s.shadow_color = Color(0, 0, 0, 0.6)
	s.shadow_size = 24
	p.add_theme_stylebox_override("panel", s)
	if Settings.mobile:
		_build_note_phone(p)
		return
	_place(p, 0.5, 0.5, Rect2(-250, -334, 500, 624), _note)
	p.rotation_degrees = -0.8
	_note_text = _label("", 20, Color(0.13, 0.12, 0.16), _reg)
	_note_text.position = Vector2(42, 38)
	_note_text.size = Vector2(416, 554)
	_note_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note_text.add_theme_constant_override("line_spacing", 5)
	p.add_child(_note_text)
	var h := _label("E   " + tr("Ibaba"), 18, Color(1, 1, 1, 0.8), _bold)
	_hints[h] = ["E   ", "Ibaba"]
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(h, 0.5, 1.0, Rect2(-150, -58, 300, 30), _note)
	_note.visible = false

## Mas malapad na papel at mas malaking sulat; hinihila ang papel kapag mahaba ang laman.
func _build_note_phone(p: Panel) -> void:
	_place(p, 0.5, 0.5, Rect2(-440, -346, 880, 590), _note)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.position = Vector2(48, 24)
	sc.size = Vector2(800, 542)
	p.add_child(sc)
	_note_text = _label("", 27, Color(0.13, 0.12, 0.16), _reg)
	_note_text.custom_minimum_size = Vector2(776, 0)
	_note_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note_text.add_theme_constant_override("line_spacing", 5)
	_note_text.mouse_filter = Control.MOUSE_FILTER_PASS
	sc.add_child(_note_text)
	_place(_pill("Ibaba", close_note), 0.5, 1.0, Rect2(-120, -98, 240, 76), _note)
	_note.visible = false

## Malaking button na bilugan ang dulo, para sa daliri.
func _pill(s: String, cb: Callable, icon := "") -> Button:
	var b := _btn(s, cb)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_font_override("font", _bold)
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", Color.WHITE)
	for k in ["normal", "hover", "pressed"]:
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.3, 0.24, 0.13, 0.95) if k == "pressed" else Color(0.07, 0.07, 0.09, 0.9)
		st.border_color = Color(GOLD, 0.7)
		st.set_border_width_all(2)
		st.set_corner_radius_all(60)
		b.add_theme_stylebox_override(k, st)
	if icon != "":
		b.icon = load("res://assets/ui/%s.svg" % icon)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return b

func note(s: String) -> void:
	_note_text.text = s
	# paliitin ang sulat kung mahaba, para kasya sa papel
	var fs := _pt(20, 27)
	var wide := _pt(416, 776)
	var tall := _pt(554, 542)
	while fs > _pt(13, 22) and _reg.get_multiline_string_size(tr(s), HORIZONTAL_ALIGNMENT_LEFT, wide, fs).y + tr(s).count("\n") * 5.0 + 20.0 > tall:
		fs -= 1
	if Settings.mobile:
		(_note_text.get_parent() as ScrollContainer).scroll_vertical = 0
	_note_text.add_theme_font_size_override("font_size", fs)
	_sub.text = ""
	_note.visible = true
	Sfx.play("step_carpet1", -4.0, 1.9)

func close_note() -> void:
	if _note.visible:
		_note.visible = false
		note_closed.emit()

# ---------------------------------------------------------------- monitor ng front desk
func _build_pms() -> void:
	_pms_box = _full(Control.new())
	_root.add_child(_pms_box)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.01, 0.014, 1.0 if Settings.mobile else 0.93)
	_pms_box.add_child(_full(dim))
	var bezel := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.03, 0.03, 0.035)
	s.set_corner_radius_all(12)
	bezel.add_theme_stylebox_override("panel", s)
	_place(bezel, 0.5, 0.5, Rect2(-526, -346, 1052, 666), _pms_box)
	bezel.visible = not Settings.mobile
	var c := SubViewportContainer.new()
	c.stretch = false
	pms_view = SubViewport.new()
	pms_view.size = Vector2i(1280, 800)
	pms_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	pms_view.disable_3d = true
	c.add_child(pms_view)
	pms = PMS.new()
	pms.set_anchors_preset(Control.PRESET_FULL_RECT)
	pms_view.add_child(pms)
	if Settings.mobile:
		_place(c, 0, 0, Rect2(0, 0, 1280, 800), _pms_box)
		_pms_box.visible = false
		return
	_place(c, 0.5, 0.5, Rect2(-512, -333, 1280, 800), _pms_box)
	c.scale = Vector2(0.8, 0.8)
	var h := _label("Esc   " + tr("Lumayo sa monitor"), 17, Color(1, 1, 1, 0.6), _reg)
	_hints[h] = ["Esc   ", "Lumayo sa monitor"]
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(h, 0.5, 1.0, Rect2(-200, -34, 400, 26), _pms_box)
	_pms_box.visible = false

## Sa telepono, sinasakop ng system ang buong screen habang bukas; kapag isinara, balik sa hugis ng monitor sa mesa.
func _pms_phone(on: bool) -> void:
	var c: SubViewportContainer = pms_view.get_parent()
	pms.phone = on
	if on:
		var full := get_viewport().get_visible_rect().size
		var m := TouchControls.safe_margins(get_viewport())
		var sharp := clampf(float(get_viewport().size.y) / full.y, 1.0, 2.0)
		pms.pad = Vector2(m[0], m[2]) / PMS_ZOOM
		pms_view.size = Vector2i(full * sharp)
		pms_view.size_2d_override = Vector2i(full / PMS_ZOOM)
		pms_view.size_2d_override_stretch = true
		c.size = pms_view.size
		c.scale = Vector2.ONE / sharp
	else:
		pms_view.size_2d_override = Vector2i.ZERO
		pms_view.size_2d_override_stretch = false
		pms_view.size = Vector2i(1280, 800)
	pms.refresh()

func _build_cctv() -> void:
	_cctv_box = _full(Control.new())
	_root.add_child(_cctv_box)
	var dim := ColorRect.new()
	dim.color = Color.BLACK
	_cctv_box.add_child(_full(dim))
	_cctv_feed = TextureRect.new()
	_cctv_feed.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cctv_feed.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cctv_box.add_child(_full(_cctv_feed))
	if Settings.mobile:
		_cams = Control.new()
		_cctv_box.add_child(_full(_cams))
		_cctv_box.visible = false
		_close = _pill("", func() -> void: close_overlay(), "close")
		_place(_close, 1, 0, Rect2(-96, 12, 82, 82))
		_close.visible = false
		return
	var h := _label("1  2  3  4   " + tr("Palitan ang camera"), 18, Color(1, 1, 1, 0.75), _bold)
	_hints[h] = ["1  2  3  4   ", "Palitan ang camera"]
	_cam_hint = h
	h.add_theme_constant_override("outline_size", 6)
	h.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(h, 0.5, 1.0, Rect2(-250, -40, 500, 30), _cctv_box)
	_cctv_box.visible = false

## Larawan sa kaliwa, mga button ng camera sa kanan.
func _cam_side(w: float, m: Array[float]) -> float:
	return clampf(w - m[0] - m[2] - 1280.0, 210.0, 330.0)

func _fit_cctv(w: float, m: Array[float]) -> void:
	var side := _cam_side(w, m)
	_cctv_feed.offset_left = m[0]
	_cctv_feed.offset_right = -side - m[2]
	var n := _cams.get_child_count()
	var big := minf(118.0, side * 0.5 - 10.0)
	for i in n:
		var b: Button = _cams.get_child(i)
		b.position = Vector2(w - m[2] - side * 0.5 - big - 5 + (i % 2) * (big + 10), 430 - ceilf(n / 2.0) * (big + 10) * 0.5 + (i / 2) * (big + 10))
		b.size = Vector2(big, big)

func _cam_buttons() -> void:
	for c in _cams.get_children():
		_cams.remove_child(c)
		c.queue_free()
	for i in cctv.views.size():
		var b := _pill(str(i + 1), show_cam.bind(i))
		b.name = "Cam%d" % (i + 1)
		_cams.add_child(b)
	_fit_phone()

func open_overlay(which: String) -> void:
	overlay = which
	if Settings.mobile:
		# hindi kita ang hotel sa likod, kaya huwag nang iguhit
		get_viewport().disable_3d = true
		if which == "pms":
			_pms_phone(true)
	_pms_box.visible = which == "pms"
	_cctv_box.visible = which == "cctv"
	playing(false)
	if which == "pms":
		pms_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	elif Settings.mobile:
		_cam_buttons()
		show_cam(0)
	else:
		var keys := ""
		for i in cctv.views.size():
			keys += "%d  " % (i + 1)
		_hints[_cam_hint] = [keys + " ", "Palitan ang camera"]
		_refresh_language()
		show_cam(0)
	mouse(true)

func close_overlay() -> void:
	if overlay == "":
		return
	overlay = ""
	_pms_box.visible = false
	_cctv_box.visible = false
	if Settings.mobile:
		get_viewport().disable_3d = false
		_pms_phone(false)
		_fit_phone()
	pms_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	cctv.focus = -1
	playing(true)
	mouse(false)
	overlay_closed.emit()

func show_cam(i: int) -> void:
	cam_index = i
	cctv.focus = i
	_cctv_feed.texture = cctv.views[i].get_texture()
	if _cams:
		for k in _cams.get_child_count():
			for c in ["font_color", "font_hover_color", "font_pressed_color"]:
				_cams.get_child(k).add_theme_color_override(c, GOLD if k == i else Color(1, 1, 1, 0.6))
	Sfx.play("click", -2.0, 0.8)
	cam_changed.emit(i)

func mouse(free: bool) -> void:
	if Settings.mobile:
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if free else Input.MOUSE_MODE_CAPTURED

func _input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo) or in_title:
		return
	var k: int = e.physical_keycode
	if overlay == "cctv" and k >= KEY_1 and k < KEY_1 + cctv.views.size():
		show_cam(k - KEY_1)
	elif _note.visible and k in [KEY_E, KEY_ESCAPE, KEY_SPACE]:
		get_viewport().set_input_as_handled()
		close_note()
	elif k == KEY_ESCAPE:
		_escape()

func _escape() -> void:
	if overlay != "":
		if can_close:
			close_overlay()
	else:
		set_pause(not get_tree().paused)

func _notification(what: int) -> void:
	if not Settings.mobile or _pause == null:
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# button na "back" ng Android
		if _settings_box.visible:
			_settings_close()
		elif in_title:
			get_tree().quit()
		elif get_tree().paused:
			set_pause(false)
		elif _note.visible:
			close_note()
		else:
			_escape()
	elif what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		# may tumawag o lumipat ng app
		if not in_title and _card == null and not get_tree().paused:
			set_pause(true)

# ---------------------------------------------------------------- title, pause, settings
func _build_title() -> void:
	_title = _full(Control.new())
	_root.add_child(_title)
	var grad := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(0, 0, 0, 0.96))
	g.gradient.set_color(1, Color(0, 0, 0, 0.0))
	g.fill_to = Vector2(0.75, 0)
	grad.texture = g
	grad.stretch_mode = TextureRect.STRETCH_SCALE
	_title.add_child(_full(grad))
	var up := _pt(0, 116)   # mas mataas sa telepono para magkasya ang malalaking button
	var step := _pt(50, 70)
	_place(_label("ATIÉRA", 104, GOLD, _serif), 0, 0.5, Rect2(84, -214 - up, 700, 120), _title)
	_place(_label("NIGHT SHIFT", 38, Color(0.9, 0.88, 0.84), _serif), 0, 0.5, Rect2(90, -98 - up, 700, 50), _title)
	var y := 4.0 - up * 1.12
	var done := Progress.finished()
	var menu := []
	if done == 0:
		menu.append(["Simulan ang shift", func() -> void: start_pressed.emit(1)])
	elif done < Progress.NIGHTS:
		menu.append([["", "Ituloy sa ikalawang gabi", "Ituloy sa huling gabi"][done], func() -> void: start_pressed.emit(done + 1)])
	for i in done:
		menu.append([["Ulitin ang unang gabi", "Ulitin ang ikalawang gabi", "Ulitin ang huling gabi"][i], func() -> void: start_pressed.emit(i + 1)])
	menu.append(["Settings", func() -> void: _settings_box.visible = true])
	# bawal sa iPhone ang button na nagsasara ng app
	if not OS.has_feature("ios"):
		menu.append(["Lumabas", func() -> void: get_tree().quit()])
	for b in menu:
		_place(_btn(b[0], b[1]), 0, 0.5, Rect2(90, y, _pt(340, 480), step - 6), _title)
		y += step
	if done == Progress.NIGHTS:
		var w := _label("", 17, Color(GOLD, 0.8), _reg)
		w.text = tr("Mga wakas na nakita: %d sa 2") % Progress.endings().size()
		_place(w, 0, 0.5, Rect2(90, -44, 500, 28) if not Settings.mobile else Rect2(400, -84 - up, 500, 28), _title)
		_count_label = w
	# pagpili ng wika, nasa title mismo para madaling makita
	var x := 90.0
	for l: String in Settings.LANGS:
		var lb := _btn(Settings.LANGS[l], func() -> void: Settings.set_language(l))
		lb.add_theme_font_size_override("font_size", _pt(18, 26))
		lb.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_place(lb, 0, 0.5, Rect2(x, y + _pt(14, 4), _pt(92, 130), _pt(34, 64)), _title)
		_lang_buttons[l] = lb
		x += _pt(100, 146)
	Settings.changed.connect(_refresh_language)
	_refresh_language()
	_place(_label("Mas maganda kung naka-headphones at patay ang ilaw.", _pt(16, 20), Color(1, 1, 1, 0.5), _reg), 0, 1, Rect2(90, _pt(-60, -50), 700, 28), _title)

func _refresh_language() -> void:
	for l in _lang_buttons:
		var on: bool = l == Settings.language
		_lang_buttons[l].add_theme_color_override("font_color", GOLD if on else Color(1, 1, 1, 0.45))
	for h: Label in _hints:
		h.text = _hints[h][0] + tr(_hints[h][1])
	if _count_label:
		_count_label.text = tr("Mga wakas na nakita: %d sa 2") % Progress.endings().size()
	if _lang_pick:
		_lang_pick.selected = Settings.LANGS.keys().find(Settings.language)

func hide_title() -> void:
	in_title = false
	_title.visible = false
	mouse(false)

func _build_pause() -> void:
	_pause = _full(Control.new())
	_root.add_child(_pause)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.78)
	_pause.add_child(_full(dim))
	_place(_label("Naka-pause", 46, GOLD, _serif), 0, 0.5, Rect2(90, -170, 600, 60), _pause)
	var y := -70.0
	var step := _pt(50, 76)
	for b in [["Ituloy", func() -> void: set_pause(false)], ["Settings", func() -> void: _settings_box.visible = true], ["Bumalik sa title", func() -> void:
		get_tree().paused = false
		Sfx.stop_all_loops(0.1)
		get_tree().reload_current_scene()], ["Lumabas ng laro", func() -> void: get_tree().quit()]]:
		if b[0] == "Lumabas ng laro" and OS.has_feature("ios"):
			continue
		_place(_btn(b[0], b[1]), 0, 0.5, Rect2(90, y, _pt(340, 480), step - 6), _pause)
		y += step
	_pause.visible = false
	_settings_box = _full(Control.new())
	_root.add_child(_settings_box)
	var p := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.055, 0.06, 0.08, 0.98)
	s.border_color = Color(GOLD, 0.35)
	s.set_border_width_all(1)
	s.set_corner_radius_all(8)
	p.add_theme_stylebox_override("panel", s)
	if Settings.mobile:
		_settings_phone(p)
		return
	_place(p, 0.5, 0.5, Rect2(-260, -250, 520, 500), _settings_box)
	var add := func(row: int, n: String, c: Control) -> void:
		var l := _label(n, 19, Color.WHITE, _reg)
		l.position = Vector2(36, 34 + row * 58)
		p.add_child(l)
		c.position = Vector2(230, 34 + row * 58)
		c.size = Vector2(250, 30)
		p.add_child(c)
	var q := OptionButton.new()
	for n in ["Mababa (mabilis)", "Katamtaman", "Mataas (maganda)"]:
		q.add_item(n)
	q.selected = Settings.quality
	q.item_selected.connect(func(i: int) -> void:
		Settings.quality = i
		Settings.apply())
	add.call(1, "Graphics", q)
	_lang_pick = OptionButton.new()
	_lang_pick.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for l in Settings.LANGS:
		_lang_pick.add_item(Settings.LANGS[l])
	_lang_pick.item_selected.connect(func(i: int) -> void: Settings.set_language(Settings.LANGS.keys()[i]))
	add.call(0, "Wika", _lang_pick)
	_refresh_language()
	for d in [[2, "Mouse sensitivity", "sensitivity", 0.2, 3.0], [3, "Volume", "volume", 0.0, 1.0], [4, "Liwanag", "brightness", 0.7, 1.6]]:
		var sl := HSlider.new()
		sl.min_value = d[3]
		sl.max_value = d[4]
		sl.step = 0.05
		sl.value = Settings.get(d[2])
		sl.value_changed.connect(func(v: float) -> void:
			Settings.set(d[2], v)
			lens.set_shader_parameter("brightness", Settings.brightness)
			AudioServer.set_bus_volume_db(0, linear_to_db(maxf(Settings.volume, 0.0001))))
		add.call(d[0], d[1], sl)
	var fs := CheckButton.new()
	fs.button_pressed = Settings.fullscreen
	fs.toggled.connect(func(on: bool) -> void:
		Settings.fullscreen = on
		Settings.apply())
	add.call(5, "Fullscreen", fs)
	var ok := _btn("Isara", _settings_close)
	ok.position = Vector2(36, 430)
	p.add_child(ok)
	_settings_box.visible = false

## Settings para sa daliri: pindutin ang pinili para magpalit, hilahin ang guhit para sa lakas at liwanag.
func _settings_phone(p: Panel) -> void:
	_place(p, 0.5, 0.5, Rect2(-400, -346, 800, 692), _settings_box)
	var row := [0]
	var add := func(n: String, c: Control) -> void:
		var y: float = 22 + row[0] * 80
		var l := _label(n, 26, Color.WHITE, _reg)
		l.position = Vector2(44, y + 16)
		p.add_child(l)
		c.position = Vector2(376, y + 4)
		c.size = Vector2(384, 62)
		p.add_child(c)
		row[0] += 1
	var pick := func(n: String, options: Array, now: Callable, choose: Callable, translate := true) -> void:
		var b := _pill(options[now.call()], Callable())
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_INHERIT if translate else Node.AUTO_TRANSLATE_MODE_DISABLED
		b.pressed.connect(func() -> void:
			choose.call((now.call() + 1) % options.size())
			b.text = options[now.call()])
		Settings.changed.connect(func() -> void: b.text = options[now.call()])
		add.call(n, b)
	var langs: Array = Settings.LANGS.keys()
	pick.call("Wika", Settings.LANGS.values(), func() -> int: return langs.find(Settings.language), func(i: int) -> void: Settings.set_language(langs[i]), false)
	pick.call("Graphics", ["Mababa (mabilis)", "Katamtaman", "Mataas (maganda)"], func() -> int: return Settings.quality, func(i: int) -> void:
		Settings.quality = i
		Settings.apply())
	pick.call("Bilis ng larawan", ["30 fps", "60 fps"], func() -> int: return int(Settings.fps == 60), func(i: int) -> void:
		Settings.fps = 60 if i else 30
		Settings.apply(), false)
	pick.call("Ipakita ang fps", ["Hindi", "Oo"], func() -> int: return int(Settings.show_fps), func(i: int) -> void: Settings.show_fps = i == 1)
	for d in [["Bilis ng paglingon", "sensitivity", 0.2, 3.0], ["Volume", "volume", 0.0, 1.0], ["Liwanag", "brightness", 0.7, 1.6]]:
		var sl := HSlider.new()
		sl.min_value = d[2]
		sl.max_value = d[3]
		sl.step = 0.05
		sl.value = Settings.get(d[1])
		var line := StyleBoxFlat.new()
		line.bg_color = Color(1, 1, 1, 0.22)
		line.set_corner_radius_all(5)
		line.content_margin_top = 5
		line.content_margin_bottom = 5
		sl.add_theme_stylebox_override("slider", line)
		var full: StyleBoxFlat = line.duplicate()
		full.bg_color = GOLD
		sl.add_theme_stylebox_override("grabber_area", full)
		sl.add_theme_stylebox_override("grabber_area_highlight", full)
		var knob := _knob_texture()
		for k in ["grabber", "grabber_highlight"]:
			sl.add_theme_icon_override(k, knob)
		sl.value_changed.connect(func(v: float) -> void:
			Settings.set(d[1], v)
			_grade()
			AudioServer.set_bus_volume_db(0, linear_to_db(maxf(Settings.volume, 0.0001))))
		add.call(d[0], sl)
	var ok := _pill("Isara", _settings_close)
	ok.position = Vector2(280, 602)
	ok.size = Vector2(240, 70)
	p.add_child(ok)
	var li := _btn("Mga lisensya", _licenses)
	li.add_theme_font_size_override("font_size", 19)
	li.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	li.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	li.position = Vector2(560, 606)
	li.size = Vector2(200, 62)
	p.add_child(li)
	_settings_box.visible = false

## Nasa hiwalay na file ang mga lisensya sa PC; sa telepono, dito ito mababasa.
func _licenses() -> void:
	var page := ColorRect.new()
	page.color = Color(0.03, 0.03, 0.04)
	_root.add_child(_full(page))
	var text := RichTextLabel.new()
	text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.threaded = true
	text.add_theme_font_override("normal_font", _reg)
	text.add_theme_font_size_override("normal_font_size", 18)
	var s := "ATI\u00c9RA: Night Shift\n\u00a9 2026 Charles Pura\n\n" + FileAccess.get_file_as_string("res://CREDITS.md") + "\n\nGODOT ENGINE\n\n" + Engine.get_license_text() + "\n\n"
	for c in Engine.get_copyright_info():
		for part in c.parts:
			s += c.name + "\n(c) " + "\n(c) ".join(part.copyright) + "\n" + part.license + "\n\n"
	var l := Engine.get_license_info()
	for k in l:
		s += "\n" + k + "\n\n" + l[k] + "\n"
	for f in ["marcellus", "inter", "share-tech-mono"]:
		s += "\n" + f + "\n\n" + FileAccess.get_file_as_string("res://assets/fonts/LICENSE-%s.txt" % f) + "\n"
	text.text = s
	_full(text)
	page.add_child(text)
	text.mouse_filter = Control.MOUSE_FILTER_STOP
	text.offset_left = 90
	text.offset_right = -130
	text.offset_top = 30
	text.offset_bottom = -30
	var x := _pill("", page.queue_free, "close")
	_place(x, 1, 0, Rect2(-110, 14, 82, 82), page)

func _knob_texture() -> Texture2D:
	var g := GradientTexture2D.new()
	g.width = 40
	g.height = 40
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.gradient = Gradient.new()
	g.gradient.offsets = PackedFloat32Array([0.0, 0.9, 1.0])
	g.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	return g

func _settings_close() -> void:
	Settings.save()
	_settings_box.visible = false

func set_pause(on: bool) -> void:
	get_tree().paused = on
	_pause.visible = on
	mouse(on or overlay != "")

## `light` = puti ang likod imbes na itim. `tiny` = maliit na linya sa ilalim.
func end_card(big: String, small: String, tiny := "", light := false) -> void:
	_card = _full(Control.new())
	_root.add_child(_card)
	var a := _label(big, 76, GOLD, _serif)
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(a, 0.5, 0.5, Rect2(-500, -90, 1000, 90), _card)
	var b := _label(small, _pt(24, 29), Color(0.85, 0.83, 0.8), _reg)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(b, 0.5, 0.5, Rect2(-500, 14, 1000, 40), _card)
	if tiny != "":
		var c := _label(tiny, _pt(18, 23), Color(0.85, 0.83, 0.8, 0.65), _reg)
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_place(c, 0.5, 0.5, Rect2(-500, 66, 1000, 60), _card)
	if light:
		a.add_theme_color_override("font_color", Color(0.42, 0.27, 0.08))
		for l: Label in _card.get_children().slice(1):
			l.add_theme_color_override("font_color", Color(0.24, 0.2, 0.16))
	_card.modulate.a = 0.0
	create_tween().tween_property(_card, "modulate:a", 1.0, 2.0)
