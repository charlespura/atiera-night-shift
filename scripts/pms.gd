class_name PMS
extends Control
## Ang ATIÉRA system sa front desk. Hango sa totoong ATIERA project: Rooms & Rates > Room status.

signal clock_in_pressed
signal clock_out_pressed
signal room_opened(no: String)
signal check_out_pressed
signal floor_opened(n: int)
signal audit_pressed
signal remove_pressed

const NAVY := Color("#183867")
const BLUE := Color("#244b85")
const INK := Color("#1b2434")
const MUTED := Color("#66718a")
const LINE := Color("#dde3ee")
const BG := Color("#f2f5fa")

var rooms: Array = []
var time_text := "11:54 PM"
var page := "clock"      # clock, rooms, audit, excess (Gabi 3)
var floors := [1]
var floor_no := 1
var sensor := {}         # bilang ng sensor kada palapag, hal. {1: 2, 2: 4}
var on_duty := 1
var audit_done := false
var opened := ""
var clock_out := false
var can_check_out := false
var message := ""
## Ayos para sa telepono: walang menu sa gilid, mas malaki ang lahat. Itinatakda ito ng hud.gd.
var phone := false
var pad := Vector2.ZERO   # iniiwasan sa kaliwa at kanan (butas ng camera)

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
	if phone:
		_phone_page()
	elif page == "clock":
		_clock_page()
	elif page == "excess":
		_excess_page()
	elif page == "audit":
		_audit_page()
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

func on_floor(n: int) -> Array:
	return rooms.filter(func(r: Dictionary) -> bool: return r.no.begins_with("D%d" % n))

func guests(n: int) -> int:
	return on_floor(n).filter(func(r: Dictionary) -> bool: return r.status == "Occupied").size()

func open_floor(n: int) -> void:
	floor_no = n
	opened = ""
	refresh()
	floor_opened.emit(n)

func _frame(active: String, title: String) -> void:
	_panel(Rect2(0, 0, 236, 800), Color.WHITE, LINE, 0)
	_logo(Vector2(18, 18), 40)
	_text(Vector2(66, 14), "ATIÉRA", 26, INK, _title)
	_text(Vector2(66, 44), "Hotel & Restaurant", 12, MUTED)
	var y := 96.0
	_text(Vector2(24, y), "HOTEL", 12, MUTED, _bold)
	for m in ["Front Desk", "Reservations", "Rooms & Rates", "Housekeeping", "Lost & Found", "Guests & Feedback"]:
		y += 38
		if m == active:
			_panel(Rect2(12, y - 7, 212, 36), Color("#e6edf8"), Color.TRANSPARENT, 8)
		_text(Vector2(28, y), m, 16, BLUE if m == active else INK, _bold if m == active else _regular)
	_text(Vector2(24, 742), Kuwento.PLAYER_NAME, 15, INK, _bold)
	_text(Vector2(24, 762), Kuwento.PLAYER_ROLE, 13, MUTED)
	_panel(Rect2(236, 0, 1044, 68), Color.WHITE, LINE, 0)
	_text(Vector2(262, 18), title, 23, INK, _bold)
	_time_label = _text(Vector2(1130, 22), time_text, 19, NAVY, _bold)

