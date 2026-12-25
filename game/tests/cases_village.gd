extends RefCounted
## T23 村莊場景與它要的資料：兵力、每個場景都建得起來、每台機體與武器都有外型、每招都有圖示。

const SimWorld = preload("res://sim/sim_world.gd")
const Scenarios = preload("res://data/scenarios.gd")
const Mechs = preload("res://data/mechs.gd")
const SkillTable = preload("res://data/skills.gd")
const Icons = preload("res://data/skill_icons.gd")
const Parts = preload("res://data/mech_parts.gd")
const D3 = preload("res://data/defs3d.gd")
const Builder = preload("res://view3d/mech_builder.gd")


func run(_name: String, ctx: Dictionary) -> String:
	for part: Callable in [_force_case, _scenes_case, _shapes_case, _icons_case]:
		var reason: String = part.call(ctx)
		if reason != "":
			return reason
	return ""


func _force_case(ctx: Dictionary) -> String:
	var world = SimWorld.create(ctx.defs, ctx.switches, Scenarios.make("village"))
	if world == null:
		return "村莊建不起來"
	var count: Dictionary = {}
	for unit in world.units:
		var key: String = "%d %s" % [unit.team, unit.tier]
		count[key] = count.get(key, 0) + 1
		if world.grid.circle_hits_solid(unit.pos, unit.radius):
			return "#%d 出生在建築裡" % unit.id
		if (unit.tier == "militia") != (unit.core == ""):
			return "#%d %s 的核心不對" % [unit.id, unit.kind]
	if count != {"0 lord": 1, "0 rider": 4, "0 militia": 10, "1 lord": 1, "1 rider": 4, "1 militia": 10}:
		return "每方該是 1 主力、4 普通、10 民兵，卻是 %s" % count
	for team in [0, 1]:
		for skill_id in ["frost_nail", "arc"]:
			if not world.units.any(func(u): return u.team == team and u.skills.any(func(s): return s.id == skill_id)):
				return "第 %d 方沒人會 %s" % [team, skill_id]
	return ""


func _scenes_case(ctx: Dictionary) -> String:
	for name in Scenarios.table():
		if SimWorld.create(ctx.defs, ctx.switches, Scenarios.make(name)) == null:
			return "場景 %s 建不起來" % name
	return ""


## 缺機體外型的，一開火畫面就報錯；缺武器的只是看不到。巨體部位另有做法，不查。
func _shapes_case(_ctx: Dictionary) -> String:
	var table: Dictionary = Mechs.data()
	var parts: Dictionary = Parts.data()
	for kind in table.frames:
		var frame: Dictionary = table.frames[kind]
		if frame.tier == "part":
			continue
		if not parts.frames.has(kind):
			return "機體 %s 沒有外型" % kind
		var shape: Dictionary = Builder.summary(kind, frame.weapons, parts, 1.0, 1.0)
		if shape.weapons.size() != frame.weapons.size():
			return "機體 %s 有武器沒外型或沒地方掛" % kind
		for row in parts.frames[kind].parts:
			if not Builder.paint(Color.RED, parts.frames[kind].trim, D3.data()).has(row.get("tint", "team")):
				return "機體 %s 的 %s 用了沒有的色名 %s" % [kind, row.name, row.tint]
		var body: AABB = shape.body_aabb
		if absf(body.position.y) > 0.001 or absf(body.end.y - 1.0) > 0.001:
			return "機體 %s 的高度要剛好 0 到 1，現在 %s" % [kind, body]
		if maxf(maxf(-body.position.x, body.end.x), maxf(-body.position.z, body.end.z)) > Parts.OVERHANG + 0.001:
			return "機體 %s 超出半徑：%s" % [kind, body]
	return ""


func _icons_case(_ctx: Dictionary) -> String:
	var icons: Dictionary = Icons.data()
	for id in SkillTable.data().skills:
		if not icons.has(id):
			return "技能 %s 沒有圖示" % id
	for id in icons:
		for stroke in icons[id]:
			if not stroke[1] in ["main", "light"] and not Color.html_is_valid(stroke[1]):
				return "圖示 %s 的顏色 %s 不對" % [id, stroke[1]]
			if stroke[0] == "fill":
				var points: PackedVector2Array = []
				for i in range(2, stroke.size()):
					points.append(Vector2(stroke[i][0], stroke[i][1]))
				if Geometry2D.triangulate_polygon(points).is_empty():
					return "圖示 %s 有填不滿的多邊形" % id
			elif stroke[0] != "line" or not stroke[2] is int and not stroke[2] is float:
				return "圖示 %s 用了不認得的畫法 %s" % [id, stroke[0]]
	return ""
