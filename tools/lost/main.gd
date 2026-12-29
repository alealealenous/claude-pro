extends Node2D
## Pemutar cutscene dan bagian main di peta miring Zakrya. Naskahnya di story.gd, petanya di iso.gd.

const Story := preload("res://story.gd")
const Iso := preload("res://iso.gd")
const NAMES := {"leo": "Leo", "ode": "Ode", "sam": "Sam", "thea": "Thea"}
const ROW := {"down": 0, "up": 1, "left": 2, "right": 3}
const PLAY_ZOOM := 1.6

var world: Node2D
var map: Node2D
var actors := {}   # nama -> {node, pos, look, height}
var ui: CanvasLayer
var box: Panel
var face: TextureRect
var who_label: Label
var text_label: Label
var hint: Label
var fader: ColorRect
var card_title: Label
var card_sub: Label
var objective: Label
var skip_button: Button
var talk_button: Button
var turn_buttons: Array[Button] = []
var music: AudioStreamPlayer
var sound: AudioStreamPlayer
var drizzle: AudioStreamPlayer
var effect: AudioStreamPlayer
var blip: AudioStreamPlayer
var rain: CPUParticles2D

var steps: Array = []
var index := 0
var waiting := false
var busy := false
var typing: Tween
var moving_camera: Tween
var mode := "title"    # title, story, play
var talked := {}
var held := false
var press := Vector2.ZERO
var walk_time := 0.0
var near := ""
var camera := Vector2(7, 6)  # titik peta yang dilihat
var zoom := 1.2
var view_angle := 45.0
var shake := 0.0
var letters := 0
var street_time := 4.0
var speaker := ""


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("120d1c"))
	var sky := CanvasLayer.new()
	sky.layer = -1
	add_child(sky)
	var glow := TextureRect.new()
	var gradient := GradientTexture2D.new()
	gradient.gradient = Gradient.new()
	gradient.gradient.colors = PackedColorArray([Color("2b2350"), Color("0d0914")])
	gradient.fill_from = Vector2(0.5, 0)
	gradient.fill_to = Vector2(0.5, 1)
	glow.texture = gradient
	glow.size = Vector2(640, 360)
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.add_child(glow)
	world = Node2D.new()
	add_child(world)
	map = Iso.new()
	world.add_child(map)
	music = _player(-11.0, true)
	sound = _player(-7.0, true)
	drizzle = _player(-12.0, true)
	effect = _player(-4.0, false)
	blip = _player(-10.0, false)
	_build_ui()
	_apply_camera()
	_title()


func _player(volume: float, looping: bool) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.volume_db = volume
	if looping:
		player.finished.connect(func() -> void: player.play())
	add_child(player)
	return player


func _loop(player: AudioStreamPlayer, sound_name: String) -> void:
	var path := "res://a/amb/%s.wav" % sound_name
	if sound_name == "":
		player.stop()
		player.stream = null
	elif player.stream == null or player.stream.resource_path != path:
		player.stream = load(path)
		player.play()


func _once(player: AudioStreamPlayer, sound_name: String) -> void:
	player.stream = load("res://a/amb/%s.wav" % sound_name)
	player.play()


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
	rain = CPUParticles2D.new()
	rain.position = Vector2(340, -20)
	rain.amount = 130
	rain.lifetime = 0.75
	rain.preprocess = 1.0
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(360, 4)
	rain.direction = Vector2(-0.18, 1)
	rain.spread = 2.0
	rain.gravity = Vector2.ZERO
	rain.initial_velocity_min = 480.0
	rain.initial_velocity_max = 560.0
	var drop := Image.create(1, 9, false, Image.FORMAT_RGBA8)
	drop.fill(Color(0.75, 0.85, 1.0, 0.45))
	rain.texture = ImageTexture.create_from_image(drop)
	rain.emitting = false
	ui.add_child(rain)

	box = Panel.new()
	box.position = Vector2(10, 262)
	box.size = Vector2(620, 92)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.07, 0.13, 0.9)
	style.border_color = Color("c9b184")
	style.set_border_width_all(2)
	style.set_corner_radius_all(5)
	box.add_theme_stylebox_override("panel", style)
	ui.add_child(box)
	face = TextureRect.new()
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.position = Vector2(6, -24)
	face.size = Vector2(148, 115)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(face)
	who_label = _label(box, Vector2(162, 6), Vector2(300, 22), 16, Color("ffd27a"))
	text_label = _label(box, Vector2(162, 28), Vector2(444, 62), 14, Color("fff2dc"))
	hint = _label(box, Vector2(596, 68), Vector2(20, 20), 14, Color("c9b184"))
	hint.text = "»"

	objective = _label(ui, Vector2(20, 8), Vector2(600, 26), 14, Color.WHITE)
	objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective.add_theme_color_override("font_outline_color", Color("1c1018"))
	objective.add_theme_constant_override("outline_size", 6)
	talk_button = _button("Ngobrol", Vector2(510, 296), Vector2(116, 50), _talk)
	turn_buttons = [_button("« Putar", Vector2(14, 306), Vector2(86, 42), _turn.bind(-90.0)),
		_button("Putar »", Vector2(108, 306), Vector2(86, 42), _turn.bind(90.0))]

	fader = ColorRect.new()
	fader.color = Color("0d0914")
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
	objective.hide()
	talk_button.hide()
	for button in turn_buttons:
		button.hide()


