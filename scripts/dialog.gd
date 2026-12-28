extends CanvasLayer
## Kotak dialog ala game bertani: teks muncul per huruf sambil "ngomong".

signal line_started(who: String, mood: String)
signal finished

const CHARS_PER_SEC := 34.0

var active := false
var _lines: Array = []
var _index := 0
var _shown := 0.0
var _blipped := 0

var _box := Panel.new()
var _face := TextureRect.new()
var _name := Label.new()
var _text := Label.new()
var _next := Label.new()
var _voice := AudioStreamPlayer.new()

func _ready() -> void:
	layer = 5
	_box.position = Vector2(24, 240)
	_box.size = Vector2(592, 108)
	add_child(_box)
	_face.position = Vector2(12, 14)
	_face.size = Vector2(64, 80)
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_box.add_child(_face)
	_name.position = Vector2(92, 8)
	_box.add_child(_name)
	_text.position = Vector2(92, 34)
	_text.size = Vector2(480, 68)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(_text)
	_next.text = "v"
	_next.position = Vector2(566, 82)
	_box.add_child(_next)
	add_child(_voice)
	visible = false

func play(lines: Array) -> void:
	_lines = lines
	_index = 0
	active = true
	visible = true
	_show_line()

func advance() -> void:
	if not active:
		return
	if _shown < _text.text.length():
		_shown = _text.text.length()
		return
	_index += 1
	if _index < _lines.size():
		_show_line()
	else:
		active = false
		visible = false
		finished.emit()

func _show_line() -> void:
	var line: Array = _lines[_index]
	var mind: bool = line[0] == "mind"
	_text.text = line[1]
	_text.visible_characters = 0
	_shown = 0.0
	_blipped = 0
	_name.text = "Isi kepala Leo" if mind else "Leo"
	_name.add_theme_color_override("font_color", Color("9b8cf0") if mind else Color("ffcf6b"))
	var atlas := AtlasTexture.new()
	atlas.atlas = preload("res://assets/sprites/leo.png")
	atlas.region = Rect2(0, 0, 24, 20)
	_face.texture = atlas
	_face.modulate = Color(0.45, 0.38, 0.75) if mind else Color.WHITE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1d1830") if mind else Color("3a2a24")
	style.border_color = Color("6a5ab8") if mind else Color("d9a55c")
	style.set_border_width_all(4)
	_box.add_theme_stylebox_override("panel", style)
	_voice.stream = preload("res://assets/sounds/blip_mind.wav") if mind else preload("res://assets/sounds/blip_leo.wav")
	line_started.emit(line[0], line[2])

func _process(delta: float) -> void:
	if not active:
		return
	var total := _text.text.length()
	_shown = minf(_shown + CHARS_PER_SEC * delta, total)
	_text.visible_characters = int(_shown)
	_next.visible = _shown >= total
	if _shown < total and int(_shown) >= _blipped + 2:
		_blipped = int(_shown)
		if _text.text[_blipped - 1] not in [" ", "."]:
			_voice.pitch_scale = randf_range(0.88, 1.15)
			_voice.play()
