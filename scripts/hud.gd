extends CanvasLayer
## Badge ikon di layar, plus menu pop-up (Leo, Tas, Mission). Game berhenti selama menu terbuka.

const ICONS := ["wood", "stone", "leaf", "shell", "paper", "worm", "tent", "fire", "food", "letter", "crab", "friend",
	"bag", "list", "close", "sun", "cloud", "rain", "snow", "spring", "summer", "autumn", "winter", "star", "heart", "no", "calendar", "sleep", "knife", "axe", "rod", "bamboo", "vine", "fish", "zoom_in", "zoom_out", "village", "teach", "fishmom", "roof"]
const WEATHER_ICON := {"clear": "sun", "cloudy": "cloud", "rain": "rain", "snow": "snow"}
const SEASON_ICON := ["spring", "summer", "autumn", "winter"]
const PANEL := Rect2(100, 62, 440, 262)
const CLOSE := Rect2(502, 22, 38, 38)

const Screen := preload("res://scripts/screen.gd")
const EXIT := Rect2(240, 328, 160, 30)
const EDGE := Color("8a4b22")
const WOOD := Color("d98a3d")
const PAPER := Color("ffd796")
const PAPER_DARK := Color("eeb872")
const INK := Color("4a2a18")

var game: Node
var menu_button := Rect2(590, 8, 42, 42)
var open := false
var tab := 0
var hint: Array = []  # [tombol, ikon]

var _icons := {}
var _pad := Node2D.new()
var _toast_icon := ""
var _toast_text := ""
var _toast_time := 0.0
var _state_before := "play"
var detail: Array = []  # kartu yang sedang dibuka: [ikon, judul, keterangan, status]

func _ready() -> void:
	layer = 7
	for id in ICONS:
		_icons[id] = load("res://assets/sprites/icons/%s.png" % id)
	add_child(_pad)
	_pad.draw.connect(_draw_hud)

## Tombol zoom di bawah tombol tas: 1 = dekatkan, -1 = jauhkan.
func zoom_rect(step: int) -> Rect2:
	return Rect2(menu_button.position + Vector2(4, 50 if step > 0 else 90), Vector2(34, 34))

func toast(icon: String, text: String = "!") -> void:
	_toast_icon = icon
	_toast_text = text
	_toast_time = 2.6

func toggle() -> void:
	detail = []
	if open:
		open = false
		game.state = _state_before
	elif game.state in ["play", "inside"] and not game.dialog.active:
		open = true
		_state_before = game.state
		game.state = "paused"
		game.touch.release()
	game.touch.visible = not open

## Simpan lalu kembali ke layar judul (halaman web tidak bisa menutup dirinya sendiri).
func save_and_exit() -> void:
	game.state = _state_before
	game.save_game()
	get_tree().reload_current_scene()

func _tab_rect(i: int) -> Rect2:
	return Rect2(PANEL.position.x + 14 + i * 46, PANEL.position.y - 38, 42, 42)

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch and event.pressed:
		if open:
			get_viewport().set_input_as_handled()
			if CLOSE.has_point(event.position - Screen.pad(self)):
				toggle()
				return
			if EXIT.has_point(event.position - Screen.pad(self)):
				save_and_exit()
				return
			if not detail.is_empty():
				detail = []  # ketuk di mana saja untuk kembali
				return
			for i in 3:
				if _tab_rect(i).has_point(event.position - Screen.pad(self)):
					tab = i
			_open_card(event.position - Screen.pad(self))
		elif menu_button.grow(4).has_point(event.position):
			get_viewport().set_input_as_handled()
			toggle()
		elif game.state == "play":
			for step in [1, -1]:
				if zoom_rect(step).grow(3).has_point(event.position):
					get_viewport().set_input_as_handled()
					game.zoom_by(step)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_E, KEY_ESCAPE, KEY_TAB]:
			get_viewport().set_input_as_handled()
			toggle()
		elif open:
			get_viewport().set_input_as_handled()
			if event.keycode in [KEY_LEFT, KEY_RIGHT]:
				tab = posmod(tab + (1 if event.keycode == KEY_RIGHT else -1), 3)

