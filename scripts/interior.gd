extends CanvasLayer
## Bagian dalam tenda. Waktu berhenti selama Leo di sini (main.gd hanya memajukan waktu saat "play").

signal left

const FLOOR := Rect2(176, 150, 288, 130)
const DOOR := Vector2(320, 278)
const SPEED := 90.0

var game: Node
var open := false

var _room := Node2D.new()
var _leo := Sprite2D.new()
var _facing := 1
var _walk := 0.0

func _ready() -> void:
	layer = 3
	visible = false
	add_child(_room)
	_room.draw.connect(_draw_room)
	_leo.texture = load("res://assets/sprites/leo.png")
	_leo.hframes = 13
	_leo.vframes = 4
	_leo.offset = Vector2(0, -32)
	_leo.scale = Vector2(1.5, 1.5)
	add_child(_leo)

func enter() -> void:
	open = true
	visible = true
	_facing = 1
	_leo.position = DOOR + Vector2(0, -46)
	_leo.frame = _facing * 13

func near_door() -> bool:
	return _leo.position.distance_to(DOOR) < 34

func leave() -> void:
	open = false
	visible = false
	left.emit()

func _draw_room() -> void:
	_room.draw_rect(Rect2(0, 0, 640, 360), Color("140f1c"))
	# dinding kain tenda
	_room.draw_colored_polygon(PackedVector2Array([Vector2(110, 300), Vector2(320, 30), Vector2(530, 300)]), Color("5d8a48"))
	_room.draw_colored_polygon(PackedVector2Array([Vector2(320, 30), Vector2(530, 300), Vector2(420, 300)]), Color("4a743c"))
	for x in [-120, -60, 60, 120]:
		_room.draw_line(Vector2(320, 36), Vector2(320 + x, 150), Color("74a45a"), 2.0)
	_room.draw_line(Vector2(320, 30), Vector2(320, 150), Color("96683e"), 6.0)
	# lantai tanah
	_room.draw_colored_polygon(PackedVector2Array([Vector2(160, 148), Vector2(480, 148), Vector2(530, 300), Vector2(110, 300)]), Color("b08a58"))
	# alas tidur dari daun
	_room.draw_rect(Rect2(182, 172, 92, 52), Color("7fae52"))
	_room.draw_rect(Rect2(182, 172, 24, 52), Color("e8d096"))
	for i in 6:
		_room.draw_line(Vector2(212 + i * 10, 176), Vector2(220 + i * 10, 220), Color("5a8c3c"), 2.0)
	# lentera
	_room.draw_circle(Vector2(430, 176), 34, Color(1.0, 0.82, 0.4, 0.18))
	_room.draw_rect(Rect2(422, 168, 16, 20), Color("ffd36b"))
	_room.draw_rect(Rect2(420, 164, 20, 5), Color("6a4630"))
	_room.draw_rect(Rect2(420, 187, 20, 5), Color("6a4630"))
	# pintu keluar
	_room.draw_rect(Rect2(288, 290, 64, 12), Color("e8d096"))
	# tanda waktu berhenti
	_room.draw_rect(Rect2(312, 12, 6, 18), Color("ffd796"))
	_room.draw_rect(Rect2(323, 12, 6, 18), Color("ffd796"))

func _process(delta: float) -> void:
	if not open or game.state != "inside":
		return
	var dir: Vector2 = game.touch.direction
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_UP)))
	if keys != Vector2.ZERO:
		dir = keys.normalized()
	if dir != Vector2.ZERO:
		var next := _leo.position + dir.normalized() * SPEED * delta
		_leo.position = next.clamp(FLOOR.position, FLOOR.end)
		if absf(dir.x) > absf(dir.y):
			_facing = 3 if dir.x > 0 else 2
		else:
			_facing = 0 if dir.y > 0 else 1
		_walk = fposmod(_walk + delta * 1.8, 1.0)
		_leo.frame = _facing * 13 + 1 + int(_walk * 6) % 6
	else:
		_leo.frame = _facing * 13
	game.hud.hint = ["A", "tent"] if near_door() else []
