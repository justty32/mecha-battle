extends RefCounted
## 建築的外型，照掩體語言：有描邊＝走不過去；高、一整片淺色平頂＝擋火；矮、三個齒＝減傷。
## 列的寫法見 solid3d.gd，座標已是「佔格盒」的比例：x、z 各 −0.5…0.5，y 0…1；顏色來自 environments.gd 的 props。

const Mats = preload("res://view3d/materials3d.gd")


static func mesh(kind: String, size: Vector3, colors: Dictionary, ink: Color, blocks_fire: bool) -> Mesh:
	var paint: Dictionary = {"ink": ink}
	for name in colors:
		paint[name] = Color(colors[name], 0.0)
	var rows: Array = _tall(size) if blocks_fire else _teeth()
	return Mats.solids(var_to_str(["prop", kind, size, colors]), rows, size, paint)


## 全掩體：收腰的身體、窗縫、出簷的平頂。小的（一格）少一點細節。
static func _tall(size: Vector3) -> Array:
	var rows: Array = [
		{"size": [0.96, 0.18, 0.96], "pos": [0, 0.09, 0], "tint": "body2", "bevel": 0.08},
		{"size": [0.86, 0.72, 0.86], "pos": [0, 0.5, 0], "tint": "body", "bevel": 0.1},
		{"size": [0.98, 0.16, 0.98], "pos": [0, 0.92, 0], "tint": "cap", "bevel": 0.09},
	]
	if size.x * size.z < 2.0:
		return rows
	for x in [-0.26, 0.0, 0.26]:
		for z in [-0.43, 0.43]:
			rows.append({"size": [0.13, 0.2, 0.02], "pos": [x, 0.58, z], "tint": "accent", "ink": false, "bevel": 0.0})
			rows.append({"size": [0.02, 0.2, 0.13], "pos": [z, 0.58, x], "tint": "accent", "ink": false, "bevel": 0.0})
	return rows


## 半掩體：一道矮牆、三個齒，齒頂淺色；長的那一邊排齒。
static func _teeth() -> Array:
	var rows: Array = [{"size": [0.96, 0.5, 0.72], "pos": [0, 0.25, 0], "tint": "body2", "bevel": 0.05}]
	for x in [-0.32, 0.0, 0.32]:
		rows.append({"size": [0.25, 0.4, 0.54], "pos": [x, 0.62, 0], "tint": "body", "bevel": 0.04})
		rows.append({"size": [0.26, 0.2, 0.56], "pos": [x, 0.9, 0], "tint": "cap", "bevel": 0.04})
	return rows
