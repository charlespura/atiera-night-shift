class_name Garland
extends MultiMeshInstance3D
## Nakasabit na Christmas lights (at dahon). Ginagawa sa pagbukas ng laro mula sa mga punto.

@export var points := PackedVector3Array()
@export var per_metre := 7.0
@export var sag := 0.1
@export var leaves := false

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var where := PackedVector3Array()
	for i in points.size() - 1:
		var n := maxi(2, int(points[i].distance_to(points[i + 1]) * per_metre))
		for k in n:
			var t := float(k) / n
			where.append(points[i].lerp(points[i + 1], t) + Vector3(0, -sin(t * PI) * sag, 0))
	var each := 26 if leaves else 1
	var m: PrimitiveMesh
	if leaves:
		m = PrismMesh.new()
		m.size = Vector3(0.016, 0.085, 0.003)
	else:
		m = SphereMesh.new()
		m.radius = 0.016
		m.height = 0.04
		m.radial_segments = 8
		m.rings = 4
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = not leaves
	multimesh.mesh = m
	multimesh.instance_count = where.size() * each
	var pal := [Color(1, 0.12, 0.06), Color(1, 0.62, 0.12), Color(0.1, 0.85, 0.25), Color(0.2, 0.45, 1)]
	var r := func(a: float) -> float: return rng.randf_range(-a, a)
	for i in multimesh.instance_count:
		if leaves:
			var along := where[mini(i / each + 1, where.size() - 1)] - where[i / each]
			var p := where[i / each] + along * rng.randf() + Vector3(r.call(0.035), r.call(0.03), r.call(0.035))
			multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(r.call(PI), r.call(PI), r.call(PI))), p))
		else:
			multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(r.call(0.5), 0, r.call(0.5))), where[i] + Vector3(r.call(0.025), r.call(0.02), 0.035)))
			multimesh.set_instance_color(i, pal[i % 4])
