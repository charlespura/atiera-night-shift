class_name HUD
extends CanvasLayer
## Lahat ng nakikita sa ibabaw ng laro: subtitle, gagawin, papel, monitor, CCTV, title at pause.

signal start_pressed(night: int)
signal note_closed
signal overlay_closed
signal cam_changed(i: int)

const GOLD := Color(0.93, 0.76, 0.44)
const PAPER := Color(0.86, 0.82, 0.72)

var pms: PMS
var pms_view: SubViewport
var cctv: CCTVSystem
var overlay := ""            # "", "pms", "cctv"
var can_close := true
var cam_index := 0
var lens: ShaderMaterial
var in_title := true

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
	lens.shader = load("res://shaders/lens.gdshader")
	fx.material = lens
	lens.set_shader_parameter("brightness", Settings.brightness)
	lens.set_shader_parameter("fear", 0.0)
	fx_layer.add_child(fx)
	_root = _full(Control.new())
	add_child(_root)
	_dot = ColorRect.new()
	_dot.color = Color(1, 1, 1, 0.55)
	_place(_dot, 0.5, 0.5, Rect2(-2, -2, 4, 4))
	_prompt = _label("", 20, Color(1, 1, 1, 0.95), _bold)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(_prompt, 0.5, 0.5, Rect2(-300, 34, 600, 30))
	_hold = ColorRect.new()
	_hold.color = GOLD
	_place(_hold, 0.5, 0.5, Rect2(-90, 70, 0, 4))
	_todo = Control.new()
	_place(_todo, 0, 0, Rect2(36, 30, 460, 80))
	var bar := ColorRect.new()
	bar.color = GOLD
	bar.size = Vector2(3, 46)
	_todo.add_child(bar)
	var cap := _label("GAGAWIN", 13, GOLD, _bold)
	cap.position = Vector2(14, -3)
	_todo.add_child(cap)
	_todo_text = _label("", 19, Color.WHITE, _reg)
	_todo_text.position = Vector2(14, 16)
	_todo_text.size = Vector2(440, 60)
	_todo_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_todo.add_child(_todo_text)
	_todo.modulate.a = 0.0
	_build_pms()
	_build_cctv()
	_build_note()
	_sub = _label("", 23, Color.WHITE, _reg)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub.add_theme_constant_override("outline_size", 7)
	_sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_place(_sub, 0.5, 1.0, Rect2(-430, -140, 860, 84))
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_full(_fade))
	_build_title()
	_build_pause()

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
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_color_override("font_color", Color(0.86, 0.84, 0.8))
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	for k in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	b.pressed.connect(func() -> void:
		Sfx.play("click", -4.0)
		cb.call())
	return b

# ---------------------------------------------------------------- mga gamit ng night.gd
func show_prompt(t: Interactable) -> void:
	_prompt.text = "" if t == null else ("E   " + tr(t.prompt))
	_dot.color = Color(1, 1, 1, 0.5) if t == null else GOLD

func show_hold(f: float) -> void:
	_hold.offset_right = _hold.offset_left + 180.0 * clampf(f, 0.0, 1.0)

func todo(s: String) -> void:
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

func note(s: String) -> void:
	_note_text.text = s
	# paliitin ang sulat kung mahaba, para kasya sa papel
	var fs := 20
	while fs > 13 and _reg.get_multiline_string_size(tr(s), HORIZONTAL_ALIGNMENT_LEFT, 416, fs).y + tr(s).count("\n") * 5.0 + 20.0 > 554.0:
		fs -= 1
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
	dim.color = Color(0.01, 0.01, 0.014, 0.93)
	_pms_box.add_child(_full(dim))
	var bezel := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.03, 0.03, 0.035)
	s.set_corner_radius_all(12)
	bezel.add_theme_stylebox_override("panel", s)
	_place(bezel, 0.5, 0.5, Rect2(-526, -346, 1052, 666), _pms_box)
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
	_place(c, 0.5, 0.5, Rect2(-512, -333, 1280, 800), _pms_box)
	c.scale = Vector2(0.8, 0.8)
	var h := _label("Esc   " + tr("Lumayo sa monitor"), 17, Color(1, 1, 1, 0.6), _reg)
	_hints[h] = ["Esc   ", "Lumayo sa monitor"]
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(h, 0.5, 1.0, Rect2(-200, -34, 400, 26), _pms_box)
	_pms_box.visible = false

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
	var h := _label("1  2  3  4   " + tr("Palitan ang camera"), 18, Color(1, 1, 1, 0.75), _bold)
	_hints[h] = ["1  2  3  4   ", "Palitan ang camera"]
	_cam_hint = h
	h.add_theme_constant_override("outline_size", 6)
	h.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(h, 0.5, 1.0, Rect2(-250, -40, 500, 30), _cctv_box)
	_cctv_box.visible = false

