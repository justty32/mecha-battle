extends RefCounted
## 機體：外型表的列合成一張網格（描邊在內），同款同色共用；朝本地 +X。

const Mats = preload("res://view3d/materials3d.gd")
const Solid = preload("res://view3d/solid3d.gd")


static func build(kind: String, weapon_kinds: Array, team: int, radius: float,
		height: float, parts: Dictionary, d3: Dictionary) -> Node3D:
	var frame: Dictionary = parts.get("frames", {}).get(kind, {})
	var root: MeshInstance3D = MeshInstance3D.new()
	root.name = kind
	var color: Color = Mats.team_color(team, d3)
	var key: String = var_to_str(["mech", kind, weapon_kinds, color, radius, height])
	root.mesh = Mats.solids(key, frame.get("parts", []) + _weapon_rows(frame, weapon_kinds, parts),
		Vector3(radius, height, radius), paint(color, str(frame.get("trim", "pale")), d3))
	root.material_override = Mats.solid()
	return root


## 色名 → 顏色：中性色來自表，國色收一點飽和，暗部往藍紫偏。
static func paint(team: Color, trim: String, d3: Dictionary) -> Dictionary:
	var result: Dictionary = d3["paint"].duplicate()
	var k: Dictionary = d3["team_k"]
	var hue: float = lerpf(team.h, float(k["dark_hue"]), 0.2) if absf(team.h - float(k["dark_hue"])) < 0.5 else team.h
	result["team"] = Color.from_hsv(team.h, team.s * float(k["s"]), team.v * float(k["v"]), 0.0)
	result["team_dark"] = Color.from_hsv(hue, team.s, team.v * float(k["dark_v"]), 0.0)
	result["trim"] = result[trim]
	return result


static func summary(kind: String, weapon_kinds: Array, parts: Dictionary,
		radius: float, height: float) -> Dictionary:
	# 只操作資料與幾何值型別；不建立節點、網格或材質。
	var frame: Dictionary = parts.get("frames", {}).get(kind, {})
	var scale: Vector3 = Vector3(radius, height, radius)
	var body: Array = frame.get("parts", [])
	return {"parts": body.size(), "weapons": _weapons(frame, weapon_kinds, parts),
		"aabb": Solid.bounds(body + _weapon_rows(frame, weapon_kinds, parts), scale),
		"body_aabb": Solid.bounds(body, scale)}


static func _weapons(frame: Dictionary, kinds: Array, parts: Dictionary) -> Array:
	var result: Array = []
	var order: Array = frame.get("mount_order", [])
	var mounts: Dictionary = frame.get("mounts", {})
	var definitions: Dictionary = parts.get("weapons", {})
	for index in range(mini(kinds.size(), order.size())):
		var kind: String = str(kinds[index])
		var mount: String = str(order[index])
		if mounts.has(mount) and definitions.has(kind):
			result.append({"kind": kind, "mount": mount})
	return result


static func _weapon_rows(frame: Dictionary, kinds: Array, parts: Dictionary) -> Array:
	var rows: Array = []
	for weapon in _weapons(frame, kinds, parts):
		for row in parts.weapons[weapon.kind]:
			var placed: Dictionary = row.duplicate()
			placed["pos"] = Mats.vector3(row.pos) + Mats.vector3(frame.mounts[weapon.mount])
			rows.append(placed)
	return rows
