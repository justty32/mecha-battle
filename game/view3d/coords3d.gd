extends RefCounted
## 模擬平面與世界座標的共用換算；世界 +Y 為高度、+Z 為南。


static func to_world(p: Vector2, h: float = 0.0) -> Vector3:
	return Vector3(p.x, h, p.y)


static func to_sim(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


static func yaw_of(facing: float) -> float:
	return -facing


static func unit_alt(u: Variant) -> float:
	var alt: Variant = u.get("alt")
	return 0.0 if alt == null else float(alt)


static func unit_alt_at(u, alpha: float) -> float:
	var alt: float = unit_alt(u)
	var previous: Variant = u.get("prev_alt")
	var prev_alt: float = alt if previous == null else float(previous)
	return lerpf(prev_alt, alt, alpha)


static func unit_pos(u: Variant, alpha: float) -> Vector2:
	var previous: Vector2 = u.get("prev_pos")
	var current: Vector2 = u.get("pos")
	return previous.lerp(current, alpha)


static func cell_center(c: Vector2i) -> Vector3:
	return to_world(Vector2(c) + Vector2.ONE * 0.5)


static func building_box(b: Variant, cfg: Dictionary) -> AABB:
	var definition: Dictionary = cfg["buildings"][b.get("kind")]
	var size: Vector2i = definition["size"]
	var cell: Vector2i = b.get("cell")
	return AABB(to_world(Vector2(cell)), Vector3(size.x, definition["height"], size.y))
