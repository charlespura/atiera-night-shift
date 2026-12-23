extends SceneTree
## Isinusulat ang lisensya ng Godot at ng mga kasama nito. Kailangang kasama ito sa installer.
func _init() -> void:
	var f := FileAccess.open("res://build/LICENSES.txt", FileAccess.WRITE)
	f.store_string("ATIERA: Night Shift\nCopyright (c) 2026 Charles Pura\n\n" + FileAccess.get_file_as_string("res://CREDITS.md") + "\n\n==== GODOT ENGINE ====\n\n" + Engine.get_license_text() + "\n\n==== THIRD-PARTY COMPONENTS IN GODOT ====\n\n")
	for c in Engine.get_copyright_info():
		f.store_string(c.name + "\n")
		for p in c.parts:
			f.store_string("  (c) " + "\n  (c) ".join(p.copyright) + "\n  License: " + p.license + "\n")
		f.store_string("\n")
	var l := Engine.get_license_info()
	for k in l:
		f.store_string("\n---- " + k + " ----\n\n" + l[k] + "\n")
	for n in ["marcellus", "inter", "share-tech-mono"]:
		f.store_string("\n---- Font: " + n + " ----\n\n" + FileAccess.get_file_as_string("res://assets/fonts/LICENSE-%s.txt" % n) + "\n")
	quit()