func open_overlay(which: String) -> void:
	overlay = which
	_pms_box.visible = which == "pms"
	_cctv_box.visible = which == "cctv"
	playing(false)
	if which == "pms":
		pms_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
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
	pms_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	cctv.focus = -1
	playing(true)
	mouse(false)
	overlay_closed.emit()

func show_cam(i: int) -> void:
	cam_index = i
	cctv.focus = i
	_cctv_feed.texture = cctv.views[i].get_texture()
	Sfx.play("click", -2.0, 0.8)
	cam_changed.emit(i)

func mouse(free: bool) -> void:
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
		if overlay != "":
			if can_close:
				close_overlay()
		else:
			set_pause(not get_tree().paused)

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
	_place(_label("ATIÉRA", 104, GOLD, _serif), 0, 0.5, Rect2(84, -214, 700, 120), _title)
	_place(_label("NIGHT SHIFT", 38, Color(0.9, 0.88, 0.84), _serif), 0, 0.5, Rect2(90, -98, 700, 50), _title)
	var y := 4.0
	var done := Progress.finished()
	var menu := []
	if done == 0:
		menu.append(["Simulan ang shift", func() -> void: start_pressed.emit(1)])
	elif done < Progress.NIGHTS:
		menu.append([["", "Ituloy sa ikalawang gabi", "Ituloy sa huling gabi"][done], func() -> void: start_pressed.emit(done + 1)])
	for i in done:
		menu.append([["Ulitin ang unang gabi", "Ulitin ang ikalawang gabi", "Ulitin ang huling gabi"][i], func() -> void: start_pressed.emit(i + 1)])
	for b in menu + [["Settings", func() -> void: _settings_box.visible = true], ["Lumabas", func() -> void: get_tree().quit()]]:
		_place(_btn(b[0], b[1]), 0, 0.5, Rect2(90, y, 340, 44), _title)
		y += 50
	if done == Progress.NIGHTS:
		var w := _label("", 17, Color(GOLD, 0.8), _reg)
		w.text = tr("Mga wakas na nakita: %d sa 2") % Progress.endings().size()
		_place(w, 0, 0.5, Rect2(90, -44, 500, 28), _title)
		_count_label = w
	# pagpili ng wika, nasa title mismo para madaling makita
	var x := 90.0
	for l: String in Settings.LANGS:
		var lb := _btn(Settings.LANGS[l], func() -> void: Settings.set_language(l))
		lb.add_theme_font_size_override("font_size", 18)
		lb.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_place(lb, 0, 0.5, Rect2(x, y + 14, 92, 34), _title)
		_lang_buttons[l] = lb
		x += 100
	Settings.changed.connect(_refresh_language)
	_refresh_language()
	_place(_label("Mas maganda kung naka-headphones at patay ang ilaw.", 16, Color(1, 1, 1, 0.5), _reg), 0, 1, Rect2(90, -60, 700, 28), _title)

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
	for b in [["Ituloy", func() -> void: set_pause(false)], ["Settings", func() -> void: _settings_box.visible = true], ["Bumalik sa title", func() -> void:
		get_tree().paused = false
		Sfx.stop_all_loops(0.1)
		get_tree().reload_current_scene()], ["Lumabas ng laro", func() -> void: get_tree().quit()]]:
		_place(_btn(b[0], b[1]), 0, 0.5, Rect2(90, y, 340, 44), _pause)
		y += 50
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
	var ok := _btn("Isara", func() -> void:
		Settings.save()
		_settings_box.visible = false)
	ok.position = Vector2(36, 430)
	p.add_child(ok)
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
	var b := _label(small, 24, Color(0.85, 0.83, 0.8), _reg)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(b, 0.5, 0.5, Rect2(-500, 14, 1000, 40), _card)
	if tiny != "":
		var c := _label(tiny, 18, Color(0.85, 0.83, 0.8, 0.65), _reg)
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_place(c, 0.5, 0.5, Rect2(-500, 66, 1000, 60), _card)
	if light:
		a.add_theme_color_override("font_color", Color(0.42, 0.27, 0.08))
		for l: Label in _card.get_children().slice(1):
			l.add_theme_color_override("font_color", Color(0.24, 0.2, 0.16))
	_card.modulate.a = 0.0
	create_tween().tween_property(_card, "modulate:a", 1.0, 2.0)
