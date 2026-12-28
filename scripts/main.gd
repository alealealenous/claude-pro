extends Node2D
## Freeplay di pantai, cerita berjalan lewat mission.

const Story := preload("res://scripts/story.gd")
const Missions := preload("res://scripts/missions.gd")
const Dialog := preload("res://scripts/dialog.gd")
const Touch := preload("res://scripts/touch.gd")
const Wildlife := preload("res://scripts/wildlife.gd")
const Surf := preload("res://scripts/surf.gd")
const Menu := preload("res://scripts/menu.gd")
const Save := preload("res://scripts/save.gd")
const Season := preload("res://scripts/season.gd")
const Animals := preload("res://scripts/animals.gd")
const Hud := preload("res://scripts/hud.gd")
const Music := preload("res://scripts/music.gd")
const Night := preload("res://scripts/night.gd")
const Whisper := preload("res://scripts/whisper.gd")
const Screen := preload("res://scripts/screen.gd")
const Interior := preload("res://scripts/interior.gd")
const AUTOSAVE := 4.0

const MAP := Vector2i(72, 46)  # dalam tile 16px
const JUNGLE_ROWS := 11
const SAND_ROW := 18
const SHORE_Y := 38 * 16       # batas pasir dan laut
const GATE_Y := 13 * 16        # lewat sini = menuju dalam pulau (belum dibuka)
const WALK_SPEED := 60.0
const RUN_SPEED := 115.0
const WALK_STRIDE := 34.0  # jarak (piksel dunia) untuk satu putaran animasi
const RUN_STRIDE := 54.0
const COLS := 17           # per baris sprite: 1 diam, 8 jalan, 8 lari
const ACCEL := 620.0        # percepatan, supaya mulai dan berhenti tidak patah
const RESPAWN := 35.0
const START := Vector2(540, 560)
const TENT_POS := Vector2(576, 258)  # di rumput, aman dari ombak
const FIRE_POS := Vector2(644, 276)
const CRAB_POS := Vector2(760, 530)
const BENCH_POS := Vector2(512, 274)
# desa keluarga: daerah terpisah, dicapai lewat jalan setapak setelah punya kapak
const VILLAGE := Rect2(2000, 0, 896, 480)
const VILLAGE_ENTRY := Vector2(2448, 400)
const VILLAGERS := {"karu": Vector2(2330, 196), "sani": Vector2(2566, 204), "nilo": Vector2(2450, 300)}
# sumber bahan yang butuh alat: [jenis, alat, hasil, jumlah, posisi]
const HARVEST := [
	["bamboo", "knife", "bamboo", 1, [Vector2(380, 238), Vector2(440, 268), Vector2(780, 236), Vector2(866, 266), Vector2(250, 248)]],
	["vine", "knife", "vine", 1, [Vector2(330, 280), Vector2(724, 282), Vector2(180, 272), Vector2(900, 226), Vector2(420, 226), Vector2(680, 232), Vector2(1060, 280)]],
	["stump", "axe", "wood", 3, [Vector2(296, 236), Vector2(822, 282), Vector2(1000, 262)]],
]

var inventory := {"wood": 0, "stone": 0, "leaf": 0, "shell": 0, "paper": 0, "worm": 0, "bamboo": 0, "vine": 0, "fish": 0}
var confidence := 5
var state := "scene"  # "play" = pemain bisa bergerak, "scene" = cerita berjalan
var active: Array[String] = []
var done: Array[String] = []
var today: Array[String] = []  # mission yang selesai sejak tidur terakhir

var _items: Array[Sprite2D] = []
var _plants: Array[Sprite2D] = []
var _fishing := 0  # 0 tidak, 1 menunggu, 2 disambar
var _fish_time := 0.0
var _worms: Array[Sprite2D] = []
var _solids: Array[Vector2] = []
var _logs: Array[Rect2] = []  # rintangan yang bisa dilompati
var _jumping := false
var _facing := 0
var _walk := 0.0
var _velocity := Vector2.ZERO
var _step_count := 0
var _gate_count := 0
var _gate_cooldown := 0.0
var _time := 0.0

var leo := Sprite2D.new()
var emote := Sprite2D.new()
var tent := Sprite2D.new()
var fire := Sprite2D.new()
var camera := Camera2D.new()
const ZOOMS := [1.3, 1.6, 2.0, 2.5]
const SETTINGS := "user://setelan.cfg"
var zoom_level := 1
var _fingers := {}  # dua jari di area kosong untuk cubit-zoom
var _pinch := 0.0
var world := Node2D.new()
var dialog := Dialog.new()
var touch := Touch.new()
var wildlife := Wildlife.new()
var shade := ColorRect.new()
var hud := Hud.new()
var music := Music.new()
var night := Night.new()
var whisper := Whisper.new()
var _idle := 0.0
var _night_day := 0
var stats := {"items": 0, "digs": 0, "feeds": 0, "confidence_start": 5}
var interior := Interior.new()
var sfx := AudioStreamPlayer.new()
var steps := AudioStreamPlayer.new()
var surf := Surf.new()
var menu := Menu.new()
var sky := Season.new()
var animals := Animals.new()
var ground := Node2D.new()
var _ground_tiles := {"grass": [], "jungle": []}
var _pending_season := -1
var _met_animal := false
var _save_wait := AUTOSAVE