func _title() -> void:
	mode = "title"
	skip_button.hide()
	card_title.text = "THE LOST OF INDUZA"
	card_sub.text = "Ketuk untuk mulai"
	card_title.show()
	card_sub.show()


func _start() -> void:
	mode = "story"
	steps = Story.STEPS
	index = 0
	skip_button.show()
	_next()


# ---------------- tokoh dan kamera ----------------

func _show_actor(who: String, x: float, y: float, look: String) -> void:
	if not actors.has(who):
		var node := Sprite2D.new()
		node.texture = load("res://a/spr/%s.png" % who)
		node.region_enabled = true
		node.offset = Vector2(0, -22)
		node.z_as_relative = false
		world.add_child(node)
		var stool := Polygon2D.new()
		stool.polygon = PackedVector2Array([Vector2(-6, -9), Vector2(6, -9), Vector2(5, 1), Vector2(-5, 1)])
		stool.color = Color("5c3a28")
		stool.show_behind_parent = true
		var shadow := Polygon2D.new()
		var ring := PackedVector2Array()
		for i in 12:
			ring.append(Vector2(cos(i * TAU / 12) * 9, sin(i * TAU / 12) * 3.5))
		shadow.polygon = ring
		shadow.color = Color(0, 0, 0, 0.35)
		shadow.show_behind_parent = true
		node.add_child(shadow)
		node.add_child(stool)
		actors[who] = {"node": node, "stool": stool}
	var actor: Dictionary = actors[who]
	actor.pos = Vector2(x, y)
	actor.look = look
	actor.height = map.height_at(actor.pos)
	actor.column = 0
	actor.seated = false
	for table: Vector2 in map.TABLES:
		if actor.pos.distance_to(table) < 0.9:
			actor.seated = true


## Arah sprite mengikuti posisi di layar, jadi tetap benar saat kamera berputar
func _direction(vector: Vector2) -> String:
	var screen: Vector2 = map.project(map.CENTER + vector, 0.0)
	if absf(screen.x) > absf(screen.y) * 1.1:
		return "right" if screen.x > 0 else "left"
	return "down" if screen.y > 0 else "up"


func _place_actors() -> void:
	for who: String in actors:
		var actor: Dictionary = actors[who]
		var node: Sprite2D = actor.node
		node.position = map.project(actor.pos, actor.height).round()
		node.z_index = map.depth(actor.pos) + 34
		var facing := "down"
		if actor.look == "meja":
			facing = _direction((map.TABLES[0] - actor.pos).normalized())
		elif actor.look in ROW:
			facing = actor.look
		elif actors.has(actor.look):
			facing = _direction((actors[actor.look].pos - actor.pos).normalized())
		# yang sedang bicara sedikit membal
		var bounce := 0.0
		if who == speaker and box.visible and text_label.visible_ratio < 1.0:
			bounce = -2.0 * absf(sin(Time.get_ticks_msec() / 90.0))
		# duduk: bagian betis tidak digambar, badan turun ke kursi
		actor.stool.visible = actor.seated
		node.offset = Vector2(0, (-25.0 if actor.seated else -22.0) + bounce)
		node.region_rect = Rect2(actor.column * 40, ROW[facing] * 48, 40, 39 if actor.seated else 48)


func _apply_camera() -> void:
	if map.angle != view_angle:
		map.turn(view_angle)
	_place_actors()
	var focus: Vector2 = map.project(camera, 1.5)
	var centre := Vector2(320, 185 if mode == "play" else 160)
	var jitter := Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	world.scale = Vector2(zoom, zoom)
	world.position = (centre - focus * zoom + jitter).round()


