extends Node2D
## Pemutar cutscene dan bagian main di Zakrya. Naskahnya di story.gd, latar dan figurannya di scene.gd.

const Story := preload("res://story.gd")
const Scene := preload("res://scene.gd")
const NAMES := {"leo": "Leo", "ode": "Ode", "sam": "Sam", "thea": "Thea"}
# warga: [nama, sprite untuk potret, bunyi ketik]
const FOLK := {"ibu": ["Ibu Warung", "ibu_front", "thea"], "mhs": ["Mahasiswa", "mhs2_right", "ode"], "kakek": ["Kakek", "kakek_r0", "sam"]}
const PLAY_ZOOM := 0.9
const SAFE := Vector2(940, 580)  # pusat kafe; kamera selalu bisa kembali ke sini
# seluruh gambar boleh disorot: kotanya diorama di atas latar gelap
const VIEW := [Vector2(0, 0), Vector2(1672, 0), Vector2(1672, 941), Vector2(0, 941)]
const CUTSCENE := 0.75  # pengali zoom adegan: makin kecil makin jauh
# titik ajak bicara para saksi: [tempat Leo mendekat, jarak, tinggi tanda seru]
const WITNESS := {"ibu": [Vector2(960, 605), 110.0, Vector2(992, 386)], "mhs": [Vector2(692, 615), 100.0, Vector2(692, 500)]}
# lantai yang bisa diinjak Leo, dan meja/tiang yang menghalangi
const FLOOR := [Vector2(440, 640), Vector2(560, 560), Vector2(620, 535), Vector2(790, 540), Vector2(1000, 600), Vector2(1100, 615),
	Vector2(1230, 565), Vector2(1440, 540), Vector2(1470, 565), Vector2(830, 815), Vector2(700, 750), Vector2(560, 690)]
const BLOCKS := [Vector3(692, 575, 62), Vector3(876, 650, 82), Vector3(1158, 578, 66), Vector3(767, 778, 22), Vector3(575, 650, 30),
	Vector3(618, 702, 34), Vector3(668, 725, 44),
	Vector3(692, 606, 52), Vector3(748, 604, 30), Vector3(642, 614, 30)]

var world: Node2D
var town: Node2D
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
var cover: Control        # layar judul
var cover_art: TextureRect
var bars: Array[ColorRect] = []
var glows: Array[Sprite2D] = []
var prompt: Label
var cover_move: Tween
var objective: Label
var skip_button: Button
var talk_button: Button
var zoom_button: Button
var music: AudioStreamPlayer
var sound: AudioStreamPlayer
var drizzle: AudioStreamPlayer
var music_two: AudioStreamPlayer
var chatter: AudioStreamPlayer
var stove: AudioStreamPlayer
var street: AudioStreamPlayer
var shout: AudioStreamPlayer
var shout_time := 4.0
var shout_again := false
var reaction: AudioStreamPlayer
var horn_time := 6.0
var granny: AudioStreamPlayer
var honk: AudioStreamPlayer
var fading: Tween
# bunyi reaksi untuk obrolan bebas, menurut ekspresi
const MOOD := {"bingung": "heran", "mikir": "misteri", "ketawa": "ketawa", "cengengesan": "ketawa", "pede": "semangat",
	"semangat": "semangat", "panik": "tegang", "kaget": "kaget", "marah": "kesel", "capek": "hela", "pusing": "lucu"}
const MP3 := ["ibu", "paket", "storm", "waltz"]
var effect: AudioStreamPlayer
var blip: AudioStreamPlayer
var rain: CPUParticles2D

var steps: Array = []
var index := 0
var waiting := false
var busy := false
var typing: Tween
var moving_camera: Tween
var screen_size := Vector2(640, 360)
var min_zoom := 0.1
var sky_art: TextureRect
var diorama: ColorRect
var backdrop: TextureRect
var music_by: Label
var by_line: HBoxContainer
var warm: Array[Resource] = []
var mode := "load"     # load, gate, title, story, play
var clues := {}         # saksi -> petunjuk
var touch := false
var pad: Node2D
var notes: Panel
var notes_label: Label
var notes_button: Button
var choices: Array[Button] = []
var options: Array = []
var picked := 0
var guard := 0.0        # ketukan diabaikan sesaat setelah obrolan dibuka
var marks := {}
var talked := {}
var held := false
var press := Vector2.ZERO
var walk_time := 0.0
var near := ""
var camera := SAFE
var zoom := 0.85
var roll := 0.0          # kemiringan kamera (derajat)
var life := 0.0
var play_zoom := PLAY_ZOOM
var last_side := "l"
var going_up := false
var walking := false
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
	sky_art = glow
	world = Node2D.new()
	add_child(world)
	town = Scene.new()
	world.add_child(town)
	town.passed.connect(func(kind: String) -> void:
		if mode in ["load", "gate", "title"]:
			return
		_once(street, "deru_mobil" if kind.begins_with("mobil") else "deru_motor"))
	music = _player(-11.0, true)
	music_two = _player(-60.0, true)
	chatter = _player(-13.0, true)
	stove = _player(-22.0, true)
	street = _player(-9.0, false)
	shout = _player(-7.0, false)
	granny = _player(-2.0, false)
	honk = _player(-10.0, false)
	reaction = _player(-5.0, false)
	shout.finished.connect(func() -> void:  # "Dopi COD" selalu dua kali
		if shout_again:
			shout_again = false
			shout.play())
	sound = _player(-7.0, true)
	drizzle = _player(-12.0, true)
	effect = _player(-4.0, false)
	blip = _player(-10.0, false)
	_build_ui()
	_build_quest()
	get_viewport().size_changed.connect(_layout)
	_layout()
	_apply_camera()
	_load_all()


