extends SceneTree
## Tes semua mission: godot --path . -s tools/playtest.gd  (tambah -- shots=DIR untuk screenshot)

var game: Node
var shots := ""
var failed := false

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shots="):
			shots = a.substr(6)
	_run()

func _wait(s: float) -> void:
	await create_timer(s).timeout

## Lewati semua dialog dan adegan sampai pemain bisa bergerak lagi.
func _settle() -> void:
	for i in 2000:
		if game.state == "play" and not game.dialog.active:
			return
		if game.dialog.choosing:
			game.dialog.pick(0)
			await process_frame
		elif game.dialog.active:
			game.dialog.advance()
			await process_frame
		else:
			await _wait(0.1)
	_check(false, "adegan tidak selesai")

func _shot(name: String) -> void:
	if shots != "":
		await _wait(0.5)
		root.get_texture().get_image().save_png("%s/%s.png" % [shots, name])

func _touch_hud(pos: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.position = pos
	e.pressed = true
	game.hud._input(e)

func _check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		printerr("GAGAL: " + what)
		quit(1)

func _touch(index: int, pos: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = down
	game.touch._input(e)

func _collect(kind: String, amount: int) -> void:
	for item in game._items.duplicate():
		if game.inventory[kind] >= amount:
			return
		if item.get_meta("kind") == kind:
			_check(not game._blocked(item.position), "%s tidak bisa dijangkau di %s" % [kind, item.position])
			game.leo.position = item.position
			game._on_action()
	_check(game.inventory[kind] >= amount, "stok %s kurang" % kind)

## Potong atau tebang sampai stok cukup.
func _cut(kind: String, amount: int) -> void:
	for plant in game._plants:
		if game.inventory[kind] >= amount:
			return
		if plant.get_meta("gives") == kind and plant.visible:
			game.leo.position = plant.position + Vector2(0, 14)
			_check(not game._blocked(game.leo.position), "%s tidak bisa didekati di %s" % [kind, plant.position])
			for press in 4:
				if not plant.visible:
					break
				game._on_action()
				if game.state != "play":  # ayam liar di dekat situ diberi makan dulu
					await _settle()
	_check(game.inventory[kind] >= amount, "hasil potong %s kurang" % kind)

func _finish(id: String) -> void:
	var m: Dictionary = game.Missions.LIST[id]
	for kind in m.need:
		if kind in ["bamboo", "vine"]:
			await _cut(kind, m.need[kind])
		else:
			_collect(kind, m.need[kind])
	game.leo.position = game._place_position(m.at) + Vector2(0, 26)
	game._on_action()
	await _settle()
	_check(id in game.done, "mission %s tidak selesai" % id)

func _run() -> void:
	load("res://scripts/save.gd").erase()
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await _shot("menu")
	game.menu.choose("new")
	await _shot("dialog")
	await _settle()
	await _shot("mulai")
	_check("tent" in game.active, "mission tenda tidak muncul")
	# lompati batang kayu dari atas
	game.leo.position = Vector2(540, 500)
	game._facing = 0
	game._try_jump()
	await _wait(0.6)
	_check(game.leo.position.y > 520, "lompat gagal, posisi %s" % game.leo.position)
	# tahan B = lari, analog tetap
	_touch(0, game.touch.buttons["b"], true)
	_touch(1, game.touch.stick_pos + Vector2(44, 0), true)
	_check(game.touch.b_held and game.touch.direction.x > 0.9, "tombol B / analog tidak terbaca")
	_touch(0, game.touch.buttons["b"], false)
	_touch(1, game.touch.stick_pos, false)
	# gerbang utara
	game.leo.position = Vector2(576, 205)
	game._check_triggers(Vector2.UP)
	_check(game.dialog.active, "teks gerbang tidak muncul")
	await _shot("gerbang")
	await _settle()
	await _finish("tent")
	_check("fire" in game.active, "mission api tidak muncul")
	await _finish("fire")
	await _shot("api")
	game.leo.position = game.CRAB_POS + Vector2(0, 40)
	# cerita lain (hewan) bisa terpicu lebih dulu, jadi tunggu sampai kepiting muncul
	for i in 4:
		await _wait(0.1)
		await _settle()
	_check("crab" in game.active, "mission kepiting tidak muncul")
	await _finish("food")
	# lubang yang salah tidak menyelesaikan teka-teki
	game.inventory.shell = 2
	for hole in [Vector2(900, 470), Vector2(1010, 560)]:
		game.leo.position = hole
		_check(game._wrong_hole(), "lubang salah tidak dikenali")
	await _finish("crab")
	for i in 3:
		game.leo.position = game._worms[i].position
		# barang yang tergeletak di dekatnya terambil dulu, baru bisa menggali
		for press in 4:
			if not game._worms[i].visible:
				break
			game._on_action()
			await _settle()
	_check("letter" in game.done, "mission surat tidak selesai")
	await _shot("akhir")
	# hewan: kejar, ditolak sekali, lalu jinak setelah tiga cacing
	var hen: Dictionary = game.animals.list[0]
	game.inventory.worm = 5
	for i in 20:
		if game.animals.is_tame(hen):
			break
		hen.calm = 0.0
		game.leo.position = hen.node.position + Vector2(8, 0)
		game._on_action()
		await _settle()
	_check(game.animals.is_tame(hen) and "friend" in game.done, "ayam tidak jinak")
	_check(game.inventory.worm == 2, "cacing terpakai salah: %d" % game.inventory.worm)
	await _shot("jinak")
	for s in 4:
		game.sky.restore(s, 0.0)
		game.sky.set_weather(["rain", "clear", "clear", "snow"][s])
		game.leo.position = Vector2(590, 310)
		await _settle()
		await _shot("musim%d" % s)
	game.sky.restore(2, 100.0)
	# alat: tanpa pisau belum bisa memotong, lalu rakit pisau, kapak, pancing
	_check("knife" in game.active, "mission pisau tidak muncul")
	var cane: Sprite2D = game._plants[0]
	game.leo.position = cane.position + Vector2(0, 14)
	game._on_action()
	_check(game.inventory.bamboo == 0, "bambu terpotong tanpa pisau")
	await _finish("knife")
	await _finish("axe")
	var wood_before: int = game.inventory.wood
	await _cut("wood", wood_before + 3)
	await _finish("rod")
	game.leo.position = Vector2(640, game.SHORE_Y - 4)
	_check(game._can_fish(), "tidak bisa mancing di tepi air")
	game._cast()
	for i in 80:
		if game._fishing == 2:
			break
		await _wait(0.1)
	await _shot("mancing")
	game._on_action()
	await _settle()
	_check(game.inventory.fish == 1, "ikan tidak didapat")
	_touch_hud(game.hud.menu_button.get_center())
	_touch_hud(game.hud._tab_rect(1).get_center())
	await _shot("alat")
	_touch_hud(game.hud.CLOSE.get_center())
	# masuk tenda: waktu berhenti, lalu keluar
	game.leo.position = game.TENT_POS + Vector2(0, 26)
	game._on_action()
	_check(game.state == "inside" and game.interior.open, "tidak bisa masuk tenda")
	var before: float = game.sky.elapsed
	await _wait(1.0)
	_check(game.sky.elapsed == before, "waktu tidak berhenti di dalam tenda")
	await _shot("dalam")
	game.interior._leo.position = game.interior.BED + Vector2(30, 20)
	await _shot("kamar")
	var day_before: int = game.sky.day()
	game._on_action()
	var confidence_before: int = game.confidence
	var seen_choice := false
	for i in 600:
		if game.state == "inside" and not game.dialog.active:
			break
		await _wait(0.1)
		if game.night.waiting:
			await _wait(1.0)
			await _shot("rekap")
			game.night.ok()
		elif game.dialog.choosing:
			seen_choice = true
			await _shot("pilihan")
			await _wait(1.0)
			game.dialog.pick(0)
		elif game.dialog.active:
			game.dialog.advance()
	_check(seen_choice and game.confidence >= confidence_before, "pilihan jawaban tidak muncul")
	_check(game.sky.day() == day_before + 1 and game.state == "inside", "tidur tidak mengganti hari")
	game.interior._leo.position = game.interior.DOOR
	game._on_action()
	_check(game.state == "play" and not game.interior.open, "tidak bisa keluar tenda")
	# menu pop-up: buka lewat sentuhan, game berhenti, tiga tab, tutup
	_touch_hud(game.hud.menu_button.get_center())
	_check(game.hud.open and game.state == "paused" and not game.touch.visible, "menu tidak terbuka")
	for i in 3:
		_touch_hud(game.hud._tab_rect(i).get_center())
		_check(game.hud.tab == i, "tab %d tidak terpilih" % i)
		await _shot("tab%d" % i)
		if i == 2:
			_touch_hud(game.hud._mission_rect(0).get_center())
			_check(not game.hud.detail.is_empty(), "keterangan mission tidak terbuka")
			await _shot("detail")
			_touch_hud(Vector2(320, 200))
			_check(game.hud.detail.is_empty() and game.hud.open, "tidak bisa kembali dari keterangan")
	_touch_hud(game.hud.CLOSE.get_center())
	_check(not game.hud.open and game.state == "play" and game.touch.visible, "menu tidak tertutup")
	await _shot("hud")
	# tutup lalu buka lagi: simpanan harus kembali
	game.leo.position = Vector2(600, 320)
	game.save_game()
	var saved := [game.confidence, game.done.size(), game.inventory.duplicate()]
	game.queue_free()
	await process_frame
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await _shot("lanjut")
	game.menu.choose("continue")
	_check([game.confidence, game.done.size(), game.inventory] == saved, "simpanan tidak sama")
	_check(game.sky.season == 2 and game.animals.is_tame(game.animals.list[0]), "musim atau hewan tidak kembali")
	_check(game.state == "play" and game.leo.position == Vector2(600, 320), "posisi tidak kembali")
	_check(game.tent.texture.resource_path.ends_with("tent.png") and game.fire.hframes == 2, "camp tidak kembali")
	# isi kepala menyela dan bisa dijawab, game tetap jalan
	game.state = "play"
	game.whisper.stop()
	game.whisper._cooldown = 0.0
	var sure: int = game.confidence
	game.confidence = 50
	game._mind("idle")
	_check(game.whisper.active and game.state == "play", "isi kepala tidak menyela")
	await _wait(1.5)
	await _shot("selaan")
	var tap := InputEventScreenTouch.new()
	tap.position = game.whisper.button(0).get_center() + game.whisper.offset
	tap.pressed = true
	game.whisper._input(tap)
	_check(game.confidence == 52, "jawaban selaan tidak dihitung")
	game.confidence = sure
	game.whisper.stop()
	# desa di tengah pulau
	game.leo.position = Vector2(576, game.GATE_Y)
	game._enter_village()
	for i in 80:
		await _wait(0.1)
		if game.dialog.active:
			break
	await _shot("ketemu")
	await _settle()
	await _wait(1.5)
	await _settle()
	_check("meet" in game.done and "teach" in game.active and game._in_village(), "desa tidak ditemukan")
	game.leo.position = Vector2(2448, 280)
	await _wait(1.0)
	await _shot("desa")
	for pair in [["teach", "nilo"], ["fishmom", "sani"], ["roof", "karu"]]:
		var spot: Vector2 = game.VILLAGERS[pair[1]] + Vector2(0, 18)
		_check(not game._blocked(spot), "warga tidak bisa didekati: " + pair[1])
		game.leo.position = spot
		for kind in game.Missions.LIST[pair[0]].need:
			game.inventory[kind] = game.Missions.LIST[pair[0]].need[kind]
		game._on_action()
		await _wait(1.0)
		await _settle()
		_check(pair[0] in game.done, "mission desa tidak selesai: " + pair[0])
	_touch_hud(game.hud.menu_button.get_center())
	_touch_hud(game.hud._tab_rect(2).get_center())
	_check(game.hud._mission_rect(game.active.size() + game.done.size() - 1).end.y <= game.hud.PANEL.end.y, "daftar mission meluap")
	await _shot("missions")
	_touch_hud(game.hud.CLOSE.get_center())
	game._travel(Vector2(576, game.GATE_Y + 26))
	await _wait(1.3)
	_check(not game._in_village() and game.camera.limit_left == 0, "tidak bisa pulang dari desa")
	# zoom lewat tombol
	game.state = "play"
	var level: int = game.zoom_level
	_touch_hud(game.hud.zoom_rect(1).get_center())
	_check(game.zoom_level == level + 1, "tombol zoom in tidak jalan")
	_touch_hud(game.hud.zoom_rect(-1).get_center())
	_touch_hud(game.hud.zoom_rect(-1).get_center())
	await _wait(0.5)
	await _shot("zoomout")
	_check(game.zoom_level == level - 1, "tombol zoom out tidak jalan")
	_touch_hud(game.hud.zoom_rect(1).get_center())
	# tombol Simpan & Keluar: kembali ke layar judul, progres tetap ada
	current_scene = game
	var kept: int = game.confidence
	_touch_hud(game.hud.menu_button.get_center())
	_touch_hud(game.hud.EXIT.get_center())
	await _wait(0.5)
	game = current_scene
	_check(game != null and game.state == "menu" and game.menu.open, "tidak kembali ke layar judul")
	game.menu.choose("continue")
	_check(game.confidence == kept and game.state == "play", "progres hilang setelah keluar")
	if not failed:
		print("LULUS: semua mission bisa diselesaikan, percaya diri %d%%" % game.confidence)
		quit()