func _rooms_page() -> void:
	_frame("Rooms & Rates", "Rooms & Rates  |  Room status")
	var n := {"Occupied": 0, "Vacant ready": 0, "Out of order": 0}
	for r in rooms:
		n[r.status] = n.get(r.status, 0) + 1
	var x := 262.0
	for k in ["Occupied", "Vacant ready", "Out of order"]:
		_panel(Rect2(x, 90, 200, 84))
		_text(Vector2(x + 18, 100), k, 15, MUTED)
		_text(Vector2(x + 18, 122), str(n[k]), 32, INK, _bold)
		x += 216
	if floors.size() == 1:
		_text(Vector2(262, 194), "Floor 1", 18, INK, _bold)
	else:
		for i in floors.size():
			var b := _button(Rect2(262 + i * 104, 186, 96, 34), "Floor %d" % floors[i], open_floor.bind(floors[i]), floors[i] == floor_no)
			b.add_theme_font_size_override("font_size", 15)
	if sensor.has(floor_no):
		var bad: bool = sensor[floor_no] != guests(floor_no)
		_panel(Rect2(490, 186, 408, 34), Color("#fdecec") if bad else Color("#e9f5ec"), Color.TRANSPARENT, 8)
		_text(Vector2(506, 193), tr("Guest sa listahan: %d     Bilang ng sensor: %d") % [guests(floor_no), sensor[floor_no]], 15, Color("#9c2020") if bad else Color("#1f6b38"), _bold)
	var shown := on_floor(floor_no)
	for i in shown.size():
		_room_card(shown[i], Rect2(262 + (i % 2) * 326, 228 + (i / 2) * 142, 310, 128))
	if clock_out:
		_button(Rect2(262, 676, 310, 54), "Clock out", func() -> void: clock_out_pressed.emit())
	if message != "":
		_panel(Rect2(590, 676, 666, 54), Color("#fdecec"), Color("#e9b4b4"), 8)
		_text(Vector2(610, 691), message, 17, Color("#9c2020"), _bold)
	_detail()

## Gabi 3: isang guest na wala sa listahan, at isang button na nagtatanggal sa kanya.
func _excess_page() -> void:
	_frame("", "Night audit")
	_text(Vector2(262, 92), "Hindi tugma ang audit", 28, INK, _title)
	_text(Vector2(262, 134), "May 1 guest na wala sa listahan. Hindi maisasara ang araw.", 16, MUTED)
	_panel(Rect2(262, 184, 760, 236))
	_text(Vector2(290, 204), "D106", 34, INK, _title)
	_badge(Vector2(996, 214), "Out of order" if audit_done else "Occupied")
	var y := 262.0
	for row in [["Guest", "Elena R."], ["Check-in", "Disyembre 23, 2001"], ["Nights", "9,133"]]:
		_text(Vector2(290, y), row[0], 16, MUTED)
		_text(Vector2(470, y - 2), row[1], 19, INK, _bold)
		y += 46
	if not audit_done:
		_button(Rect2(262, 452, 380, 60), "Tanggalin sa system", func() -> void: remove_pressed.emit())
		_text(Vector2(262, 530), "Hindi na ito mababawi.", 15, MUTED)
	else:
		_panel(Rect2(262, 452, 760, 60), Color("#e9f5ec"), Color.TRANSPARENT, 8)
		_text(Vector2(284, 470), message, 19, Color("#1f6b38"), _bold)

func _audit_rows() -> Array:
	var rows := [["", "Listahan", "Bilang"]]
	var listed := 0
	var counted := 0
	for f in floors:
		rows.append(["Floor %d" % f, str(guests(f)), str(sensor.get(f, 0))])
		listed += guests(f)
		counted += sensor.get(f, 0)
	rows.append(["Kabuuang guest", str(listed), str(counted)])
	rows.append(["Staff na naka-duty", str(on_duty), str(on_duty)])
	return rows

func _audit_page() -> void:
	_frame("", "Night audit")
	_text(Vector2(262, 92), "Isara ang araw", 28, INK, _title)
	_text(Vector2(262, 134), "Dapat magkapareho ang listahan at ang bilang bago isara ang araw.", 16, MUTED)
	var rows := _audit_rows()
	var y := 180.0
	for i in rows.size():
		var last := i == rows.size() - 1
		_panel(Rect2(262, y, 760, 58), Color("#fdecec") if last and on_duty == 0 else (BG if i == 0 else Color.WHITE), LINE, 0)
		for c in 3:
			var strong := i > 0 and (c > 0 or i >= rows.size() - 2)
			_text(Vector2(286 + [0, 420, 600][c], y + 17), rows[i][c], 19 if i else 15, MUTED if i == 0 else (Color("#9c2020") if last and on_duty == 0 else INK), _bold if strong else _regular)
		y += 58
	if not audit_done:
		_button(Rect2(262, y + 30, 320, 56), "Isumite ang audit", func() -> void: audit_pressed.emit())
	if message != "":
		_panel(Rect2(262, y + 30, 760, 56), Color("#e9f5ec") if on_duty else Color("#fdecec"), Color.TRANSPARENT, 8)
		_text(Vector2(284, y + 46), message, 19, Color("#1f6b38") if on_duty else Color("#9c2020"), _bold)