func _player(volume: float, looping: bool) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.volume_db = volume
	if looping:
		player.finished.connect(func() -> void: player.play())
	add_child(player)
	return player


func _loop(player: AudioStreamPlayer, sound_name: String) -> void:
	var path := "res://a/amb/%s.%s" % [sound_name, "mp3" if sound_name in MP3 else "wav"]
	if sound_name == "":
		player.stop()
		player.stream = null
	elif player.stream == null or player.stream.resource_path != path:
		player.stream = load(path)
		player.play()


## ganti lagu dengan transisi halus
func _song(sound_name: String) -> void:
	if sound_name != "" and music.playing and music.stream != null and music.stream.resource_path.ends_with(sound_name + ".mp3"):
		return
	var old := music
	music = music_two
	music_two = old
	if fading:
		fading.kill()
	fading = create_tween().set_parallel(true)
	fading.tween_property(old, "volume_db", -50.0, 0.7)
	music.stop()
	music.stream = null
	if sound_name != "":
		music.volume_db = -30.0
		_loop(music, sound_name)
		fading.tween_property(music, "volume_db", -13.0, 0.7)
	fading.chain().tween_callback(old.stop)


func _once(player: AudioStreamPlayer, sound_name: String) -> void:
	player.stream = load("res://a/amb/%s.%s" % [sound_name, "mp3" if sound_name in MP3 else "wav"])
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
	var post := CanvasLayer.new()  # di atas dunia, di bawah teks dan tombol
	post.layer = 1
	add_child(post)
	diorama = ColorRect.new()
	diorama.mouse_filter = Control.MOUSE_FILTER_IGNORE
	diorama.material = ShaderMaterial.new()
	diorama.material.shader = load("res://diorama.gdshader")
	post.add_child(diorama)
	ui = CanvasLayer.new()
	ui.layer = 2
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
	box.position = Vector2(10, 260)
	box.size = Vector2(620, 96)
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
	text_label = _label(box, Vector2(162, 27), Vector2(448, 66), 13, Color("fff2dc"))
	text_label.add_theme_constant_override("line_spacing", -2)
	hint = _label(box, Vector2(600, 74), Vector2(20, 20), 14, Color("c9b184"))
	hint.text = "»"

	objective = _label(ui, Vector2(20, 8), Vector2(600, 26), 14, Color.WHITE)
	objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective.add_theme_color_override("font_outline_color", Color("1c1018"))
	objective.add_theme_constant_override("outline_size", 6)
	talk_button = _button("Ngobrol", Vector2(510, 296), Vector2(116, 50), _talk)
	zoom_button = _button("Zoom", Vector2(14, 306), Vector2(86, 42), _zoom)

	fader = ColorRect.new()
	fader.color = Color("0d0914")
	fader.size = Vector2(640, 360)
	fader.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fader)
	card_title = _label(ui, Vector2(20, 130), Vector2(600, 44), 30, Color("ffd27a"))
	card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_sub = _label(ui, Vector2(20, 186), Vector2(600, 30), 16, Color("e8dcc8"))
	card_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_build_cover()
	skip_button = _button("Lewati »", Vector2(540, 10), Vector2(90, 34), _skip)
	_clear_overlay()


