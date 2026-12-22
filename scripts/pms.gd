class_name PMS
extends Control
## Ang ATIÉRA system sa front desk. Hango sa totoong ATIERA project: Rooms & Rates > Room status.

signal clock_in_pressed
signal clock_out_pressed
signal room_opened(no: String)
signal check_out_pressed

const NAVY := Color("#183867")
const BLUE := Color("#244b85")
const INK := Color("#1b2434")
const MUTED := Color("#66718a")
const LINE := Color("#dde3ee")
const BG := Color("#f2f5fa")

var rooms: Array = []
var time_text := "11:54 PM"
var page := "clock"      # clock, rooms
var opened := ""
var clock_out := false
var can_check_out := false
var message := ""

var _regular: Font = preload("res://assets/fonts/inter.woff2")
var _bold: Font = preload("res://assets/fonts/inter-semibold.woff2")
var _title: Font = preload("res://assets/fonts/marcellus.woff2")
var _time_label: Label

func _ready() -> void:
	rooms = Kuwento.ROOMS.duplicate(true)
	refresh()

func set_time(t: String) -> void:
	time_text = t
	if _time_label:
		_time_label.text = t

func room(no: String) -> Dictionary:
	return rooms.filter(func(r: Dictionary) -> bool: return r.no == no)[0]

func refresh() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(PRESET_FULL_RECT)
	add_child(bg)
	if page == "clock":
		_clock_page()
	else:
		_rooms_page()

func _style(c: Color, radius := 10, border := Color.TRANSPARENT, pad := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	if border.a > 0:
		s.border_color = border
		s.set_border_width_all(1)
	s.set_content_margin_all(pad)
	return s

func _panel(r: Rect2, c := Color.WHITE, border := LINE, radius := 10) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	p.add_theme_stylebox_override("panel", _style(c, radius, border))
	p.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(p)
	return p

func _text(pos: Vector2, s: String, fs := 16, c := INK, f: Font = null, w := 0.0) -> Label:
	var l := Label.new()
	l.position = pos
	l.text = s
	l.add_theme_font_override("font", f if f else _regular)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", c)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	if w > 0.0:
		l.size.x = w
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(l)
	return l

func _button(r: Rect2, s: String, cb: Callable, main := true) -> Button:
	var b := Button.new()
	b.position = r.position
	b.size = r.size
	b.text = s
	b.focus_mode = FOCUS_NONE
	b.add_theme_font_override("font", _bold)
	b.add_theme_font_size_override("font_size", 18)
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, Color.WHITE if main else BLUE)
	b.add_theme_stylebox_override("normal", _style(BLUE if main else Color.WHITE, 8, BLUE))
	b.add_theme_stylebox_override("hover", _style(NAVY if main else BG, 8, BLUE))
	b.add_theme_stylebox_override("pressed", _style(NAVY if main else LINE, 8, BLUE))
	b.pressed.connect(func() -> void:
		Sfx.play("click", -4.0)
		cb.call())
	add_child(b)
	return b

func _logo(pos: Vector2, h: float) -> void:
	var t := TextureRect.new()
	t.texture = load("res://assets/brand/atiera-flame.png")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = pos
	t.size = Vector2(h, h)
	t.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(t)

func _clock_page() -> void:
	_panel(Rect2(390, 150, 500, 500))
	_logo(Vector2(595, 176), 90)
	_text(Vector2(556, 264), "ATIÉRA", 44, INK, _title)
	_text(Vector2(430, 340), "Staff clock-in", 15, MUTED)
	_text(Vector2(430, 362), Kuwento.PLAYER_NAME, 28, INK, _bold)
	_text(Vector2(430, 402), Kuwento.PLAYER_ROLE + "  ·  12:00 AM – 6:00 AM", 17, MUTED)
	_panel(Rect2(430, 446, 420, 78), BG)
	_text(Vector2(450, 456), "Oras ngayon", 14, MUTED)
	_time_label = _text(Vector2(450, 474), time_text, 32, NAVY, _bold)
	_button(Rect2(430, 556, 420, 56), "Clock in", func() -> void: clock_in_pressed.emit())

