extends Node2D
## Pemutar cutscene dan bagian main (kontrol Leo). Naskahnya di story.gd.

const Story := preload("res://story.gd")
const NAMES := {"leo": "Leo", "ode": "Ode", "sam": "Sam", "thea": "Thea", "magdalena": "Magdalena",
	"berto": "Berto", "pam": "Pam", "yaneer": "Yaneer", "melanie": "Melanie"}
const HEROES := ["leo", "ode", "sam", "thea"]
const ROW := {"down": 0, "up": 1, "left": 2, "right": 3}
const SCALE := 2.4
const STAGE_UP := -50.0
const MAP := Vector2(960, 544)  # peta Zakrya; kamera mengikuti Leo
## bagian peta yang tidak bisa diinjak (koordinat dunia)
const WALLS := [Rect2(0, 0, 310, 168), Rect2(336, 0, 290, 190), Rect2(650, 0, 310, 168),
	Rect2(394, 196, 40, 22), Rect2(510, 196, 40, 22), Rect2(30, 310, 110, 26), Rect2(800, 310, 120, 30)]

var world: Node2D
var back: Sprite2D
var actors := {}
var ui: CanvasLayer
var box: Panel
var face: TextureRect
var who_label: Label
var text_label: Label
var hint: Label
var fader: ColorRect
var dim: ColorRect
var card_title: Label
var card_sub: Label
var item_view: TextureRect
var item_text: Label
var skip_button: Button
var talk_button: Button
var music: AudioStreamPlayer
var sound: AudioStreamPlayer

var steps: Array = []
var index := 0
var waiting := false   # menunggu ketukan
var busy := false      # sedang transisi
var typing: Tween
var mode := "title"    # title, story, play
var talked := {}
var held := false
var press := Vector2.ZERO  # posisi jari di layar
var facing := "down"
var walk_time := 0.0
var near := ""


func _ready() -> void:
	world = Node2D.new()
	world.y_sort_enabled = false
	add_child(world)
	back = Sprite2D.new()
	back.centered = false
	back.scale = Vector2(2, 2)
	world.add_child(back)
	music = _player(-12.0)
	sound = _player(-6.0)
	_build_ui()
	_title()


func _player(volume: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.volume_db = volume
	player.finished.connect(func() -> void: player.play())
	add_child(player)
	return player


func _label(parent: Node, pos: Vector2, size: Vector2, font: int, colour: Color) -> Label:
	var label := Label.new()
	label.position = pos
	label.size = size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font)
	label.add_theme_color_override("font_color", colour)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _button(text: String, pos: Vector2, size: Vector2, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.size = size
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	ui.add_child(button)
	return button


func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	box = Panel.new()
	box.position = Vector2(0, 250)
	box.size = Vector2(640, 110)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.16, 0.11, 0.13, 0.94)
	style.border_color = Color("d9a45b")
	style.set_border_width_all(3)
	style.set_corner_radius_all(4)
	box.add_theme_stylebox_override("panel", style)
	ui.add_child(box)
	face = TextureRect.new()
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.position = Vector2(8, 3)
	face.size = Vector2(132, 104)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(face)
	who_label = _label(box, Vector2(146, 8), Vector2(300, 22), 17, Color("ffd27a"))
	text_label = _label(box, Vector2(146, 32), Vector2(456, 68), 15, Color("fff2dc"))
	hint = _label(box, Vector2(576, 80), Vector2(30, 20), 14, Color("d9a45b"))
	hint.text = "»"

	dim = ColorRect.new()
	dim.color = Color(0.07, 0.04, 0.08, 0.7)
	dim.size = Vector2(640, 360)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(dim)
	item_view = TextureRect.new()
	item_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item_view.position = Vector2(248, 46)
	item_view.size = Vector2(144, 144)
	item_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(item_view)
	item_text = _label(ui, Vector2(80, 196), Vector2(480, 50), 15, Color.WHITE)
	item_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item_text.add_theme_color_override("font_outline_color", Color("1c1018"))
	item_text.add_theme_constant_override("outline_size", 6)

	talk_button = _button("Ngobrol", Vector2(510, 290), Vector2(112, 52), _talk)
	fader = ColorRect.new()
	fader.color = Color("120c14")
	fader.size = Vector2(640, 360)
	fader.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fader)
	card_title = _label(ui, Vector2(20, 130), Vector2(600, 44), 30, Color("ffd27a"))
	card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_sub = _label(ui, Vector2(20, 186), Vector2(600, 30), 16, Color("e8dcc8"))
	card_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skip_button = _button("Lewati »", Vector2(540, 10), Vector2(90, 34), _skip)
	_clear_overlay()


