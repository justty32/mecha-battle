extends RefCounted

const Shapes = preload("res://view/shapes.gd")
const Proj = preload("res://view/projection.gd")
const Selection = preload("res://view/selection.gd")
const DrawOrder = preload("res://view/draw_order.gd")
const Commands = preload("res://view/commands.gd")
const Powers = preload("res://view/draw_powers.gd")


static func build(world, proj, selection, ui: Dictionary, alpha: float = 1.0) -> Array:
	var out: Array = []
	var ordered: Array = DrawOrder.objects(world.units, world.buildings, alpha, world.cfg.view.sort_bias)
	for i in range(ordered.size()):
		var entry: Dictionary = ordered[i]
		if entry.kind != "unit":
			continue
		var u = entry.item
		if ui.get("show_occluded", true) and (Commands.is_player(world, u.team) or selection.ids.has(u.id)):
			if _occluded(u, ordered.slice(i + 1), world.cfg, proj, alpha):
				out.append_array(Shapes.unit(u, proj, alpha, true))
		var top: Vector2 = proj.project(Proj.unit_pos(u, alpha), u.height)
		var alt: float = Proj.unit_alt(u, alpha)
		if alt != 0.0:
			top = proj.project(Proj.unit_pos(u, alpha), alt + u.height)
		var radius: float = u.radius * proj.cfg.cell_px * proj.zoom
		var thickness: float = maxf(1.0, radius * 0.5 * 0.5)
		var area: Rect2 = Rect2(top - Vector2(radius, radius * proj.ky + thickness + thickness),
			Vector2(radius + radius, thickness))
		var energy: Array = Powers.energy_bar(u, area)
		out.append(Shapes.rect(area, Color.BLACK))
		area.size.x *= clampf(float(u.hp) / float(u.max_hp), 0.0, 1.0)
		if area.size.x > 0.0:
			out.append(Shapes.rect(area, Color.LIME_GREEN))
		for bar in energy:
			out.append(Shapes.rect(bar.area, bar.color))
	out.append_array(Powers.flat(Powers.top(world, ui.get("effects", []), alpha), proj))
	var zones: Variant = world.get("zones")
	for zone in zones if zones != null else []:
		var size: int = maxi(16, int(proj.cfg.cell_px * proj.zoom * 0.5))
		var at: Vector3 = Powers.zone_center(world.cfg, zone)
		var label: String = Powers.zone_seconds(world.cfg, zone)
		out.append(Shapes.text_at(proj.project(Vector2(at.x, at.z), at.y) + Vector2(-0.3 * label.length(), 0.35) * size, label, size))
	for tracer in ui.get("tracers", []):
		out.append(Shapes.line(proj.project(tracer.from), proj.project(tracer.to), Color.WHITE, 1.0 + 1.0))
	var box_rect: Rect2 = ui.get("box_rect", Rect2())
	if box_rect.has_area():
		out.append(Shapes.rect(box_rect.abs(), Color.TRANSPARENT, Color.WHITE))
	var placement: Dictionary = ui.get("placement", {})
	if not placement.is_empty():
		# 預覽填色與描邊都放在物件之上，無效位置不再被建築遮住。
		var start: Vector2 = proj.project(Vector2(placement.cell))
		var end: Vector2 = proj.project(Vector2(placement.cell + world.cfg.buildings[placement.kind].size))
		var color: Color = Color.LIME_GREEN if placement.ok else Color.RED
		var preview: Dictionary = Shapes.rect(Rect2(start, end - start), Color(color, 0.5), color)
		preview["width"] = 1.0 + 1.0
		preview["placement_preview"] = "overlay"
		out.append(preview)
	return out


static func _occluded(u, later: Array, cfg: Dictionary, proj, alpha: float) -> bool:
	var body: Rect2 = Selection.body_rect(u, proj, alpha)
	var r: float = u.radius * proj.cfg.cell_px * proj.zoom
	body = body.grow(r * proj.ky)
	for entry in later:
		if entry.kind == "building":
			var b = entry.item
			var top: Vector2 = proj.project(Vector2(b.cell), cfg.buildings[b.kind].height)
			var end: Vector2 = proj.project(Vector2(b.cell + b.size))
			if body.intersects(Rect2(top, end - top)):
				return true
		elif body.intersects(Selection.body_rect(entry.item, proj, alpha)):
			return true
	return false
