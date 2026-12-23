class_name Progress
## Aling gabi na ang natapos. Naka-save sa user://progress.cfg

const PATH := "user://progress.cfg"
const NIGHTS := 2     # ilan na ang nagagawang gabi

static func finished() -> int:
	var c := ConfigFile.new()
	return clampi(int(c.get_value("v", "finished", 0)), 0, NIGHTS) if c.load(PATH) == OK else 0

static func finish(n: int) -> void:
	if n > finished():
		var c := ConfigFile.new()
		c.set_value("v", "finished", n)
		c.save(PATH)

static func unlocked(n: int) -> bool:
	return n <= finished() + 1 and n <= NIGHTS