func _badge(pos: Vector2, s: String, fs := 13) -> void:
	var c: Array = {"Occupied": ["#e3ecfb", "#244b85"], "Vacant ready": ["#eceff4", "#4d586e"], "Out of order": ["#fdE9e9", "#a32626"]}.get(s, ["#eceff4", "#4d586e"])
	var w := _bold.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 20
	_panel(Rect2(pos.x - w, pos.y, w, fs + 11), Color(c[0]), Color.TRANSPARENT, 12)
	_text(Vector2(pos.x - w + 10, pos.y + 3), s, fs, Color(c[1]), _bold)

func _card_button(r: Dictionary, rect: Rect2) -> void:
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

func _room_card(r: Dictionary, rect: Rect2) -> void:
	_card_button(r, rect)
	_text(rect.position + Vector2(16, 12), r.no + "  /  STD", 18, INK, _bold)
	_badge(rect.position + Vector2(rect.size.x - 14, 14), r.status)
	_text(rect.position + Vector2(16, 48), r.guest if r.guest != "" else "Standard Room", 17)
	_text(rect.position + Vector2(16, 76), r.note, 14, MUTED)

func open_room(no: String) -> void:
	Sfx.play("click", -4.0)
	opened = no
	refresh()
	room_opened.emit(no)

func _detail_rows(r: Dictionary) -> Array:
	var rows := [["Room type", "Standard Room"], ["Guest", r.guest if r.guest != "" else "—"], ["Note", r.note]]
	if r.has("checked_in"):
		rows.append(["Check-in", r.checked_in])
	if r.has("by"):
		rows.append(["Checked in by", r.by])
	if r.has("nights"):
		rows.append(["Nights", r.nights])
	return rows

func _detail() -> void:
	_panel(Rect2(920, 90, 336, 564))
	if opened == "":
		_text(Vector2(944, 116), "Pumili ng kuwarto para makita ang detalye.", 16, MUTED, null, 288)
		return
	var r := room(opened)
	_text(Vector2(944, 108), opened, 34, INK, _title)
	_badge(Vector2(1234, 118), r.status)
	var y := 170.0
	for row in _detail_rows(r):
		_text(Vector2(944, y), row[0], 14, MUTED)
		_text(Vector2(944, y + 19), row[1], 18, INK, _bold, 288)
		y += 66
	if opened == "D106" and can_check_out:
		_button(Rect2(944, 576, 288, 54), "Check out", func() -> void: check_out_pressed.emit())

