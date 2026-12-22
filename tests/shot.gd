extends Node3D
## Kumukuha ng litrato ng hotel. Gamit: godot --path . res://tests/shot.tscn -- out_dir quality pangalan:x,y,z:tx,ty,tz[:fov] ...
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var hotel: Node3D = load("res://scenes/hotel.tscn").instantiate()
	add_child(hotel)
	hotel.lights("emergency", 0.0)
	var we := WorldEnvironment.new()
	we.environment = load("res://assets/environment.tres").duplicate()
	add_child(we)
	Settings.quality = int(a[1])
	Settings.apply_environment(we.environment)
	var cam := Camera3D.new()
	cam.near = 0.03
	add_child(cam)
	cam.make_current()
	for s in a.slice(2):
		var p := s.split(":")
		var v := func(t: String) -> Vector3: var f := t.split_floats(","); return Vector3(f[0], f[1], f[2])
		cam.look_at_from_position(v.call(p[1]), v.call(p[2]))
		cam.fov = float(p[3]) if p.size() > 3 else 68.0
		var t0 := Time.get_ticks_msec()
		var n := 40 if Settings.quality == 2 else 14
		for i in n:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0] + "/" + p[0] + ".png")
		print(p[0], "  ", (Time.get_ticks_msec() - t0) / n, " ms/frame")
	get_tree().quit()
