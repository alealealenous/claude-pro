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
