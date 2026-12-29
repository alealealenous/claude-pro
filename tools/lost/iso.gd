## Peta Zakrya berbentuk balok miring (gaya taktik klasik). Sudut pandang bisa diputar bebas.
extends Node2D

const TW := 30.0   # lebar satu kotak
const TH := 11.0   # tinggi satu tingkat
const BASE := -3.0 # dasar diorama
const W := 16
const D := 14
const CENTER := Vector2(8, 7)

var angle := 45.0
var cells := {}    # Vector2i -> {h, kind}
var tiles := {}    # Vector2i -> Tile


class Tile extends Node2D:
	var map: Node2D
	var cell: Vector2i

	func _draw() -> void:
		map.draw_tile(self, cell)


## meja makan: tempat keempatnya duduk
const TABLES := [Vector2(4.6, 6.2), Vector2(9.3, 4.2), Vector2(10.6, 7.0)]

var furniture: Array[Node2D] = []


class Table extends Node2D:
	var map: Node2D
	var at: Vector2

	func _draw() -> void:
		map.draw_table(self, at)


func draw_table(on: CanvasItem, at: Vector2) -> void:
	var h := height_at(at)
	var half := Vector2(0.38, 0.38)
	for leg in [Vector2(-0.3, -0.3), Vector2(0.3, -0.3), Vector2(0.3, 0.3), Vector2(-0.3, 0.3)]:
		on.draw_line(project(at + leg, h), project(at + leg, h + 1.1), Color("3c271f"), 2.0)
	_box(on, at - half, half * 2.0, h + 1.1, 0.25, Color("b07c4c"))
	for dish in [Vector2(-0.18, -0.1), Vector2(0.16, -0.16), Vector2(0.1, 0.18), Vector2(-0.14, 0.17)]:
		var p := project(at + dish, h + 1.4).floor()
		on.draw_rect(Rect2(p + Vector2(-3, -1), Vector2(6, 3)), Color("e9ded0"))
		on.draw_rect(Rect2(p + Vector2(-1, -4), Vector2(3, 3)), Color("c86a48"))


func _ready() -> void:
	for x in W:
		for y in D:
			var h := 1.0
			var kind := "batu"
			if x <= 1 and y <= 9:
				h = 6.0 + float(y % 3 == 0); kind = "gedung"
			elif y <= 1 and x <= 11:
				h = 5.0 + float(int(x / 3) % 2); kind = "gedung2"
			elif x >= 2 and x <= 6 and y >= 2 and y <= 4:
				h = 2.0; kind = "kayu"
			elif y == 10 or y == 11:
				h = 0.0; kind = "aspal"
			elif y == 13:
				h = -1.0; kind = "air"
			elif y == 12:
				h = 0.0; kind = "batu"
			elif x >= 12 and y <= 6:
				h = 2.0 + float(x >= 14 and y <= 3) + float(y <= 1); kind = "rumput"
			# pojok dipotong supaya bentuknya seperti diorama
			if (x >= 14 and y >= 12) or (x >= 15 and y >= 8 and y <= 9) or (x <= 0 and y >= 12):
				continue
			cells[Vector2i(x, y)] = {"h": h, "kind": kind}
	for cell: Vector2i in cells:
		var tile := Tile.new()
		tile.map = self
		tile.cell = cell
		add_child(tile)
		tiles[cell] = tile
	for at: Vector2 in TABLES:
		var table := Table.new()
		table.map = self
		table.at = at
		add_child(table)
		furniture.append(table)
	turn(angle)


## titik peta (kotak) + tinggi -> posisi di layar (sebelum zoom)
func project(point: Vector2, height: float) -> Vector2:
	var r := (point - CENTER).rotated(deg_to_rad(angle))
	return Vector2(r.x * TW, r.y * TW * 0.5 - height * TH)


func unproject(screen: Vector2, height: float) -> Vector2:
	var r := Vector2(screen.x / TW, (screen.y + height * TH) / (TW * 0.5))
	return r.rotated(-deg_to_rad(angle)) + CENTER


func depth(point: Vector2) -> int:
	return int((point - CENTER).rotated(deg_to_rad(angle)).y * 40.0)


func height_at(point: Vector2) -> float:
	var cell := Vector2i(point.floor())
	return cells[cell].h if cells.has(cell) else -99.0


func turn(to: float) -> void:
	angle = to
	for cell: Vector2i in tiles:
		var tile: Node2D = tiles[cell]
		tile.z_index = depth(Vector2(cell) + Vector2(0.5, 0.5))
		tile.queue_redraw()
	for table in furniture:
		table.z_index = depth(table.at) + 34
		table.queue_redraw()