func _process(delta: float) -> void:
	menu_button.position.x = Screen.size(self).x - 50.0
	_toast_time -= delta
	_pad.queue_redraw()

## Isi tas: bahan yang dimiliki, lalu alat yang sudah dibuat.
func _bag_entries() -> Array:
	var entries: Array = game.inventory.keys().filter(func(k: String) -> bool: return game.inventory[k] > 0)
	return entries + game.Missions.TOOLS.filter(func(t: String) -> bool: return t in game.done)

func _slot_rect(i: int) -> Rect2:
	return Rect2(PANEL.position + Vector2(24 + (i % 7) * 57, 26 + int(i / 7.0) * 74), Vector2(50, 64))

func _mission_rect(i: int) -> Rect2:
	return Rect2(PANEL.position + Vector2(18 + (i % 2) * 206, 8 + int(i / 2.0) * 36), Vector2(198, 33))

## Buka keterangan barang atau mission yang diketuk.
func _open_card(pos: Vector2) -> void:
	if tab == 1:
		var entries := _bag_entries()
		for i in entries.size():
			var kind: String = entries[i]
			if _slot_rect(i).has_point(pos):
				var status: String = "Alat" if kind in game.Missions.TOOLS else "Punya: %d" % game.inventory[kind]
				detail = [kind, game.Missions.ITEM_NAME[kind], game.Missions.ITEM_DESC[kind], status]
	elif tab == 2:
		var ids: Array = game.active + game.done
		for i in mini(ids.size(), 14):
			var id: String = ids[i]
			if not _mission_rect(i).has_point(pos):
				continue
			var mission: Dictionary = game.Missions.LIST[id]
			var status := "Selesai" if id in game.done else ("Opsional" if mission.optional else "Sedang jalan")
			if not id in game.done and not mission.need.is_empty():
				var parts: Array[String] = []
				for kind in mission.need:
					parts.append("%s %d/%d" % [game.Missions.LABEL[kind], mini(game.inventory[kind], mission.need[kind]), mission.need[kind]])
				status += "  -  " + ", ".join(parts)
			detail = ["village" if id == "meet" else id, mission.title, game.Missions.DESC[id], status]

func _draw_detail() -> void:
	var rect := PANEL.grow(-18)
	_box(rect, PAPER_DARK, EDGE, 4, 8)
	_box(Rect2(rect.position + Vector2(18, 18), Vector2(80, 80)), PAPER, EDGE, 3, 6)
	_icon(detail[0], rect.position + Vector2(26, 26), 64)
	_text(detail[1], rect.position + Vector2(114, 46), 22)
	_text(detail[3], rect.position + Vector2(114, 74), 13, EDGE)
	_pad.draw_multiline_string(ThemeDB.fallback_font, rect.position + Vector2(20, 130), detail[2],
		HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 40, 16, -1, INK)
	_text("Ketuk untuk kembali", Vector2(rect.position.x, rect.end.y - 14), 12, EDGE, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)

# ---- menggambar ----

func _box(rect: Rect2, fill: Color, border: Color = EDGE, width := 3, radius := 8) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.shadow_color = Color(0, 0, 0, 0.25)
	style.shadow_size = 3
	_pad.draw_style_box(style, rect)

func _icon(id: String, pos: Vector2, size := 32.0, tint := Color.WHITE) -> void:
	_pad.draw_texture_rect(_icons[id], Rect2(pos, Vector2(size, size)), false, tint)

