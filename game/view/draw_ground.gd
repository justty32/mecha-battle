extends RefCounted

const Shapes = preload("res://view/shapes.gd")
const Proj = preload("res://view/projection.gd")
const Feed = preload("res://view/power_feed.gd")
const Powers = preload("res://view/draw_powers.gd")


static func build(world, proj, selection, ui: Dictionary, alpha: float = 1.0) -> Array:
	var out: Array = []
	var extent: Vector2 = Vector2(world.grid.w, world.grid.h)
	var start: Vector2 = proj.project(Vector2.ZERO)
	out.append(Shapes.rect(Rect2(start, proj.project(extent) - start), Color.DARK_SLATE_GRAY))
	for x in range(world.grid.w + 1):
		out.append(Shapes.line(proj.project(Vector2(x, 0.0)), proj.project(Vector2(x, extent.y)), Color(Color.SLATE_GRAY, 0.5)))
	for y in range(world.grid.h + 1):
		out.append(Shapes.line(proj.project(Vector2(0.0, y)), proj.project(Vector2(extent.x, y)), Color(Color.SLATE_GRAY, 0.5)))
	for point in world.points:
		var center: Vector2 = proj.project(point.pos)
		var radii: Vector2 = Vector2(1.0, proj.ky) * point.radius * proj.cfg.cell_px * proj.zoom
		out.append(Shapes.ring(center, radii, proj, Shapes.team_color(point.owner)))
		out.append_array(Shapes.arc(center, radii, point.progress, proj, Color.GOLD))
	out.append_array(Powers.draw(Feed.ground(world, selection, ui.get("main"), alpha), proj))
	for u in world.units:
		if not u.alive:
			continue
		var center: Vector2 = proj.project(Proj.unit_pos(u, alpha))
		var radii: Vector2 = Vector2(1.0, proj.ky) * u.radius * proj.cfg.cell_px * proj.zoom
		if selection.ids.has(u.id):
			out.append(Shapes.ring(center, radii * (1.0 + 0.5), proj, Color.YELLOW))
			_path(out, u, center, proj)
		if ui.get("show_debug", false):
			out.append(Shapes.ring(center, radii, proj, Color.WHITE))
			if not selection.ids.has(u.id):
				_path(out, u, center, proj)
			for weapon in u.weapons:
				var reach: float = world.cfg.weapons[weapon.kind].range
				out.append(Shapes.ring(center, Vector2(1.0, proj.ky) * reach * proj.cfg.cell_px * proj.zoom,
					proj, Color(Shapes.team_color(u.team), 0.5)))
			var cell: Vector2i = Vector2i(u.pos.floor())
			out.append(Shapes.text_at(center, "%d,%d" % [cell.x, cell.y], int(proj.cfg.cell_px * 0.5 * 0.5)))
	return out


static func _path(out: Array, u, center: Vector2, proj) -> void:
	var previous: Vector2 = center
	for i in range(u.path_i, u.path.size()):
		var next: Vector2 = proj.project(u.path[i])
		out.append(Shapes.line(previous, next, Color.YELLOW))
		previous = next
	if u.order.get("type", "") == "MOVE":
		var target: Vector2 = proj.project(u.order.pos)
		var arm: float = proj.cfg.cell_px * proj.zoom * u.radius * 0.5
		out.append(Shapes.line(target - Vector2(arm, arm), target + Vector2(arm, arm), Color.YELLOW))
		out.append(Shapes.line(target + Vector2(-arm, arm), target + Vector2(arm, -arm), Color.YELLOW))
