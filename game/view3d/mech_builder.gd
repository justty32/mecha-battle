extends RefCounted
## 組件化機體：根縮放對應模擬尺寸，武器與底座箭頭朝本地 +X。

const Mats = preload("res://view3d/materials3d.gd")


static func build(kind: String, weapon_kinds: Array, team: int, radius: float,
		height: float, parts: Dictionary, d3: Dictionary) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = kind
	root.scale = Vector3(radius, height, radius)
	var frame: Dictionary = parts.get("frames", {}).get(kind, {})
	for entry in _body_entries(frame):
		_attach(root, entry, team, d3)
	for weapon in _weapons(frame, weapon_kinds, parts):
		var mount: Node3D = Node3D.new()
		mount.name = str(weapon.mount)
		mount.position = Mats.vector3(frame.mounts[weapon.mount])
		root.add_child(mount)
		_attach(mount, _weapon_entry(weapon.kind, parts), team, d3)
	return root


static func summary(kind: String, weapon_kinds: Array, parts: Dictionary,
		radius: float, height: float) -> Dictionary:
	# 只操作資料與幾何值型別；不建立節點、網格或材質。
	var frame: Dictionary = parts.get("frames", {}).get(kind, {})
	var entries: Array = _body_entries(frame)
	var body: AABB = AABB()
	var has_bounds: bool = false
	for entry in entries:
		var bounds: AABB = _entry_bounds(entry)
		body = body.merge(bounds) if has_bounds else bounds
		has_bounds = true
	var total: AABB = body
	var weapons: Array = _weapons(frame, weapon_kinds, parts)
	for weapon in weapons:
		var entry: Dictionary = _weapon_entry(weapon.kind, parts)
		entry.pos += Mats.vector3(frame.mounts[weapon.mount])
		var bounds: AABB = _entry_bounds(entry)
		total = total.merge(bounds) if has_bounds else bounds
		has_bounds = true
	var scaling: Transform3D = Transform3D(Basis.from_scale(Vector3(radius, height, radius)), Vector3.ZERO)
	return {"parts": frame.get("parts", []).size(), "weapons": weapons,
		"aabb": scaling * total, "body_aabb": scaling * body}


static func _body_entries(frame: Dictionary) -> Array:
	var entries: Array = []
	for part in frame.get("parts", []):
		entries.append(_entry(part, str(part.get("name", "part"))))
	if not entries.is_empty():
		# 底座前緣外的小三角柱，避免被軀幹遮住；尖端朝 +X。
		var base: AABB = _entry_bounds(entries[0])
		var size: Vector3 = base.size * 0.5
		size.y *= 0.5
		var pos: Vector3 = base.get_center()
		pos.x = base.end.x + size.x * 0.5
		pos.y = base.position.y + size.y * 0.5
		entries.append({"name": "facing", "mesh": {"type": "prism",
			"size": Vector3(size.z, size.x, size.y)}, "pos": pos,
			"basis": Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), "tint": "light"})
	return entries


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


static func _entry(def: Dictionary, name: String) -> Dictionary:
	return {"name": name, "mesh": def.get("mesh", {}),
		"pos": Mats.vector3(def.get("pos", Vector3.ZERO)),
		"basis": Basis.IDENTITY, "tint": str(def.get("tint", "team"))}


static func _weapon_entry(kind: String, parts: Dictionary) -> Dictionary:
	var entry: Dictionary = _entry(parts.weapons[kind], kind)
	var shape: Dictionary = entry.mesh.duplicate(true)
	# CylinderMesh 的長軸與 PrismMesh 的尖端原為 +Y，轉向 +X。
	if shape.get("type", "box") == "cyl":
		entry.basis = Basis(Vector3.BACK, -PI * 0.5)
	elif shape.get("type", "box") == "prism":
		var size: Vector3 = Mats.mesh_size(shape)
		shape["size"] = Vector3(size.y, size.x, size.z)
		entry.basis = Basis(Vector3.BACK, -PI * 0.5)
	entry.mesh = shape
	return entry


static func _entry_bounds(entry: Dictionary) -> AABB:
	var size: Vector3 = Mats.mesh_size(entry.mesh)
	var transform: Transform3D = Transform3D(entry.basis, entry.pos)
	return transform * AABB(-size * 0.5, size)


static func _attach(parent: Node3D, entry: Dictionary, team: int, d3: Dictionary) -> void:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = entry.name
	instance.mesh = Mats.mesh(entry.mesh)
	instance.material_override = Mats.material(_color(entry.tint, team, d3))
	instance.transform = Transform3D(entry.basis, entry.pos)
	parent.add_child(instance)


static func _color(tint: String, team: int, d3: Dictionary) -> Color:
	var colors: Dictionary = d3["colors"]
	var teams: Array = colors["team"]
	var color: Color = colors.get("neutral", Color.WHITE)
	if team >= 0 and team < teams.size():
		color = teams[team]
	var factor: float = 1.0
	if tint == "dark":
		factor = float(colors["dark_k"])
	elif tint == "light":
		factor = float(colors["light_k"])
	return Color(color.r * factor, color.g * factor, color.b * factor, color.a)
