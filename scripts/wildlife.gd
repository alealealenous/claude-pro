extends Node
## Hiasan hidup: burung yang kabur kalau didekati, ikan melompat, kepiting keluar lubang.

var world: Node2D
var leo: Node2D
var shore_y := 0.0
var map_w := 0.0
var holes: Array[Vector2] = []

var _birds: Array = []
var _crabs: Array = []
var _fish_wait := 1.0
var _time := 0.0
var _splash := AudioStreamPlayer2D.new()

func setup() -> void:
	_splash.stream = load("res://assets/sounds/splash.wav")
	_splash.volume_db = -8
	_splash.max_distance = 300
	world.add_child(_splash)
	for i in 14:
		var bird := _sprite("bird", 2)
		bird.position = _random_beach()
		_birds.append({"node": bird, "fly": Vector2.ZERO, "wait": 0.0})
	for hole_pos in holes:
		var hole := _sprite("hole", 1)
		hole.position = hole_pos
		var crab := _sprite("crab", 2)
		crab.position = hole_pos
		crab.visible = false
		_crabs.append({"node": crab, "home": hole_pos, "phase": randf() * 6.0})

func _sprite(tex: String, frames: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/sprites/%s.png" % tex)
	s.hframes = frames
	s.offset = Vector2(0, -s.texture.get_height() / 2.0)
	world.add_child(s)
	return s

func _random_beach() -> Vector2:
	return Vector2(randf_range(40, map_w - 40), randf_range(shore_y - 260, shore_y - 20))

func _process(delta: float) -> void:
	_time += delta
	for b in _birds:
		var node: Sprite2D = b.node
		if b.fly != Vector2.ZERO:
			node.position += b.fly * delta
			node.frame = int(_time * 12) % 2
			node.modulate.a -= delta * 0.5
			if node.modulate.a <= 0:
				b.fly = Vector2.ZERO
				b.wait = randf_range(6, 14)
				node.visible = false
		elif b.wait > 0:
			b.wait -= delta
			if b.wait <= 0:
				node.position = _random_beach()
				node.modulate.a = 1.0
				node.visible = true
		elif node.position.distance_to(leo.position) < 48:
			var away: float = signf(node.position.x - leo.position.x + 0.1)
			b.fly = Vector2(away * 60, -70)
			node.flip_h = away > 0
		else:
			node.frame = 1 if fmod(_time + node.position.x, 3.0) < 0.15 else 0
	for c in _crabs:
		var node: Sprite2D = c.node
		var t: float = fmod(_time + c.phase, 8.0)
		node.visible = t < 4.0 and c.home.distance_to(leo.position) > 34
		node.position = c.home + Vector2(sin(t * PI / 2.0) * 18, 1)
		node.frame = int(_time * 8) % 2
	_fish_wait -= delta
	if _fish_wait <= 0:
		_fish_wait = randf_range(0.6, 1.8)
		_jump_fish()

func _jump_fish() -> void:
	var start := Vector2(clampf(leo.position.x + randf_range(-130, 130), 20, map_w - 40), shore_y + randf_range(20, 60))
	var fish := _sprite("fish", 1)
	fish.position = start
	var dir := 1.0 if randf() < 0.5 else -1.0
	fish.flip_h = dir > 0
	var arc := func(t: float) -> void:
		fish.position = start + Vector2(dir * 26 * t, -sin(t * PI) * 22)
		fish.rotation = dir * (t - 0.5) * 2.0
	var tween := fish.create_tween()
	tween.tween_method(arc, 0.0, 1.0, 0.7)
	await tween.finished
	_splash.position = fish.position
	_splash.play()
	fish.texture = load("res://assets/sprites/splash.png")
	fish.rotation = 0
	await get_tree().create_timer(0.25).timeout
	fish.queue_free()
