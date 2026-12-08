extends RefCounted
## T2 僅涵蓋規格的三件事；所有數據由 ctx.defs 建立。

const Proj = preload("res://view/projection.gd")
const DrawOrder = preload("res://view/draw_order.gd")
const Selection = preload("res://view/selection.gd")


func run(name: String, ctx: Dictionary) -> String:
	if name != "T2":
		return "SKIP: cases_view only handles T2"
	var defs: Dictionary = ctx.defs
	var proj = Proj.new(defs)
	var frame: Dictionary = defs.frames.medium
	var building: Dictionary = {"id": 1, "kind": "block", "cell": Vector2i.ONE,
		"size": defs.buildings.block.size, "team": -1}
	var north: Dictionary = _unit(1, Vector2(building.cell) - Vector2(0.0, frame.radius), frame)
	var south: Dictionary = _unit(1 + 1, Vector2(building.cell + building.size) + Vector2(0.0, frame.radius), frame)
	var units: Array = [south, north]
	var points: Array = [Vector2.ZERO, Vector2.ONE * 0.5, north.pos, south.pos, Vector2(defs.map_size)]
	proj.cam = Vector2.ONE * defs.view.cell_px
	proj.zoom = defs.view.zoom_step
	for index in range(defs.view.presets.size()):
		proj.set_preset(index)
		for point in points:
			if proj.ground(proj.project(point)).distance_to(point) >= defs.view.verify_eps:
				return "projection round trip failed: %s at %s" % [proj.preset_name, point]
		if Selection.hit(units, proj.project(south.pos, south.height), proj) != south.id:
			return "screen selection missed unit in %s" % proj.preset_name
	var sorted: Array = DrawOrder.objects(units, [building], 1.0, defs.view.sort_bias)
	if sorted.size() != units.size() + 1:
		return "draw order dropped an object"
	if sorted[0].kind != "unit" or sorted[0].id != north.id:
		return "north unit must be drawn before building"
	if sorted[1].kind != "building":
		return "building must be between north and south units"
	if sorted[-1].kind != "unit" or sorted[-1].id != south.id:
		return "south unit must be drawn after building"
	return ""


func _unit(id: int, pos: Vector2, frame: Dictionary) -> Dictionary:
	return {"id": id, "pos": pos, "prev_pos": pos, "radius": frame.radius,
		"height": frame.height, "alive": true}