func _layout() -> void:
	screen_size = get_viewport().get_visible_rect().size
	var w := screen_size.x
	var h := screen_size.y
	var mid := w / 2.0
	var low := 0.1
	var high := 4.0
	for i in 20:
		var half := (low + high) / 2.0
		if _covered(SAFE, half, 0.0):
			high = half
		else:
			low = half
	min_zoom = high
	sky_art.size = screen_size
	diorama.size = screen_size
	rain.position = Vector2(mid + 20, -20)
	rain.emission_rect_extents = Vector2(mid + 40, 4)
	box.position = Vector2(mid - 310, h - 100)
	objective.position = Vector2(mid - 300, 10)
	talk_button.position = Vector2(mid - 90, h - 44)
	talk_button.size = Vector2(180, 36)
	zoom_button.position = Vector2(14, 8)
	zoom_button.size = Vector2(96, 30)
	if notes:
		notes.position = Vector2(mid - 220, h / 2.0 - 95)
		for i in choices.size():
			choices[i].position = Vector2(mid - 130, h - 72 + i * 36)
		pad.get_node("arrows").position = Vector2(14, h - 140)
		pad.get_node("ab").position = Vector2(w - 122, h - 140)
	skip_button.position = Vector2(w - 100, 10)
	fader.size = screen_size
	card_title.position = Vector2(mid - 300, h / 2.0 - 50)
	card_sub.position = Vector2(mid - 300, h / 2.0 + 6)
	cover.size = screen_size
	backdrop.size = screen_size
	cover_art.position.x = mid - 320
	cover_art.material.set_shader_parameter("fade", 0.09 if w > 660.0 else 0.0)
	for bar in bars:
		bar.size.x = w
	prompt.position.x = mid - 300
	by_line.position.x = mid - 320
	music_by.position.x = mid - 300


func _clear_overlay() -> void:
	box.hide()
	objective.hide()
	talk_button.hide()
	zoom_button.hide()
	if notes_button:
		notes_button.hide()
		notes.hide()
		pad.hide()


func _build_cover() -> void:
	cover = Control.new()
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.size = Vector2(640, 360)
	cover.clip_contents = true
	ui.add_child(cover)
	ui.move_child(cover, 0)  # di bawah hujan, di bawah tirai
	backdrop = TextureRect.new()  # pengisi pinggir layar lebar
	backdrop.texture = load("res://a/zk/title.jpg")
	backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.modulate = Color(0.35, 0.33, 0.45)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(backdrop)
	cover_art = TextureRect.new()
	cover_art.texture = load("res://a/zk/title.jpg")
	cover_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	cover_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover_art.size = Vector2(640, 360)
	cover_art.pivot_offset = Vector2(320, 180)
	var soft := ShaderMaterial.new()  # tepi kiri-kanan melebur ke latar pengisi
	soft.shader = Shader.new()
	soft.shader.code = "shader_type canvas_item; uniform float fade = 0.0; void fragment() { COLOR.a *= smoothstep(0.0, max(fade, 0.0001), UV.x) * smoothstep(0.0, max(fade, 0.0001), 1.0 - UV.x); }"
	cover_art.material = soft
	cover_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(cover_art)
	# pendar lampu yang berkedip pelan (titik dalam piksel gambar)
	var dot := GradientTexture2D.new()
	dot.gradient = Gradient.new()
	dot.gradient.colors = PackedColorArray([Color(1, 0.75, 0.35, 0.55), Color(1, 0.6, 0.2, 0)])
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for spot in [Vector2(196, 500), Vector2(1413, 745), Vector2(40, 570), Vector2(1517, 265)]:
		var glow := Sprite2D.new()
		glow.texture = dot
		glow.material = add
		glow.position = spot * 640.0 / 1672.0
		cover_art.add_child(glow)
		glows.append(glow)
	for top in [true, false]:  # garis hitam ala bioskop
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.size = Vector2(640, 60)
		bar.position = Vector2(0, -60 if top else 360)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cover.add_child(bar)
		bars.append(bar)
	prompt = _label(cover, Vector2(20, 307), Vector2(600, 18), 13, Color("fff2dc"))
	prompt.text = "Ketuk untuk mulai"
	var by := HBoxContainer.new()
	by_line = by
	by.position = Vector2(0, 325)
	by.size = Vector2(640, 16)
	by.alignment = BoxContainer.ALIGNMENT_CENTER
	by.add_theme_constant_override("separation", 4)
	by.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(by)
	for part in ["Created by : Ale with", "♥", "in Bekasi City"]:
		if part == "♥":  # digambar sendiri supaya pasti muncul
			var holder := Control.new()
			holder.custom_minimum_size = Vector2(13, 16)
			var heart := Polygon2D.new()
			heart.color = Color("ff4d6d")
			heart.polygon = PackedVector2Array([Vector2(6.5, 14), Vector2(0.5, 8), Vector2(0.5, 5), Vector2(2.5, 3), Vector2(4.5, 3),
				Vector2(6.5, 5), Vector2(8.5, 3), Vector2(10.5, 3), Vector2(12.5, 5), Vector2(12.5, 8)])
			holder.add_child(heart)
			by.add_child(holder)
		else:
			var word := Label.new()
			word.text = part
			word.add_theme_font_size_override("font_size", 11)
			word.add_theme_color_override("font_color", Color("ffd27a"))
			word.add_theme_color_override("font_outline_color", Color("1c1018"))
			word.add_theme_constant_override("outline_size", 4)
			by.add_child(word)
	music_by = _label(cover, Vector2(20, 341), Vector2(600, 12), 8, Color("a99fb8"))
	music_by.text = "Musik: Pufino - Irish Waltz, Aylex - Storm (freetouse.com)"
	music_by.add_theme_color_override("font_outline_color", Color("1c1018"))
	music_by.add_theme_constant_override("outline_size", 3)
	for label in [prompt, music_by]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_color_override("font_outline_color", Color("1c1018"))
	prompt.add_theme_constant_override("outline_size", 5)


