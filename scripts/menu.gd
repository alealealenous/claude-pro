extends CanvasLayer
## Layar awal: Lanjutkan atau Game Baru. Bisa diklik, disentuh, atau pakai panah + Enter.

signal chosen(choice: String)  # "continue" atau "new"

const Screen := preload("res://scripts/screen.gd")
var open := false
var _has_save := false
var _confirm := false  # tanya dulu sebelum menimpa simpanan
var _selected := 0
var _pad := Node2D.new()

func _ready() -> void:
	layer = 8
	visible = false
	add_child(_pad)
	_pad.draw.connect(_draw_menu)

func show_menu(has_save: bool) -> void:
	_has_save = has_save
	_confirm = false
	_selected = 0
	open = true
	visible = true
	_pad.queue_redraw()

func _options() -> Array:
	if _confirm:
		return [["back", "Batal"], ["new", "Ya, hapus dan mulai baru"]]
	if _has_save:
		return [["continue", "Lanjutkan"], ["ask", "Game Baru"]]
	return [["new", "Game Baru"]]

func _rect(i: int) -> Rect2:
	return Rect2(190, 176 + i * 52, 260, 40)

func _text(text: String, y: float, size: int, color := Color.WHITE) -> void:
	var font := ThemeDB.fallback_font
	_pad.draw_string_outline(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, 640, size, 6, Color("2b1e24"))
	_pad.draw_string(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, 640, size, color)

func _process(_delta: float) -> void:
	if open:
		offset = Screen.pad(self)
		_pad.queue_redraw()

func _draw_menu() -> void:
	_pad.draw_rect(Screen.full(self), Color(0.05, 0.06, 0.16, 0.6))
	_text("THE LITTLE PROOF", 84, 46, Color("ffcf6b"))
	_text("A War Within", 116, 20)
	if _confirm:
		_text("Simpanan lama bakal hilang. Yakin?", 156, 15, Color("ff9d8a"))
	var options := _options()
	for i in options.size():
		var rect := _rect(i)
		_pad.draw_rect(rect, Color("d9a55c") if i == _selected else Color("3a2a24"))
		_pad.draw_rect(rect, Color("d9a55c"), false, 3.0)
		_text(options[i][1], rect.position.y + 27, 18)
	_text("PC: panah jalan, A ambil, S lari/lompat, E menu", 340, 13)

func choose(id: String) -> void:
	if id == "ask" or id == "back":
		_confirm = id == "ask"
		_selected = 0
		_pad.queue_redraw()
		return
	open = false
	visible = false
	chosen.emit(id)

func _input(event: InputEvent) -> void:
	if not open:
		return
	var options := _options()
	if event is InputEventScreenTouch and event.pressed:
		get_viewport().set_input_as_handled()
		for i in options.size():
			if _rect(i).has_point(event.position - offset):
				choose(options[i][0])
				return
	elif event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		if event.keycode in [KEY_UP, KEY_DOWN]:
			_selected = posmod(_selected + (1 if event.keycode == KEY_DOWN else -1), options.size())
			_pad.queue_redraw()
		elif event.keycode in [KEY_ENTER, KEY_SPACE, KEY_A]:
			choose(options[_selected][0])
