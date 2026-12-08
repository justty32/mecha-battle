extends RefCounted

const Proj = preload("res://view/projection.gd")
const DrawOrder = preload("res://view/draw_order.gd")

var ids: Array = []


func choose(hits: Array, additive: bool = false) -> void:
	if not additive:
		ids.clear()
	for id in hits:
		if not ids.has(id):
			ids.append(id)
	ids.sort()


func prune(world) -> void:
	ids = ids.filter(func(id): return world.units_by_id.has(id) and world.units_by_id[id].alive)


static func body_rect(unit, proj, alpha: float = 1.0) -> Rect2:
	var pos: Vector2 = Proj.unit_pos(unit, alpha)
	var bottom: Vector2 = proj.project(pos)
	var top: Vector2 = proj.project(pos, unit.height)
	var r: float = unit.radius * proj.cfg.cell_px * proj.zoom
	return Rect2(Vector2(top.x - r, top.y), Vector2(r + r, bottom.y - top.y))


static func ellipse_hit(point: Vector2, center: Vector2, radii: Vector2) -> bool:
	if radii.x <= 0.0 or radii.y <= 0.0:
		return false
	return ((point - center) / radii).length_squared() <= 1.0


static func body_hit(unit, point: Vector2, proj, alpha: float = 1.0) -> bool:
	var r: float = unit.radius * proj.cfg.cell_px * proj.zoom
	var pos: Vector2 = Proj.unit_pos(unit, alpha)
	return body_rect(unit, proj, alpha).has_point(point) or ellipse_hit(
		point, proj.project(pos, unit.height), Vector2(r, r * proj.ky))


static func hit(units: Array, point: Vector2, proj, alpha: float = 1.0) -> int:
	var ordered: Array = DrawOrder.objects(units, [], alpha, proj.cfg.sort_bias)
	ordered.reverse()
	# 機身／頂面優先；全都沒中才退到地面橢圓。
	for entry in ordered:
		if body_hit(entry.item, point, proj, alpha):
			return entry.id
	for entry in ordered:
		var u = entry.item
		var r: float = u.radius * proj.cfg.cell_px * proj.zoom
		if ellipse_hit(point, proj.project(Proj.unit_pos(u, alpha)), Vector2(r, r * proj.ky)):
			return u.id
	return -1


static func box(units: Array, rect: Rect2, proj, alpha: float = 1.0) -> Array:
	var out: Array = []
	for u in units:
		if not u.alive:
			continue
		var r: float = u.radius * proj.cfg.cell_px * proj.zoom
		var bounds: Rect2 = body_rect(u, proj, alpha).grow(r * proj.ky)
		if rect.abs().intersects(bounds):
			out.append(u.id)
	return out
