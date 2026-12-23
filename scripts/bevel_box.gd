@tool
class_name BevelBox
extends MeshInstance3D
## Kahon na may bahagyang bilog na kanto. Sa totoong buhay walang perpektong matulis na gilid,
## kaya ito ang nagpapamukhang totoo sa mga pader at gamit: kumikintab ang kanto sa ilaw.
## Puwedeng palitan ang `size` at `bevel` sa Inspector.

@export var size := Vector3.ONE:
	set(v):
		size = v
		_rebuild()
@export_range(0.0, 0.2, 0.001) var bevel := 0.004:
	set(v):
		bevel = v
		_rebuild()
## Lokal = sukat ng kahon, Mundo = tuloy-tuloy ang pattern sa magkakatabing kahon, Hilatsa = para sa kahoy.
@export_enum("Lokal", "Mundo", "Hilatsa") var uv_mode := 0:
	set(v):
		uv_mode = v
		_rebuild()
## May banggaan (hindi malulusutan ng player).
@export var solid := true

func _ready() -> void:
	_rebuild()
	if Engine.is_editor_hint():
		set_notify_local_transform(true)
	elif solid:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
		add_child(body)

func _notification(what: int) -> void:
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and uv_mode == 1:
		_rebuild()

func _validate_property(property: Dictionary) -> void:
	if property.name == "mesh":
		property.usage = PROPERTY_USAGE_NONE  # ginagawa sa pagbukas, hindi sine-save

func _uv(axis: int, p: Vector3) -> Vector2:
	if uv_mode == 1:
		p += position
	elif uv_mode == 2:
		var seed_v := position * 3.7
		var u_axis := (axis + 1) % 3
		var v_axis := (axis + 2) % 3
		if size[u_axis] > size[v_axis]:
			var tmp := u_axis
			u_axis = v_axis
			v_axis = tmp
		return Vector2(p[u_axis] + seed_v.x + seed_v.z + axis * 0.31, p[v_axis] + seed_v.y)
	match axis:
		0: return Vector2(p.z, -p.y)
		1: return Vector2(p.x, p.z)
	return Vector2(p.x, -p.y)

func _rebuild() -> void:
	if not is_inside_tree():
		return
	if not Engine.is_editor_hint() and Settings.mobile and _split():
		return
	mesh = _build(size, Vector3.ZERO)

## Sa telepono, 8 ilaw lang kada mesh ang iginuguhit. Kaya ang mahahabang pader at sahig ay hinahati,
## para bawat piraso ay may sariling listahan ng malalapit na ilaw.
func _split() -> bool:
	var a := size.max_axis_index()
	var pieces := ceili(size[a] / 3.4)
	if bevel > 0.0 or pieces < 2:
		return false
	var rows := 1
	var a2 := (a + 1) % 3 if size[(a + 1) % 3] > size[(a + 2) % 3] else (a + 2) % 3
	rows = ceili(size[a2] / 3.8)
	var one := size
	one[a] /= pieces
	one[a2] /= rows
	for i in pieces:
		for k in rows:
			var at := Vector3.ZERO
			at[a] = (i + 0.5) * one[a] - size[a] * 0.5
			at[a2] = (k + 0.5) * one[a2] - size[a2] * 0.5
			var m := MeshInstance3D.new()
			m.mesh = _build(one, at)
			m.material_override = material_override
			m.cast_shadow = cast_shadow
			m.layers = layers
			add_child(m)
	return true

func _build(box: Vector3, at: Vector3) -> ArrayMesh:
	var h := box * 0.5
	var b := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.98)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var tans := PackedFloat32Array()
	for a in 3:
		for c in 8:
			var s := Vector3(1 if c & 1 else -1, 1 if c & 2 else -1, 1 if c & 4 else -1)
			var p := s * (h - Vector3.ONE * b)
			p[a] = s[a] * h[a]
			p += at
			var n := Vector3.ZERO
			n[a] = s[a]
			verts.append(p)
			norms.append(n)
			uvs.append(_uv(a, p))
			# direksyon ng +U at +V para sa normal map
			var du := Vector3.ZERO
			var dv := Vector3.ZERO
			for k in 3:
				var e := Vector3.ZERO
				e[k] = 1.0
				var d := _uv(a, p + e * 0.01) - _uv(a, p)
				du[k] = d.x
				dv[k] = d.y
			du = du.normalized()
			tans.append_array([du.x, du.y, du.z, 1.0 if n.cross(du).dot(-dv) > 0.0 else -1.0])
	var idx := PackedInt32Array()
	var tri := func(i: int, j: int, k: int) -> void:
		var out: Vector3 = norms[i] + norms[j] + norms[k]
		if (verts[j] - verts[i]).cross(verts[k] - verts[i]).dot(out) > 0.0:
			idx.append_array([i, k, j])
		else:
			idx.append_array([i, j, k])
	for a in 3:
		var u := 1 << ((a + 1) % 3)
		var v := 1 << ((a + 2) % 3)
		for s in 2:
			var c0: int = a * 8 + (s << a)
			tri.call(c0, c0 + u, c0 + u + v)
			tri.call(c0, c0 + u + v, c0 + v)
			# gilid na kahanay ng axis `a`
			if b > 0.0:
				for q in 2:
					var c1: int = (s * u) + (q * v)
					var fa := ((a + 1) % 3) * 8
					var fb := ((a + 2) % 3) * 8
					var e := 1 << a
					tri.call(fa + c1, fa + c1 + e, fb + c1 + e)
					tri.call(fa + c1, fb + c1 + e, fb + c1)
	if b > 0.0:
		for c in 8:
			tri.call(c, 8 + c, 16 + c)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TANGENT] = tans
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
