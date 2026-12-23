class_name CCTVOsd
extends Control
## Ang nakasulat sa ibabaw ng CCTV: pangalan ng camera, oras, ENTER at EXIT zone, at kahon sa bawat taong nakita.

const AQUA := Color(0.25, 0.95, 0.9)
const ORANGE := Color(1.0, 0.58, 0.16)

var cam: Camera3D
var index := 0
var system: CCTVSystem
var count := 0
var alert := ""
var alert_x := 230.0
var font: Font = preload("res://assets/fonts/share-tech-mono.woff2")

func boxes() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for p in system.people:
		if not is_instance_valid(p) or not p.visible:
			continue
		var mid := p.global_position + Vector3.UP * 1.0
		if not cam.is_position_in_frustum(mid):
			continue
		var q := PhysicsRayQueryParameters3D.create(cam.global_position, mid + Vector3.UP * 0.4, 1)
		if not cam.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			continue
		var r := Rect2(cam.unproject_position(mid), Vector2.ZERO)
		var side := cam.global_basis.x * 0.36
		for o in [Vector3.UP * 1.74, side, -side, Vector3.UP * 1.74 + side, Vector3.UP * 1.74 - side]:
			r = r.expand(cam.unproject_position(p.global_position + o))
		out.append(r)
	return out

func _draw() -> void:
	var w := size.x
	var h := size.y
	if index == 1:
		_zone(PackedVector2Array([Vector2(w * 0.24, h * 0.93), Vector2(w * 0.76, h * 0.93), Vector2(w * 0.67, h * 0.72), Vector2(w * 0.33, h * 0.72)]), ORANGE, "EXIT")
		_zone(PackedVector2Array([Vector2(w * 0.40, h * 0.52), Vector2(w * 0.60, h * 0.52), Vector2(w * 0.57, h * 0.44), Vector2(w * 0.43, h * 0.44)]), AQUA, "ENTER")
	var found := boxes()
	count = found.size()
	for r in found:
		draw_rect(r, AQUA, false, 2.0)
		draw_rect(Rect2(r.position - Vector2(1, 16), Vector2(88, 16)), AQUA)
		_t(r.position + Vector2(4, -4), "PERSON %.2f" % system.sure, 13, Color.BLACK)
	_t(Vector2(14, 26), "CAM %d  %s" % [index + 1, CCTVSystem.NAMES[index]], 20)
	_t(Vector2(w - 132, 26), system.clock_text, 20)
	if Time.get_ticks_msec() % 1000 < 600:
		draw_circle(Vector2(w - 146, 20), 5, Color(1, 0.15, 0.1))
	_t(Vector2(14, h - 16), "PEOPLE: %d" % count, 22, AQUA if count == 0 else ORANGE)
	if alert != "" and Time.get_ticks_msec() % 500 < 330:
		_t(Vector2(w - 230, h - 16), alert, 20, Color(1, 0.25, 0.15))

func _zone(p: PackedVector2Array, c: Color, text: String) -> void:
	draw_colored_polygon(p, Color(c, 0.07))
	p.append(p[0])
	draw_polyline(p, Color(c, 0.75), 1.5)
	_t(p[3] + Vector2(4, 14), text, 13, c)

func _t(p: Vector2, s: String, fs: int, c := Color(0.92, 0.96, 0.94)) -> void:
	draw_string(font, p + Vector2.ONE, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.7) if c != Color.BLACK else Color.TRANSPARENT)
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
