extends RefCounted

const Ground = preload("res://view/draw_ground.gd")
const Shapes = preload("res://view/shapes.gd")
const Overlay = preload("res://view/draw_overlay.gd")
const DrawOrder = preload("res://view/draw_order.gd")
const Hud = preload("res://view/hud.gd")


static func interpolation(world, clock) -> float:
	if not world.cfg.get("interpolate", true) or clock.paused:
		return 1.0
	if clock is Dictionary:
		return clampf(float(clock.get("alpha", 1.0)), 0.0, 1.0)
	return clampf(clock.alpha(), 0.0, 1.0)


static func build(world, clock, proj, selection, ui: Dictionary) -> Array:
	var alpha: float = interpolation(world, clock)
	var out: Array = Ground.build(world, proj, selection, ui, alpha)
	for entry in DrawOrder.objects(world.units, world.buildings, alpha, world.cfg.view.sort_bias):
		if entry.kind == "building":
			out.append_array(Shapes.building(entry.item, world.cfg, proj))
		else:
			out.append_array(Shapes.unit(entry.item, proj, alpha))
	out.append_array(Overlay.build(world, proj, selection, ui, alpha))
	var size: Vector2 = Vector2(ui.get("canvas_size", world.cfg.view.snapshot_size))
	var style: Dictionary = Hud.layout(world.cfg, size)
	var hud_lines: PackedStringArray = ui.get("hud_lines", Hud.lines(world, clock, proj, selection))
	out.append(Shapes.rect(style.panel, Color(Color.BLACK, 1.0 - 0.5 * 0.5)))
	var pos: Vector2 = style.origin + Vector2(0.0, style.font_size)
	for message in hud_lines:
		var primitive: Dictionary = Shapes.text_at(pos, message, style.font_size)
		primitive["hud"] = true
		out.append(primitive)
		pos.y += style.line_height
	return out