func _shot(angle: float, to_zoom: float, at: Vector2, seconds: float) -> void:
	if moving_camera:
		moving_camera.kill()
	if seconds <= 0.0:
		view_angle = angle
		zoom = to_zoom
		camera = at
		return
	moving_camera = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	moving_camera.tween_property(self, "view_angle", angle, seconds)
	moving_camera.tween_property(self, "zoom", to_zoom, seconds)
	moving_camera.tween_property(self, "camera", at, seconds)


func _turn(by: float) -> void:
	if mode != "play" or (moving_camera and moving_camera.is_running()):
		return
	_once(effect, "tanya")
	moving_camera = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	moving_camera.tween_property(self, "view_angle", view_angle + by, 0.6)


# ---------------- naskah ----------------

func _next() -> void:
	waiting = false
	_clear_overlay()
	while index < steps.size():
		var step: Array = steps[index]
		index += 1
		match step[0]:
			"amb":
				_loop(sound, step[1])
			"song":
				_loop(music, step[1])
			"sfx":
				_once(effect, step[1])
			"rain":
				rain.emitting = step[1]
				_loop(drizzle, "hujan" if step[1] else "")
			"shake":
				shake = 4.0
			"shot":
				_shot(step[1], step[2], Vector2(step[3], step[4]), step[5])
			"show":
				_show_actor(step[1], step[2], step[3], step[4])
			"card":
				await _card(step[1], step[2])
				return
			"say":
				await _reveal()
				_say(step[1], step[2], step[3])
				return
			"narr":
				await _reveal()
				_say("", "", step[1])
				return
			"resume":
				_resume()
				return
			"play":
				_play()
				return
			"done":
				_title_again()
				return
	_title_again()


func _fade(to: float, seconds: float) -> void:
	busy = true
	var tween := create_tween()
	tween.tween_property(fader, "modulate:a", to, seconds)
	await tween.finished
	busy = false


func _reveal() -> void:
	if fader.modulate.a > 0.0:
		await _fade(0.0, 0.6)


func _card(title: String, sub: String) -> void:
	await _fade(1.0, 0.5)
	card_title.text = title
	card_sub.text = sub
	card_title.show()
	card_sub.show()
	waiting = true


func _say(who: String, expression: String, text: String) -> void:
	speaker = who
	# kamera condong ke yang sedang bicara
	if who != "" and actors.has(who) and not (moving_camera and moving_camera.is_running()):
		moving_camera = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		moving_camera.tween_property(self, "camera", map.TABLES[0].lerp(actors[who].pos, 0.6), 0.6)
	box.show()
	who_label.text = NAMES.get(who, "")
	face.visible = who != ""
	if who != "":
		var path := "res://a/face/%s/%s.png" % [who, expression]
		if not ResourceLoader.exists(path):
			path = "res://a/face/%s/senyum.png" % who
		face.texture = load(path)
	text_label.position = Vector2(162 if who != "" else 22, 28 if who != "" else 18)
	text_label.size.x = 606 - text_label.position.x
	text_label.text = text
	text_label.visible_ratio = 0.0
	letters = 0
	typing = create_tween()
	typing.tween_property(text_label, "visible_ratio", 1.0, text.length() * 0.028)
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


func _skip() -> void:
	if busy or mode != "story":
		return
	for i in range(index, steps.size()):
		if steps[i][0] == "skip_point":
			if typing:
				typing.kill()
			card_title.hide()
			card_sub.hide()
			index = i + 1
			_next()
			return


# ---------------- bagian main ----------------

func _play() -> void:
	mode = "play"
	speaker = ""
	skip_button.hide()
	_show_actor("ode", 3.85, 6.2, "meja")
	_show_actor("sam", 4.6, 5.45, "meja")
	_show_actor("thea", 4.6, 6.95, "meja")
	_show_actor("leo", 6.4, 6.8, "down")
	_shot(45.0, PLAY_ZOOM, actors.leo.pos, 0.0)
	_apply_camera()
	await _fade(0.0, 0.5)
	_resume()


func _resume() -> void:
	mode = "play"
	waiting = false
	speaker = ""
	_shot(view_angle, PLAY_ZOOM, actors.leo.pos, 0.7)
	for button in turn_buttons:
		button.show()
	objective.text = "Ajak ngobrol crew (%d/3). Tahan layar buat jalan, Putar buat ganti sudut." % talked.size()
	objective.show()


