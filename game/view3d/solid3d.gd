extends RefCounted
## 低多邊形塊：一列資料 → 一個凸多面體；很多塊合成一張網格，描邊外殼也在同一張裡。
## 一列：type＝box（切角箱）、cyl（柱，sides 邊數，缺省 8）；size＝三軸全長；pos＝中心；
##   top＝末端兩個橫軸的倍率（[1,1]＝直的、[0,1]＝屋脊、[0,0]＝尖），axis＝"x" 時末端朝 +X，否則朝上；
##   shift＝末端往兩個橫軸偏多少；cut＝只切一個角（前上角，比例）；tilt＝繞三軸轉幾度；
##   bevel＝切角（格，缺省 BEVEL）；mirror＝true 時左右（±z）各一塊；ink＝false 不描邊；tint＝色名。
## size、pos、shift 先乘 scale（機體是半徑、高、半徑），切角不乘，所以不會被拉扁。

const BEVEL := 0.035


## 一塊的環：由底到頂，每環點數相同。只算幾何，不建網格。
static func rings(row: Dictionary, scale: Vector3) -> Array:
	var size: Vector3 = _vec(row.size) * scale
	var along_x: bool = row.get("axis", "y") == "x"
	var wide: Vector2 = Vector2(size.y, size.z) if along_x else Vector2(size.x, size.z)
	var length: float = size.x if along_x else size.y
	var top: Array = row.get("top", [1.0, 1.0])
	var shift: Array = row.get("shift", [0.0, 0.0])
	var side: Vector2 = Vector2(shift[0] * (scale.y if along_x else scale.x), shift[1] * scale.z)
	var bevel: float = minf(float(row.get("bevel", BEVEL)), minf(length, minf(wide.x, wide.y)) * 0.3)
	var foot: PackedVector2Array = _foot(row, wide, bevel)
	var levels: Array = [[0.0, foot, Vector2.ONE, Vector2.ZERO]]
	var end: Vector2 = Vector2(top[0], top[1])
	if bevel > 0.0 and row.get("type", "box") == "box" and end.x > 0.0 and end.y > 0.0:
		levels.append([1.0 - bevel / length, foot, end, side])
		end *= Vector2(1.0 - 2.0 * bevel / wide.x, 1.0 - 2.0 * bevel / wide.y)
	levels.append([1.0, foot, end, side])
	var tilt: Vector3 = _vec(row.get("tilt", Vector3.ZERO))
	var turn: Basis = Basis.from_euler(tilt * (PI / 180.0))
	var at: Vector3 = _vec(row.get("pos", Vector3.ZERO)) * scale
	var result: Array = []
	for level in levels:
		var ring: PackedVector3Array = []
		for p in level[1]:
			var q: Vector2 = p * level[2] + level[3]
			var h: float = (level[0] - 0.5) * length
			ring.append(turn * (Vector3(h, -q.x, q.y) if along_x else Vector3(q.x, h, q.y)) + at)
		result.append(ring)
	return result


static func bounds(rows: Array, scale: Vector3) -> AABB:
	var box: AABB = AABB()
	var started: bool = false
	for row in expand(rows):
		for ring in rings(row, scale):
			for point in ring:
				box = box.expand(point) if started else AABB(point, Vector3.ZERO)
				started = true
	return box


## mirror 的列變成左右兩列。
static func expand(rows: Array) -> Array:
	var result: Array = []
	for row in rows:
		result.append(row)
		if row.get("mirror", false):
			var other: Dictionary = row.duplicate()
			var pos: Vector3 = _vec(row.get("pos", Vector3.ZERO))
			var tilt: Vector3 = _vec(row.get("tilt", Vector3.ZERO))
			var shift: Array = row.get("shift", [0.0, 0.0])
			other.pos = Vector3(pos.x, pos.y, -pos.z)
			other.tilt = Vector3(-tilt.x, -tilt.y, tilt.z)
			other.shift = [shift[0], -shift[1]]
			result.append(other)
	return result


## paint：色名 → Color（alpha＝自發光量）；沒有的色名直接當 "#rrggbb"。
static func build(rows: Array, scale: Vector3, paint: Dictionary) -> ArrayMesh:
	var out: Dictionary = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array()}
	for row in expand(rows):
		var tint: String = row.get("tint", "team")
		var color: Color = paint[tint] if paint.has(tint) else Color(Color(tint), 0.0)
		_add(out, _faces(rings(row, scale)), color, paint.ink if row.get("ink", true) else null)
	return commit(out)


