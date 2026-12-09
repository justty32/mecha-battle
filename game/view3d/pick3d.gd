extends RefCounted
## 射線與資料求交，不依賴場景樹或模擬層實作。

const Coords3 = preload("res://view3d/coords3d.gd")


static func ground(ray: Dictionary) -> Dictionary:
	var origin: Vector3 = ray["origin"]
	var direction: Vector3 = ray["dir"]
	if direction.y == 0.0:
		return {"hit": false, "pos": Vector2.ZERO}
	var travel: float = -origin.y / direction.y
	if travel < 0.0:
		return {"hit": false, "pos": Vector2.ZERO}
	return {"hit": true, "pos": Coords3.to_sim(origin + direction * travel)}


static func _plane_hit(ray: Dictionary, height: float) -> Dictionary:
	var origin: Vector3 = ray["origin"]
	var direction: Vector3 = ray["dir"]
	if direction.y == 0.0:
		return {"hit": false, "pos": Vector2.ZERO}
	var travel: float = (height - origin.y) / direction.y
	if travel < 0.0:
		return {"hit": false, "pos": Vector2.ZERO}
	return {"hit": true, "pos": Coords3.to_sim(origin + direction * travel)}


# 點選以單位實際 3D 位置為準，備援圈在單位自身高度，點地面投影不會選到升空單位。
static func unit_at(ray: Dictionary, units: Array, alpha: float, d3: Dictionary) -> int:
	var nearest: float = INF
	var picked: int = -1
	for u in units:
		if not u.get("alive"):
			continue
		var radius: float = float(u.get("radius"))
		var base: Vector3 = Coords3.to_world(Coords3.unit_pos(u, alpha), Coords3.unit_alt_at(u, alpha))
		var box: AABB = AABB(base - Vector3(radius, 0.0, radius),
			Vector3(radius * 2.0, float(u.get("height")), radius * 2.0))
		var travel: float = _box_distance(ray, box)
		var id: int = int(u.get("id"))
		if travel < INF and (travel < nearest or (travel == nearest and (picked < 0 or id < picked))):
			nearest = travel
			picked = id
	if picked >= 0:
		return picked
	for u in units:
		if not u.get("alive"):
			continue
		var h: float = Coords3.unit_alt_at(u, alpha)
		var plane_hit: Dictionary = _plane_hit(ray, h)
		if not plane_hit["hit"]:
			continue
		var point: Vector2 = plane_hit["pos"]
		var reach: float = float(u.get("radius")) * float(d3["pick"]["fallback_k"])
		var separation: float = point.distance_squared_to(Coords3.unit_pos(u, alpha))
		var id: int = int(u.get("id"))
		if separation <= reach * reach and (separation < nearest or (separation == nearest and (picked < 0 or id < picked))):
			nearest = separation
			picked = id
	return picked


static func units_in_rect(rect: Rect2, units: Array, rig: Variant, viewport: Vector2, alpha: float) -> Array:
	var selected: Array = []
	var camera: Transform3D = rig.transform()
	for u in units:
		if not u.get("alive"):
			continue
		var waist: Vector3 = Coords3.to_world(Coords3.unit_pos(u, alpha),
			Coords3.unit_alt_at(u, alpha) + float(u.get("height")) * 0.5)
		var center: Dictionary = rig.project(waist, viewport)
		if not center["visible"]:
			continue
		var edge: Dictionary = rig.project(waist + camera.basis.x * float(u.get("radius")), viewport)
		var screen_center: Vector2 = center["pos"]
		var radius_px: float = screen_center.distance_to(edge["pos"])
		if rect.abs().grow(radius_px).has_point(screen_center):
			selected.append(int(u.get("id")))
	selected.sort()
	return selected


static func building_at(ray: Dictionary, buildings: Array, cfg: Dictionary, grid: Variant) -> int:
	var nearest: float = INF
	var picked: int = -1
	for b in buildings:
		var travel: float = _box_distance(ray, Coords3.building_box(b, cfg))
		var id: int = int(b.get("id"))
		if travel < INF and (travel < nearest or (travel == nearest and (picked < 0 or id < picked))):
			nearest = travel
			picked = id
	if picked >= 0:
		return picked
	var floor_cell: Dictionary = cell_at(ray, grid)
	if not floor_cell["hit"]:
		return -1
	var cell: Vector2i = floor_cell["cell"]
	for b in buildings:
		var corner: Vector2i = b.get("cell")
		var size: Vector2i = cfg["buildings"][b.get("kind")]["size"]
		var id: int = int(b.get("id"))
		if Rect2i(corner, size).has_point(cell) and (picked < 0 or id < picked):
			picked = id
	return picked


static func cell_at(ray: Dictionary, grid: Variant) -> Dictionary:
	var floor_hit: Dictionary = ground(ray)
	if not floor_hit["hit"]:
		return {"hit": false, "cell": Vector2i.ZERO}
	return {"hit": true, "cell": grid.cell_of(floor_hit["pos"])}


static func _box_distance(ray: Dictionary, box: AABB) -> float:
	# 逐軸裁切射線區間；起點已在盒內時距離為零。
	var origin: Vector3 = ray["origin"]
	var direction: Vector3 = ray["dir"]
	if direction == Vector3.ZERO:
		return INF
	var entry: float = 0.0
	var exit_distance: float = INF
	for axis in [Vector3.AXIS_X, Vector3.AXIS_Y, Vector3.AXIS_Z]:
		if direction[axis] == 0.0:
			if origin[axis] < box.position[axis] or origin[axis] > box.end[axis]:
				return INF
			continue
		var first: float = (box.position[axis] - origin[axis]) / direction[axis]
		var last: float = (box.end[axis] - origin[axis]) / direction[axis]
		entry = maxf(entry, minf(first, last))
		exit_distance = minf(exit_distance, maxf(first, last))
		if entry > exit_distance:
			return INF
	return entry