## semua suara dan wajah disiapkan di awal supaya tidak macet di tengah cerita
func _load_all() -> void:
	mode = "load"
	skip_button.hide()
	cover.hide()
	card_sub.text = ""
	card_title.show()
	card_sub.show()
	var files := PackedStringArray()
	for file in ResourceLoader.list_directory("res://a/amb"):
		if file.get_extension() in ["mp3", "wav"]:
			files.append("res://a/amb/" + file)
	for folder in ResourceLoader.list_directory("res://a/face"):
		for file in ResourceLoader.list_directory("res://a/face/" + folder):
			if file.get_extension() == "png":
				files.append("res://a/face/%s%s" % [folder, file])
	for i in files.size():
		card_title.text = "Memuat... %d%%" % (i * 100 / files.size())
		await get_tree().process_frame
		var item: Resource = load(files[i])
		warm.append(item)
		if item is AudioStream and OS.has_feature("web"):
			AudioServer.register_stream_as_sample(item)
	_gate()


## browser baru mengizinkan suara setelah layar disentuh
func _gate() -> void:
	mode = "gate"
	skip_button.hide()
	cover.hide()
	card_title.text = ""
	card_sub.text = "Ketuk untuk membuka"
	card_title.show()
	card_sub.show()


func _title() -> void:
	mode = "title"
	skip_button.hide()
	card_title.hide()
	card_sub.hide()
	_song("storm")
	cover.show()
	rain.emitting = true
	cover_art.scale = Vector2(1.18, 1.18)
	cover_art.position = Vector2((screen_size.x - 640) / 2.0, -14)
	prompt.modulate.a = 0.0
	bars[0].position.y = -60
	bars[1].position.y = 360
	cover_move = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	cover_move.tween_property(cover_art, "scale", Vector2(1.0, 1.0), 9.0)
	cover_move.tween_property(cover_art, "position", Vector2((screen_size.x - 640) / 2.0, 0), 9.0)
	cover_move.tween_property(bars[0], "position:y", -46.0, 2.0)  # tipis, judul tetap utuh
	cover_move.tween_property(bars[1], "position:y", 354.0, 2.0)
	_fade(0.0, 2.5)


func _leave_title() -> void:
	await _fade(1.0, 0.9)
	cover.hide()
	rain.emitting = false
	_start()


func _start() -> void:
	mode = "story"
	steps = Story.STEPS
	index = 0
	skip_button.show()
	_next()


# ---------------- tokoh dan kamera ----------------

func _show_actor(who: String, x: float, y: float, pose: String) -> void:
	if not actors.has(who):
		var node: Sprite2D = town.sprite_at(who + "_front", Vector2(x, y))
		var shadow := Polygon2D.new()
		var ring := PackedVector2Array()
		for i in 14:
			ring.append(Vector2(cos(i * TAU / 14) * 23, sin(i * TAU / 14) * 8))
		shadow.polygon = ring
		shadow.color = Color(0, 0, 0, 0.3)
		shadow.show_behind_parent = true
		node.add_child(shadow)
		actors[who] = {"node": node, "shadow": shadow}
	var actor: Dictionary = actors[who]
	actor.pos = Vector2(x, y)
	actor.pose = pose
	actor.shadow.visible = not pose.begins_with("sit")


func _place_actors() -> void:
	for who: String in actors:
		var actor: Dictionary = actors[who]
		var node: Sprite2D = actor.node
		town.set_art(node, "%s_%s" % [who, actor.pose])
		node.position = actor.pos  # diam selama dialog
		node.z_index = int(actor.pos.y)


## benar kalau seluruh layar masih berisi gambar kota
func _covered(centre: Vector2, at_zoom: float, angle: float) -> bool:
	var half := screen_size / 2.0
	for corner in [-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)]:
		if not Geometry2D.is_point_in_polygon(centre + corner.rotated(-angle) / at_zoom, PackedVector2Array(VIEW)):
			return false
	return true


