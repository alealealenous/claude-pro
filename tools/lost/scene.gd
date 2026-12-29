## Zakrya: latar gambar + orang lewat, kendaraan, ibu warung, dan mahasiswa.
## Semua koordinat memakai piksel gambar latar (1672 x 941).
extends Node2D

signal passed(kind: String)

const LINEAR := CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
# potongan latar yang digambar ulang di depan tokoh: [garis kaki, titik-titik]
const COVERS := [
	[645, [817, 612, 860, 594, 864, 591, 880, 589, 935, 611, 935, 621, 932, 622, 931, 642, 918, 642, 917, 628, 882, 642, 881, 685, 868, 685, 866, 642, 835, 630, 835, 650, 821, 650, 820, 624, 817, 622]],
	[778, [757, 608, 778, 608, 786, 622, 784, 644, 772, 650, 773, 768, 780, 780, 754, 780, 761, 766, 762, 650, 751, 644, 749, 622]],
	[555, [1420, 412, 1440, 412, 1448, 426, 1446, 448, 1436, 452, 1436, 545, 1443, 556, 1419, 556, 1425, 545, 1425, 452, 1414, 448, 1413, 426]],
]
const PATH_A := Vector2(790, 782)   # trotoar, ujung dekat lampu
const PATH_B := Vector2(1400, 552)

var walkers: Array = []
var cars: Array = []
var idlers: Array = []
var clock := 0.0
var spawn := 2.5
var queue := ["motor_naik", "mobil_turun", "motor_turun"]


func _ready() -> void:
	var art: Texture2D = load("res://a/zk/latar.png")
	var back := Sprite2D.new()
	back.texture = art
	back.centered = false
	back.texture_filter = LINEAR
	back.z_index = -10
	add_child(back)
	for cover: Array in COVERS:
		var points := PackedVector2Array()
		var flat: Array = cover[1]
		for i in range(0, flat.size(), 2):
			points.append(Vector2(flat[i], flat[i + 1]))
		var piece := Polygon2D.new()
		piece.texture = art
		piece.polygon = points
		piece.uv = points
		piece.texture_filter = LINEAR
		piece.z_index = cover[0]
		add_child(piece)
	# ibu warung di teras, dua mahasiswa di meja kiri
	_idler(["ibu_masak", "ibu_masak", "ibu_front", "ibu_sapa", "ibu_left", "ibu_masak", "ibu_right"], Vector2(992, 486), 2.6)
	_idler(["mhs1_left"], Vector2(747, 597), 3.0)
	_idler(["mhs2_right", "mhs2_ketik"], Vector2(640, 603), 0.7)
	for i in 3:
		var who: String = ["kakek", "kurir", "karyawati"][i]
		var sprite := sprite_at(who + "_l0", PATH_A)
		walkers.append({"who": who, "node": sprite, "at": [0.15, 0.6, 0.85][i], "way": [1.0, -1.0, 1.0][i], "speed": [38.0, 62.0, 50.0][i]})


func sprite_at(sprite_name: String, at: Vector2) -> Sprite2D:
	var node := Sprite2D.new()
	node.texture_filter = LINEAR
	node.scale = Vector2(0.5, 0.5)
	node.centered = false
	set_art(node, sprite_name)
	node.position = at
	node.z_index = int(at.y)
	add_child(node)
	return node


func set_art(node: Sprite2D, sprite_name: String) -> void:
	node.texture = load("res://a/zk/%s.png" % sprite_name)
	node.offset = Vector2(-node.texture.get_width() / 2.0, -node.texture.get_height())


func _idler(frames: Array, at: Vector2, pace: float) -> void:
	idlers.append({"node": sprite_at(frames[0], at), "frames": frames, "pace": pace, "base": at})


func _process(delta: float) -> void:
	clock += delta
	for idler: Dictionary in idlers:
		var frames: Array = idler.frames
		set_art(idler.node, frames[int(clock / idler.pace) % frames.size()])
		idler.node.position = idler.base + Vector2(0, -1.0 if fmod(clock * 1.3 + idler.pace, 2.0) < 1.0 else 0.0)
	var length := PATH_A.distance_to(PATH_B)
	for walker: Dictionary in walkers:
		walker.at += walker.way * walker.speed / length * delta
		if walker.at > 1.05 or walker.at < -0.05:
			walker.way = -walker.way
		var node: Sprite2D = walker.node
		set_art(node, "%s_%s%d" % [walker.who, "r" if walker.way > 0 else "l", int(clock * walker.speed / 9.0) % 4])
		# yang berlawanan arah berjalan sedikit bersisian
		node.position = PATH_A.lerp(PATH_B, walker.at) + Vector2(0, 0 if walker.way > 0 else 12)
		node.z_index = int(node.position.y)
		node.modulate.a = clampf(minf(walker.at, 1.0 - walker.at) * 14.0, 0.0, 1.0)
	spawn -= delta
	if spawn <= 0.0:
		spawn = randf_range(3.5, 6.5)
		drive(queue.pop_front())
	for car: Dictionary in cars.duplicate():
		car.at += car.speed * delta / car.from.distance_to(car.to)
		var node: Sprite2D = car.node
		node.position = car.from.lerp(car.to, car.at) + Vector2(0, -1.0 if int(clock * 18.0) % 2 else 0.0)
		node.z_index = int(node.position.y)
		node.modulate.a = clampf(minf(car.at, 1.0 - car.at) * 9.0, 0.0, 1.0)
		if car.at >= 1.0:
			node.queue_free()
			cars.erase(car)


## kendaraan lewat: naik = ke kanan atas (lajur dekat trotoar), turun = ke kiri bawah
func drive(kind: String) -> void:
	queue.append(kind)
	var up := kind.ends_with("naik")
	var from := Vector2(872, 838) if up else Vector2(1556, 604)
	var to := Vector2(1548, 552) if up else Vector2(900, 872)
	var node := sprite_at(kind, from)
	node.modulate.a = 0.0
	cars.append({"node": node, "from": from, "to": to, "at": 0.0, "speed": 170.0 if kind.begins_with("mobil") else 230.0})
	passed.emit(kind)
