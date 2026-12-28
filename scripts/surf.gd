extends Node2D
## Ombak yang naik ke pasir lalu surut. Suaranya mengeras saat sampai di pantai.

const PERIOD := 5.5
const REACH := 38.0

var leo: Node2D
var shore_y := 0.0
var map_w := 0.0

var _time := 0.0
var _level := 0.0  # 0 = surut, 1 = paling jauh ke pasir
var _wet := 0.0
var _crashed := false
var _bed := AudioStreamPlayer.new()
var _crash := AudioStreamPlayer.new()

func _ready() -> void:
	_bed.stream = load("res://assets/sounds/waves.wav")
	_bed.finished.connect(_bed.play)
	add_child(_bed)
	_bed.play()
	_crash.stream = load("res://assets/sounds/crash.wav")
	add_child(_crash)

func _process(delta: float) -> void:
	_time += delta
	var t := fmod(_time, PERIOD) / PERIOD
	if t < 0.4:
		_level = ease(t / 0.4, 0.5)
	elif t < 0.9:
		_level = 1.0 - ease((t - 0.4) / 0.5, 1.6)
	else:
		_level = 0.0
	_wet = maxf(_level, _wet - delta * 0.25)
	# makin dekat pantai, makin keras
	var near := clampf(1.0 - (shore_y - leo.position.y) / 360.0, 0.15, 1.0)
	_bed.volume_db = linear_to_db(near) - 16.0 + _level * 9.0
	if t >= 0.22 and t < 0.6:
		if not _crashed:
			_crashed = true
			_crash.volume_db = linear_to_db(near) + 1.0
			_crash.play()
	else:
		_crashed = false
	queue_redraw()

func _edge(level: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in int(map_w / 8.0) + 1:
		var x := i * 8.0
		var wobble := sin(x / 23.0 + _time * 1.7) * 3.0 + sin(x / 9.0 - _time * 2.3) * 1.2
		points.append(Vector2(x, shore_y - REACH * level + wobble * level))
	return points

func _area(level: float, color: Color) -> void:
	var edge := _edge(level)
	for i in edge.size() - 1:
		var bottom := shore_y + 6.0
		draw_colored_polygon(PackedVector2Array([edge[i], edge[i + 1], Vector2(edge[i + 1].x, bottom), Vector2(edge[i].x, bottom)]), color)

func _draw() -> void:
	if _wet > 0.05:
		_area(_wet, Color(0.45, 0.33, 0.2, 0.22))
	if _level <= 0.05:
		return
	_area(_level, Color(0.3, 0.62, 0.78, 0.72))
	var edge := _edge(_level)
	draw_polyline(edge, Color(0.95, 0.99, 1.0, 0.95), 3.0)
	var inner := _edge(_level * 0.6)
	draw_polyline(inner, Color(0.85, 0.95, 1.0, 0.45), 1.0)