func _clamped(centre: Vector2, at_zoom: float, angle := 0.0) -> Vector2:
	if _covered(centre, at_zoom, angle):
		return centre
	var low := 0.0
	var high := 1.0
	for i in 16:
		var mid := (low + high) / 2.0
		if _covered(centre.lerp(SAFE, mid), at_zoom, angle):
			high = mid
		else:
			low = mid
	return centre.lerp(SAFE, high)


func _apply_camera() -> void:
	_place_actors()
	var breathe := zoom
	var angle := deg_to_rad(roll)
	breathe = maxf(breathe, min_zoom)  # jangan sampai keluar gambar
	var centre := _clamped(camera, breathe, angle)
	var jitter := Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	world.scale = Vector2(breathe, breathe)
	world.rotation = angle
	world.position = screen_size / 2.0 + jitter - (centre * breathe).rotated(angle)


func _shot(to_zoom: float, at: Vector2, seconds: float, to_roll: float) -> void:
	if moving_camera:
		moving_camera.kill()
	# mulai dan tujuan dijepit dulu, supaya tidak ada koreksi mendadak di tengah gerakan
	to_zoom = maxf(to_zoom, min_zoom)
	at = _clamped(at, to_zoom)
	zoom = maxf(zoom, min_zoom)
	camera = _clamped(camera, zoom)
	if seconds <= 0.0:
		zoom = to_zoom
		camera = at
		roll = to_roll
		return
	moving_camera = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	moving_camera.tween_property(self, "zoom", to_zoom, seconds)
	moving_camera.tween_property(self, "camera", at, seconds)
	moving_camera.tween_property(self, "roll", to_roll, seconds)


func _zoom() -> void:
	play_zoom = 1.25 if is_equal_approx(play_zoom, PLAY_ZOOM) else (0.7 if play_zoom > PLAY_ZOOM else PLAY_ZOOM)
	_once(effect, "tanya")
	_shot(play_zoom, actors.leo.pos + Vector2(0, -50), 0.5, 0.0)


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
			"react":
				_once(reaction, "react_" + step[1])
			"ambience":
				_loop(chatter, "keramaian")
				_loop(stove, "masak")
			"song":
				_song(step[1])
			"sfx":
				_once(granny if step[1] == "ibu" else effect, step[1])
			"rain":
				rain.emitting = step[1]
				_loop(drizzle, "hujan" if step[1] else "")
			"shake":
				shake = 4.0
			"shot":
				_shot(step[1] * CUTSCENE, Vector2(step[2], step[3]), step[4], step[5])
			"wait":
				await _reveal()
				busy = true
				await get_tree().create_timer(step[1]).timeout
				busy = false
			"drive":
				town.drive(step[1])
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
			"choice":
				_ask(step[1])
				return
			"clue":
				clues[step[1]] = step[2]
				_once(effect, "tanya")
				_say("", "", "Petunjuk didapat (%d/3): %s" % [clues.size(), step[2]])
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
		moving_camera.tween_property(self, "camera", Vector2(lerpf(840.0, actors[who].pos.x, 0.2), 645.0), 0.7)
	box.show()
	who_label.text = FOLK[who][0] if who in FOLK else NAMES.get(who, "")
	face.visible = who != ""
	if who in FOLK:  # potret warga dipotong dari sprite-nya
		var art: Texture2D = load("res://a/zk/%s.png" % FOLK[who][1])
		var head := AtlasTexture.new()
		head.atlas = art
		head.region = Rect2(0, 0, art.get_width(), art.get_height() * 0.52)
		face.texture = head
	elif who != "":
		var path := "res://a/face/%s/%s.png" % [who, expression]
		if not ResourceLoader.exists(path):
			path = "res://a/face/%s/senyum.png" % who
		face.texture = load(path)
	text_label.position = Vector2(162 if who != "" else 22, 27 if who != "" else 18)
	text_label.size.x = 606 - text_label.position.x
	text_label.text = text
	text_label.visible_ratio = 0.0
	letters = 0
	typing = create_tween()
	typing.tween_property(text_label, "visible_ratio", 1.0, text.length() * 0.036)
	waiting = true


func _advance() -> void:
	if busy or mode == "load" or life < guard or not options.is_empty() or notes.visible:
		return
	if mode == "gate":
		_title()
		return
	if mode == "title":
		_leave_title()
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
	_seat_crew()
	_show_actor("leo", 815, 712, "front")
	play_zoom = PLAY_ZOOM
	_shot(play_zoom, actors.leo.pos + Vector2(0, -50), 0.0, 0.0)
	_apply_camera()
	await _fade(0.0, 0.5)
	_resume()


func _seat_crew() -> void:
	_show_actor("ode", 829, 685, "sit_right")
	_show_actor("sam", 912, 614, "sit_front")
	_show_actor("thea", 924, 677, "sit_left")


