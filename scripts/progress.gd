class_name Progress
## Aling gabi na ang natapos. Naka-save sa user://progress.cfg

static var path := "user://progress.cfg"   # pinapalitan ng test para hindi magalaw ang totoong save
const NIGHTS := 3     # ilan ang gabi

static func _open() -> ConfigFile:
	var c := ConfigFile.new()
	c.load(path)
	return c

static func finished() -> int:
	return clampi(int(_open().get_value("v", "finished", 0)), 0, NIGHTS)

static func finish(n: int) -> void:
	if n > finished():
		var c := _open()
		c.set_value("v", "finished", n)
		c.save(path)

## Mga wakas ng huling gabi na nakita na (1 at 2).
static func endings() -> Array:
	return _open().get_value("v", "endings", [])

static func see_ending(n: int) -> void:
	var e := endings()
	if not e.has(n):
		var c := _open()
		c.set_value("v", "endings", e + [n])
		c.save(path)