func _ready() -> void:
	seed(12)
	world.y_sort_enabled = true
	add_child(ground)
	_build_ground()
	surf.leo = leo
	surf.shore_y = SHORE_Y
	surf.map_w = MAP.x * 16
	add_child(surf)
	add_child(world)
	_build_props()
	_build_village()
	_build_leo()
	_build_ui()
	add_child(sfx)
	add_child(music)
	dialog.picked.connect(_boost)
	whisper.answered.connect(_boost)
	steps.volume_db = -4
	add_child(steps)
	wildlife.world = world
	wildlife.leo = leo
	wildlife.shore_y = SHORE_Y
	wildlife.map_w = MAP.x * 16
	wildlife.holes = [CRAB_POS, Vector2(330, 540), Vector2(900, 470), Vector2(180, 450), Vector2(1010, 560)]
	add_child(wildlife)
	wildlife.setup()
	animals.world = world
	animals.leo = leo
	animals.blocked = _blocked
	add_child(animals)
	animals.setup()
	animals.met.connect(func() -> void: _met_animal = true)
	add_child(sky)
	sky.season_changed.connect(_on_season)
	sky.weather_changed.connect(func(weather: String) -> void:
		if weather == "rain":
			_mind("rain"))
	sky.day_changed.connect(func(day: int) -> void:
		hud.toast("calendar", str(day))
		save_game())
	_apply_season()
	dialog.line_started.connect(_on_line)
	dialog.finished.connect(_on_dialog_finished)
	touch.pressed.connect(_on_touch)
	menu.chosen.connect(_on_menu)
	add_child(menu)
	state = "menu"
	hud.visible = false
	touch.visible = false
	menu.show_menu(Save.exists())
	music.base("title")

func _on_menu(choice: String) -> void:
	music.base("day")
	hud.visible = true
	touch.visible = true
	if choice == "continue":
		_load_game()
	else:
		Save.erase()
		_intro()

func _on_season(season: int) -> void:
	_apply_season()
	if state == "play":
		_pending_season = season
		hud.toast(hud.SEASON_ICON[season], "1")

func _apply_season() -> void:
	var suffix: String = ["", "", "_autumn", "_winter"][sky.season]
	for kind in _ground_tiles:
		var texture := _tex(kind + suffix)
		for t in _ground_tiles[kind]:
			t.texture = texture
	var tint: Color = sky.TINT[sky.season]
	ground.modulate = Color.WHITE if sky.season == 3 else tint
	world.modulate = tint
	leo.self_modulate = Color(1.0 / tint.r, 1.0 / tint.g, 1.0 / tint.b)  # warna Leo tetap

func save_game() -> void:
	if not ("tent" in active or "tent" in done):
		return  # intro belum selesai
	Save.write({"inventory": inventory, "confidence": confidence, "active": active, "done": done, "today": today, "stats": stats, "year": sky.year,
		"x": leo.position.x, "y": leo.position.y, "gate": _gate_count,
		"season": sky.season, "season_time": sky.elapsed, "day_len": sky.DAY_SECONDS, "animals": animals.save_data()})

func _load_game() -> void:
	var data := Save.read()
	for kind in inventory:
		inventory[kind] = int(data.get("inventory", {}).get(kind, 0))
	confidence = int(data.get("confidence", 5))
	active.assign(data.get("active", []))
	done.assign(data.get("done", []))
	today.assign(data.get("today", []))
	for key in stats:
		stats[key] = int(data.get("stats", {}).get(key, confidence if key == "confidence_start" else 0))
	sky.year = int(data.get("year", 1))
	_gate_count = int(data.get("gate", 0))
	_stand()
	sky.restore(int(data.get("season", 0)), float(data.get("season_time", 0.0)) * sky.DAY_SECONDS / float(data.get("day_len", 60.0)))
	if "tent" in done:
		_show_tent()
	if "fire" in done or "fire" in active:
		fire.visible = true
	if "fire" in done:
		_light_fire()
	leo.position = Vector2(float(data.get("x", START.x)), float(data.get("y", START.y)))
	if _blocked(leo.position):
		leo.position = START
	_set_area()
	animals.restore(data.get("animals", []))
	state = "play"
	if "meet" in done:
		for next in ["teach", "fishmom", "roof"]:
			start_mission(next)
	# kalau halaman ditutup di tengah adegan, lanjutkan rantai mission-nya
	if "tent" in done:
		start_mission("fire")
	if "fire" in done:
		start_mission("food")
	if "food" in done:
		start_mission("knife")
	if "knife" in done:
		start_mission("axe")
	if "axe" in done:
		start_mission("rod")
	if "letter" in active and _ready_for("letter"):
		_complete("letter")

func _show_tent() -> void:
	tent.texture = _tex("tent")
	_solids.append(TENT_POS + Vector2(0, -6))

func _light_fire() -> void:
	fire.texture = _tex("fire")
	fire.hframes = 2
	fire.offset = Vector2(0, -10)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and state == "play":
		save_game()

func _intro() -> void:
	await _say(Story.INTRO)
	_stand()
	start_mission("tent")
	state = "play"

