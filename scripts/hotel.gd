class_name Hotel
extends Node3D
## Mga pantulong para sa hotel.tscn: ilaw kada zone, mga pinto, mga gamit.

func _ready() -> void:
	for n in find_children("*", "Node3D", true, false):
		if n.has_meta("material"):
			var m: Material = load(n.get_meta("material"))
			for c in n.find_children("*", "MeshInstance3D", true, false):
				c.material_override = m
	# may kasamang alitaptap at ilaw nila ang modelo ng halaman; hindi bagay sa lobby
	for l in find_children("*", "Light3D", true, false):
		if not l.name.begins_with("Ilaw") and l.owner != self:
			l.free()
	for n in find_children("firefly*", "", true, false):
		n.visible = false
	# kulay-konyak na upuan imbes na matingkad na orange
	for n: MeshInstance3D in find_children("SheenChair_fabric*", "MeshInstance3D", true, false):
		var m: BaseMaterial3D = n.get_active_material(0).duplicate()
		m.albedo_color = Color(0.42, 0.3, 0.17)
		m.rim_enabled = false
		n.material_override = m

func fixtures(zone: String) -> Array:
	return get_tree().get_nodes_in_group("fixture").filter(func(f: LightFixture) -> bool: return f.zone == zone)

func lights(zone: String, level: float, time := 0.0) -> void:
	for f: LightFixture in fixtures(zone):
		if time > 0.0:
			f.fade(level, time)
		else:
			f.level = level

func flicker(zone: String, time: float, end: float) -> void:
	for f: LightFixture in fixtures(zone):
		f.flicker(time * randf_range(0.7, 1.0), end)

func probes(level: float) -> void:
	for p: ReflectionProbe in find_children("*", "ReflectionProbe", true, false):
		p.intensity = level

func door(room: String) -> HotelDoor:
	return find_child("Pinto_" + room, true, false).get_node("Dahon")

func item(id: String) -> Interactable:
	return find_child("Gamitin_" + id, true, false)

func part(n: String) -> Node3D:
	return find_child(n, true, false)