func _clear_overlay() -> void:
	box.hide()
	dim.hide()
	item_view.hide()
	item_text.hide()
	talk_button.hide()


func _title() -> void:
	mode = "title"
	skip_button.hide()
	card_title.text = "THE LOST OF INDUZA"
	card_sub.text = "Ketuk untuk mulai"


func _start() -> void:
	mode = "story"
	world.position.y = STAGE_UP
	steps = Story.STEPS
	index = 0
	skip_button.show()
	_next()


## Putar suara berulang; nama kosong berarti diam
func _loop(player: AudioStreamPlayer, sound_name: String) -> void:
	var path := "res://a/amb/%s.wav" % sound_name
	if sound_name == "":
		player.stop()
		player.stream = null
	elif player.stream == null or player.stream.resource_path != path:
		player.stream = load(path)
		player.play()


func _sheet(key: String) -> Texture2D:
	return load("res://a/spr/%s.png" % key.split(":")[0])


func _show_actor(key: String, x: float, y: float, dir: String) -> void:
	var sprite: Sprite2D = actors.get(key)
	if sprite == null:
		sprite = Sprite2D.new()
		sprite.texture = _sheet(key)
		sprite.region_enabled = true
		sprite.offset = Vector2(0, -23)
		world.add_child(sprite)
		actors[key] = sprite
	var k := SCALE * (0.74 if key.ends_with(":kecil") else 1.0)
	sprite.scale = Vector2(k, k)
	sprite.position = Vector2(x, y)
	sprite.region_rect = Rect2(0, ROW[dir] * 48 if key.split(":")[0] in HEROES else 0, 40, 48)
	_sort()


func _sort() -> void:
	var list := actors.values()
	list.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.position.y < b.position.y)
	for i in list.size():
		world.move_child(list[i], i + 1)


func _hide_actor(key: String) -> void:
	if actors.has(key):
		actors[key].queue_free()
		actors.erase(key)


func _next() -> void:
	waiting = false
	_clear_overlay()
	while index < steps.size():
		var step: Array = steps[index]
		index += 1
		match step[0]:
			"bg":
				await _fade(1.0, 0.25)
				back.texture = load("res://a/bg/%s.png" % step[1])
				await _fade(0.0, 0.35)
			"amb":
				_loop(sound, step[1])
			"song":
				_loop(music, step[1])
			"show":
				_show_actor(step[1], step[2], step[3], step[4])
			"hide":
				_hide_actor(step[1])
			"card":
				world.position = Vector2(0, STAGE_UP)
				await _card(step[1], step[2])
				return
			"say":
				_say(step[1], step[2], step[3])
				return
			"narr":
				_say("", "", step[1])
				return
			"item":
				item_view.texture = load("res://a/item/%s.png" % step[1])
				item_text.text = step[2]
				item_text.position = Vector2(80, 196)
				item_text.size = Vector2(480, 50)
				dim.show()
				item_view.show()
				item_text.show()
				waiting = true
				return
			"play":
				_play()
				return
	if mode == "story":
		_title_again()


func _fade(to: float, seconds: float) -> void:
	busy = true
	var tween := create_tween()
	tween.tween_property(fader, "modulate:a", to, seconds)
	await tween.finished
	busy = false


func _card(title: String, sub: String) -> void:
	await _fade(1.0, 0.4)
	for key in actors.keys():
		_hide_actor(key)
	card_title.text = title
	card_sub.text = sub
	card_title.show()
	card_sub.show()
	waiting = true


func _say(who: String, expression: String, text: String) -> void:
	box.show()
	who_label.text = NAMES.get(who, "")
	var path := "res://a/face/%s/%s.png" % [who, expression]
	if who in HEROES and not ResourceLoader.exists(path):
		path = "res://a/face/%s/senyum.png" % who
	var has_face := who in HEROES
	face.visible = has_face
	if has_face:
		face.texture = load(path)
	var left := 146.0 if has_face else 24.0
	who_label.position.x = left
	text_label.position = Vector2(left, 32 if who != "" else 20)
	text_label.size.x = 602 - left
	text_label.text = text
	text_label.visible_ratio = 0.0
	typing = create_tween()
	typing.tween_property(text_label, "visible_ratio", 1.0, text.length() * 0.022)
	waiting = true


func _advance() -> void:
	if busy:
		return
	if mode == "title":
		card_title.hide()
		card_sub.hide()
		_start()
		return
	if not waiting:
		return
	if box.visible and text_label.visible_ratio < 1.0:
		typing.kill()
		text_label.visible_ratio = 1.0
		return
	card_title.hide()
	card_sub.hide()
	_next()


