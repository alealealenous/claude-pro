extends Node2D
## Tes gerak karakter di Godot: tahan/seret layar (atau tombol panah) untuk jalan.

const WALK := 60.0
const WALK_SIDE := 42.0  # jalan kanan-kiri lebih pelan
const RUN := 120.0
const CHARS := {"Leo": preload("res://ale.tres"), "Ode": preload("res://ode.tres"), "Sam": preload("res://sam.tres"), "Thea": preload("res://thea.tres")}

@onready var body: CharacterBody2D = $Karakter
@onready var sprite: AnimatedSprite2D = $Karakter/AnimatedSprite2D

var who := "Leo"
var running := false
var picking := false
var facing := "down"
var held := false
var target := Vector2.ZERO
var title: Label


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("e8cf96"))
	var ui := CanvasLayer.new()
	add_child(ui)
	var bar := HBoxContainer.new()
	bar.position = Vector2(10, 10)
	bar.add_theme_constant_override("separation", 8)
	ui.add_child(bar)
	for item in [["Ganti", _swap], ["Lari", _toggle_run], ["Ambil", _pick]]:
		var button := Button.new()
		button.text = item[0]
		button.custom_minimum_size = Vector2(84, 40)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(item[1])
		bar.add_child(button)
	title = Label.new()
	title.position = Vector2(10, 56)
	title.add_theme_color_override("font_color", Color("3a2b3a"))
	ui.add_child(title)
	sprite.animation_finished.connect(func() -> void: picking = false)
	_label()


func _swap() -> void:
	who = CHARS.keys()[(CHARS.keys().find(who) + 1) % CHARS.size()]
	sprite.sprite_frames = CHARS[who]
	picking = false
	sprite.play("idle_" + facing)
	_label()


func _toggle_run() -> void:
	running = not running
	_label()


func _pick() -> void:
	picking = true
	sprite.play("pick_" + facing)


func _label() -> void:
	title.text = "%s - %s. Tahan layar buat jalan." % [who, "lari" if running else "jalan"]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		held = event.pressed
		target = event.position
	elif event is InputEventMouseMotion and held:
		target = event.position


func _physics_process(_delta: float) -> void:
	if picking:
		return
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if held:
		var to := target - body.position
		direction = to.normalized() if to.length() > 6.0 else Vector2.ZERO
	var side := absf(direction.x) >= absf(direction.y)
	body.velocity = direction * (RUN if running else (WALK_SIDE if side else WALK))
	body.move_and_slide()
	if direction == Vector2.ZERO:
		sprite.play("idle_" + facing)
		return
	if absf(direction.x) >= absf(direction.y):
		facing = "right" if direction.x > 0 else "left"
	else:
		facing = "down" if direction.y > 0 else "up"
	sprite.play(("run_" if running else "walk_") + facing)
