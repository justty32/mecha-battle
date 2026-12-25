extends CanvasLayer
## 螢幕座標血條與框選；Control 的 draw 訊號提供繪製時機，不使用看板。

const Coords3 = preload("res://view3d/coords3d.gd")
const D3 = preload("res://data/defs3d.gd")
const DrawList = preload("res://view/draw_list.gd")
const Hud = preload("res://view/hud.gd")
const Powers = preload("res://view/draw_powers.gd")
const Feed = preload("res://view/power_feed.gd")
const ZONE_LABEL_PX := 26

var main: Variant
var clock: Variant
var world: Variant
var world_view: Variant
var _canvas: Control
var _d3: Dictionary = D3.data()


func _ready() -> void:
	_canvas = Control.new()
	_canvas.name = "Overlay"
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_draw_overlay)


func _process(_delta: float) -> void:
	_canvas.queue_redraw()


func _draw_overlay() -> void:
	if world == null or clock == null or world_view == null or world_view.proj == null:
		return
	var viewport: Vector2 = get_viewport().get_visible_rect().size
	var alpha: float = DrawList.interpolation(world, clock)
	var colors: Dictionary = _d3["colors"]
	var bar: Dictionary = _d3["hp_bar"]
	var bar_size: Vector2 = Vector2(bar["w"], bar["h"])
	for unit in world.units:
		if not unit.get("alive"):
			continue
		var hp: float = float(unit.get("hp"))
		var maximum: float = float(unit.get("max_hp"))
		var drained: bool = float(unit.get("energy")) < float(unit.get("energy_max"))
		if hp >= maximum and not drained and not world_view.selection.ids.has(unit.get("id")):
			continue
		var head: Vector3 = Coords3.to_world(Coords3.unit_pos(unit, alpha),
			Coords3.unit_alt_at(unit, alpha) + float(unit.get("height")))
		var projected: Dictionary = world_view.proj.project(head, viewport)
		if not projected["visible"]:
			continue
		var origin: Vector2 = projected["pos"] - Vector2(bar_size.x * 0.5, bar_size.y + float(bar["dy"]))
		var area: Rect2 = Rect2(origin, bar_size)
		var energy: Array = Powers.energy_bar(unit, area)
		_canvas.draw_rect(area, colors["hp_bg"])
		area.size.x *= clampf(hp / maximum, 0.0, 1.0) if maximum > 0.0 else 0.0
		if area.has_area():
			_canvas.draw_rect(area, colors["hp_fg"])
		for part in energy:
			_canvas.draw_rect(part.area, part.color)
	for item in Feed.ground(world, world_view.selection, main, alpha):
		if item.kind == "zone":
			var spot: Dictionary = world_view.proj.project(item.at, viewport)
			if spot["visible"]:
				_zone_label(spot["pos"], str(ceili(item.left)))
	var box: Rect2 = world_view.box_rect
	if box.has_area():
		_canvas.draw_rect(box.abs(), colors["box"], false)
	var style: Dictionary = Hud.layout(world.cfg, viewport)
	_canvas.draw_rect(style["panel"], colors["hp_bg"])
	if world_view.show_debug and DisplayServer.get_name() != "headless":
		var error: Dictionary = world_view.camera_ray_error(viewport)
		_canvas.draw_string(ThemeDB.fallback_font, Vector2.ONE * float(style["font_size"]),
			"RAY %.6f deg ORIGIN %.6f" % [error["angle"], error["origin"]], HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			int(style["font_size"]), colors["select"])


func _zone_label(center: Vector2, label: String) -> void:
	var font: Font = ThemeDB.fallback_font
	var size: int = ZONE_LABEL_PX
	var at: Vector2 = center + Vector2(-0.5 * font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x, 0.35 * size)
	_canvas.draw_string_outline(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, int(size * 0.3), Color.BLACK)
	_canvas.draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size)