func _resume() -> void:
	mode = "play"
	waiting = false
	speaker = ""
	town.halt = false
	_shot(play_zoom, actors.leo.pos + Vector2(0, -50), 0.7, 0.0)
	zoom_button.show()
	notes_button.text = "Catatan %d/3" % clues.size()
	notes_button.show()
	pad.visible = touch
	objective.text = "Cari petunjuk soal Istana Abran (%d/3)" % clues.size() if clues.size() < 3 else "Lengkap! Balik ke meja, rundingin bareng."
	if not touch:
		objective.text += "  ·  panah: jalan, A: ajak bicara, S: catatan"
	objective.show()


func _talk() -> void:
	if near == "" or mode != "play" or notes.visible:
		return
	var who := near
	mode = "story"
	held = false
	guard = life + 0.35
	_clear_overlay()
	var at: Vector2
	var steps_now: Array = []
	if who in FOLK:
		town.halt = true
		at = _folk_position(who)
		var witness: Dictionary = Story.QUEST[who]
		if clues.has(who):
			steps_now.append(["say", who, "", "Udah, cuma itu yang gue tahu." if who == "mhs" else "Cuma itu yang bisa diceritain, Nak."])
		else:
			for line in witness.buka:
				steps_now.append(["say", line[0], line[1], line[2]])
			var both: Array = []
			for option in witness.pilihan:
				both.append([option[0], _lines(option[1]) + [["clue", who, witness.petunjuk], ["resume"]]])
			steps_now.append(["choice", both])
	else:
		at = actors[who].pos
		talked[who] = true
		if clues.size() >= 3:
			steps_now = _lines(Story.RUNDING.map(func(line: Array) -> Array: return line.slice(1)))
			var last: Array = []
			for option in Story.PUTUSAN:
				last.append([option[0], _lines(option[1]) + Story.ENDING + [["done"]]])
			steps_now.append(["choice", last])
		else:
			steps_now = _lines(Story.TALK[who])
	if steps_now.back()[0] != "choice":
		steps_now.append(["resume"])
	actors.leo.pose = "front" if at.x > actors.leo.pos.x else "front_l"
	walking = false
	steps = steps_now
	index = 0
	_once(effect, "lembut")
	var middle: Vector2 = (actors.leo.pos + at) / 2
	# keduanya harus utuh di atas kotak dialog
	var top: float = minf(actors.leo.pos.y, at.y) - 110.0
	var bottom: float = maxf(actors.leo.pos.y, at.y)
	var fit := minf(1.05, 232.0 / (bottom - top))
	_shot(fit, Vector2(middle.x, (top + bottom) / 2.0 + 48.0 / fit), 1.0, 0.0)
	_next()


## baris [siapa, ekspresi, kalimat] menjadi langkah, lengkap dengan bunyi reaksinya
func _lines(lines: Array) -> Array:
	var out: Array = []
	for line: Array in lines:
		if MOOD.has(line[1]):
			out.append(["react", MOOD[line[1]]])
		out.append(["say", line[0], line[1], line[2]])
	return out


func _folk_position(who: String) -> Vector2:
	if who == "kakek":
		return town.walkers[0].node.position
	return WITNESS[who][0]


## ---------------- pilihan, catatan, tanda seru, tombol layar ----------------

func _build_quest() -> void:
	touch = DisplayServer.is_touchscreen_available()
	for i in 2:
		var button := _button("", Vector2.ZERO, Vector2(260, 34), _choose.bind(i))
		button.hide()
		choices.append(button)
	notes = Panel.new()
	notes.size = Vector2(440, 190)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.07, 0.13, 0.96)
	style.border_color = Color("c9b184")
	style.set_border_width_all(2)
	style.set_corner_radius_all(5)
	notes.add_theme_stylebox_override("panel", style)
	notes.hide()
	ui.add_child(notes)
	var title := _label(notes, Vector2(16, 10), Vector2(408, 22), 16, Color("ffd27a"))
	title.text = "Catatan Leo: Istana Abran"
	notes_label = _label(notes, Vector2(16, 40), Vector2(408, 142), 12, Color("fff2dc"))
	notes_button = _button("Catatan", Vector2(14, 44), Vector2(96, 30), _toggle_notes)
	notes_button.hide()
	for who in ["ibu", "mhs", "kakek"]:
		var mark := Label.new()
		mark.text = "!"
		mark.add_theme_font_size_override("font_size", 30)
		mark.add_theme_color_override("font_color", Color("ffd23f"))
		mark.add_theme_color_override("font_outline_color", Color("1c1018"))
		mark.add_theme_constant_override("outline_size", 9)
		mark.z_index = 4000
		mark.hide()
		world.add_child(mark)
		marks[who] = mark
	_build_pad()
	_layout()


