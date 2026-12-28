extends CanvasLayer
## Analog tetap di kiri, tombol A (ambil) dan B (lari/lompat) di kanan.
## Mouse juga bisa (disimulasikan jadi sentuhan).

signal pressed(button: String)  # "a", "b", atau "" (tap biasa)

const BUTTON_R := 30.0

const STICK_R := 44.0
var stick_pos := Vector2(76, 284)
var buttons := {"a": Vector2(584, 268), "b": Vector2(512, 310)}
var controls := true  # false: tidak digambar, tapi ketukan tetap terbaca
var direction := Vector2.ZERO
var b_held := false
var _stick_finger := -1
var _b_finger := -1
var _knob := Vector2.ZERO
var _pad := Node2D.new()

func _ready() -> void:
	layer = 6
	add_child(_pad)
	_pad.draw.connect(_draw_pad)

func _process(_delta: float) -> void:
	var view := get_viewport().get_visible_rect().size
	stick_pos = Vector2(76, view.y - 76)
	buttons = {"a": view - Vector2(56, 92), "b": view - Vector2(128, 50)}
	_pad.queue_redraw()

func _draw_pad() -> void:
	if not controls:
		return
	_pad.draw_circle(stick_pos, STICK_R, Color(0, 0, 0, 0.3))
	_pad.draw_arc(stick_pos, STICK_R, 0, TAU, 40, Color(1, 1, 1, 0.6), 2.0)
	_pad.draw_circle(stick_pos + _knob, 19, Color(1, 1, 1, 0.7))
	for key in buttons:
		var pos: Vector2 = buttons[key]
		var held: bool = key == "b" and b_held
		_pad.draw_circle(pos, BUTTON_R, Color(1, 1, 1, 0.35) if held else Color(0, 0, 0, 0.35))
		_pad.draw_arc(pos, BUTTON_R, 0, TAU, 32, Color(1, 1, 1, 0.7), 2.0)
		_pad.draw_string(ThemeDB.fallback_font, pos + Vector2(-8, 9), key.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 26)

func _button_at(pos: Vector2) -> String:
	for key in buttons:
		if pos.distance_to(buttons[key]) <= BUTTON_R * 1.2:
			return key
	return ""

## Lepas semua sentuhan, misalnya saat menu dibuka.
func release() -> void:
	_stick_finger = -1
	_b_finger = -1
	b_held = false
	_knob = Vector2.ZERO
	direction = Vector2.ZERO
	_pad.queue_redraw()

func _move_stick(pos: Vector2) -> void:
	_knob = (pos - stick_pos).limit_length(STICK_R)
	direction = _knob / STICK_R if _knob.length() > 9 else Vector2.ZERO

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			var button := _button_at(event.position)
			if button == "b":
				_b_finger = event.index
				b_held = true
			elif button == "" and _stick_finger == -1 and event.position.distance_to(stick_pos) <= STICK_R * 1.8:
				_stick_finger = event.index
				_move_stick(event.position)
			pressed.emit(button)
		else:
			if event.index == _stick_finger:
				_stick_finger = -1
				_knob = Vector2.ZERO
				direction = Vector2.ZERO
			if event.index == _b_finger:
				_b_finger = -1
				b_held = false
		_pad.queue_redraw()
	elif event is InputEventScreenDrag and event.index == _stick_finger:
		_move_stick(event.position)
		_pad.queue_redraw()
