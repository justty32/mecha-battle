extends RefCounted
## 所有長度由投影、機體與建築 defs 推導；顏色是可替換的佔位色。

const Proj = preload("res://view/projection.gd")


static func team_color(team: int) -> Color:
	if team == 0:
		return Color.DEEP_SKY_BLUE
	if team == 1:
		return Color.CORAL
	return Color.SLATE_GRAY


static func poly(points: PackedVector2Array, fill: Color, stroke: Color = Color.TRANSPARENT, width: float = 1.0) -> Dictionary:
	return {"t": "poly", "pts": points, "fill": fill, "stroke": stroke, "width": width}


static func line(a: Vector2, b: Vector2, color: Color, width: float = 1.0) -> Dictionary:
	return {"t": "line", "a": a, "b": b, "color": color, "width": width}


static func rect(area: Rect2, fill: Color, stroke: Color = Color.TRANSPARENT) -> Dictionary:
	return poly(PackedVector2Array([area.position, Vector2(area.end.x, area.position.y),
		area.end, Vector2(area.position.x, area.end.y)]), fill, stroke)


static func text_at(pos: Vector2, text: String, size: int, color: Color = Color.WHITE) -> Dictionary:
	return {"t": "text", "pos": pos, "text": text, "size": size, "color": color}


static func ellipse(center: Vector2, radii: Vector2, count: int) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i in range(count):
		var angle: float = TAU * float(i) / float(count)
		points.append(center + Vector2(cos(angle), sin(angle)) * radii)
	return points


static func ring(center: Vector2, radii: Vector2, proj, color: Color) -> Dictionary:
	return poly(ellipse(center, radii, proj.cfg.ellipse_points), Color.TRANSPARENT, color)


static func arc(center: Vector2, radii: Vector2, progress: float, proj, color: Color) -> Array:
	var out: Array = []
	if progress <= 0.0:
		return out
	var steps: int = int(proj.cfg.ellipse_points)
	var previous: Vector2 = center + Vector2(0.0, -radii.y)
	for i in range(1, steps + 1):
		var angle: float = -TAU * 0.5 * 0.5 + TAU * clampf(progress, 0.0, 1.0) * float(i) / steps
		var next: Vector2 = center + Vector2(cos(angle), sin(angle)) * radii
		out.append(line(previous, next, color, 1.0 + 1.0))
		previous = next
	return out


static func building(b, cfg: Dictionary, proj) -> Array:
	var height: float = cfg.buildings[b.kind].height
	var north: Vector2 = Vector2(b.cell)
	var south: Vector2 = north + Vector2(b.size)
	var top: Vector2 = proj.project(north, height)
	var top_end: Vector2 = proj.project(south, height)
	var base_end: Vector2 = proj.project(south)
	var color: Color = Color.LIGHT_SLATE_GRAY
	if b.kind == "cover":
		color = Color.DARK_KHAKI
	elif b.kind == "wall":
		color = Color.GRAY
	var out: Array = []
	if base_end.y > top_end.y:
		out.append(rect(Rect2(Vector2(top.x, top_end.y), Vector2(top_end.x - top.x, base_end.y - top_end.y)),
			color.darkened(0.5), Color.BLACK))
	out.append(rect(Rect2(top, top_end - top), color, Color.BLACK))
	return out


static func unit(u, proj, alpha: float = 1.0, silhouette: bool = false) -> Array:
	var pos: Vector2 = Proj.unit_pos(u, alpha)
	var base: Vector2 = proj.project(pos)
	var top: Vector2 = proj.project(pos, u.height)
	var ground: Vector2 = base
	var alt: float = Proj.unit_alt(u, alpha)
	# 零高度保留原算式；落點橢圓始終貼地。
	if alt != 0.0:
		base = proj.project(pos, alt)
		top = proj.project(pos, alt + u.height)
	var radius: float = u.radius * proj.cfg.cell_px * proj.zoom
	var radii: Vector2 = Vector2(radius, radius * proj.ky)
	var color: Color = team_color(u.team)
	var edge: Color = Color.BLACK
	var out: Array = []
	if silhouette:
		color.a = 0.0
		edge = Color(team_color(u.team), 1.0 - 0.5 * 0.5)
	else:
		out.append(poly(ellipse(ground, radii, proj.cfg.ellipse_points), Color(Color.BLACK, 0.5)))
	if alt > 0.0:
		out.append(line(ground, base, edge))
	if base.y > top.y:
		out.append(rect(Rect2(top - Vector2(radius, 0.0), Vector2(radius + radius, base.y - top.y)),
			color.darkened(0.5), edge))
	out.append(poly(ellipse(top, radii, proj.cfg.ellipse_points), color, edge))
	var forward: Vector2 = Vector2(cos(u.facing), sin(u.facing)) * u.radius
	var side: Vector2 = forward.orthogonal() * 0.5
	var arrow: PackedVector2Array = [proj.project(pos + forward, u.height),
		proj.project(pos - forward * 0.5 + side, u.height),
		proj.project(pos - forward * 0.5 - side, u.height)]
	if alt != 0.0:
		arrow = [proj.project(pos + forward, alt + u.height),
			proj.project(pos - forward * 0.5 + side, alt + u.height),
			proj.project(pos - forward * 0.5 - side, alt + u.height)]
	out.append(poly(arrow, Color.TRANSPARENT if silhouette else Color.WHITE, edge))
	if silhouette:
		for primitive in out:
			primitive["width"] = 1.0 + 1.0
	return out
