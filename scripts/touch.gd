extends CanvasLayer
## Joystick di kiri, tombol aksi di kanan. Mouse juga bisa (disimulasikan jadi sentuhan).

signal pressed(on_button: bool)

const BUTTON_POS := Vector2(570, 290)
const BUTTON_R := 34.0

var direction := Vector2.ZERO
var _finger := -1
var _origin := Vector2.ZERO
var _knob := Vector2.ZERO
var _pad := Node2D.new()

func _ready() -> void:
	layer = 4
	add_child(_pad)
	_pad.draw.connect(_draw_pad)

func _draw_pad() -> void:
	_pad.draw_circle(BUTTON_POS, BUTTON_R, Color(0, 0, 0, 0.35))
	_pad.draw_arc(BUTTON_POS, BUTTON_R, 0, TAU, 32, Color(1, 1, 1, 0.7), 2.0)
	_pad.draw_string(ThemeDB.fallback_font, BUTTON_POS + Vector2(-9, 9), "A", HORIZONTAL_ALIGNMENT_LEFT, -1, 28)
	if _finger != -1:
		_pad.draw_circle(_origin, 36, Color(0, 0, 0, 0.3))
		_pad.draw_circle(_origin + _knob, 15, Color(1, 1, 1, 0.65))

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			var on_button: bool = event.position.distance_to(BUTTON_POS) <= BUTTON_R * 1.4
			pressed.emit(on_button)
			if not on_button and event.position.x < 320 and _finger == -1:
				_finger = event.index
				_origin = event.position
		elif event.index == _finger:
			_release()
		_pad.queue_redraw()
	elif event is InputEventScreenDrag and event.index == _finger:
		_knob = (event.position - _origin).limit_length(36)
		direction = _knob / 36.0 if _knob.length() > 8 else Vector2.ZERO
		_pad.queue_redraw()

func _release() -> void:
	_finger = -1
	_knob = Vector2.ZERO
	direction = Vector2.ZERO