func _tex(name: String) -> Texture2D:
	return load("res://assets/sprites/%s.png" % name)

func _build_ground() -> void:
	for x in MAP.x:
		for y in MAP.y:
			var kind := "jungle" if y < JUNGLE_ROWS else ("grass" if y < SAND_ROW else ("sand" if y * 16 < SHORE_Y else "sea"))
			if x in [35, 36] and y < JUNGLE_ROWS:
				kind = "sand"  # jalan setapak ke dalam pulau
			var t := Sprite2D.new()
			t.texture = _tex(kind)
			t.centered = false
			t.position = Vector2(x, y) * 16
			ground.add_child(t)
			if kind in _ground_tiles:
				_ground_tiles[kind].append(t)

## Sprite yang "kakinya" ada di posisinya, supaya urutan depan-belakang benar.
func _prop(name: String, pos: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex(name)
	s.position = pos
	s.offset = Vector2(0, -s.texture.get_height() / 2.0)
	world.add_child(s)
	return s

func _build_props() -> void:
	# hutan rapat di utara, menyisakan jalan setapak di tengah
	for i in 190:
		var p := Vector2(randf_range(0, MAP.x * 16), randf_range(20, JUNGLE_ROWS * 16 + 8))
		if absf(p.x - 576) > 34:
			_prop("palm" if i % 3 == 0 else "bush", p)
	for i in 26:
		var p := Vector2(30 + i * 43 + randf_range(-12, 12), randf_range(230, 285))
		if absf(p.x - 600) > 110 and not HARVEST.any(func(g: Array) -> bool: return g[4].any(func(s: Vector2) -> bool: return s.distance_to(p) < 34)):
			_prop("palm", p)
			_solids.append(p)
	for i in 320:
		var on_grass := i < 190
		var p := Vector2(randf_range(10, MAP.x * 16 - 10), randf_range(196, 286) if on_grass else randf_range(300, SHORE_Y - 6))
		var deco: String = ["tuft", "tuft", "flower", "bush"][i % 4] if on_grass else ["tuft", "starfish", "shell_deco", "tuft"][i % 4]
		if deco == "shell_deco" or (deco == "bush" and i % 3 != 0):
			continue
		if p.distance_to(TENT_POS) > 55 and p.distance_to(FIRE_POS) > 30 and p.distance_to(BENCH_POS) > 30:
			_prop(deco, p)
	_prop("wreck", Vector2(480, 596))
	_solids.append(Vector2(480, 594))
	for p in [Vector2(540, 520), Vector2(420, 470), Vector2(720, 450), Vector2(300, 380), Vector2(860, 560)]:
		_prop("log_h", p)
		_logs.append(Rect2(p.x - 16, p.y - 9, 32, 9))
	for p in [Vector2(500, 450), Vector2(690, 370), Vector2(240, 520)]:
		_prop("log_v", p)
		_logs.append(Rect2(p.x - 6, p.y - 28, 12, 28))
	_prop("bench", BENCH_POS)
	_solids.append(BENCH_POS)
	for group in HARVEST:
		for p in group[4]:
			var plant := _prop(group[0], p)
			plant.set_meta("tool", group[1])
			plant.set_meta("gives", group[2])
			plant.set_meta("amount", group[3])
			_plants.append(plant)
			if group[0] != "vine":
				_solids.append(p)
	tent.texture = _tex("tent_spot")
	tent.position = TENT_POS
	tent.offset = Vector2(0, -18)
	world.add_child(tent)
	fire.texture = _tex("fire_spot")
	fire.position = FIRE_POS
	fire.offset = Vector2(0, -7)
	fire.visible = false
	world.add_child(fire)
	for spec in [["wood", 20, 300, 590], ["stone", 20, 310, 595], ["leaf", 16, 200, 420], ["shell", 14, 540, 600]]:
		var placed := 0
		while placed < spec[1]:
			# separuh bahan di sekitar kemah supaya tidak perlu jalan jauh
			var reach := 260.0 if placed % 2 == 0 else 560.0
			var p := Vector2(clampf(576 + randf_range(-reach, reach), 20, MAP.x * 16 - 20), randf_range(spec[2], spec[3]))
			if _clear(p):
				_add_item(spec[0], p)
				placed += 1
	for p in [Vector2(620, 540), Vector2(360, 440), Vector2(820, 400), Vector2(200, 580), Vector2(980, 500), Vector2(450, 340)]:
		var worm := _prop("worm", p)
		worm.hframes = 2
		_worms.append(worm)

func _clear(p: Vector2) -> bool:
	if p.distance_to(TENT_POS) < 50 or p.distance_to(FIRE_POS) < 30 or p.distance_to(CRAB_POS) < 30:
		return false
	for log_rect in _logs:
		if log_rect.grow(10).has_point(p):
			return false
	for s in _solids:
		if p.distance_to(s) < 28:
			return false
	return true

func _add_item(kind: String, p: Vector2) -> void:
	var item := _prop(kind, p)
	item.set_meta("kind", kind)
	_items.append(item)

func _build_leo() -> void:
	leo.texture = _tex("leo_lying")
	leo.offset = Vector2(0, -24)
	leo.scale = Vector2(0.5, 0.5)
	world.add_child(leo)
	leo.position = START
	emote.position = Vector2(0, -74)
	emote.visible = false
	leo.add_child(emote)
	var settings := ConfigFile.new()
	if settings.load(SETTINGS) == OK:
		zoom_level = clampi(int(settings.get_value("layar", "zoom", zoom_level)), 0, ZOOMS.size() - 1)
	camera.zoom = Vector2.ONE * ZOOMS[zoom_level]
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = MAP.x * 16
	camera.limit_bottom = MAP.y * 16
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 9.0
	leo.add_child(camera)

func _stand() -> void:
	leo.texture = _tex("leo")
	leo.hframes = COLS
	leo.vframes = 4
	leo.offset = Vector2(0, -32)

func _build_ui() -> void:
	var night_layer := CanvasLayer.new()
	night_layer.layer = 1
	shade.color = Color(0.04, 0.05, 0.16, 0.0)
	shade.size = Screen.size(self)
	get_viewport().size_changed.connect(func() -> void: shade.size = Screen.size(self))
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	night_layer.add_child(shade)
	add_child(night_layer)
	interior.game = self
	add_child(interior)
	interior.left.connect(func() -> void:
		music.base("day")
		state = "play"
		hud.hint = [])
	add_child(night)
	add_child(whisper)
	add_child(dialog)
	add_child(touch)
	hud.game = self
	add_child(hud)

func _build_village() -> void:
	var origin := VILLAGE.position
	for x in int(VILLAGE.size.x / 16):
		for y in int(VILLAGE.size.y / 16):
			var path: bool = x in [27, 28] and y > 14 or Vector2(x - 28, (y - 15) * 1.5).length() < 9
			var kind := "jungle" if y < 7 or x < 3 or x > 52 else ("sand" if path else "grass")
			var t := Sprite2D.new()
			t.texture = _tex(kind)
			t.centered = false
			t.position = origin + Vector2(x, y) * 16
			ground.add_child(t)
			if kind in _ground_tiles:
				_ground_tiles[kind].append(t)
	for i in 150:
		var p := origin + Vector2(randf_range(0, VILLAGE.size.x), randf_range(20, 116))
		_prop("palm" if i % 3 == 0 else "bush", p)
	for i in 70:
		var side := randf_range(0, 46) if i % 2 == 0 else randf_range(VILLAGE.size.x - 46, VILLAGE.size.x)
		_prop("palm" if i % 3 == 0 else "bush", origin + Vector2(side, randf_range(130, 470)))
	for i in 90:
		var p := origin + Vector2(randf_range(60, VILLAGE.size.x - 60), randf_range(150, 460))
		if absf(p.x - VILLAGE_ENTRY.x) > 150 or p.y < 170:
			_prop(["tuft", "flower", "tuft"][i % 3], p)
	for p in [Vector2(2300, 172), Vector2(2596, 176)]:
		_prop("hut", p)
		for dx in [-22, -8, 8, 22]:
			_solids.append(p + Vector2(dx, -4))
	_prop("patch", Vector2(2230, 320))
	_prop("patch", Vector2(2290, 320))
	var flame := _prop("fire", Vector2(2448, 232))
	flame.hframes = 2
	flame.offset = Vector2(0, -10)
	_solids.append(flame.position)
	for id in VILLAGERS:
		var person := _prop(id, VILLAGERS[id])
		person.offset = Vector2(0, -32)
		person.scale = Vector2.ONE * (0.38 if id == "nilo" else 0.5)
		_solids.append(VILLAGERS[id])

func _in_village() -> bool:
	return leo.position.x >= VILLAGE.position.x

## Batas kamera mengikuti daerah tempat Leo berada.
func _set_area() -> void:
	var area := VILLAGE if _in_village() else Rect2(0, 0, MAP.x * 16, MAP.y * 16)
	camera.limit_left = int(area.position.x)
	camera.limit_top = int(area.position.y)
	camera.limit_right = int(area.end.x)
	camera.limit_bottom = int(area.end.y)
	camera.reset_smoothing()

## Pindah daerah dengan layar menggelap sebentar.
func _travel(to: Vector2) -> void:
	state = "scene"
	touch.release()
	var fade := CanvasLayer.new()
	fade.layer = 9
	var dark := ColorRect.new()
	dark.color = Color(0, 0, 0, 0)
	dark.size = Screen.size(self)
	fade.add_child(dark)
	add_child(fade)
	await create_tween().tween_property(dark, "color:a", 1.0, 0.5).finished
	leo.position = to
	_velocity = Vector2.ZERO
	_set_area()
	await create_tween().tween_property(dark, "color:a", 0.0, 0.5).finished
	fade.queue_free()
	state = "play"
	save_game()

func _enter_village() -> void:
	await _travel(VILLAGE_ENTRY)
	if "meet" in done:
		return
	await _say(Story.VILLAGE_FOUND)
	active.append("meet")
	_complete("meet")

func _near_villager() -> String:
	for id in VILLAGERS:
		if leo.position.distance_to(VILLAGERS[id]) < 36:
			return id
	return ""

## Isi kepala menyela, hanya saat sedang bermain.
func _mind(kind: String) -> void:
	if state == "play" and "tent" in done:
		whisper.interrupt(kind)

func _sound(name: String) -> void:
	sfx.stream = load("res://assets/sounds/%s.wav" % name)
	sfx.play()

func _show_emote(mood: String) -> void:
	emote.visible = mood != ""
	if mood == "":
		return
	emote.texture = _tex("emote_" + mood)
	_sound({"sad": "huhh", "happy": "hyahh", "shock": "hah", "think": "hmm", "heart": "hyahh"}[mood])
	emote.scale = Vector2(0.4, 0.4)
	create_tween().tween_property(emote, "scale", Vector2(2, 2), 0.25).set_trans(Tween.TRANS_BACK)

## Tampilkan dialog. Pakai "await _say(...)" untuk menunggu sampai selesai.
func _say(lines: Array) -> void:
	state = "scene"
	hud.visible = false
	dialog.play(lines)
	await dialog.finished

func _on_line(who: String, mood: String) -> void:
	if who == "leo":
		_show_emote(mood)
		music.mood("happy" if mood == "happy" else "")
	else:
		emote.visible = false
		music.mood("tense")

func _on_dialog_finished() -> void:
	music.mood("")
	emote.visible = false
	hud.visible = true

func _boost(amount: int) -> void:
	confidence = clampi(confidence + amount, 0, 100)

func start_mission(id: String) -> void:
	if id in active or id in done:
		return
	active.append(id)
	if id == "fire":
		fire.visible = true
	hud.toast(id)
	_sound("mission")
	save_game()

func _ready_for(id: String) -> bool:
	var need: Dictionary = Missions.LIST[id].need
	for kind in need:
		if inventory[kind] < need[kind]:
			return false
	return true

func _nearest(list: Array[Sprite2D]) -> Sprite2D:
	for node in list:
		if node.visible and node.position.distance_to(leo.position) < 22:
			return node
	return null

func _place_position(place: String) -> Vector2:
	return VILLAGERS[place] if place in VILLAGERS else {"tent": TENT_POS, "fire": FIRE_POS, "crab": CRAB_POS, "bench": BENCH_POS}[place]

## Mission aktif yang tempat penyelesaiannya ada di dekat Leo. Yang bahannya cukup didahulukan.
func _mission_here() -> String:
	var found := ""
	for id in active:
		var place: String = Missions.LIST[id].at
		if place != "" and leo.position.distance_to(_place_position(place)) < 40:
			if _ready_for(id):
				return id
			found = id
	return found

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
	if state != "play" or _jumping:
		return
	var land := _jump_target()
	if land == Vector2.INF:
		return
	_jumping = true
	_sound("jump")
	leo.frame = _facing * COLS + 11  # pose lari
	var start := leo.position
	var arc := func(t: float) -> void:
		leo.position = start.lerp(land, t)
		leo.offset.y = -32.0 - sin(t * PI) * 30.0
	var tween := create_tween()
	tween.tween_method(arc, 0.0, 1.0, 0.38)
	await tween.finished
	_jumping = false

func _on_action() -> void:
	if state == "inside":
		if interior.near_bed():
			_sleep()
		elif interior.near_door():
			_sound("step1")
			interior.leave()
		return
	if state != "play" or _jumping:
		return
	if _fishing > 0:
		_reel()
		return
	var item := _nearest(_items)
	var worm := _nearest(_worms)
	var id := _mission_here()
	if item:
		_pick(item)
	elif worm:
		_dig(worm)
	elif not animals.nearest().is_empty():
		_feed(animals.nearest())
	elif _fishing > 0:
		_reel()
	elif id == "" and _wrong_hole():
		_float_icon("no", "?", leo.position)
		_sound("hmm")
		_mind("wrong")
	elif id == "" and _nearest_plant():
		_harvest(_nearest_plant())
	elif id == "" and _can_fish():
		_cast()
	elif id == "" and _at_tent_door():
		_enter_tent()
	elif id == "" and _near_villager() != "":
		await _say(Story.CHATTER[_near_villager()])
		state = "play"
	elif id != "":
		if _ready_for(id):
			_complete(id)
		else:
			await _say(Story.NOT_ENOUGH)
			state = "play"

## Lubang kepiting yang salah di dekat Leo (teka-teki "crab").
func _wrong_hole() -> bool:
	return "crab" in active and wildlife.holes.any(func(h: Vector2) -> bool: return h != CRAB_POS and leo.position.distance_to(h) < 40)

func _at_tent_door() -> bool:
	return "tent" in done and leo.position.distance_to(TENT_POS) < 36

func _enter_tent() -> void:
	save_game()
	state = "inside"
	hud.hint = []
	_sound("step2")
	interior.enter()
	music.base("cozy")

## Tidur di tikar: rekap malam, jurnal dan debat, baru pagi.
func _sleep() -> void:
	state = "scene"
	hud.hint = []
	var day: int = sky.day()
	var title := "Hari %d, %s, Tahun %d" % [day, sky.NAMES[sky.season], sky.year]
	var dark := ColorRect.new()
	dark.color = Color(0, 0, 0, 0)
	dark.size = Screen.size(self)
	var fade := CanvasLayer.new()
	fade.layer = 9
	fade.add_child(dark)
	add_child(fade)
	music.base("night")
	await create_tween().tween_property(dark, "color:a", 1.0, 0.8).finished
	touch.release()
	touch.controls = false
	hud.visible = false
	night.show_summary(title, [
		["bag", "Bahan", str(stats["items"])],
		["worm", "Gali", str(stats["digs"])],
		["heart", "Kasih makan", str(stats["feeds"])],
		["star", "Mission kelar", str(today.size())],
		["friend", "Percaya diri", "%+d" % (confidence - int(stats["confidence_start"]))],
	])
	await create_tween().tween_property(dark, "color:a", 0.0, 0.8).finished
	await night.closed
	await _say(Story.journal(day, today.map(func(id: String) -> String: return Missions.LIST[id].title)))
	hud.visible = false
	await create_tween().tween_property(dark, "color:a", 1.0, 0.8).finished
	night.finish()
	sky.sleep()
	today.clear()
	stats = {"items": 0, "digs": 0, "feeds": 0, "confidence_start": confidence}
	touch.controls = true
	hud.visible = true
	music.base("cozy")
	state = "inside"
	await create_tween().tween_property(dark, "color:a", 0.0, 0.8).finished
	fade.queue_free()
	hud.toast("calendar", str(sky.day()))
	save_game()

func _nearest_plant() -> Sprite2D:
	for plant in _plants:
		if plant.visible and plant.position.distance_to(leo.position) < 26:
			return plant
	return null

func _harvest(plant: Sprite2D) -> void:
	var tool: String = plant.get_meta("tool")
	if not tool in done:
		_float_icon(tool, "?", plant.position)
		_mind("tool")
		return
	var kind: String = plant.get_meta("gives")
	var amount: int = plant.get_meta("amount")
	inventory[kind] += amount
	stats["items"] += amount
	_sound("chop")
	_float_icon(kind, "+%d" % amount, plant.position)
	plant.visible = false
	get_tree().create_timer(RESPAWN * 2).timeout.connect(plant.show)
	save_game()

func _can_fish() -> bool:
	return "rod" in done and leo.position.y > SHORE_Y - 14

func _cast() -> void:
	_fishing = 1
	_fish_time = randf_range(1.5, 3.5)
	_facing = 0
	leo.frame = 0
	_sound("splash")
	_float_icon("rod", "...", leo.position)

## Tarik pancing: berhasil hanya saat ikan sedang menyambar.
func _reel() -> void:
	var caught := _fishing == 2
	_stop_fishing()
	if not caught:
		_float_icon("no", "", leo.position)
		_mind("fish")
		return
	inventory.fish += 1
	stats["items"] += 1
	_sound("pickup")
	_float_icon("fish", "+1", leo.position)
	save_game()
	if inventory.fish == 1:
		_boost(5)
		await _say(Story.FIRST_FISH)
		state = "play"

func _stop_fishing() -> void:
	_fishing = 0
	emote.visible = false

func _update_fishing(delta: float) -> void:
	_fish_time -= delta
	if _fish_time > 0.0:
		return
	if _fishing == 1:
		_fishing = 2
		_fish_time = 1.0  # waktu untuk menekan A
		_show_emote("shock")
		_sound("splash")
	else:
		_stop_fishing()
		_float_icon("no", "", leo.position)
		_mind("fish")

func _pick(item: Sprite2D) -> void:
	var kind: String = item.get_meta("kind")
	var spot := item.position
	inventory[kind] += 1
	stats["items"] += 1
	if stats["items"] % 15 == 0:
		_mind("many")
	_items.erase(item)
	item.queue_free()
	_sound("pickup")
	_float_icon(kind, "+1", spot)
	save_game()
	# bahan tumbuh lagi setelah beberapa saat
	get_tree().create_timer(RESPAWN).timeout.connect(_add_item.bind(kind, spot))

## Ikon kecil yang melayang naik dari suatu titik di dunia.
func _float_icon(icon: String, text: String, at: Vector2) -> void:
	var node := Node2D.new()
	node.position = at + Vector2(-10, -30)
	node.z_index = 10
	var sprite := Sprite2D.new()
	sprite.texture = _tex("icons/" + icon)
	sprite.scale = Vector2(0.75, 0.75)
	node.add_child(sprite)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_outline_color", Color("2b1e24"))
	label.add_theme_constant_override("outline_size", 3)
	label.position = Vector2(7, -7)
	node.add_child(label)
	add_child(node)
	var tween := node.create_tween()
	tween.tween_property(node, "position:y", node.position.y - 16, 0.8)
	tween.tween_callback(node.queue_free)

func _feed(animal: Dictionary) -> void:
	var at: Vector2 = animal.node.position
	match animals.feed(animal, inventory.worm):
		"nofood":
			_float_icon("worm", "?", at)
		"refuse":
			_sound("cluck")
			_float_icon("no", "!", at)
			await _say(Story.FIRST_REFUSE)
			state = "play"
		"eat":
			stats["feeds"] += 1
			inventory.worm -= 1
			_sound("cluck")
			_float_icon("heart", "%d/%d" % [animal.trust, animals.TRUST_NEEDED], at)
		"tame":
			stats["feeds"] += 1
			inventory.worm -= 1
			_sound("cluck")
			_show_emote("heart")
			_float_icon("heart", "!", at)
			start_mission("friend")
			_complete("friend")
	save_game()

func _dig(worm: Sprite2D) -> void:
	_sound("step1")
	worm.visible = false
	get_tree().create_timer(RESPAWN).timeout.connect(worm.show)
	inventory.worm += 1
	stats["digs"] += 1
	_float_icon("worm", "+1", worm.position + Vector2(0, -12))
	if "letter" in done:
		_sound("pickup")
		save_game()
		return
	inventory.paper += 1
	_sound("pickup")
	_float_icon("paper", "+1", worm.position)
	if not "letter" in active:
		await _say(Story.LETTER_START)
		state = "play"
		start_mission("letter")
	save_game()
	if _ready_for("letter"):
		_complete("letter")

func _complete(id: String) -> void:
	state = "scene"
	for kind in Missions.LIST[id].need:
		inventory[kind] -= Missions.LIST[id].need[kind]
	active.erase(id)
	done.append(id)
	today.append(id)
	_sound("build")
	_boost(8 if Missions.LIST[id].optional else 20)
	if id == "tent":
		_show_tent()
		leo.position = TENT_POS + Vector2(0, 26)
		_facing = 1
		leo.frame = COLS
	elif id == "fire":
		_light_fire()
	save_game()
	await get_tree().create_timer(0.8).timeout
	hud.toast("star", "+%d" % (8 if Missions.LIST[id].optional else 20))
	match id:
		"tent":
			await _say(Story.BUILT)
			start_mission("fire")
			await _say(Story.FIRE_START)
		"fire":
			await _say(Story.FIRE_DONE)
			await _say(Story.FOOD_START)
			start_mission("food")
		"food":
			await _say(Story.FOOD_DONE)
			start_mission("knife")
			await _say(Story.KNIFE_START)
		"knife":
			await _say(Story.KNIFE_DONE)
			start_mission("axe")
			await _say(Story.AXE_START)
		"axe":
			await _say(Story.AXE_DONE)
			start_mission("rod")
			await _say(Story.ROD_START)
		"rod":
			await _say(Story.ROD_DONE)
		"meet":
			for next in ["teach", "fishmom", "roof"]:
				start_mission(next)
		"teach":
			await _say(Story.TEACH_DONE)
		"fishmom":
			await _say(Story.FISHMOM_DONE)
		"roof":
			await _say(Story.ROOF_DONE)
		"letter":
			await _say(Story.LETTER_DONE)
		"crab":
			await _say(Story.CRAB_DONE)
		"friend":
			await _say(Story.FRIEND_DONE)
	state = "play"

## Kejadian yang memicu cerita saat Leo mendekati sesuatu.
func _check_triggers(dir: Vector2) -> void:
	if _pending_season >= 0:
		var season := _pending_season
		_pending_season = -1
		await _say(Story.SEASON_LINES[season])
		state = "play"
	elif _met_animal and "tent" in done and not "friend" in active and not "friend" in done:
		await _say(Story.FRIEND_START)
		state = "play"
		start_mission("friend")
	elif not _in_village() and "axe" in done and leo.position.y < GATE_Y + 2 and absf(leo.position.x - 576) < 30 and dir.y < -0.3:
		_enter_village()
	elif _in_village() and leo.position.y > VILLAGE.end.y - 14 and dir.y > 0.3:
		_travel(Vector2(576, GATE_Y + 26))
	elif not _in_village() and leo.position.y < GATE_Y and dir.y < -0.3 and _gate_cooldown <= 0.0:
		_gate_cooldown = 3.0
		var lines: Array = Story.GATE[_gate_count % Story.GATE.size()]
		_gate_count += 1
		if "axe" in done:
			lines = [["leo", "Jalan setapaknya di tengah, tuh. Sekarang gue berani masuk.", "think"]]
		await _say(lines)
		leo.position.y = GATE_Y + 6
		state = "play"
	elif "tent" in done and not "crab" in active and not "crab" in done and leo.position.distance_to(CRAB_POS) < 60:
		await _say(Story.CRAB_START)
		state = "play"
		start_mission("crab")

## Dekatkan (1) atau jauhkan (-1) kamera; pilihan diingat.
func zoom_by(step: int) -> void:
	var next := clampi(zoom_level + step, 0, ZOOMS.size() - 1)
	if next == zoom_level:
		return
	zoom_level = next
	create_tween().tween_property(camera, "zoom", Vector2.ONE * ZOOMS[zoom_level], 0.2)
	var settings := ConfigFile.new()
	settings.set_value("layar", "zoom", zoom_level)
	settings.save(SETTINGS)

func _pinch_zoom(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var view := Screen.size(self)
		var free: bool = event.position.distance_to(touch.stick_pos) > 90 and event.position.x < view.x - 170
		if event.pressed and free:
			_fingers[event.index] = event.position
		else:
			_fingers.erase(event.index)
		_pinch = 0.0
	elif event is InputEventScreenDrag and _fingers.has(event.index):
		_fingers[event.index] = event.position
		if _fingers.size() != 2 or state != "play":
			return
		var gap: float = _fingers.values()[0].distance_to(_fingers.values()[1])
		if _pinch == 0.0:
			_pinch = gap
		elif gap > _pinch * 1.25:
			zoom_by(1)
			_pinch = gap
		elif gap < _pinch * 0.8:
			zoom_by(-1)
			_pinch = gap

func _unhandled_input(event: InputEvent) -> void:
	_pinch_zoom(event)
	if state == "play":
		if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom_by(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
		elif event is InputEventKey and event.pressed and event.keycode in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD]:
			zoom_by(1)
		elif event is InputEventKey and event.pressed and event.keycode in [KEY_MINUS, KEY_KP_SUBTRACT]:
			zoom_by(-1)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_A, KEY_SPACE, KEY_ENTER]:
			if dialog.active:
				dialog.advance()
			else:
				_on_action()
		elif event.keycode == KEY_S:
			if dialog.active:
				dialog.advance()
			else:
				_try_jump()

func _blocked(pos: Vector2) -> bool:
	if pos.x >= VILLAGE.position.x:
		if not VILLAGE.grow_individual(-52, -126, -52, 0).has_point(pos):
			return true
	elif pos.x < 8 or pos.x > MAP.x * 16 - 8 or pos.y < GATE_Y - 6 or pos.y > SHORE_Y + 4:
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
	if state != "play":
		whisper.stop()
		_idle = 0.0
	else:
		_idle = 0.0 if touch.direction != Vector2.ZERO or Input.is_anything_pressed() else _idle + delta
		if _idle > 14.0:
			_idle = 0.0
			_mind("idle")
		elif fmod(sky.elapsed, sky.DAY_SECONDS) > sky.DAY_SECONDS * 0.72 and _night_day != sky.day() and "fire" in done:
			_night_day = sky.day()
			_mind("night")
	_time += delta
	_gate_cooldown -= delta
	for worm in _worms:
		worm.frame = int(_time * 3) % 2
	if fire.hframes == 2:
		fire.frame = int(_time * 6) % 2
	if _jumping:
		return
	if state != "play" or dialog.active:
		_velocity = Vector2.ZERO
		if leo.hframes == COLS:
			leo.frame = _facing * COLS
		return
	var dir := touch.direction
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_UP)))
	var running := touch.b_held or Input.is_physical_key_pressed(KEY_S)
	if keys != Vector2.ZERO:
		dir = keys.normalized()
	var moved := 0.0
	var target := dir.normalized() * (RUN_SPEED if running else WALK_SPEED)
	_velocity = _velocity.move_toward(target, ACCEL * delta)
	if _velocity != Vector2.ZERO:
		var step := _velocity * delta
		var before := leo.position
		if not _blocked(leo.position + Vector2(step.x, 0)):
			leo.position.x += step.x
		if not _blocked(leo.position + Vector2(0, step.y)):
			leo.position.y += step.y
		moved = leo.position.distance_to(before)
	_turn(dir)
	if _fishing > 0:
		if dir != Vector2.ZERO:
			_stop_fishing()
		else:
			_update_fishing(delta)
	if moved > 0.0:
		# Frame mengikuti jarak tempuh, jadi kaki tidak meluncur.
		_walk = fposmod(_walk + moved / (RUN_STRIDE if running else WALK_STRIDE), 1.0)
		leo.frame = _facing * COLS + (9 if running else 1) + int(_walk * 8) % 8
		var foot := int(_walk * 2)  # dua pijakan tiap putaran
		if foot != _step_count:
			_step_count = foot
			steps.stream = load("res://assets/sounds/step%d.wav" % (foot + 1))
			steps.pitch_scale = randf_range(0.9, 1.1)
			steps.play()
	else:
		_walk = 0.0
		leo.frame = _facing * COLS
	_update_hint()
	sky.advance(delta)
	animals.update(delta)
	_save_wait -= delta
	if _save_wait <= 0.0:
		_save_wait = AUTOSAVE
		save_game()
	_check_triggers(dir)

