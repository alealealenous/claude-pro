extends Node2D
## Bab 1: Terdampar.

const Story := preload("res://scripts/story.gd")
const Dialog := preload("res://scripts/dialog.gd")
const Touch := preload("res://scripts/touch.gd")

const MAP := Vector2i(40, 23)  # dalam tile 16px
const SHORE_Y := 19 * 16       # batas pasir dan laut
const WALK_SPEED := 60.0
const RUN_SPEED := 115.0
const WALK_STRIDE := 26.0  # jarak (piksel dunia) untuk satu putaran animasi
const RUN_STRIDE := 42.0
const COLS := 13           # per baris sprite: 1 diam, 6 jalan, 6 lari
const NEED := {"wood": 6, "stone": 4, "leaf": 6}
const LABEL := {"wood": "Kayu", "stone": "Batu", "leaf": "Daun"}
const TENT_POS := Vector2(320, 170)

var inventory := {"wood": 0, "stone": 0, "leaf": 0}
var confidence := 5
var state := "intro"  # intro, gather, built, night, done

var _items: Array[Sprite2D] = []
var _solids: Array[Vector2] = []
var _logs: Array[Rect2] = []  # rintangan yang bisa dilompati
var _jumping := false
var _seen := {}
var _after_dialog := Callable()
var _facing := 0
var _walk := 0.0

var leo := Sprite2D.new()
var emote := Sprite2D.new()
var tent := Sprite2D.new()
var camera := Camera2D.new()
var world := Node2D.new()
var dialog := Dialog.new()
var touch := Touch.new()
var shade := ColorRect.new()
var hud_items := Label.new()
var hud_goal := Label.new()
var bar := ProgressBar.new()
var hint := Label.new()
var ending := Label.new()
var sfx := AudioStreamPlayer.new()
var ambient := AudioStreamPlayer.new()

func _ready() -> void:
	seed(12)
	world.y_sort_enabled = true
	_build_ground()
	add_child(world)
	_build_props()
	_build_leo()
	_build_ui()
	add_child(sfx)
	_start_ambient()
	dialog.line_started.connect(_on_line)
	dialog.finished.connect(_on_dialog_finished)
	touch.pressed.connect(_on_touch)
	_say(Story.INTRO, _wake_up)

func _tex(name: String) -> Texture2D:
	return load("res://assets/sprites/%s.png" % name)

func _build_ground() -> void:
	for x in MAP.x:
		for y in MAP.y:
			var kind := "grass" if y < 9 else ("sand" if y * 16 < SHORE_Y else "sea")
			var t := Sprite2D.new()
			t.texture = _tex(kind)
			t.centered = false
			t.position = Vector2(x, y) * 16
			add_child(t)

