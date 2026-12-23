class_name TouchControls
extends Control
## Mga kontrol sa telepono: kaliwang hinlalaki para maglakad, kanan para lumingon, at mga button.
## Hindi ito ginagawa sa PC. Para subukan sa PC:  godot --path . -- --mobile

const GOLD := Color(0.93, 0.76, 0.44)
const STICK_R := 92.0
const DEAD := 0.2          # galaw na hindi pinapansin
const SOFT := 0.55         # hanggang dito, tahimik na lakad

var player: Player
var hud: HUD
## Direksyon ng lakad: x pakanan, y paatras. Haba 0 hanggang 1.
var stick := Vector2.ZERO
var run := false
var quiet := false
var using := false

## id -> [icon, sentro, laki, nakasulat]
var buttons := {}
var _icons := {}
var _finger := {}          # daliri -> "stick", "look", o id ng button
var _base := Vector2.ZERO
var _knob := Vector2.ZERO
var _on := false
var _drawn := []           # itsura noong huling iguhit
var _walked := 0.0         # kapag marunong na, inaalis ang paalala
var _looked := 0.0
var _font: Font = preload("res://assets/fonts/inter-semibold.woff2")

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	for i in ["use", "torch", "run", "quiet", "pause"]:
		_icons[i] = load("res://assets/ui/%s.svg" % i)
	resized.connect(layout)
	layout()

## Gilid na dapat iwasan: butas ng camera at bilog na kanto ng screen. [kaliwa, taas, kanan, baba]
static func safe_margins(vp: Viewport) -> Array[float]:
	var out: Array[float] = [0.0, 0.0, 0.0, 0.0]
	if not OS.has_feature("mobile"):
		return out
	var win := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if win.x <= 0.0 or safe.size.x <= 0.0:
		return out
	var k := vp.get_visible_rect().size.x / win.x
	out[0] = clampf(safe.position.x * k, 0.0, 120.0)
	out[1] = clampf(safe.position.y * k, 0.0, 60.0)
	out[2] = clampf((win.x - safe.end.x) * k, 0.0, 120.0)
	out[3] = clampf((win.y - safe.end.y) * k, 0.0, 60.0)
	return out

func layout() -> void:
	var m := safe_margins(get_viewport())
	var r := size.x - m[2]
	var b := size.y - m[3]
	buttons = {
		"use": ["use", Vector2(r - 132, b - 142), 66.0, ""],
		"torch": ["torch", Vector2(r - 88, b - 306), 46.0, "Ilaw"],
		"run": ["run", Vector2(r - 288, b - 96), 46.0, "Takbo"],
		"quiet": ["quiet", Vector2(r - 252, b - 226), 46.0, "Tahimik"],
		"pause": ["pause", Vector2(r - 62, m[1] + 62), 36.0, ""],
	}
	_rest()

func _rest() -> void:
	var m := safe_margins(get_viewport())
	_base = Vector2(m[0] + 190, size.y - m[3] - 178)
	_knob = _base

func can_look() -> bool:
	return player != null and player.can_move

func can_walk() -> bool:
	return can_look() and player.can_walk

## Bitawan ang lahat, hal. kapag may bumukas na papel o may eksena.
func release() -> void:
	_finger.clear()
	stick = Vector2.ZERO
	using = false
	run = false
	_rest()

func _shown(id: String) -> bool:
	match id:
		"pause": return true
		"use", "torch": return can_look()
	return can_walk()

func _process(dt: float) -> void:
	var on := hud.gameplay()
	visible = on
	if _on and (not on or not can_look()):
		release()
	_on = on and can_look()
	if on and not can_walk() and _finger.values().has("stick"):
		_finger.erase(_finger.find_key("stick"))
		stick = Vector2.ZERO
		_rest()
	if on:
		if stick != Vector2.ZERO:
			_walked += dt
		# iguhit lang ulit kapag may nagbago, para hindi masayang ang lakas ng telepono
		var now := [size, _base, _knob, stick, using, run, quiet, can_look(), can_walk(), player.torch.visible, player.target != null, _walked < 1.2, _looked < 260.0, _finger.size(), Settings.language]
		if now != _drawn:
			_drawn = now
			queue_redraw()

