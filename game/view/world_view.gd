extends Node2D

const Proj = preload("res://view/projection.gd")
const Selection = preload("res://view/selection.gd")
const DrawList = preload("res://view/draw_list.gd")
const Shapes = preload("res://view/shapes.gd")
const Hud = preload("res://view/hud.gd")
const Feed = preload("res://view/power_feed.gd")
const Powers = preload("res://view/draw_powers.gd")

var clock
var main
var proj
var selection = Selection.new()
var show_debug: bool = false
var show_occluded: bool = true
var box_rect: Rect2 = Rect2()
var placement: Dictionary = {}
var tracers: Array = []
var spells: Array = []
var world:
	set(value):
		world = value
		selection.ids.clear()
		selection.aim = {}
		tracers.clear()
		spells.clear()
		placement.clear()
		box_rect = Rect2()
		if world != null:
			proj = Proj.new(world.cfg)
			var size: Vector2 = Vector2(world.cfg.view.snapshot_size)
			if is_inside_tree():
				size = get_viewport().get_visible_rect().size
			proj.fit(Vector2i(world.grid.w, world.grid.h), Hud.layout(world.cfg, size).map_area)


func _process(delta: float) -> void:
	if world == null or clock == null:
		return
	selection.prune(world)
	for tracer in tracers:
		tracer["left"] -= delta
	tracers = tracers.filter(func(event): return event.left > 0.0)
	spells = Feed.age(spells, delta, Powers.LIFE_S)
	queue_redraw()


func push_events(events: Array) -> void:
	if world == null:
		return
	for event in events:
		if event.type == "shot":
			var tracer: Dictionary = event.duplicate(true)
			tracer["left"] = world.cfg.view.tracer_s
			tracers.append(tracer)
		else:
			spells.append_array(Feed.spells_of(world, event))


func _draw() -> void:
	if world == null or clock == null or proj == null:
		return
	var ui: Dictionary = {"show_debug": show_debug, "show_occluded": show_occluded,
		"box_rect": box_rect, "placement": placement, "tracers": tracers, "spells": spells, "main": main,
		"canvas_size": get_viewport().get_visible_rect().size,
		"hud_lines": Hud.lines(world, clock, proj, selection)}
	for primitive in DrawList.build(world, clock, proj, selection, ui):
		_paint(primitive)


func _paint(p: Dictionary) -> void:
	match p.t:
		"poly":
			if p.fill.a > 0.0 and p.pts.size() > 1:
				draw_colored_polygon(p.pts, p.fill)
			if p.stroke.a > 0.0 and p.pts.size() > 1:
				var outline: PackedVector2Array = p.pts.duplicate()
				outline.append(outline[0])
				draw_polyline(outline, p.stroke, p.width, true)
		"line":
			draw_line(p.a, p.b, p.color, p.width, true)
		"circle":
			if p.fill.a > 0.0:
				draw_circle(p.c, p.r, p.fill)
			if p.stroke.a > 0.0:
				var outline: PackedVector2Array = Shapes.ellipse(p.c, Vector2.ONE * p.r, proj.cfg.ellipse_points)
				outline.append(outline[0])
				draw_polyline(outline, p.stroke, p.width, true)
		"text":
			# HUD 由 Label 顯示；格座標等除錯文字仍交給 _draw。
			if not p.get("hud", false):
				draw_string(ThemeDB.fallback_font, p.pos, p.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, p.size, p.color)
