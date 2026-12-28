extends CanvasLayer
## Bagian dalam tenda. Waktu berhenti selama Leo di sini (main.gd hanya memajukan waktu saat "play").

signal left

const FLOOR := Rect2(178, 160, 284, 136)
const DOOR := Vector2(320, 298)
const BED := Vector2(212, 188)
const SPEED := 90.0
# dimuat di awal: gambar harus tetap ada di memori selama dipakai
const ROOM := preload("res://assets/sprites/tent_room.png")
const MAT := preload("res://assets/sprites/mat.png")
const LAMP := preload("res://assets/sprites/lamp.png")

const Screen := preload("res://scripts/screen.gd")
var game: Node
var open := false

var _room := Node2D.new()
var _leo := Sprite2D.new()
var _facing := 1
var _walk := 0.0
var _time := 0.0

func _ready() -> void:
	layer = 3
	visible = false
	add_child(_room)
	_room.draw.connect(_draw_room)
	_leo.texture = load("res://assets/sprites/leo.png")
	_leo.hframes = 17
	_leo.vframes = 4
	_leo.offset = Vector2(0, -32)
	_leo.scale = Vector2(1.5, 1.5)
	add_child(_leo)

func enter() -> void:
	open = true
	visible = true
	_facing = 1
	_leo.position = DOOR + Vector2(0, -46)
	_leo.frame = _facing * 17

func near_bed() -> bool:
	return _leo.position.distance_to(BED) < 58

func near_door() -> bool:
	return _leo.position.distance_to(DOOR) < 34

func leave() -> void:
	open = false
	visible = false
	left.emit()

func _draw_room() -> void:
	_room.draw_rect(Screen.full(self), Color("0e0a12"))
	_room.draw_texture_rect(ROOM, Rect2(0, 0, 640, 360), false)
	_room.draw_texture_rect(MAT, Rect2(178, 148, 64, 84), false)
	var lamp := Vector2(424, 148)
	for i in 4:
		_room.draw_circle(lamp + Vector2(20, 26), 22.0 + i * 16.0 + sin(_time * 5.0) * 1.5, Color(1.0, 0.8, 0.4, 0.07))
	_room.draw_texture_rect(LAMP, Rect2(lamp, Vector2(40, 48)), false)
	# tanda waktu berhenti
	_room.draw_rect(Rect2(312, 8, 6, 16), Color("ffd796"))
	_room.draw_rect(Rect2(323, 8, 6, 16), Color("ffd796"))

func _process(delta: float) -> void:
	_time += delta
	if open:
		offset = Screen.pad(self)
		_room.queue_redraw()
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
		_walk = fposmod(_walk + delta * 1.6, 1.0)
		_leo.frame = _facing * 17 + 1 + int(_walk * 8) % 8
	else:
		_leo.frame = _facing * 17
	game.hud.hint = ["A", "sleep"] if near_bed() else (["A", "tent"] if near_door() else [])
