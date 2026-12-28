extends CanvasLayer
## Isi kepala nyela saat bermain. Game tetap jalan; boleh dijawab, boleh didiamkan.

signal answered(confidence: int)

const Screen := preload("res://scripts/screen.gd")
const COOLDOWN := 40.0

## Per pemicu: [bisikan, [jawaban berani, balasan], [jawaban lemes, balasan]]
const LINES := {
	"fish": [
		["Lepas, kan. Ikan aja ogah sama lo.", ["Lempar lagi.", "Ngeyel."], ["Iya juga...", "Nah."]],
		["Telat. Kayak biasanya.", ["Baru belajar, wajar.", "...Hm."], ["Emang lambat gue.", "Banget."]],
	],
	"idle": [
		["Bengong aja. Nyerah?", ["Lagi mikir.", "Tumben."], ["Capek...", "Payah."]],
		["Di kota pasti udah pada sukses, tuh.", ["Urusan mereka.", "Sok cuek."], ["Iya ya...", "Kan."]],
		["Inget nggak, waktu lo dikatain nggak bakal jadi apa-apa?", ["Inget. Makanya gue di sini.", "..."], ["Jangan diungkit.", "Sensi."]],
	],
	"tool": [["Pake tangan kosong? Pinter.", ["Ntar gue bikin alatnya.", "Buktiin."], ["Gue bego, ya.", "Lho, baru tau?"]]],
	"rain": [["Ujan. Lo bakal sakit, terus siapa yang nolong?", ["Gue bisa jaga diri.", "Liat nanti."], ["Serem juga...", "Makanya."]]],
	"wrong": [
		["Salah lubang. Baca petunjuk aja nggak bisa?", ["Gue pikirin lagi.", "Tumben sabar."], ["Nyerah, deh.", "Kan."]],
		["Kosong. Tebak-tebakan mulu lo.", ["Kali ini pake otak.", "Emang punya?"], ["Susah, sih.", "Lemah."]],
	],
	"night": [["Gelap, lho. Sendirian. Enak?", ["Ada api. Aman.", "Cuma api."], ["Gue kesepian.", "...Gue juga."]]],
	"many": [["Ngumpulin mulu. Kayak bakal cukup aja.", ["Dikit-dikit jadi bukit.", "Bijak amat."], ["Nggak bakal cukup ya...", "Nggak."]]],
}

var active := false
var _cooldown := 8.0
var _time := 0.0
var _line: Array = []
var _reply := ""
var _count := {}
var _pad := Node2D.new()
var _voice := AudioStreamPlayer.new()

func _ready() -> void:
	layer = 6
	visible = false
	add_child(_pad)
	_pad.draw.connect(_draw_whisper)
	_voice.stream = preload("res://assets/sounds/blip_mind.wav")
	add_child(_voice)

## Coba menyela. false kalau masih jeda.
func interrupt(kind: String) -> bool:
	if active or _cooldown > 0.0:
		return false
	var pool: Array = LINES[kind]
	_line = pool[int(_count.get(kind, 0)) % pool.size()]
	_count[kind] = int(_count.get(kind, 0)) + 1
	_reply = ""
	_time = 0.0
	active = true
	visible = true
	return true

func stop() -> void:
	if active:
		active = false
		visible = false
		_cooldown = COOLDOWN

func button(i: int) -> Rect2:
	return Rect2(122 + i * 202, 100, 194, 28)

func answer(i: int) -> void:
	if not active or _reply != "":
		return
	var option: Array = _line[i + 1]
	_reply = option[1]
	_time = 0.0
	answered.emit(2 if i == 0 else 0)

func _process(delta: float) -> void:
	_cooldown -= delta
	if not active:
		return
	var before := int(_time * 14.0)
	_time += delta
	var text: String = _reply if _reply != "" else _line[0]
	if int(_time * 14.0) != before and before < text.length():
		_voice.pitch_scale = randf_range(0.85, 1.05)
		_voice.play()
	if _time > (2.6 if _reply != "" else 8.0):
		stop()
	offset = Vector2(Screen.pad(self).x, 0)
	_pad.queue_redraw()

func _input(event: InputEvent) -> void:
	if not active or _reply != "":
		return
	if event is InputEventScreenTouch and event.pressed:
		for i in 2:
			if button(i).grow(4).has_point(event.position - offset):
				get_viewport().set_input_as_handled()
				answer(i)
				return
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_1, KEY_2]:
		answer(0 if event.keycode == KEY_1 else 1)

func _draw_whisper() -> void:
	if not active:
		return
	var font := ThemeDB.fallback_font
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.09, 0.19, 0.93)
	style.border_color = Color("6a5ab8")
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	_pad.draw_style_box(style, Rect2(122, 56, 396, 38))
	var text: String = _reply if _reply != "" else _line[0]
	var shake := sin(_time * 30.0) * maxf(0.0, 0.4 - _time) * 6.0
	_pad.draw_string(font, Vector2(130 + shake, 80), text.left(int(_time * 28.0)), HORIZONTAL_ALIGNMENT_CENTER, 380, 14, Color("d9d0ff"))
	if _reply == "":
		for i in 2:
			var rect := button(i)
			style.bg_color = Color("ffd796")
			style.border_color = Color("8a4b22")
			_pad.draw_style_box(style, rect)
			_pad.draw_string(font, rect.position + Vector2(4, 19), _line[i + 1][0], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8, 12, Color("4a2a18"))
