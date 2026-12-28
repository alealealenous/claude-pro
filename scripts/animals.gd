extends Node
## Ayam dan bebek. Awalnya kabur dan menolak; setelah diberi cacing beberapa kali jadi jinak dan ikut.

signal met  # pertama kali Leo mendekati hewan liar
signal tamed(kind: String)

const TRUST_NEEDED := 3
const FLEE_SPEED := 78.0
const NAMES := {"chicken": "Ayam", "duck": "Bebek"}

var world: Node2D
var leo: Node2D
var blocked: Callable
var list: Array = []

var _time := 0.0

func setup() -> void:
	for spec in [["chicken", Vector2(420, 270)], ["chicken", Vector2(820, 250)], ["duck", Vector2(380, 560)], ["duck", Vector2(760, 575)]]:
		var node := Sprite2D.new()
		node.texture = load("res://assets/sprites/%s.png" % spec[0])
		node.hframes = 2
		node.offset = Vector2(0, -node.texture.get_height() / 2.0)
		node.position = spec[1]
		world.add_child(node)
		list.append({"node": node, "kind": spec[0], "home": spec[1], "trust": 0, "refused": false,
			"calm": 0.0, "stamina": 2.5, "tired": 0.0, "goal": spec[1], "wait": 0.0})

func save_data() -> Array:
	return list.map(func(a: Dictionary) -> Dictionary: return {"trust": a.trust, "refused": a.refused})

func restore(data: Array) -> void:
	for i in mini(data.size(), list.size()):
		list[i].trust = int(data[i].get("trust", 0))
		list[i].refused = bool(data[i].get("refused", false))
		if is_tame(list[i]):
			list[i].node.position = leo.position + Vector2(-20 - i * 10, 8)

func is_tame(a: Dictionary) -> bool:
	return a.trust >= TRUST_NEEDED

func nearest() -> Dictionary:
	for a in list:
		if not is_tame(a) and a.node.position.distance_to(leo.position) < 24:
			return a
	return {}

## Beri makan. Hasil: "refuse" (tawaran pertama), "eat", "tame", "busy", atau "nofood".
func feed(a: Dictionary, worms: int) -> String:
	if a.calm > 0.0:
		return "busy"
	if worms <= 0:
		return "nofood"
	if not a.refused:
		a.refused = true
		a.stamina = 2.5
		a.tired = 0.0
		return "refuse"
	a.trust += 1
	a.calm = 5.0
	if is_tame(a):
		tamed.emit(a.kind)
		return "tame"
	return "eat"

func _move(a: Dictionary, step: Vector2) -> void:
	var node: Sprite2D = a.node
	for try in [step, Vector2(step.x, 0), Vector2(0, step.y), step.orthogonal()]:
		if try != Vector2.ZERO and not blocked.call(node.position + try):
			node.position += try
			break
	if absf(step.x) > 0.05:
		node.flip_h = step.x > 0
	node.frame = int(_time * 8) % 2

func update(delta: float) -> void:
	_time += delta
	var index := 0
	for a in list:
		index += 1
		var node: Sprite2D = a.node
		var distance := node.position.distance_to(leo.position)
		a.calm = maxf(0.0, a.calm - delta)
		node.frame = 0
		if is_tame(a):
			var spot := leo.position + Vector2(-18 - index * 9, 6 + (index % 2) * 8)
			if node.position.distance_to(spot) > 12:
				var speed := 130.0 if distance > 80 else 62.0
				node.position = node.position.move_toward(spot, speed * delta)
				node.flip_h = spot.x > node.position.x
				node.frame = int(_time * 8) % 2
			continue
		if distance < 60:
			met.emit()
		if a.calm > 0.0:
			continue
		# makin percaya, makin dekat baru kabur
		var flee_range: float = 52.0 - a.trust * 10.0
		if a.tired > 0.0:
			a.tired -= delta
			if a.tired <= 0.0:
				a.stamina = 2.5
		elif distance < flee_range:
			a.stamina -= delta
			if a.stamina <= 0.0:
				a.tired = 2.5  # capek, bisa dikejar
			_move(a, (node.position - leo.position).normalized() * FLEE_SPEED * delta)
		else:
			a.stamina = minf(2.5, a.stamina + delta)
			a.wait -= delta
			if a.wait <= 0.0:
				a.wait = randf_range(2.0, 5.0)
				a.goal = a.home + Vector2(randf_range(-40, 40), randf_range(-14, 14))
			if node.position.distance_to(a.goal) > 2:
				_move(a, (a.goal - node.position).normalized() * 18.0 * delta)
