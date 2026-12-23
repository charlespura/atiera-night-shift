class_name ParolIlaw
extends LightFixture
## Parol o Christmas lights: shader ang nagpapakurap, pero sumusunod pa rin sa `level` ng zone.

func _apply() -> void:
	super()
	for m: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		if m.material_override is ShaderMaterial:
			(m.material_override as ShaderMaterial).set_shader_parameter("level", level)

func _ready() -> void:
	for m: MeshInstance3D in find_children("Parol*", "MeshInstance3D", true, false):
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/parol.gdshader")
		m.material_override = s
	super()
