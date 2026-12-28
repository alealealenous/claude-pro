extends SceneTree
## Tes tamat Bab 1: godot --path . -s tools/playtest.gd  (tambah -- shots=DIR untuk screenshot)

var game: Node
var shots := ""

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shots="):
			shots = a.substr(6)
	_run()

func _wait(s: float) -> void:
	await create_timer(s).timeout

func _skip_dialog() -> void:
	while game.dialog.active:
		game.dialog.advance()
		await process_frame

func _shot(name: String) -> void:
	if shots != "":
		await _wait(0.6)
		root.get_texture().get_image().save_png("%s/%s.png" % [shots, name])

func _touch(index: int, pos: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = down
	game.touch._input(e)

func _check(ok: bool, what: String) -> void:
	if not ok:
		printerr("GAGAL: " + what)
		quit(1)

func _run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await _skip_dialog()
	_check(game.state == "gather", "intro tidak selesai")
	# lompati batang kayu dari atas
	game.leo.position = Vector2(290, 220)
	game._facing = 0
	game._try_jump()
	await _wait(0.6)
	_check(game.leo.position.y > 236, "lompat gagal, posisi %s" % game.leo.position)
	# tahan B = lari, analog tetap
	_touch(0, game.touch.BUTTONS["b"], true)
	_touch(1, game.touch.STICK_POS + Vector2(44, 0), true)
	await process_frame
	_check(game.touch.b_held and game.touch.direction.x > 0.9, "tombol B / analog tidak terbaca")
	_touch(0, game.touch.BUTTONS["b"], false)
	_touch(1, game.touch.STICK_POS, false)
	await process_frame
	_check(not game.touch.b_held and game.touch.direction == Vector2.ZERO, "tombol tidak lepas")
	for item in game._items.duplicate():
		_check(not game._blocked(item.position), "bahan tidak bisa dijangkau di %s" % item.position)
		game.leo.position = item.position
		game._on_action()
		await _skip_dialog()
	_check(game._enough(), "bahan di peta kurang")
	game.leo.position = game.TENT_POS + Vector2(0, 26)
	game._on_action()
	await _wait(1.0)
	await _shot("tenda")
	await _skip_dialog()
	await _wait(2.3)
	await _shot("malam")
	await _skip_dialog()
	await _wait(1.5)
	await _shot("tamat")
	_check(game.state == "done", "tidak sampai tamat")
	print("LULUS: Bab 1 bisa ditamatkan, percaya diri %d%%" % game.confidence)
	quit()