# ---------------------------------------------------------------- telepono
func _phone_page() -> void:
	var a := Vector2(get_viewport().get_visible_rect().size)
	if page == "clock":
		var x := a.x * 0.5 - 250
		_panel(Rect2(x, 24, 500, a.y - 48))
		_logo(Vector2(x + 36, 46), 74)
		_text(Vector2(x + 122, 54), "ATIÉRA", 42, INK, _title)
		_text(Vector2(x + 40, 134), "Staff clock-in", 17, MUTED)
		_text(Vector2(x + 40, 158), Kuwento.PLAYER_NAME, 30, INK, _bold)
		_text(Vector2(x + 40, 200), Kuwento.PLAYER_ROLE + "  ·  12:00 AM – 6:00 AM", 18, MUTED)
		_panel(Rect2(x + 40, 246, 420, 88), BG)
		_text(Vector2(x + 60, 256), "Oras ngayon", 16, MUTED)
		_time_label = _text(Vector2(x + 60, 278), time_text, 36, NAVY, _bold)
		_big(Rect2(x + 40, 366, 420, 76), "Clock in", func() -> void: clock_in_pressed.emit())
		return
	# header
	_panel(Rect2(0, 0, a.x, 64), Color.WHITE, LINE, 0)
	_logo(Vector2(pad.x + 14, 12), 40)
	_text(Vector2(pad.x + 62, 17), "Room status" if page == "rooms" else "Night audit", 24, INK, _bold)
	_time_label = _text(Vector2(a.x - pad.y - 186, 20), time_text, 21, NAVY, _bold)
	var box := Rect2(pad.x + 14, 76, a.x - pad.x - pad.y - 28, a.y - 88)
	match page:
		"rooms": _phone_rooms(box)
		"excess": _phone_excess(box)
		"audit": _phone_audit(box)

func _big(r: Rect2, s: String, cb: Callable, main := true) -> Button:
	var b := _button(r, s, cb, main)
	b.add_theme_font_size_override("font_size", 22)
	return b

func _phone_rooms(box: Rect2) -> void:
	if floors.size() > 1:
		for i in floors.size():
			_big(Rect2(pad.x + 232 + i * 128, 8, 118, 48), "Floor %d" % floors[i], open_floor.bind(floors[i]), floors[i] == floor_no)
	var side := 316.0
	var left := Rect2(box.position, Vector2(box.size.x - side - 12, box.size.y))
	if sensor.has(floor_no):
		var bad: bool = sensor[floor_no] != guests(floor_no)
		_panel(Rect2(left.position, Vector2(left.size.x, 38)), Color("#fdecec") if bad else Color("#e9f5ec"), Color.TRANSPARENT, 8)
		_text(left.position + Vector2(14, 8), tr("Guest sa listahan: %d     Bilang ng sensor: %d") % [guests(floor_no), sensor[floor_no]], 18, Color("#9c2020") if bad else Color("#1f6b38"), _bold)
		left = left.grow_individual(0, -46, 0, 0)
	if clock_out or message != "":
		var y := left.end.y - 62
		var x := left.position.x
		if clock_out:
			_big(Rect2(x, y, 200, 62), "Clock out", func() -> void: clock_out_pressed.emit())
			x += 210
		if message != "":
			_panel(Rect2(x, y, left.end.x - x, 62), Color("#fdecec"), Color("#e9b4b4"), 8)
			var l := _text(Vector2(x + 14, y), message, 17, Color("#9c2020"), _bold, left.end.x - x - 28)
			l.size.y = 62
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		left.size.y -= 70
	var shown := on_floor(floor_no)
	var tall := (left.size.y + 8) / ceilf(shown.size() / 2.0) - 8
	var wide := (left.size.x - 10) * 0.5
	for i in shown.size():
		var r: Dictionary = shown[i]
		var at := left.position + Vector2((i % 2) * (wide + 10), (i / 2) * (tall + 8))
		_card_button(r, Rect2(at, Vector2(wide, tall)))
		_text(at + Vector2(14, 9), r.no, 22, INK, _bold)
		_badge(at + Vector2(wide - 12, 12), r.status, 15)
		_text(at + Vector2(14, 39), r.guest if r.guest != "" else "Standard Room", 19)
		if tall > 88:
			_text(at + Vector2(14, 65), r.note, 16, MUTED)
	_phone_detail(Rect2(box.end.x - side, box.position.y, side, box.size.y))

