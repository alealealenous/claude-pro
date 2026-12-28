extends RefCounted
## Simpanan di perangkat (di web: penyimpanan browser).

const PATH := "user://save.json"

static func exists() -> bool:
	return not read().is_empty()

## Folder simpanan dari nama-nama game sebelumnya.
static func _old_paths() -> Array:
	var base := OS.get_user_data_dir().get_base_dir()
	return ["The Little Proof", "Leo- Pulau Antah Berantah"].map(func(n: String) -> String: return base.path_join(n + "/save.json"))

static func read() -> Dictionary:
	for path in [PATH] + _old_paths():
		if FileAccess.file_exists(path):
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			return data if data is Dictionary else {}
	return {}

static func write(data: Dictionary) -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))

static func erase() -> void:
	for path in [PATH] + _old_paths():
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
