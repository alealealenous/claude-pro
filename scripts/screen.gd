extends RefCounted
## Layar HP lebih lebar dari rancangan 640x360. Isi di tengah digeser sebesar pad().

const DESIGN := Vector2(640, 360)

static func size(node: Node) -> Vector2:
	return node.get_viewport().get_visible_rect().size

static func pad(node: Node) -> Vector2:
	return ((size(node) - DESIGN) / 2.0).floor()

## Seluruh layar dalam koordinat rancangan (untuk latar yang harus penuh).
static func full(node: Node) -> Rect2:
	return Rect2(-pad(node), size(node))