## Arah hadap baru berganti sumbu kalau jelas, supaya tidak berkedip saat jalan serong.
func _turn(dir: Vector2) -> void:
	if dir == Vector2.ZERO:
		return
	var bias := 0.8 if _facing >= 2 else 1.25
	if absf(dir.x) > absf(dir.y) * bias:
		_facing = 3 if dir.x > 0 else 2
	else:
		_facing = 0 if dir.y > 0 else 1

## Badge petunjuk: tombol apa dan untuk apa.
func _update_hint() -> void:
	var item := _nearest(_items)
	var id := _mission_here()
	if item:
		hud.hint = ["A", item.get_meta("kind")]
	elif _nearest(_worms):
		hud.hint = ["A", "worm"]
	elif _wrong_hole():
		hud.hint = ["A", "crab"]
	elif not animals.nearest().is_empty():
		hud.hint = ["A", "heart"]
	elif id != "":
		hud.hint = ["A", id]
	elif _fishing > 0:
		hud.hint = ["A", "rod"]
	elif _nearest_plant():
		var tool: String = _nearest_plant().get_meta("tool")
		hud.hint = ["A", tool if tool in done else "no"]
	elif _can_fish():
		hud.hint = ["A", "rod"]
	elif _at_tent_door():
		hud.hint = ["A", "tent"]
	elif _near_villager() != "":
		hud.hint = ["A", "village"]
	elif _jump_target() != Vector2.INF:
		hud.hint = ["B", "wood"]
	else:
		hud.hint = []