func _talk() -> void:
	if near == "" or mode != "play":
		return
	var who := near
	mode = "story"
	held = false
	actors.leo.column = 0
	actors.leo.look = who
	talked[who] = true
	steps = []
	for line in Story.TALK[who]:
		steps.append(["say", line[0], line[1], line[2]])
	if talked.size() == 3:
		steps.append_array([["song", "misteri"], ["sfx", "tegang"]])
		steps.append_array(Story.ENDING)
		steps.append(["done"])
	else:
		steps.append(["resume"])
	index = 0
	_once(effect, "lembut")
	var middle: Vector2 = (actors.leo.pos + actors[who].pos) / 2
	_shot(view_angle + 20.0 if who != "sam" else view_angle - 20.0, 2.4, middle, 0.9)
	_next()


func _title_again() -> void:
	talked.clear()
	for who: String in actors:
		actors[who].node.queue_free()
	actors.clear()
	rain.emitting = false
	for player in [music, sound, drizzle]:
		_loop(player, "")
	fader.modulate.a = 1.0
	waiting = false
	_clear_overlay()
	_title()


func _unhandled_input(event: InputEvent) -> void:
	var tap: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	var key: bool = event is InputEventKey and event.pressed and not event.echo
	if mode == "play":
		if tap:
			held = event.pressed
			press = event.position
		elif event is InputEventMouseMotion and held:
			press = event.position
		elif key and event.keycode == KEY_Q:
			_turn(-90.0)
		elif key and event.keycode == KEY_E:
			_turn(90.0)
		elif key and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_A]:
			_talk()
		return
	if (tap and event.pressed) or (key and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_A]):
		_advance()


func _process(delta: float) -> void:
	shake = maxf(0.0, shake - delta * 9.0)
	hint.visible = waiting and text_label.visible_ratio >= 1.0
	if box.visible and speaker != "" and text_label.visible_ratio < 1.0:
		var shown := int(text_label.visible_ratio * text_label.text.length())
		if shown >= letters + 3:
			letters = shown
			_once(blip, "blip_" + speaker)
	if mode != "title" and rain.emitting:  # bunyi jalanan sesekali
		street_time -= delta
		if street_time <= 0.0:
			street_time = randf_range(6.0, 11.0)
			if not effect.playing:
				_once(effect, ["motor", "piring", "bel"][randi() % 3])
	if mode == "play" and not busy:
		_walk(delta)
	_apply_camera()


func _walk(delta: float) -> void:
	var leo: Dictionary = actors.leo
	var screen := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if held:
		var to: Vector2 = press - leo.node.get_global_transform().origin
		screen = to.normalized() if to.length() > 10.0 else Vector2.ZERO
	leo.column = 0
	if screen != Vector2.ZERO:
		# arah di layar diubah ke arah di peta sesuai sudut kamera
		var step: Vector2 = Vector2(screen.x, screen.y * 2.0).normalized().rotated(-deg_to_rad(view_angle)) * 2.4 * delta
		for part in [Vector2(step.x, 0), Vector2(0, step.y)]:
			if _walkable(leo.pos + part, leo.pos):
				leo.pos += part
		leo.look = _direction(step.normalized())
		walk_time += delta * 9.0
		leo.column = 1 + int(walk_time) % 8
	leo.height = move_toward(leo.height, map.height_at(leo.pos), delta * 7.0)
	if not (moving_camera and moving_camera.is_running()):
		camera = camera.lerp(leo.pos, minf(1.0, delta * 5.0))
	near = ""
	for who: String in ["ode", "sam", "thea"]:
		if leo.pos.distance_to(actors[who].pos) < 1.5:
			near = who
	talk_button.visible = near != ""
	if near != "":
		talk_button.text = "Ngobrol: %s" % NAMES[near]


func _walkable(point: Vector2, from: Vector2) -> bool:
	var cell := Vector2i(point.floor())
	if not map.cells.has(cell) or map.cells[cell].kind in ["air", "gedung", "gedung2"]:
		return false
	if cell.y == 2 and cell.x >= 3 and cell.x <= 5:  # meja warung
		return false
	for who: String in ["ode", "sam", "thea"]:
		if point.distance_to(actors[who].pos) < 0.45:
			return false
	for table: Vector2 in map.TABLES:
		if point.distance_to(table) < 0.65:
			return false
	return absf(map.height_at(point) - map.height_at(from)) <= 1.0
