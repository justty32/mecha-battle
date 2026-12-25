extends Node3D
## 靈能、狀態、區域、放招的 3D 圖塊；算什麼由 view/draw_powers.gd 決定。
## 子節點數＝這一幀的圖塊數，多的當場釋放；沒東西可畫時連這個節點也不存在。

const Powers = preload("res://view/draw_powers.gd")
const Mats = preload("res://view3d/materials3d.gd")

var _used: int = 0
var _lift: float = 0.0


## host＝場景，node＝上一幀拿到的（或 null）；回這一幀的節點或 null。
static func sync(host: Node3D, node: Node3D, world: Variant, aim: Dictionary, effects: Array, alpha: float) -> Node3D:
	var pieces: Array = Powers.ground(world, aim, alpha) + Powers.top(world, effects, alpha)
	if pieces.is_empty():
		return clear(node)
	if node == null:
		node = new()
		node.name = "Powers"
		host.add_child(node)
	node.show_pieces(pieces, float(world.cfg.view.sort_bias))
	return node


static func clear(node: Node3D) -> Node3D:
	if node != null:
		node.get_parent().remove_child(node)
		node.free()
	return null


func show_pieces(pieces: Array, lift: float) -> void:
	_used = 0
	_lift = lift
	for piece in pieces:
		match piece.t:
			"seg": _segment(piece, piece.a, piece.b, piece.color)
			"ring":
				# 內徑比取整：半徑一直變的時候，網格快取不會無限長大。
				var inner: float = snappedf(clampf(1.0 - piece.w / piece.r, 0.5, 0.99), 0.01)
				_add(piece, {"type": "torus", "inner_radius": inner, "outer_radius": 1.0},
					Transform3D(Basis.from_scale(Vector3(piece.r, 1.0, piece.r)), piece.c + Vector3.UP * (_lift * 3.0 + 0.03)), piece.color)
			"disc":
				_add(piece, {"type": "cyl", "radius": 1.0, "length": 1.0},
					Transform3D(Basis.from_scale(Vector3(piece.r, 0.02, piece.r)), piece.c + Vector3.UP * (_lift * 2.0 + 0.01)), piece.color)
			"box": _box(piece)
	while get_child_count() > _used:
		var extra: Node = get_child(-1)
		remove_child(extra)
		extra.free()


func _add(piece: Dictionary, mesh: Dictionary, place: Transform3D, color: Color) -> void:
	if _used == get_child_count():
		var created: MeshInstance3D = MeshInstance3D.new()
		created.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(created)
	var instance: MeshInstance3D = get_child(_used)
	_used += 1
	instance.mesh = Mats.mesh(mesh)
	# top 0 貼地，會被機體與建築擋住；其餘疊在最上面，才不會看不到。
	instance.material_override = Mats.material(color, {"unshaded": true, "no_depth": piece.top > 1, "priority": piece.top, "alpha": true})
	instance.transform = place


func _segment(piece: Dictionary, a: Vector3, b: Vector3, color: Color) -> void:
	var delta: Vector3 = b - a
	if delta.length_squared() < 0.0001:
		return
	var up: Vector3 = Vector3.FORWARD if absf(delta.normalized().y) > 0.99 else Vector3.UP
	var basis: Basis = Basis.looking_at(delta, up) * Basis.from_scale(Vector3(piece.w, piece.w, delta.length()))
	_add(piece, {"type": "box", "size": Vector3.ONE}, Transform3D(basis, (a + b) * 0.5), color)


## 有 edge 的多畫十二條稜（冰殼）。
func _box(piece: Dictionary) -> void:
	var turn: Basis = Basis(Vector3.UP, piece.yaw)
	_add(piece, {"type": "box", "size": Vector3.ONE}, Transform3D(turn * Basis.from_scale(piece.size), piece.c), piece.color)
	if not piece.has("edge"):
		return
	var half: Vector3 = piece.size * 0.5
	for axis in range(3):
		for corner in range(4):
			var end: Vector3 = half
			end[(axis + 1) % 3] *= 1.0 if corner & 1 else -1.0
			end[(axis + 2) % 3] *= 1.0 if corner & 2 else -1.0
			var start: Vector3 = end
			start[axis] = -end[axis]
			_segment(piece, piece.c + turn * start, piece.c + turn * end, piece.edge)