## tombol di layar HP: panah di kiri, A dan B di kanan
func _build_pad() -> void:
	pad = Node2D.new()
	ui.add_child(pad)
	pad.hide()
	for spec in [["ui_left", "", Vector2(0, 42)], ["ui_right", "", Vector2(84, 42)], ["ui_up", "", Vector2(42, 0)],
			["ui_down", "", Vector2(42, 84)], ["a", "A", Vector2(52, 30)], ["b", "B", Vector2(0, 74)]]:
		var round: bool = spec[0] in ["a", "b"]
		var side := 54 if round else 42
		var image := Image.create(side, side, false, Image.FORMAT_RGBA8)
		for x in side:
			for y in side:
				var from := Vector2(x - side / 2.0 + 0.5, y - side / 2.0 + 0.5)
				var d := from.length() if round else maxf(absf(from.x), absf(from.y))
				if d < side / 2.0:
					image.set_pixel(x, y, Color(0.79, 0.69, 0.52, 0.8) if d > side / 2.0 - 3 else Color(0.09, 0.07, 0.13, 0.55))
		var button := TouchScreenButton.new()
		button.texture_normal = ImageTexture.create_from_image(image)
		button.modulate = Color(1, 1, 1, 0.85)
		button.passby_press = not round
		if round:
			button.pressed.connect(_talk if spec[0] == "a" else _toggle_notes, CONNECT_DEFERRED)
		else:
			button.action = spec[0]
		var letter := Label.new()
		letter.text = spec[1]
		letter.size = Vector2(side, side)
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		letter.add_theme_font_size_override("font_size", 22 if round else 15)
		button.add_child(letter)
		if not round:  # mata panah digambar sendiri
			var arrow := Polygon2D.new()
			arrow.polygon = PackedVector2Array([Vector2(0, -9), Vector2(9, 7), Vector2(-9, 7)])
			arrow.color = Color("fff2dc")
			arrow.position = Vector2(side, side) / 2.0
			arrow.rotation = {"ui_up": 0.0, "ui_right": PI / 2, "ui_down": PI, "ui_left": -PI / 2}[spec[0]]
			button.add_child(arrow)
		var group := "ab" if round else "arrows"
		if not pad.has_node(group):
			var holder := Node2D.new()
			holder.name = group
			pad.add_child(holder)
		button.position = spec[2]
		pad.get_node(group).add_child(button)


func _ask(list: Array) -> void:
	options = list
	picked = 0
	guard = life + 0.35
	box.show()
	who_label.text = "Leo mau jawab apa?"
	face.visible = false
	text_label.text = ""
	waiting = false
	speaker = ""
	for i in choices.size():
		choices[i].text = list[i][0]
		choices[i].show()
	_highlight()


func _highlight() -> void:
	for i in choices.size():
		choices[i].modulate = Color("ffe39a") if i == picked else Color(1, 1, 1, 0.75)


func _choose(i: int) -> void:
	if options.is_empty() or life < guard:
		return
	var chosen: Array = options[i][1]
	options = []
	for button in choices:
		button.hide()
	steps = chosen
	index = 0
	guard = life + 0.2
	_next()


func _toggle_notes() -> void:
	if notes.visible:
		notes.hide()
		return
	if mode != "play":
		return
	var lines := PackedStringArray()
	for who in ["ibu", "mhs", "kakek"]:
		lines.append("✓ " + clues[who] if clues.has(who) else "• ???  (%s)" % FOLK[who][0])
	notes_label.text = "\n\n".join(lines) + "\n\nTutup: tombol B / S"
	notes.show()


func _title_again() -> void:
	talked.clear()
	clues.clear()
	town.halt = false
	for who: String in actors:
		actors[who].node.queue_free()
	actors.clear()
	rain.emitting = false
	_song("")
	for player in [sound, drizzle, chatter, stove, street, shout, granny, honk, reaction]:
		_loop(player, "")
	fader.modulate.a = 1.0
	waiting = false
	_clear_overlay()
	_title()


func _unhandled_input(event: InputEvent) -> void:
	var tap: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	var key: bool = event is InputEventKey and event.pressed and not event.echo
	if mode == "play":
		if tap and not touch:
			held = event.pressed
			press = event.position
		elif event is InputEventMouseMotion and held:
			press = event.position
		elif key and event.keycode == KEY_Z:
			_zoom()
		elif key and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_A]:
			_talk()
		elif key and event.keycode in [KEY_S, KEY_ESCAPE]:
			_toggle_notes()
		return
	if not options.is_empty():
		if key and event.keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
			picked = 1 - picked
			_highlight()
		elif key and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_A]:
			_choose(picked)
		return
	if (tap and event.pressed) or (key and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_A]):
		_advance()


