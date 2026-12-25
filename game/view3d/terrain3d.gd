extends RefCounted
## 安靜的地面：平的（不影響點選），只靠三角碎面的一點明暗差；地圖外再鋪一圈，畫面裡看不到斷崖。
## 小石頭不描邊＝沒有作用。亂數用格子座標算，同一張地圖每次都一樣。

const Solid = preload("res://view3d/solid3d.gd")

const PATCH := 0.085        # 兩種地色交替的疏密（每格）
const PEBBLES := 0.035      # 每格幾顆
const STAR_DEPTH := [12.0, 60.0]


static func floor_mesh(extent: Vector2, look: Dictionary) -> ArrayMesh:
	var out: Dictionary = _empty()
	var step: float = float(look.facet)
	var apron: int = ceili(float(look.apron) / step)
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.frequency = PATCH
	var cells: Vector2i = Vector2i((extent / step).ceil())
	for z in range(-apron, cells.y + apron):
		for x in range(-apron, cells.x + apron):
			var corners: Array = []
			for offset in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				corners.append(_corner(Vector2i(x, z) + offset, step))
			var flip: bool = _roll(x, z, 3) < 0.5
			for t in range(2):
				var tri: Array = [[0, 1, 2], [0, 2, 3]][t] if flip else [[0, 1, 3], [1, 2, 3]][t]
				var points: Array = tri.map(func(i: int) -> Vector3: return corners[i])
				var middle: Vector3 = (points[0] + points[1] + points[2]) / 3.0
				var color: Color = look.g.lerp(look.g2, smoothstep(-0.25, 0.25, noise.get_noise_2d(middle.x, middle.z)))
				var k: float = 1.0 + (_roll(x, z, t) - 0.5) * 2.0 * float(look.vary)
				if middle.x < 0.0 or middle.z < 0.0 or middle.x > extent.x or middle.z > extent.y:
					k *= float(look.apron_k)
				_flat(out, points, Color(color.r * k, color.g * k, color.b * k, 0.0))
	var paint: Dictionary = {"pebble": Color(look.pebble, 0.0), "ink": Color.BLACK}
	for i in range(int(extent.x * extent.y * PEBBLES)):
		var size: float = 0.08 + 0.16 * _roll(i, 1, 9)
		var at: Vector3 = Vector3(_roll(i, 2, 9) * extent.x, size * 0.25, _roll(i, 3, 9) * extent.y)
		var row: Dictionary = {"type": "cyl", "sides": 6, "size": [size, size * 0.5, size * 0.8], "pos": at, "top": [0.6, 0.55], "tint": "pebble", "ink": false,
			"tilt": [0, 360.0 * _roll(i, 4, 9), 0]}
		Solid._add(out, Solid._faces(Solid.rings(row, Vector3.ONE)), paint.pebble, null)
	return Solid.commit(out)


## 沒有地面的戰場：底下散一片暗淡的星，格線才有東西襯，也看得出鏡頭在動。
static func stars_mesh(extent: Vector2, count: int) -> ArrayMesh:
	var out: Dictionary = _empty()
	for i in range(count):
		var depth: float = lerpf(STAR_DEPTH[0], STAR_DEPTH[1], _roll(i, 1, 7))
		var spread: Vector2 = extent * 1.6
		var at: Vector3 = Vector3(extent.x * 0.5 + (_roll(i, 2, 7) - 0.5) * spread.x, -depth, extent.y * 0.5 + (_roll(i, 3, 7) - 0.5) * spread.y)
		var r: float = 0.04 + 0.09 * pow(_roll(i, 4, 7), 3.0)
		var color: Color = Color("#5B6690").lerp(Color("#B9C6E8"), pow(_roll(i, 5, 7), 3.0))
		color.a = 1.0
		_flat(out, [at + Vector3(-r, 0, 0), at + Vector3(0, 0, -r), at + Vector3(r, 0, 0)], color)
		_flat(out, [at + Vector3(-r, 0, 0), at + Vector3(r, 0, 0), at + Vector3(0, 0, r)], color)
	return Solid.commit(out)


static func _corner(cell: Vector2i, step: float) -> Vector3:
	return Vector3(cell.x + (_roll(cell.x, cell.y, 5) - 0.5) * 0.6, 0.0, cell.y + (_roll(cell.x, cell.y, 6) - 0.5) * 0.6) * step


static func _roll(x: int, y: int, salt: int) -> float:
	return float(absi(hash(Vector3i(x, y, salt))) % 10007) / 10007.0


static func _empty() -> Dictionary:
	return {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array()}


static func _flat(out: Dictionary, points: Array, color: Color) -> void:
	for point in points:
		Solid._vertex(out, point, Vector3.UP, color, 0.0)
