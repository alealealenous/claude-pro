extends RefCounted
## Simpanan di perangkat (di web: penyimpanan browser).

const PATH := "user://save.json"

static func exists() -> bool:
	return not read().is_empty()

## Folder simpanan dari nama-nama game sebelumnya.
static func _old_paths() -> Array:
	var base := OS.get_user_data_dir().get_base_dir()
	return ["Siege of Whispers", "Leo- Pulau Antah Berantah"].map(func(n: String) -> String: return base.path_join(n + "/save.json"))

## Kalau ada beberapa simpanan, yang dipakai yang paling baru ditulis.
static func read() -> Dictionary:
	var newest := ""
	for path in [PATH] + _old_paths():
		if FileAccess.file_exists(path) and (newest == "" or FileAccess.get_modified_time(path) > FileAccess.get_modified_time(newest)):
			newest = path
	if newest == "":
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(newest))
	return data if data is Dictionary else {}

static func write(data: Dictionary) -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))

static func erase() -> void:
	for path in [PATH] + _old_paths():
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