func _process(delta: float) -> void:
	life += delta
	if cover.visible:
		for i in glows.size():
			glows[i].scale = Vector2.ONE * (0.75 + 0.1 * sin(life * 2.3 + i * 1.7) + 0.04 * sin(life * 11.0 + i))
		if mode == "title" and fader.modulate.a < 0.1:
			prompt.modulate.a = 0.55 + 0.45 * sin(life * 2.6)
	town.frozen = box.visible
	if mode not in ["load", "gate", "title"]:
		# air mendidih makin keras kalau kamera dekat warung; keramaian mengecil saat dialog
		var near_warung := clampf(1.0 - camera.distance_to(Vector2(985, 480)) / 320.0, 0.0, 1.0)
		stove.volume_db = lerpf(-24.0, -7.0, near_warung)
		chatter.volume_db = move_toward(chatter.volume_db, -19.0 if box.visible else -12.0, delta * 12.0)
		shout_time -= delta
		if shout_time <= 0.0:
			shout_time = randf_range(10.0, 13.0)
			shout.volume_db = -12.0 if box.visible else -6.0
			shout_again = true
			_once(shout, "paket")
		horn_time -= delta
		if horn_time <= 0.0:
			horn_time = randf_range(6.0, 9.0)
			honk.volume_db = -15.0 if box.visible else -10.0
			_once(honk, "klakson_motor" if randf() < 0.5 else "klakson_mobil")
	shake = maxf(0.0, shake - delta * 9.0)
	hint.visible = waiting and text_label.visible_ratio >= 1.0
	if box.visible and speaker != "" and text_label.visible_ratio < 1.0:
		var shown := int(text_label.visible_ratio * text_label.text.length())
		if shown >= letters + 2:
			letters = shown
			_once(blip, "blip_" + (FOLK[speaker][2] if speaker in FOLK else speaker))
	if mode not in ["load", "gate", "title"] and rain.emitting:  # bunyi jalanan sesekali
		street_time -= delta
		if street_time <= 0.0:
			street_time = randf_range(6.0, 11.0)
			if not effect.playing:
				_once(effect, "piring")
	if mode == "play" and not busy and not notes.visible:
		_walk(delta)
	_marks()
	_apply_camera()


func _marks() -> void:
	for who: String in marks:
		var mark: Label = marks[who]
		mark.visible = mode == "play" and not clues.has(who)
		var at: Vector2 = town.walkers[0].node.position + Vector2(0, -92) if who == "kakek" else WITNESS[who][2]
		mark.position = at + Vector2(-7, -34 + sin(life * 4.0) * 4.0)


func _walk(delta: float) -> void:
	var leo: Dictionary = actors.leo
	var screen := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if held:
		var to: Vector2 = press - leo.node.get_global_transform_with_canvas().origin
		screen = to.normalized() if to.length() > 14.0 else Vector2.ZERO
	if screen != Vector2.ZERO:
		var step := Vector2(screen.x, screen.y * 0.7) * 150.0 * delta
		for part in [Vector2(step.x, 0), Vector2(0, step.y)]:
			if _walkable(leo.pos + part):
				leo.pos += part
		if absf(screen.x) > 0.25:
			last_side = "r" if screen.x > 0 else "l"
		if absf(screen.y) > 0.3:
			going_up = screen.y < 0
		elif absf(screen.x) > 0.8:
			going_up = false
		walk_time += delta * 9.0
		leo.pose = ("u" if going_up else "") + last_side + str(int(walk_time) % 6)
		walking = true
	elif walking:  # berhenti: tetap menghadap arah terakhir
		walking = false
		leo.pose = ("back" if going_up else "front") + ("_l" if last_side == "l" else "")
	if not (moving_camera and moving_camera.is_running()):
		camera = camera.lerp(leo.pos + Vector2(0, -50), minf(1.0, delta * 4.0))
	near = ""
	var best := 1.0  # jarak dibagi jangkauan masing-masing
	for who: String in ["ode", "sam", "thea"]:
		var score: float = leo.pos.distance_to(actors[who].pos) / 120.0
		if score < best:
			best = score
			near = who
	for who: String in FOLK:
		if who == "kakek" and town.walkers[0].node.modulate.a < 0.8:
			continue
		var score: float = leo.pos.distance_to(_folk_position(who)) / (100.0 if who == "kakek" else WITNESS[who][1])
		if score < best:
			best = score
			near = who
	talk_button.visible = near != ""
	if near != "":
		var label: String = FOLK[near][0] if near in FOLK else NAMES[near]
		talk_button.text = "A  Bicara: %s" % label


func _walkable(point: Vector2) -> bool:
	if not Geometry2D.is_point_in_polygon(point, PackedVector2Array(FLOOR)):
		return false
	for block: Vector3 in BLOCKS:
		if Vector2(point.x - block.x, (point.y - block.y) * 1.7).length() < block.z:
			return false
	return true
