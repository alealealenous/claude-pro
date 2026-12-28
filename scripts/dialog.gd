extends CanvasLayer
## Kotak dialog: teks per huruf dengan intonasi, dan pilihan jawaban.
## Baris: [siapa, teks, ekspresi] atau ["choice", [{"text", "confidence", "then": [baris]}]].

signal line_started(who: String, mood: String)
signal picked(confidence: int)
signal finished

const Screen := preload("res://scripts/screen.gd")
const CHARS_PER_SEC := 34.0
const LEO := preload("res://assets/sprites/leo.png")
const PEOPLE := {
	"karu": ["Pak Karu", preload("res://assets/sprites/karu.png")],
	"sani": ["Bu Sani", preload("res://assets/sprites/sani.png")],
	"nilo": ["Nilo", preload("res://assets/sprites/nilo.png")],
}
const CHOICE_DELAY := 0.9  # supaya ketukan beruntun tidak langsung memilih

var active := false
var choosing := false
var _options: Array = []
var _selected := 0
var _choice_age := 0.0
var _lines: Array = []
var _index := 0
var _shown := 0.0
var _blipped := 0

var _box := Panel.new()
var _face := TextureRect.new()
var _name := Label.new()
var _text := Label.new()
var _next := Label.new()
var _choices := Node2D.new()
var _voice := AudioStreamPlayer.new()

func _ready() -> void:
	layer = 5
	_box.position = Vector2(24, 8)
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
	add_child(_choices)
	_choices.draw.connect(_draw_choices)
	add_child(_voice)
	visible = false

func play(lines: Array) -> void:
	_lines = lines.duplicate()
	_index = 0
	active = true
	visible = true
	offset = Vector2(Screen.pad(self).x, 0)
	_show_line()

func advance() -> void:
	if not active or choosing:
		return
	if _shown < _text.text.length():
		_shown = _text.text.length()
		return
	_step()

func _step() -> void:
	_index += 1
	if _index < _lines.size():
		_show_line()
	else:
		active = false
		visible = false
		finished.emit()

func pick(i: int) -> void:
	if not choosing or i < 0 or i >= _options.size():
		return
	var option: Dictionary = _options[i]
	choosing = false
	_choices.queue_redraw()
	var extra: Array = [["leo", option.text, "think"]] + option.get("then", [])
	for k in extra.size():
		_lines.insert(_index + 1 + k, extra[k])
	picked.emit(int(option.get("confidence", 0)))
	_step()

func _rect(i: int) -> Rect2:
	return Rect2(80, 128 + i * 46, 480, 40)

func _draw_choices() -> void:
	if not choosing:
		return
	for i in _options.size():
		var rect := _rect(i)
		var style := StyleBoxFlat.new()
		style.bg_color = Color("ffd796") if i == _selected else Color("eeb872")
		style.border_color = Color("8a4b22")
		style.set_border_width_all(3)
		style.set_corner_radius_all(8)
		_choices.draw_style_box(style, rect)
		_choices.draw_string(ThemeDB.fallback_font, rect.position + Vector2(14, 26), _options[i].text,
			HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 28, 15, Color("4a2a18"))

func _input(event: InputEvent) -> void:
	if not choosing:
		return
	if event is InputEventScreenTouch and event.pressed:
		if _choice_age > CHOICE_DELAY:
			for i in _options.size():
				if _rect(i).has_point(event.position - offset):
					get_viewport().set_input_as_handled()
					pick(i)
					return
	elif event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		if event.keycode in [KEY_UP, KEY_DOWN]:
			_selected = posmod(_selected + (1 if event.keycode == KEY_DOWN else -1), _options.size())
			_choices.queue_redraw()
		elif event.keycode in [KEY_A, KEY_SPACE, KEY_ENTER] and _choice_age > CHOICE_DELAY:
			pick(_selected)

func _show_line() -> void:
	var line: Array = _lines[_index]
	if line[0] == "choice":
		_options = line[1]
		_selected = 0
		_choice_age = 0.0
		choosing = true
		_next.visible = false
		_choices.queue_redraw()
		return
	var mind: bool = line[0] == "mind"
	_text.text = line[1]
	_text.visible_characters = 0
	_shown = 0.0
	_blipped = 0
	_name.text = "Isi kepala Leo" if mind else ("Leo" if line[0] == "leo" else PEOPLE[line[0]][0])
	_name.add_theme_color_override("font_color", Color("9b8cf0") if mind else Color("ffcf6b"))
	var atlas := AtlasTexture.new()
	atlas.atlas = PEOPLE[line[0]][1] if line[0] in PEOPLE else LEO
	atlas.region = Rect2(0, 4, 48, 44)
	_face.texture = atlas
	_face.modulate = Color(0.45, 0.38, 0.75) if mind else Color.WHITE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1d1830") if mind else Color("3a2a24")
	style.border_color = Color("6a5ab8") if mind else Color("d9a55c")
	style.set_border_width_all(4)
	_box.add_theme_stylebox_override("panel", style)
	_voice.stream = preload("res://assets/sounds/blip_mind.wav") if mind else preload("res://assets/sounds/blip_leo.wav")
	line_started.emit(line[0], line[2])

## Nada kalimat yang sedang diketik: naik untuk tanya, tinggi untuk seru, turun dan lambat untuk "...".
func _tone(at: int) -> Dictionary:
	var text := _text.text
	var start := at
	while start > 0 and not text[start - 1] in ".?!":
		start -= 1
	var end := at
	while end < text.length() - 1 and not text[end] in ".?!":
		end += 1
	var progress := float(at - start) / maxf(1.0, end - start)
	if text.substr(end, 3) == "..." or text.substr(maxi(0, at - 2), 3) == "...":
		return {"pitch": 0.9 - progress * 0.1, "speed": 0.55, "volume": -4.0}
	match text[end] if text.length() > 0 else ".":
		"?":
			return {"pitch": 0.95 + progress * progress * 0.45, "speed": 1.0, "volume": 0.0}
		"!":
			return {"pitch": 1.18 + progress * 0.08, "speed": 1.25, "volume": 3.0}
	return {"pitch": 1.05 - progress * 0.12, "speed": 1.0, "volume": 0.0}

func _process(delta: float) -> void:
	if not active:
		return
	if choosing:
		_choice_age += delta
		_choices.modulate.a = 1.0 if _choice_age > CHOICE_DELAY else 0.45
		return
	var total := _text.text.length()
	var tone := _tone(clampi(int(_shown), 0, maxi(0, total - 1)))
	_shown = minf(_shown + CHARS_PER_SEC * tone.speed * delta, total)
	_text.visible_characters = int(_shown)
	_next.visible = _shown >= total
	if _shown < total and int(_shown) >= _blipped + 2:
		_blipped = int(_shown)
		if _text.text[_blipped - 1] not in [" ", "."]:
			_voice.pitch_scale = tone.pitch * randf_range(0.95, 1.06)
			_voice.volume_db = tone.volume
			_voice.play()
