extends CanvasLayer
## Rekap malam: langit berbintang dan catatan hari ini. Jurnal dan debat tampil di atas layar ini.

signal closed

const Screen := preload("res://scripts/screen.gd")
const OK := Rect2(285, 296, 70, 34)

var open := false
var waiting := false  # menunggu tombol OK
var _title := ""
var _rows: Array = []  # [ikon, nama, angka]
var _time := 0.0
var _pad := Node2D.new()

func _ready() -> void:
	layer = 4
	visible = false
	add_child(_pad)
	_pad.draw.connect(_draw_night)

func show_summary(title: String, rows: Array) -> void:
	_title = title
	_rows = rows
	_time = 0.0
	open = true
	waiting = true
	visible = true

func ok() -> void:
	if not waiting:
		return
	waiting = false
	closed.emit()

func finish() -> void:
	open = false
	visible = false

func _input(event: InputEvent) -> void:
	if not waiting or _time < 0.6:
		return
	var tap: bool = event is InputEventScreenTouch and event.pressed and OK.grow(14).has_point(event.position - offset)
	var key: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_A, KEY_SPACE, KEY_ENTER]
	if tap or key:
		get_viewport().set_input_as_handled()
		ok()

func _process(delta: float) -> void:
	if not open:
		return
	_time += delta
	offset = Screen.pad(self)
	_pad.queue_redraw()

func _text(text: String, pos: Vector2, size: int, color := Color("4a2a18"), width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_pad.draw_string(ThemeDB.fallback_font, pos, text, align, width, size, color)

func _box(rect: Rect2, fill := Color("ffd796")) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = Color("8a4b22")
	style.set_border_width_all(3)
	style.set_corner_radius_all(6)
	_pad.draw_style_box(style, rect)

func _draw_night() -> void:
	var full := Screen.full(self)
	# langit bergradasi, bintang, bulan, dan ombak
	for i in 12:
		var color := Color("0b0a24").lerp(Color("5b2c86"), i / 11.0)
		_pad.draw_rect(Rect2(full.position.x, full.position.y + i * full.size.y / 12.0, full.size.x, full.size.y / 12.0 + 1), color)
	for i in 90:
		var p := full.position + Vector2(fposmod(i * 97.3, full.size.x), fposmod(i * 53.7, full.size.y * 0.7))
		var glow := 0.45 + 0.55 * sin(_time * 2.0 + i)
		_pad.draw_rect(Rect2(p, Vector2(2, 2)), Color(1, 1, 1, clampf(glow, 0.15, 1.0)))
	_pad.draw_circle(Vector2(full.end.x - 60, 46), 24, Color("f4f1e8"))
	_pad.draw_circle(Vector2(full.end.x - 68, 40), 5, Color("d8d4cc"))
	for layer_index in 2:
		var points := PackedVector2Array([Vector2(full.position.x, full.end.y)])
		var x := full.position.x
		while x <= full.end.x + 16:
			points.append(Vector2(x, 320 + layer_index * 16 + sin(x / 34.0 + _time * (0.8 + layer_index)) * 7.0))
			x += 16
		points.append(Vector2(full.end.x + 16, full.end.y))
		_pad.draw_colored_polygon(points, Color("3a6ea8") if layer_index == 0 else Color("28508a"))
	if not waiting:
		return  # sisakan langit untuk jurnal
	_box(Rect2(170, 20, 300, 36))
	_text(_title, Vector2(170, 44), 17, Color("4a2a18"), 300, HORIZONTAL_ALIGNMENT_CENTER)
	for i in _rows.size():
		if _time < 0.15 * i:
			break
		var row: Array = _rows[i]
		var y := 68.0 + i * 44.0
		_box(Rect2(160, y, 260, 38))
		_text(row[1], Vector2(174, y + 25), 16)
		_text(row[2], Vector2(260, y + 25), 17, Color("b03030"), 146, HORIZONTAL_ALIGNMENT_RIGHT)
		_box(Rect2(430, y, 40, 38))
		_pad.draw_texture_rect(load("res://assets/sprites/icons/%s.png" % row[0]), Rect2(434, y + 3, 32, 32), false)
	_box(OK, Color("bfe08a"))
	_text("OK", Vector2(OK.position.x, OK.position.y + 24), 18, Color("2f5a1e"), OK.size.x, HORIZONTAL_ALIGNMENT_CENTER)
