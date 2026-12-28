extends CanvasLayer
## Layar judul: pantai senja, Leo, dan bayangan isi kepalanya di langit. Sentuh, atau panah + Enter.

signal chosen(choice: String)  # "continue" atau "new"

const Screen := preload("res://scripts/screen.gd")
const BG := preload("res://assets/sprites/title_bg.png")
const LOGO := preload("res://assets/sprites/title_logo.png")
const SUB := preload("res://assets/sprites/title_sub.png")
const LEO := preload("res://assets/sprites/leo.png")
const FIRE := Vector2(236, 320)  # api unggun di koordinat rancangan

## Bisikan dan jawabannya, bergantian di langit.
const WHISPERS := [
	["Yakin bisa?", "...Liat aja."],
	["Pulang aja, deh.", "Nggak. Belum."],
	["Lo sendirian.", "Ya udah, mulai dari gue."],
	["Gagal lagi, nanti.", "Ya ulang lagi."],
]

var open := false
var _has_save := false
var _confirm := false  # tanya dulu sebelum menimpa simpanan
var _selected := 0
var _time := 0.0
var _pad := Node2D.new()

func _ready() -> void:
	layer = 8
	visible = false
	_pad.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_pad)
	_pad.draw.connect(_draw_menu)

func show_menu(has_save: bool) -> void:
	_has_save = has_save
	_confirm = false
	_selected = 0
	_time = 0.0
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
	return Rect2(380, 206 + i * 52, 224, 42)

func _process(delta: float) -> void:
	if open:
		_time += delta
		offset = Screen.pad(self)
		_pad.queue_redraw()

func _text(text: String, pos: Vector2, width: float, size: int, color := Color.WHITE) -> void:
	var font := ThemeDB.fallback_font
	_pad.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, 5, Color(0.12, 0.06, 0.16, color.a))
	_pad.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)

func _draw_menu() -> void:
	var full := Screen.full(self)
	_pad.draw_rect(full, Color("14103a"))
	# pemandangan, diperbesar 2x (lebih kalau layarnya sangat lebar) dan menempel di bawah
	var zoom := maxf(2.0, maxf(full.size.x / BG.get_width(), full.size.y / BG.get_height()))
	var size := BG.get_size() * zoom
	var origin := Vector2(320 - size.x / 2.0, full.end.y - size.y)
	_pad.draw_texture_rect(BG, Rect2(origin, size), false)
	_draw_mind()
	_draw_sea(origin, zoom)
	_draw_fire()
	# judul mengambang pelan
	var bob := roundf(sin(_time * 1.6) * 3.0)
	_pad.draw_texture(LOGO, Vector2(320 - LOGO.get_width() / 2.0, 22 + bob).floor())
	_pad.draw_texture(SUB, Vector2(320 - SUB.get_width() / 2.0, 72 + bob).floor())
	_draw_buttons(full)

## Bayangan raksasa kepala Leo di langit, dengan mata menyala dan bisikannya.
func _draw_mind() -> void:
	var head := Rect2(18, 96 + sin(_time * 0.8) * 3.0, 168, 154)
	var breath := 0.55 + 0.12 * sin(_time * 0.9)
	_pad.draw_circle(head.get_center(), 86, Color(0.3, 0.15, 0.6, 0.16))
	_pad.draw_texture_rect_region(LEO, head, Rect2(0, 4, 48, 44), Color(0.36, 0.2, 0.72, breath))
	var pair: Array = WHISPERS[int(_time / 6.0) % WHISPERS.size()]
	var t := fposmod(_time, 6.0)
	var whisper := clampf(t - 0.4, 0.0, 1.0) * clampf(5.6 - t, 0.0, 1.0)
	var answer := clampf(t - 2.2, 0.0, 1.0) * clampf(5.6 - t, 0.0, 1.0)
	if whisper > 0.0:
		_text(pair[0], Vector2(150, 140 + sin(_time * 2.0) * 2.0), 210, 17, Color(0.85, 0.76, 1.0, whisper))
	if answer > 0.0:
		_text(pair[1], Vector2(130, 268), 220, 16, Color(1.0, 0.86, 0.55, answer))

## Kilau matahari di air dan kunang-kunang.
func _draw_sea(origin: Vector2, zoom: float) -> void:
	for i in 14:
		var y := origin.y + (119 + i * 3.6) * zoom
		var wide := (8.0 + i * 1.6) * zoom * (0.6 + 0.4 * sin(_time * 2.4 + i * 1.7))
		var x := origin.x + 232 * zoom + sin(_time * 1.3 + i) * 5.0 * zoom
		_pad.draw_rect(Rect2(x - wide / 2.0, y, wide, zoom), Color(1.0, 0.82, 0.55, 0.75 - i * 0.045))
	for i in 16:
		var p := Vector2(40 + fposmod(i * 83.0 + _time * (6 + i % 4), 590.0), 210 + fposmod(i * 47.0, 130.0) + sin(_time * 1.5 + i) * 9.0)
		var glow := 0.5 + 0.5 * sin(_time * 3.0 + i * 2.0)
		_pad.draw_rect(Rect2(p, Vector2(2, 2)), Color(1.0, 0.95, 0.55, glow))

func _draw_fire() -> void:
	_pad.draw_circle(FIRE, 30.0 + sin(_time * 9.0) * 3.0, Color(1.0, 0.55, 0.2, 0.13))
	_pad.draw_circle(FIRE, 17.0, Color(1.0, 0.6, 0.2, 0.16))
	for i in 3:
		var h := 14.0 + sin(_time * (8.0 + i * 3.0) + i * 2.0) * 5.0 + (6.0 if i == 1 else 0.0)
		var x := FIRE.x - 8 + i * 8
		_pad.draw_colored_polygon(PackedVector2Array([Vector2(x - 5, FIRE.y + 6), Vector2(x, FIRE.y + 6 - h), Vector2(x + 5, FIRE.y + 6)]),
			Color("ffd45a") if i == 1 else Color("f27a35"))
	_pad.draw_rect(Rect2(FIRE.x - 14, FIRE.y + 5, 28, 5), Color("42222e"))

func _draw_buttons(full: Rect2) -> void:
	var options := _options()
	if _confirm:
		_text("Simpanan lama bakal hilang. Yakin?", Vector2(380, 196), 224, 13, Color("ffb09a"))
	for i in options.size():
		var rect := _rect(i)
		var picked := i == _selected
		var style := StyleBoxFlat.new()
		style.bg_color = Color("ffd796") if picked else Color(0.16, 0.09, 0.2, 0.86)
		style.border_color = Color("8a4b22") if picked else Color("d98a3d")
		style.set_border_width_all(3)
		style.set_corner_radius_all(10)
		style.shadow_color = Color(0, 0, 0, 0.35)
		style.shadow_size = 3
		_pad.draw_style_box(style, rect)
		_pad.draw_string(ThemeDB.fallback_font, rect.position + Vector2(0, 28), options[i][1],
			HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 18, Color("4a2a18") if picked else Color("ffe9c4"))
		if picked:
			var x := rect.position.x - 12 + sin(_time * 5.0) * 2.0
			_pad.draw_colored_polygon(PackedVector2Array([Vector2(x, rect.get_center().y - 7), Vector2(x + 8, rect.get_center().y), Vector2(x, rect.get_center().y + 7)]), Color("ffd796"))
	_text("PC: panah jalan, A ambil, S lari/lompat, E menu, +/- zoom", Vector2(0, full.end.y - 6), 640, 11, Color(1, 0.93, 0.85, 0.75))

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