func _text(text: String, pos: Vector2, size := 16, color := INK, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_pad.draw_string(ThemeDB.fallback_font, pos, text, align, width, size, color)

func _text_width(text: String, size: int) -> float:
	return ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

func _draw_hud() -> void:
	if not open and game.state == "play":
		for step in [1, -1]:
			var rect := zoom_rect(step)
			_box(rect, PAPER, EDGE, 2, 8)
			_icon("zoom_in" if step > 0 else "zoom_out", rect.position + Vector2(5, 5), 24)
	if game == null:
		return
	if open:
		_draw_popup()
		return
	_draw_badges()
	_box(menu_button, PAPER)
	_icon("bag", menu_button.position + Vector2(5, 5))
	if not hint.is_empty():
		var view := Screen.size(self)
		var rect := Rect2(view.x / 2.0 - 48, view.y - 46, 96, 40)
		_box(rect, PAPER)
		_pad.draw_circle(rect.position + Vector2(24, 20), 13, INK)
		_text(hint[0], rect.position + Vector2(11, 27), 18, PAPER, 26, HORIZONTAL_ALIGNMENT_CENTER)
		_icon(hint[1], rect.position + Vector2(52, 4))
	if _toast_time > 0.0:
		var width := 62.0 + _text_width(_toast_text, 20)
		var rect := Rect2(Screen.size(self).x / 2.0 - width / 2.0, 62, width, 44)
		_box(rect, PAPER, WOOD, 4)
		_icon(_toast_icon, rect.position + Vector2(10, 6))
		_text(_toast_text, rect.position + Vector2(48, 30), 20)

## Satu baris badge per mission: ikon mission lalu bahan yang dibutuhkan.
func _draw_badges() -> void:
	var y := 8.0
	for id in game.active.slice(0, 3):
		var mission: Dictionary = game.Missions.LIST[id]
		var parts: Array = mission.need.keys()
		var ready: bool = game._ready_for(id) and mission.at != ""
		var width := 40.0
		for kind in parts:
			width += 26.0 + _text_width("%d/%d" % [mission.need[kind], mission.need[kind]], 13)
		_box(Rect2(8, y, width, 36), Color("bfe08a") if ready else PAPER)
		_icon(id, Vector2(12, y + 4), 28)
		if mission.optional:
			_icon("star", Vector2(30, y - 4), 14)
		var x := 46.0
		for kind in parts:
			var count := "%d/%d" % [mini(game.inventory[kind], mission.need[kind]), mission.need[kind]]
			_icon(kind, Vector2(x, y + 8), 20)
			_text(count, Vector2(x + 22, y + 23), 13)
			x += 26.0 + _text_width(count, 13)
		y += 42.0

func _draw_popup() -> void:
	_pad.draw_rect(Rect2(Vector2.ZERO, Screen.size(self)), Color(0.04, 0.03, 0.1, 0.62))
	_pad.draw_set_transform(Screen.pad(self))
	for i in 3:
		var rect := _tab_rect(i)
		if i == tab:
			rect.position.y -= 4
		_box(rect, PAPER if i == tab else PAPER_DARK)
		_icon(["friend", "bag", "list"][i], rect.position + Vector2(5, 5))
	_box(PANEL, PAPER, WOOD, 6, 10)
	_box(CLOSE, PAPER)
	_icon("close", CLOSE.position + Vector2(5, 5), 28)
	_box(EXIT, Color("bfe08a"))
	_text("Simpan & Keluar", Vector2(EXIT.position.x, EXIT.position.y + 21), 15, Color("2f5a1e"), EXIT.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if detail.is_empty():
		[_draw_leo, _draw_bag, _draw_missions][tab].call()
	else:
		_draw_detail()

func _draw_leo() -> void:
	var o := PANEL.position
	_box(Rect2(o + Vector2(20, 20), Vector2(108, 134)), Color("8fd0f0"), EDGE, 4, 4)
	_pad.draw_rect(Rect2(o + Vector2(24, 118), Vector2(100, 32)), Color("6ea450"))
	_pad.draw_texture_rect_region(load("res://assets/sprites/leo.png"), Rect2(o + Vector2(26, 14), Vector2(96, 136)), Rect2(0, 0, 48, 68))
	_text("Leo", o + Vector2(20, 176), 18, INK, 108, HORIZONTAL_ALIGNMENT_CENTER)
	# percaya diri: hati dan sepuluh balok
	_icon("heart", o + Vector2(146, 22))
	var filled := int(round(game.confidence / 10.0))
	for i in 10:
		var big := i % 5 == 4
		var x := o.x + 188 + i * 21 + (4 if i >= 5 else 0)
		_box(Rect2(x, o.y + 24, 17, 28), Color("e0234a") if i < filled else Color("dca66c"), EDGE, 2, 3)
		if big and i < filled:
			_box(Rect2(x, o.y + 24, 17, 28), Color("ffa21f"), EDGE, 2, 3)
	_text("%d%%" % game.confidence, o + Vector2(188, 72), 15)
	_pad.draw_line(o + Vector2(146, 88), o + Vector2(420, 88), PAPER_DARK, 3)
	# tanggal, musim, cuaca, jam
	var sky = game.sky
	var minutes: int = 360 + int(fmod(sky.elapsed, sky.DAY_SECONDS) / sky.DAY_SECONDS * 1080.0 / 10.0) * 10  # 06.00 sampai 24.00
	var cells := [["calendar", "%d" % sky.day()], [SEASON_ICON[sky.season], "%d/4" % (sky.season + 1)],
		[WEATHER_ICON[sky.weather], ""], ["", "%02d:%02d" % [(minutes / 60) % 24, minutes % 60]]]
	for i in cells.size():
		var rect := Rect2(o + Vector2(146 + i * 70, 104), Vector2(64, 78))
		_box(rect, PAPER_DARK)
		if cells[i][0] != "":
			_icon(cells[i][0], rect.position + Vector2(16, 10 if cells[i][1] != "" else 22))
		else:
			_draw_clock(rect.position + Vector2(32, 26), minutes)
		_text(cells[i][1], rect.position + Vector2(0, 66), 16, INK, 64, HORIZONTAL_ALIGNMENT_CENTER)
	for i in sky.DAYS_PER_SEASON:  # kalender 30 hari
		var p := o + Vector2(146 + (i % 15) * 18.5, 200 + int(i / 15.0) * 22)
		var color := Color("8a4b22") if i < sky.day() - 1 else (Color("e0234a") if i == sky.day() - 1 else Color("dca66c"))
		_box(Rect2(p, Vector2(15, 18)), color, EDGE, 1, 3)

func _draw_clock(center: Vector2, minutes: int) -> void:
	_pad.draw_circle(center, 18, Color("fff3d6"))
	_pad.draw_arc(center, 18, 0, TAU, 40, EDGE, 3.0, true)
	var hour := (minutes / 720.0) * TAU - PI / 2.0
	var minute := (minutes % 60) / 60.0 * TAU - PI / 2.0
	_pad.draw_line(center, center + Vector2.from_angle(hour) * 9, INK, 3.0, true)
	_pad.draw_line(center, center + Vector2.from_angle(minute) * 14, INK, 2.0, true)

func _draw_bag() -> void:
	var entries := _bag_entries()
	for i in 21:
		var rect := _slot_rect(i)
		_box(rect, PAPER_DARK, EDGE, 2, 6)
		if i < entries.size():
			var kind: String = entries[i]
			_icon(kind, rect.position + Vector2(9, 8))
			if kind in game.inventory:
				_text("%d" % game.inventory[kind], rect.position + Vector2(0, 56), 14, INK, 50, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_missions() -> void:
	var ids: Array = game.active + game.done
	for i in mini(ids.size(), 14):
		var id: String = ids[i]
		var rect := _mission_rect(i)
		var finished: bool = id in game.done
		_box(rect, Color("bfe08a") if finished else PAPER_DARK, EDGE, 2, 6)
		_icon("village" if id == "meet" else id, rect.position + Vector2(6, 1), 30)
		_text(game.Missions.LIST[id].title, rect.position + Vector2(44, 21), 13)
		if finished:
			_icon("star", rect.position + Vector2(172, 7), 18)
