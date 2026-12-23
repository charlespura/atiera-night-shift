extends Node
## Lahat ng tunog. Sfx.play("click") para sa 2D, Sfx.at(node, "drip1") para may direksyon.

var _cache := {}
var _loops := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func stream(n: String, looped := false) -> AudioStream:
	var key := n + str(looped)
	if not _cache.has(key):
		var s: AudioStreamOggVorbis = load("res://assets/audio/%s.ogg" % n).duplicate()
		s.loop = looped
		_cache[key] = s
	return _cache[key]

func play(n: String, db := 0.0, pitch := 1.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream(n)
	p.volume_db = db
	p.pitch_scale = pitch
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	return p

func at(where: Node3D, n: String, db := 0.0, pitch := 1.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream(n)
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = 4.0
	p.max_distance = 45.0
	where.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	return p

## Paulit-ulit na tunog na may pinanggagalingan. Tawagin ang queue_free() para tumigil.
func at_loop(where: Node3D, n: String, db := 0.0, pitch := 1.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream(n, true)
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = 4.0
	p.max_distance = 45.0
	where.add_child(p)
	p.play()
	return p

## Paulit-ulit na tunog na may dahan-dahang pagpasok at paglabas.
func loop(n: String, db: float, fade := 2.0) -> void:
	var p: AudioStreamPlayer = _loops.get(n)
	if p == null:
		p = AudioStreamPlayer.new()
		p.stream = stream(n, true)
		p.volume_db = -60.0
		add_child(p)
		p.play()
		_loops[n] = p
	create_tween().tween_property(p, "volume_db", db, fade)

func stop_loop(n: String, fade := 1.5) -> void:
	if _loops.has(n):
		var p: AudioStreamPlayer = _loops[n]
		_loops.erase(n)
		var t := create_tween()
		t.tween_property(p, "volume_db", -60.0, fade)
		t.tween_callback(p.queue_free)

func stop_all_loops(fade := 1.0) -> void:
	for n in _loops.keys():
		stop_loop(n, fade)