## Sprite yang "kakinya" ada di posisinya, supaya urutan depan-belakang benar.
func _prop(name: String, pos: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex(name)
	s.position = pos
	s.offset = Vector2(0, -s.texture.get_height() / 2.0)
	world.add_child(s)
	return s

func _build_props() -> void:
	for p in [Vector2(70, 130), Vector2(150, 90), Vector2(240, 110), Vector2(430, 100), Vector2(520, 140), Vector2(590, 90), Vector2(40, 220), Vector2(600, 240), Vector2(330, 70)]:
		_prop("palm", p)
		_solids.append(p)
	for p in [Vector2(290, 236), Vector2(130, 215), Vector2(450, 262)]:
		_prop("log_h", p)
		_logs.append(Rect2(p.x - 16, p.y - 9, 32, 9))
	for p in [Vector2(232, 180), Vector2(430, 155)]:
		_prop("log_v", p)
		_logs.append(Rect2(p.x - 6, p.y - 28, 12, 28))
	_prop("wreck", Vector2(230, 300))
	_solids.append(Vector2(230, 298))
	tent.texture = _tex("tent_spot")
	tent.position = TENT_POS
	tent.offset = Vector2(0, -18)
	world.add_child(tent)
	var spots := {
		"wood": [Vector2(180, 190), Vector2(100, 160), Vector2(410, 240), Vector2(470, 180), Vector2(130, 270), Vector2(550, 280), Vector2(280, 130)],
		"stone": [Vector2(90, 280), Vector2(380, 285), Vector2(500, 230), Vector2(200, 135), Vector2(580, 180)],
		"leaf": [Vector2(60, 100), Vector2(170, 120), Vector2(260, 80), Vector2(390, 130), Vector2(460, 90), Vector2(550, 120), Vector2(350, 220)],
	}
	for kind in spots:
		for p in spots[kind]:
			var item := _prop(kind, p)
			item.set_meta("kind", kind)
			_items.append(item)

func _build_leo() -> void:
	leo.texture = _tex("leo_lying")
	leo.position = Vector2(290, 270)
	leo.offset = Vector2(0, -24)
	leo.scale = Vector2(0.5, 0.5)
	world.add_child(leo)
	emote.position = Vector2(0, -74)
	emote.visible = false
	leo.add_child(emote)
	camera.zoom = Vector2(2.5, 2.5)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = MAP.x * 16
	camera.limit_bottom = MAP.y * 16
	leo.add_child(camera)

func _stand() -> void:
	leo.texture = _tex("leo")
	leo.hframes = COLS
	leo.vframes = 4
	leo.offset = Vector2(0, -32)

func _wake_up() -> void:
	_stand()
	state = "gather"
	_update_hud()

func _build_ui() -> void:
	var night_layer := CanvasLayer.new()
	night_layer.layer = 1
	shade.color = Color(0.04, 0.05, 0.16, 0.0)
	shade.size = Vector2(640, 360)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	night_layer.add_child(shade)
	add_child(night_layer)

	var hud := CanvasLayer.new()
	hud.layer = 3
	add_child(hud)
	for label in [hud_items, hud_goal, hint, ending]:
		label.add_theme_color_override("font_outline_color", Color("2b1e24"))
		label.add_theme_constant_override("outline_size", 6)
		hud.add_child(label)
	hud_items.position = Vector2(12, 8)
	hud_goal.position = Vector2(12, 32)
	var caption := Label.new()
	caption.text = "Percaya diri"
	caption.position = Vector2(480, 8)
	caption.add_theme_color_override("font_outline_color", Color("2b1e24"))
	caption.add_theme_constant_override("outline_size", 6)
	hud.add_child(caption)
	bar.position = Vector2(480, 34)
	bar.size = Vector2(146, 12)
	bar.show_percentage = false
	bar.value = confidence
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("ffcf6b")
	bar.add_theme_stylebox_override("fill", fill)
	hud.add_child(bar)
	hint.position = Vector2(0, 318)
	hint.size = Vector2(640, 24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ending.position = Vector2(0, 120)
	ending.size = Vector2(640, 120)
	ending.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(dialog)
	add_child(touch)

func _start_ambient() -> void:
	var waves: AudioStreamWAV = load("res://assets/sounds/waves.wav")
	ambient.stream = waves
	ambient.volume_db = -10
	ambient.finished.connect(ambient.play)
	add_child(ambient)
	ambient.play()

func _sound(name: String) -> void:
	sfx.stream = load("res://assets/sounds/%s.wav" % name)
	sfx.play()

func _show_emote(mood: String) -> void:
	emote.visible = mood != ""
	if mood == "":
		return
	emote.texture = _tex("emote_" + mood)
	_sound({"sad": "huhh", "happy": "hyahh", "shock": "hah", "think": "hmm"}[mood])
	emote.scale = Vector2(0.4, 0.4)
	create_tween().tween_property(emote, "scale", Vector2(2, 2), 0.25).set_trans(Tween.TRANS_BACK)

func _say(lines: Array, after := Callable()) -> void:
	_after_dialog = after
	hint.visible = false
	touch.visible = false
	dialog.play(lines)

func _on_line(who: String, mood: String) -> void:
	if who == "leo":
		_show_emote(mood)
	else:
		emote.visible = false

func _on_dialog_finished() -> void:
	emote.visible = false
	touch.visible = true
	var next := _after_dialog
	_after_dialog = Callable()
	if next.is_valid():
		next.call()

func _boost(amount: int) -> void:
	confidence = mini(confidence + amount, 100)
	create_tween().tween_property(bar, "value", float(confidence), 0.4)

func _enough() -> bool:
	for kind in NEED:
		if inventory[kind] < NEED[kind]:
			return false
	return true

func _update_hud() -> void:
	var parts: Array[String] = []
	for kind in NEED:
		parts.append("%s %d/%d" % [LABEL[kind], inventory[kind], NEED[kind]])
	hud_items.text = "   ".join(parts) if state == "gather" else ""
	if state == "gather":
		hud_goal.text = "Bangun tenda di tanah bertanda" if _enough() else "Kumpulin bahan buat tenda"
	else:
		hud_goal.text = ""

func _nearest_item() -> Sprite2D:
	for item in _items:
		if item.position.distance_to(leo.position) < 22:
			return item
	return null

func _near_tent() -> bool:
	return leo.position.distance_to(TENT_POS) < 40

func _on_touch(button: String) -> void:
	if dialog.active:
		dialog.advance()
	elif button == "a":
		_on_action()
	elif button == "b":
		_try_jump()

func _forward() -> Vector2:
	return [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT][_facing]

## Titik mendarat kalau ada batang kayu di depan, atau Vector2.INF kalau tidak ada.
func _jump_target() -> Vector2:
	var dir := _forward()
	for d in range(2, 25, 2):
		for log_rect in _logs:
			if log_rect.has_point(leo.position + dir * d):
				for far in range(d + 2, d + 50, 2):
					var land: Vector2 = leo.position + dir * far
					if not log_rect.grow(5).has_point(land):
						return Vector2.INF if _blocked(land) else land
	return Vector2.INF

func _try_jump() -> void:
	if state != "gather" or _jumping:
		return
	var land := _jump_target()
	if land == Vector2.INF:
		return
	_jumping = true
	_sound("jump")
	leo.frame = _facing * COLS + 8  # pose lari
	var start := leo.position
	var arc := func(t: float) -> void:
		leo.position = start.lerp(land, t)
		leo.offset.y = -32.0 - sin(t * PI) * 30.0
	var tween := create_tween()
	tween.tween_method(arc, 0.0, 1.0, 0.38)
	await tween.finished
	_jumping = false

func _on_action() -> void:
	if dialog.active:
		return
	if state == "done":
		get_tree().reload_current_scene()
		return
	if state != "gather" or _jumping:
		return
	var item := _nearest_item()
	if item:
		_pick(item)
	elif _near_tent():
		if _enough():
			_build_tent()
		else:
			_say(Story.NOT_ENOUGH)

func _pick(item: Sprite2D) -> void:
	var kind: String = item.get_meta("kind")
	var had_enough := _enough()
	inventory[kind] += 1
	_items.erase(item)
	item.queue_free()
	_sound("pickup")
	_boost(2)
	_update_hud()
	if _enough() and not had_enough:
		_say(Story.ALL_GATHERED)
	elif not _seen.has(kind):
		_say(Story.FIRST_PICK[kind])
	_seen[kind] = true

func _build_tent() -> void:
	state = "built"
	tent.texture = _tex("tent")
	_solids.append(TENT_POS + Vector2(0, -6))
	leo.position = TENT_POS + Vector2(0, 26)
	leo.frame = COLS
	_facing = 1
	_sound("build")
	for kind in NEED:
		inventory[kind] -= NEED[kind]
	_boost(30)
	_update_hud()
	await get_tree().create_timer(0.8).timeout
	_say(Story.BUILT, _fall_night)

func _fall_night() -> void:
	state = "night"
	leo.frame = 0
	create_tween().tween_property(shade, "color:a", 0.6, 2.0)
	await get_tree().create_timer(2.0).timeout
	_say(Story.NIGHT, _finish)

func _finish() -> void:
	state = "done"
	_boost(10)
	create_tween().tween_property(shade, "color:a", 0.85, 1.0)
	ending.text = "BAB 1 SELESAI\n\nPercaya diri Leo: %d%%\n\nTekan A buat main lagi" % confidence

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SHIFT, KEY_K] and not dialog.active:
			_try_jump()
		if event.keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
			if dialog.active:
				dialog.advance()
			else:
				_on_action()

func _blocked(pos: Vector2) -> bool:
	if pos.x < 8 or pos.x > MAP.x * 16 - 8 or pos.y < 40 or pos.y > SHORE_Y + 4:
		return true
	for s in _solids:
		var wide := 22.0 if s.distance_to(TENT_POS) < 10 else 9.0
		if absf(pos.x - s.x) < wide and absf(pos.y - s.y) < 7:
			return true
	for log_rect in _logs:
		if log_rect.grow(3).has_point(pos):
			return true
	return false

func _process(delta: float) -> void:
	if _jumping:
		return
	if state != "gather" or dialog.active:
		if leo.hframes == COLS:
			leo.frame = _facing * COLS
		return
	var dir := touch.direction
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	var running := touch.b_held or Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_physical_key_pressed(KEY_K)
	if keys != Vector2.ZERO:
		dir = keys.normalized()
	var moved := 0.0
	if dir != Vector2.ZERO:
		var step := dir.normalized() * (RUN_SPEED if running else WALK_SPEED) * delta
		var before := leo.position
		if not _blocked(leo.position + Vector2(step.x, 0)):
			leo.position.x += step.x
		if not _blocked(leo.position + Vector2(0, step.y)):
			leo.position.y += step.y
		moved = leo.position.distance_to(before)
		if absf(dir.x) > absf(dir.y):
			_facing = 3 if dir.x > 0 else 2
		else:
			_facing = 0 if dir.y > 0 else 1
	if moved > 0.0:
		# Frame mengikuti jarak tempuh, jadi kaki tidak meluncur.
		_walk = fposmod(_walk + moved / (RUN_STRIDE if running else WALK_STRIDE), 1.0)
		leo.frame = _facing * COLS + (7 if running else 1) + int(_walk * 6) % 6
	else:
		_walk = 0.0
		leo.frame = _facing * COLS
	var item := _nearest_item()
	if item:
		hint.text = "A / Spasi: ambil %s" % LABEL[item.get_meta("kind")].to_lower()
	elif _near_tent():
		hint.text = "A / Spasi: bangun tenda"
	elif _jump_target() != Vector2.INF:
		hint.text = "B / Shift: lompat"
	hint.visible = item != null or _near_tent() or _jump_target() != Vector2.INF