func _rooms_page() -> void:
	_panel(Rect2(0, 0, 236, 800), Color.WHITE, LINE, 0)
	_logo(Vector2(18, 18), 40)
	_text(Vector2(66, 14), "ATIÉRA", 26, INK, _title)
	_text(Vector2(66, 44), "Hotel & Restaurant", 12, MUTED)
	var y := 96.0
	_text(Vector2(24, y), "HOTEL", 12, MUTED, _bold)
	for m in ["Front Desk", "Reservations", "Rooms & Rates", "Housekeeping", "Lost & Found", "Guests & Feedback"]:
		y += 38
		if m == "Rooms & Rates":
			_panel(Rect2(12, y - 7, 212, 36), Color("#e6edf8"), Color.TRANSPARENT, 8)
		_text(Vector2(28, y), m, 16, BLUE if m == "Rooms & Rates" else INK, _bold if m == "Rooms & Rates" else _regular)
	_text(Vector2(24, 742), Kuwento.PLAYER_NAME, 15, INK, _bold)
	_text(Vector2(24, 762), Kuwento.PLAYER_ROLE, 13, MUTED)
	_panel(Rect2(236, 0, 1044, 68), Color.WHITE, LINE, 0)
	_text(Vector2(262, 18), "Rooms & Rates  |  Room status", 23, INK, _bold)
	_time_label = _text(Vector2(1130, 22), time_text, 19, NAVY, _bold)
	var n := {"Occupied": 0, "Vacant ready": 0, "Out of order": 0}
	for r in rooms:
		n[r.status] = n.get(r.status, 0) + 1
	var x := 262.0
	for k in ["Occupied", "Vacant ready", "Out of order"]:
		_panel(Rect2(x, 90, 200, 84))
		_text(Vector2(x + 18, 100), k, 15, MUTED)
		_text(Vector2(x + 18, 122), str(n[k]), 32, INK, _bold)
		x += 216
	_text(Vector2(262, 194), "Floor 1", 18, INK, _bold)
	for i in rooms.size():
		_room_card(rooms[i], Rect2(262 + (i % 2) * 326, 228 + (i / 2) * 142, 310, 128))
	if clock_out:
		_button(Rect2(262, 676, 310, 54), "Clock out", func() -> void: clock_out_pressed.emit())
	if message != "":
		_panel(Rect2(590, 676, 666, 54), Color("#fdecec"), Color("#e9b4b4"), 8)
		_text(Vector2(610, 691), message, 17, Color("#9c2020"), _bold)
	_detail()

func _badge(pos: Vector2, s: String) -> void:
	var c: Array = {"Occupied": ["#e3ecfb", "#244b85"], "Vacant ready": ["#eceff4", "#4d586e"], "Out of order": ["#fdE9e9", "#a32626"]}.get(s, ["#eceff4", "#4d586e"])
	var w := _bold.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 20
	_panel(Rect2(pos.x - w, pos.y, w, 24), Color(c[0]), Color.TRANSPARENT, 12)
	_text(Vector2(pos.x - w + 10, pos.y + 3), s, 13, Color(c[1]), _bold)

func _room_card(r: Dictionary, rect: Rect2) -> void:
	var b := Button.new()
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = FOCUS_NONE
	b.name = "Card" + r.no
	b.add_theme_stylebox_override("normal", _style(Color.WHITE, 10, BLUE if opened == r.no else LINE))
	b.add_theme_stylebox_override("hover", _style(Color("#f7faff"), 10, BLUE))
	b.add_theme_stylebox_override("pressed", _style(BG, 10, BLUE))
	b.pressed.connect(open_room.bind(r.no))
	add_child(b)
	_text(rect.position + Vector2(16, 12), r.no + "  /  STD", 18, INK, _bold)
	_badge(rect.position + Vector2(rect.size.x - 14, 14), r.status)
	_text(rect.position + Vector2(16, 48), r.guest if r.guest != "" else "Standard Room", 17)
	_text(rect.position + Vector2(16, 76), r.note, 14, MUTED)

func open_room(no: String) -> void:
	Sfx.play("click", -4.0)
	opened = no
	refresh()
	room_opened.emit(no)

func _detail() -> void:
	_panel(Rect2(920, 90, 336, 564))
	if opened == "":
		_text(Vector2(944, 116), "Pumili ng kuwarto para makita ang detalye.", 16, MUTED, null, 288)
		return
	var r := room(opened)
	_text(Vector2(944, 108), opened, 34, INK, _title)
	_badge(Vector2(1234, 118), r.status)
	var rows := [["Room type", "Standard Room"], ["Guest", r.guest if r.guest != "" else "—"], ["Note", r.note]]
	if r.has("checked_in"):
		rows.append(["Check-in", r.checked_in])
	if r.has("by"):
		rows.append(["Checked in by", r.by])
	if r.has("nights"):
		rows.append(["Nights", r.nights])
	var y := 170.0
	for row in rows:
		_text(Vector2(944, y), row[0], 14, MUTED)
		_text(Vector2(944, y + 19), row[1], 18, INK, _bold, 288)
		y += 66
	if opened == "D106" and can_check_out:
		_button(Rect2(944, 576, 288, 54), "Check out", func() -> void: check_out_pressed.emit())