func _noise(cell: Vector2i, i: int) -> float:
	return fposmod(sin(cell.x * 12.9898 + cell.y * 78.233 + i * 37.719) * 43758.5453, 1.0)


func _quad(on: CanvasItem, points: Array, colour: Color) -> void:
	var list := PackedVector2Array(points)
	if Geometry2D.triangulate_polygon(list).is_empty():
		return
	on.draw_colored_polygon(list, colour)


## Gedung yang berada di depan kamera dipendekkan supaya tidak menutupi tokoh
func shown_height(cell: Vector2i) -> float:
	var info: Dictionary = cells[cell]
	if not info.kind.begins_with("gedung"):
		return info.h
	var front := (Vector2(cell) + Vector2(0.5, 0.5) - CENTER).rotated(deg_to_rad(angle)).y
	return lerpf(info.h, 1.6, clampf(front / 2.5, 0.0, 1.0))


func draw_tile(on: CanvasItem, cell: Vector2i) -> void:
	var info: Dictionary = cells[cell]
	var h := shown_height(cell)
	var kind: String = info.kind
	var o := Vector2(cell)
	var corners := [o, o + Vector2(1, 0), o + Vector2(1, 1), o + Vector2(0, 1)]
	var normals := [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]
	var shade := 0.93 + _noise(cell, 1) * 0.14
	# sisi balok yang menghadap kamera
	for i in 4:
		var n: Vector2 = normals[i].rotated(deg_to_rad(angle))
		if n.y <= 0.02:
			continue
		var next: Vector2i = cell + Vector2i(normals[i])
		var low: float = shown_height(next) if cells.has(next) else BASE
		if low >= h:
			continue
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var light := clampf(0.62 - n.x * 0.2, 0.42, 0.82)
		var wall := Color("7d7480")
		if kind == "gedung":
			wall = Color("a8746a")
		elif kind == "gedung2":
			wall = Color("6f7f9c")
		elif kind == "air":
			wall = Color("2c5f7c")
		var edge := Color("171019")
		_quad(on, [project(a, h), project(b, h), project(b, low), project(a, low)], wall * Color(light * shade * 1.25, light * shade * 1.25, light * shade * 1.3))
		var level := h - 1.0
		var row := 0
		while level > low:
			on.draw_line(project(a, level), project(b, level), Color(edge, 0.45), 1.0)
			var u := 0.3 + 0.4 * float(row % 2)
			on.draw_line(project(a.lerp(b, u), level), project(a.lerp(b, u), minf(level + 1.0, h)), Color(edge, 0.35), 1.0)
			level -= 1.0
			row += 1
		if kind.begins_with("gedung"):  # jendela dan pintu menyala
			var y := h - 1.0
			while y > 1.6:
				var lit := _noise(cell, int(y) * 7 + i) < 0.6
				_quad(on, [project(a.lerp(b, 0.28), y), project(a.lerp(b, 0.72), y), project(a.lerp(b, 0.72), y - 1.1), project(a.lerp(b, 0.28), y - 1.1)],
					Color("ffcf73") if lit else Color("2e2a48"))
				on.draw_line(project(a.lerp(b, 0.5), y), project(a.lerp(b, 0.5), y - 1.1), edge, 1.0)
				y -= 2.2
		if low == BASE:  # tanah di dasar diorama
			_quad(on, [project(a, -1.6), project(b, -1.6), project(b, BASE), project(a, BASE)], Color(0.24, 0.17, 0.15) * Color(light, light, light) * 1.4)
		on.draw_line(project(a, h), project(a, low), Color(edge, 0.6), 1.0)
		on.draw_line(project(a, low), project(b, low), Color(edge, 0.6), 1.0)
	# permukaan atas
	var colours := {"batu": Color("8d8690"), "kayu": Color("9a6a48"), "aspal": Color("4b4658"), "rumput": Color("5f8a45"),
		"air": Color("3f7f9e"), "gedung": Color("6a4a6e"), "gedung2": Color("a5564a")}
	var top: Color = colours[kind] * Color(shade, shade, shade)
	top.a = 1.0
	var face := []
	for c: Vector2 in corners:
		face.append(project(c, h))
	_quad(on, face, top)
	for i in 4:
		on.draw_line(face[i], face[(i + 1) % 4], Color(top.darkened(0.45), 0.8), 1.0)
	for i in 9:
		var p := project(o + Vector2(0.1 + _noise(cell, i * 2 + 3) * 0.8, 0.1 + _noise(cell, i * 2 + 4) * 0.8), h).floor()
		if kind == "rumput":
			on.draw_rect(Rect2(p - Vector2(0, 2), Vector2(1, 3)), top.lightened(0.3))
		elif kind == "air":
			on.draw_rect(Rect2(p, Vector2(4, 1)), top.lightened(0.35))
		else:
			on.draw_rect(Rect2(p, Vector2(2, 1)), top.darkened(0.2) if i % 2 else top.lightened(0.14))
	if kind == "batu" and _noise(cell, 40) < 0.28:  # lumut
		for i in 7:
			var p := project(o + Vector2(_noise(cell, 41 + i) * 0.5, 0.45 + _noise(cell, 51 + i) * 0.5), h).floor()
			on.draw_rect(Rect2(p, Vector2(3, 2)), Color("5d7a48"))
	if kind == "kayu":
		for k in [0.33, 0.66]:
			on.draw_line(project(o + Vector2(0, k), h), project(o + Vector2(1, k), h), top.darkened(0.3), 1.0)
	if kind == "aspal" and cell.y == 10 and cell.x % 2 == 0:
		on.draw_line(project(o + Vector2(0.1, 1), h), project(o + Vector2(0.9, 1), h), Color("d8c27e"), 2.0)
	_prop(on, cell, h)


