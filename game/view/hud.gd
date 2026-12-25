extends CanvasLayer
## lines() 不依賴節點狀態，供遊戲 Label 與 headless 快照共同使用。

const Switches = preload("res://data/switches.gd")
const SquadsView = preload("res://view/squads_view.gd")
const Keymap = preload("res://view/keymap.gd")
const SkillAim = preload("res://view/skill_aim.gd")
const SkillBar = preload("res://view/skill_bar.gd")

var world
var clock
var main
var world_view
var _label: Label
var _bar: SkillBar


static func lines(current_world, current_clock, proj, selection) -> PackedStringArray:
	var out: PackedStringArray = []
	var multilayer: bool = current_world.cfg.get("layer_alts", [0.0]).size() > 1
	out.append("%s  TICK %d" % ["PAUSED" if current_clock.paused else "RUNNING", current_world.tick])
	out.append("SPEED %s  VIEW %s" % [str(current_clock.speed), proj.preset_name])
	out.append_array(proj.hud_lines())
	for key in Switches.data():
		var info: Dictionary = Switches.data()[key]
		if not info.hotkey.is_empty():
			out.append("%s %s %s" % [Keymap.switch_label(info.hotkey), key, _value(current_world.cfg[key])])
	out.append("SELECTED %d" % selection.ids.size())
	var group_of: Dictionary = {}
	for group in SquadsView.groups(current_world, selection.ids):
		for id in group.ids:
			group_of[id] = group
	var printed: Dictionary = {}
	for id in selection.ids:
		if not current_world.units_by_id.has(id):
			continue
		var group: Variant = group_of.get(id)
		if group != null and group.ids.size() >= 2:
			if not printed.has(group.squad):
				printed[group.squad] = true
				out.append(_squad_line(current_world, group))
			continue
		var u = current_world.units_by_id[id]
		var weapons: PackedStringArray = []
		for weapon in u.weapons:
			weapons.append(str(weapon.cd_left))
		var unit_line: String = "#%d %s HP%d/%d CD%s" % [u.id, u.kind, u.hp, u.max_hp, "/".join(weapons)]
		if multilayer:
			var value: Variant = u.get("layer")
			var target_value: Variant = u.get("layer_to")
			var layer: int = 0 if value == null else int(value)
			var layer_to: int = 0 if target_value == null else int(target_value)
			unit_line += " L%d" % layer
			if layer != layer_to:
				unit_line += ">L%d" % layer_to
		out.append(unit_line)
		if selection.ids.size() == 1:
			out.append_array(_tier_line(current_world.cfg, u))
	if current_world.winner != -1:
		out.append("WINNER TEAM %d - R RESTART" % current_world.winner)
	out.append("LMB SELECT SHIFT ADD RMB ORDER")
	out.append("SPACE PAUSE . STEP -/= SPEED")
	out.append("WASD/PAN MMB/DRAG WHEEL/ZOOM")
	out.append("B BUILD RMB REMOVE ESC EXIT")
	out.append("X STOP R RESET F1 DEBUG")
	if proj.get("yaw") != null:
		out.append("F2 PRESET F3 FADE [/] TILT")
		out.append("Q/E ROTATE HOME RESET")
	else:
		out.append("F2 VIEW F3 OUTLINE [/] ANGLE")
	if multilayer:
		out.append("PGUP/PGDN LAYER")
	return out


## 單選有分級的機體多一行：級別、體系、核心、靈能；舊機體沒有這行。
static func _tier_line(cfg: Dictionary, u) -> PackedStringArray:
	var tier: Variant = u.get("tier")
	if tier == null or tier == "":
		return []
	var parts: PackedStringArray = [cfg.tiers[tier].name]
	if u.system != "":
		parts.append(cfg.systems[u.system].name)
	if u.core != "":
		parts.append(cfg.cores[u.core].name)
		parts.append("靈能%d/%d" % [int(u.energy), int(u.energy_max)])
	return [" ".join(parts)]


## 小隊摘要行：成員數、HP 合計、機種計數（依首次出現順序）。
static func _squad_line(current_world, group: Dictionary) -> String:
	var hp_sum: int = 0
	var max_sum: int = 0
	var count: int = 0
	var kinds: Array = []
	var kind_count: Dictionary = {}
	for id in group.ids:
		if not current_world.units_by_id.has(id):
			continue
		var u = current_world.units_by_id[id]
		hp_sum += int(u.hp)
		max_sum += int(u.max_hp)
		count += 1
		if not kind_count.has(u.kind):
			kind_count[u.kind] = 0
			kinds.append(u.kind)
		kind_count[u.kind] += 1
	var parts: PackedStringArray = []
	for kind in kinds:
		parts.append("%s%d" % [kind, kind_count[kind]])
	return "SQ%d x%d HP%d/%d %s" % [group.squad, count, hp_sum, max_sum, " ".join(parts)]


static func _value(value) -> String:
	if value is bool:
		return "ON" if value else "OFF"
	return str(value)


static func layout(cfg: Dictionary, size: Vector2) -> Dictionary:
	var font_size: int = int(cfg.view.cell_px * 0.5 * 0.5 * (1.0 - 0.5 * 0.5))
	var margin: float = font_size
	var width: float = cfg.view.snapshot_size.x * 0.5 * 0.5
	return {"font_size": font_size, "line_height": font_size * (1.0 + 0.5),
		"panel": Rect2(Vector2(size.x - width, 0.0), Vector2(width, size.y)),
		"origin": Vector2(size.x - width + margin, margin),
		"map_area": Rect2(Vector2.ONE * margin, Vector2(size.x - width - margin - margin, size.y - margin - margin))}


func _ready() -> void:
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	_bar = SkillBar.new()
	add_child(_bar)


func _process(_delta: float) -> void:
	if world == null or clock == null or world_view == null or world_view.proj == null:
		return
	var style: Dictionary = layout(world.cfg, get_viewport().get_visible_rect().size)
	_label.position = style.origin
	_label.size = style.panel.size - Vector2.ONE * style.font_size
	_label.add_theme_font_size_override("font_size", style.font_size)
	_label.add_theme_constant_override("line_spacing", int(style.line_height - style.font_size))
	_label.text = "\n".join(lines(world, clock, world_view.proj, world_view.selection))
	_bar.world = world
	_bar.area = style.map_area
	_bar.entries = SkillAim.entries(world, main, world_view.selection.ids)
	_bar.aim = world_view.selection.aim
	_bar.queue_redraw()


func push_events(_events: Array) -> void:
	# 勝負直接讀 world.winner，避免重開後留下前一局的橫幅。
	pass