static func commit(out: Dictionary) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = out.v
	arrays[Mesh.ARRAY_NORMAL] = out.n
	arrays[Mesh.ARRAY_COLOR] = out.c
	arrays[Mesh.ARRAY_TEX_UV] = out.u
	var tool: SurfaceTool = SurfaceTool.new()
	tool.create_from_arrays(arrays)
	tool.index()
	return tool.commit()


static func _foot(row: Dictionary, wide: Vector2, bevel: float) -> PackedVector2Array:
	var points: PackedVector2Array = []
	var half: Vector2 = wide * 0.5
	if row.get("type", "box") == "cyl":
		var sides: int = int(row.get("sides", 8))
		for i in range(sides):
			var angle: float = TAU * (i + 0.5) / sides
			# 平的一面貼齊外框，量出來的大小才等於 size。
			points.append(Vector2(cos(angle), sin(angle)) * half / cos(PI / sides if sides % 4 == 0 else 0.0))
		return points
	var corners: Array = [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	for i in range(4):
		var c: Vector2 = corners[i]
		var along_z: Vector2 = Vector2(0.0, bevel)
		var along_x: Vector2 = Vector2(bevel, 0.0)
		if row.has("cut") and i == 1:      # axis＝x 時這是上緣的一角
			along_z = Vector2(0.0, wide.y * float(row.cut))
			along_x = Vector2(wide.x * float(row.cut) * 0.7, 0.0)
		if along_z == Vector2.ZERO:
			points.append(c * half)
			continue
		var pair: Array = [c * (half - along_z), c * (half - along_x)]
		points.append(pair[i % 2])
		points.append(pair[1 - i % 2])
	return points


static func _faces(levels: Array) -> Array:
	var faces: Array = []
	var middle: Vector3 = Vector3.ZERO
	for ring in [levels[0], levels[-1]]:
		for point in ring:
			middle += point / (2.0 * ring.size())
	faces.append(levels[0])
	faces.append(levels[-1])
	for i in range(levels.size() - 1):
		var low: PackedVector3Array = levels[i]
		var high: PackedVector3Array = levels[i + 1]
		for k in range(low.size()):
			var j: int = (k + 1) % low.size()
			faces.append(PackedVector3Array([low[k], low[j], high[j], high[k]]))
	return [faces, middle]


static func _add(out: Dictionary, solid: Array, color: Color, ink: Variant) -> void:
	var smooth: Dictionary = {}
	var kept: Array = []
	for face in solid[0]:
		var normal: Vector3 = Vector3.ZERO
		for i in range(1, face.size() - 1):
			normal += (face[i] - face[0]).cross(face[i + 1] - face[0])
		if normal.length() < 1e-7:
			continue
		normal = normal.normalized()
		var loop: PackedVector3Array = face
		if normal.dot(face[0] + face[2] - 2.0 * solid[1]) < 0.0:
			normal = -normal
		else:                              # Godot 的正面是順時針
			loop = face.duplicate()
			loop.reverse()
		kept.append([loop, normal])
		for point in loop:
			var key: Vector3 = point.snappedf(0.0005)
			smooth[key] = smooth.get(key, Vector3.ZERO) + normal
	for item in kept:
		var loop: PackedVector3Array = item[0]
		for i in range(1, loop.size() - 1):
			for point in [loop[0], loop[i], loop[i + 1]]:
				_vertex(out, point, item[1], color, 0.0)
			if ink != null:
				var line: Color = (ink as Color).lerp(Color(color, 0.0), 0.12)     # 描邊帶一點本身的顏色
				for point in [loop[0], loop[i + 1], loop[i]]:
					_vertex(out, point, smooth[point.snappedf(0.0005)].normalized(), line, 1.0)


static func _vertex(out: Dictionary, point: Vector3, normal: Vector3, color: Color, hull: float) -> void:
	out.v.append(point)
	out.n.append(normal)
	out.c.append(color)
	out.u.append(Vector2(hull, 0.0))


static func _vec(value: Variant) -> Vector3:
	return value if value is Vector3 else Vector3(value[0], value[1], value[2])