func _hit(p: Vector2) -> String:
	var best := ""
	var near := INF
	for id: String in buttons:
		var d := p.distance_to(buttons[id][1])
		if _shown(id) and d < buttons[id][2] * 1.22 and d < near:
			near = d
			best = id
	return best

func _input(e: InputEvent) -> void:
	if not visible:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			_down(e.index, e.position)
		else:
			_up(e.index)
	elif e is InputEventScreenDrag:
		_drag(e.index, e.position, e.relative)

func _down(i: int, p: Vector2) -> void:
	var id := _hit(p)
	if id == "pause":
		hud.set_pause(true)
		get_viewport().set_input_as_handled()
		return
	if not can_look():
		return
	if id != "":
		_finger[i] = id
		match id:
			"use": using = true
			"torch": player.toggle_torch()
			"run":
				run = not run
				quiet = false
			"quiet":
				quiet = not quiet
				run = false
		return
	if p.x < size.x * 0.42 and can_walk() and not _finger.values().has("stick"):
		_finger[i] = "stick"
		# lumilipat ang bilog kung saan lumapag ang hinlalaki
		_base = Vector2(clampf(p.x, STICK_R, size.x), clampf(p.y, STICK_R, size.y - STICK_R * 0.6))
		_move_stick(p)
	elif not _finger.values().has("look"):
		_finger[i] = "look"

func _drag(i: int, p: Vector2, rel: Vector2) -> void:
	match _finger.get(i, ""):
		"stick": _move_stick(p)
		"look":
			player.look(rel * 1.55)
			_looked += rel.length()

func _up(i: int) -> void:
	match _finger.get(i, ""):
		"stick":
			stick = Vector2.ZERO
			run = false
			_rest()
		"use": using = false
	_finger.erase(i)

func _move_stick(p: Vector2) -> void:
	var d := (p - _base).limit_length(STICK_R)
	_knob = _base + d
	stick = d / STICK_R if d.length() > STICK_R * DEAD else Vector2.ZERO

func _draw() -> void:
	if can_walk():
		var held := _finger.values().has("stick")
		draw_circle(_base, STICK_R, Color(0, 0, 0, 0.16), true, -1, true)
		draw_circle(_base, STICK_R, Color(1, 1, 1, 0.42 if held else 0.2), false, 2.5, true)
		draw_circle(_knob, 38, Color(1, 1, 1, 0.42 if held else 0.2), true, -1, true)
		if _walked < 1.2:
			_hint(_base - Vector2(0, STICK_R + 20), "Lakad")
	if can_look() and _looked < 260.0:
		_hint(Vector2(size.x * 0.68, size.y * 0.36), "Hilahin para lumingon")
	for id: String in buttons:
		if not _shown(id):
			continue
		var b: Array = buttons[id]
		var on: bool = {"use": using, "torch": player.torch.visible, "run": run, "quiet": quiet}.get(id, false)
		var ready_ := id != "use" or player.target != null
		var c := GOLD if on or (id == "use" and ready_) else Color.WHITE
		var a := 0.95 if on else (0.8 if ready_ else 0.3)
		draw_circle(b[1], b[2], Color(0, 0, 0, 0.34), true, -1, true)
		draw_circle(b[1], b[2], Color(c, a * 0.62), false, 3.0 if on else 2.0, true)
		var s: Vector2 = Vector2.ONE * b[2] * (1.06 if b[3] == "" else 0.92)
		draw_texture_rect(_icons[b[0]], Rect2(b[1] - s * 0.5 - Vector2(0, 0.0 if b[3] == "" else 8.0), s), false, Color(c, a))
		if b[3] != "":
			var t := tr(b[3])
			var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			draw_string(_font, b[1] + Vector2(-w * 0.5, b[2] * 0.66), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(c, a))

func _hint(at: Vector2, s: String) -> void:
	var t := tr(s)
	var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	draw_string_outline(_font, at - Vector2(w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 7, Color(0, 0, 0, 0.6))
	draw_string(_font, at - Vector2(w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(GOLD, 0.95))