func _phone_detail(d: Rect2) -> void:
	_panel(d)
	var at := d.position + Vector2(20, 12)
	if opened == "":
		_text(at + Vector2(0, 8), "Pumili ng kuwarto para makita ang detalye.", 20, MUTED, null, d.size.x - 40)
		return
	var r := room(opened)
	_text(at, opened, 32, INK, _title)
	_badge(Vector2(d.end.x - 16, at.y + 8), r.status, 15)
	var rows := _detail_rows(r)
	rows.remove_at(0)   # pare-pareho ang uri ng kuwarto
	var button := opened == "D106" and can_check_out
	var step := minf(60.0, (d.size.y - 60 - (76 if button else 8)) / rows.size())
	var y := at.y + 48
	for row in rows:
		_text(Vector2(at.x, y), row[0], 15, MUTED)
		_text(Vector2(at.x, y + 17), row[1], 20, INK, _bold, d.size.x - 36)
		y += step
	if button:
		_big(Rect2(d.position.x + 14, d.end.y - 76, d.size.x - 28, 64), "Check out", func() -> void: check_out_pressed.emit())

func _phone_excess(box: Rect2) -> void:
	var at := box.position
	_text(at, "Hindi tugma ang audit", 28, INK, _title)
	_text(at + Vector2(0, 38), "May 1 guest na wala sa listahan. Hindi maisasara ang araw.", 19, MUTED)
	var w := minf(box.size.x, 900.0)
	_panel(Rect2(at.x, at.y + 76, w, 216))
	_text(at + Vector2(24, 86), "D106", 36, INK, _title)
	_badge(Vector2(at.x + w - 20, at.y + 98), "Out of order" if audit_done else "Occupied", 16)
	var y := at.y + 142
	for row in [["Guest", "Elena R."], ["Check-in", "Disyembre 23, 2001"], ["Nights", "9,133"]]:
		_text(Vector2(at.x + 24, y + 2), row[0], 19, MUTED)
		_text(Vector2(at.x + 210, y), row[1], 23, INK, _bold)
		y += 46
	if not audit_done:
		_big(Rect2(at.x, at.y + 306, 430, 76), "Tanggalin sa system", func() -> void: remove_pressed.emit())
		_text(at + Vector2(452, 330), "Hindi na ito mababawi.", 19, MUTED)
	else:
		_panel(Rect2(at.x, at.y + 306, w, 76), Color("#e9f5ec"), Color.TRANSPARENT, 8)
		_text(at + Vector2(22, 330), message, 22, Color("#1f6b38"), _bold)

func _phone_audit(box: Rect2) -> void:
	var at := box.position
	_text(at, "Isara ang araw", 28, INK, _title)
	_text(at + Vector2(0, 38), "Dapat magkapareho ang listahan at ang bilang bago isara ang araw.", 18, MUTED)
	var w := minf(box.size.x, 900.0)
	var rows := _audit_rows()
	var step := minf(54.0, (box.size.y - 76 - 90) / rows.size())
	var y := at.y + 74
	for i in rows.size():
		var red: bool = i == rows.size() - 1 and on_duty == 0
		_panel(Rect2(at.x, y, w, step), Color("#fdecec") if red else (BG if i == 0 else Color.WHITE), LINE, 0)
		for c in 3:
			var strong: bool = i > 0 and (c > 0 or i >= rows.size() - 2)
			_text(Vector2(at.x + 20 + [0.0, 0.55, 0.78][c] * w, y + step * 0.5 - 14), rows[i][c], 21 if i else 17, MUTED if i == 0 else (Color("#9c2020") if red else INK), _bold if strong else _regular)
		y += step
	if not audit_done:
		_big(Rect2(at.x, y + 12, 380, 72), "Isumite ang audit", func() -> void: audit_pressed.emit())
	if message != "":
		_panel(Rect2(at.x, y + 12, w, 72), Color("#e9f5ec") if on_duty else Color("#fdecec"), Color.TRANSPARENT, 8)
		_text(Vector2(at.x + 20, y + 34), message, 21, Color("#1f6b38") if on_duty else Color("#9c2020"), _bold)