## Loncat ke awal bagian berikutnya
func _skip() -> void:
	if busy or mode != "story":
		return
	for i in range(index, steps.size()):
		if steps[i][0] == "skip_point":
			if typing:
				typing.kill()
			card_title.hide()
			card_sub.hide()
			for k in range(index, i):
				if steps[k][0] == "song":
					_loop(music, steps[k][1])
			index = i + 1
			_next()
			return


# ---------------- bagian main ----------------

func _play() -> void:
	mode = "play"
	skip_button.hide()
	for key in actors.keys():
		_hide_actor(key)
	_show_actor("ode", 190, 300, "right")
	_show_actor("sam", 520, 250, "down")
	_show_actor("thea", 760, 350, "left")
	_show_actor("leo", 330, 300, "down")
	_camera()
	await _fade(0.0, 0.4)
	_objective()


func _objective() -> void:
	item_text.text = "Ajak ngobrol crew (%d/3). Tahan layar atau pakai panah buat jalan." % talked.size()
	item_text.position = Vector2(20, 10)
	item_text.size = Vector2(600, 30)
	item_text.show()


func _talk() -> void:
	if near == "" or mode != "play":
		return
	var who := near
	mode = "story"
	held = false
	world.position.y = clampf(250.0 - actors["leo"].position.y, -MAP.y + 360.0, 0.0) - 40.0
	_show_actor("leo", actors["leo"].position.x, actors["leo"].position.y, facing)
	steps = []
	for line in Story.TALK[who]:
		steps.append(["say", line[0], line[1], line[2]])
	talked[who] = true
	if talked.size() == 3:
		steps.append_array(Story.ENDING)
	else:
		steps.append(["resume"])
	steps.append(["done"])
	index = 0
	_talk_step()


func _talk_step() -> void:
	_clear_overlay()
	var step: Array = steps[index]
	index += 1
	match step[0]:
		"say":
			_say(step[1], step[2], step[3])
		"card":
			await _card(step[1], step[2])
		"resume":
			waiting = false
			mode = "play"
			_camera()
			_objective()
		"done":
			_title_again()


func _title_again() -> void:
	talked.clear()
	for key in actors.keys():
		_hide_actor(key)
	back.texture = null
	fader.modulate.a = 1.0
	waiting = false
	_title()
	card_title.show()
	card_sub.show()


func _unhandled_input(event: InputEvent) -> void:
	var tap: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	var key: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_A]
	if mode == "play":
		if tap:
			held = event.pressed
			press = event.position
		elif event is InputEventMouseMotion and held:
			press = event.position
		elif key:
			_talk()
		return
	if key or (tap and event.pressed):
		if mode == "story" and not steps.is_empty() and steps != Story.STEPS:
			if box.visible and text_label.visible_ratio < 1.0:
				typing.kill()
				text_label.visible_ratio = 1.0
			elif waiting and not busy:
				card_title.hide()
				card_sub.hide()
				_talk_step()
			return
		_advance()


func _process(delta: float) -> void:
	hint.visible = waiting and text_label.visible_ratio >= 1.0
	if mode != "play" or busy:
		return
	var leo: Sprite2D = actors["leo"]
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if held:
		var to := press - world.position - leo.position
		direction = to.normalized() if to.length() > 8.0 else Vector2.ZERO
	var column := 0
	if direction != Vector2.ZERO:
		var side := absf(direction.x) >= absf(direction.y)
		facing = ("right" if direction.x > 0 else "left") if side else ("down" if direction.y > 0 else "up")
		var speed := 70.0 if side else 90.0
		# gerak per sumbu supaya bisa menyusur tembok
		var step := direction * speed * delta
		for part in [Vector2(step.x, 0), Vector2(0, step.y)]:
			var next: Vector2 = (leo.position + part).clamp(Vector2(20, 60), MAP - Vector2(20, 6))
			if not _blocked(next):
				leo.position = next
		walk_time += delta * (8.0 if side else 11.0)
		column = 1 + int(walk_time) % 8
		_sort()
	_camera()
	leo.region_rect = Rect2(column * 40, ROW[facing] * 48, 40, 48)
	near = ""
	for who in ["ode", "sam", "thea"]:
		if leo.position.distance_to(actors[who].position) < 70.0:
			near = who
	talk_button.visible = near != ""
	if near != "":
		talk_button.text = "Ngobrol: %s" % NAMES[near]


func _blocked(point: Vector2) -> bool:
	for wall in WALLS:
		if wall.has_point(point):
			return true
	return false


func _camera() -> void:
	var view: Vector2 = actors["leo"].position - Vector2(320, 190)
	world.position = -view.clamp(Vector2.ZERO, MAP - Vector2(640, 360)).round()