## hiasan di atas kotak
func _prop(on: CanvasItem, cell: Vector2i, h: float) -> void:
	var mid := project(Vector2(cell) + Vector2(0.5, 0.5), h).floor()
	var edge := Color("171019")
	if cell in [Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2)]:  # warung: meja dan tenda
		_box(on, Vector2(cell) + Vector2(0.05, 0.35), Vector2(0.9, 0.45), h, 1.3, Color("7a4a34"))
		_box(on, Vector2(cell) + Vector2(0.0, 0.0), Vector2(1.0, 0.95), h + 3.4, 0.35, Color("c84a40") if cell.x % 2 else Color("e8d8bc"))
		for u in [0.1, 0.9]:
			on.draw_line(project(Vector2(cell) + Vector2(u, 0.9), h), project(Vector2(cell) + Vector2(u, 0.9), h + 3.4), edge, 2.0)
		on.draw_circle(mid + Vector2(0, -18), 2.5, Color("ffdf8a"))
	elif cell in [Vector2i(3, 4), Vector2i(6, 4), Vector2i(13, 8), Vector2i(2, 9)]:  # peti dan tong
		_box(on, Vector2(cell) + Vector2(0.2, 0.2), Vector2(0.55, 0.55), h, 1.0, Color("8a6038"))
	elif cell in [Vector2i(8, 2), Vector2i(2, 8), Vector2i(11, 9), Vector2i(5, 9), Vector2i(13, 12)]:  # lampu jalan
		on.draw_rect(Rect2(mid + Vector2(-1, -40), Vector2(2, 40)), edge)
		on.draw_circle(mid + Vector2(0, -42), 12.0, Color(1.0, 0.8, 0.4, 0.18))
		on.draw_circle(mid + Vector2(0, -42), 4.0, Color("ffe6a0"))
	elif cell in [Vector2i(14, 2), Vector2i(13, 5), Vector2i(15, 6), Vector2i(10, 2)]:  # pohon
		on.draw_rect(Rect2(mid + Vector2(-2, -14), Vector2(4, 14)), Color("5a3c2c"))
		for leaf in [[Vector2(0, -22), 12.0, "2f5c3a"], [Vector2(-5, -28), 9.0, "417a47"], [Vector2(5, -29), 8.0, "417a47"], [Vector2(-1, -35), 6.0, "62964f"]]:
			on.draw_circle(mid + leaf[0], leaf[1], Color(leaf[2]))


## balok kecil di atas kotak
func _box(on: CanvasItem, at: Vector2, size: Vector2, h: float, tall: float, colour: Color) -> void:
	var c := [at, at + Vector2(size.x, 0), at + size, at + Vector2(0, size.y)]
	var normals := [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]
	for i in 4:
		var n: Vector2 = normals[i].rotated(deg_to_rad(angle))
		if n.y <= 0.02:
			continue
		var a: Vector2 = c[i]
		var b: Vector2 = c[(i + 1) % 4]
		var face := [project(a, h + tall), project(b, h + tall), project(b, h), project(a, h)]
		_quad(on, face, colour.darkened(clampf(0.35 + n.x * 0.15, 0.2, 0.55)))
		on.draw_line(face[2], face[3], Color("171019"), 1.0)
	var top := []
	for p: Vector2 in c:
		top.append(project(p, h + tall))
	_quad(on, top, colour)
	for i in 4:
		on.draw_line(top[i], top[(i + 1) % 4], Color("171019"), 1.0)
