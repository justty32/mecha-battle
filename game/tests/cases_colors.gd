extends RefCounted
## 陣營色（2D、3D 同一份色序、場景可覆蓋）、多方下令與場景名單。

const D3 = preload("res://data/defs3d.gd")
const Shapes = preload("res://view/shapes.gd")
const Mats = preload("res://view3d/materials3d.gd")
const Commands = preload("res://view/commands.gd")
const Scenarios = preload("res://data/scenarios.gd")
const Scenario = preload("res://data/scenario.gd")
## 任兩個陣營色在 RGB 空間的最小距離。
const MIN_DIST := 0.3


class FakeUnit extends RefCounted:
	var id: int
	var team: int
	var alive: bool = true

	func _init(unit_id: int, unit_team: int) -> void:
		id = unit_id
		team = unit_team


## 沒有 controls／hostile 的世界（B 線合併前）。
class TwoSideWorld extends RefCounted:
	var cfg: Dictionary = {"enemy_mode": "ai", "orders_while_paused": true}
	var units: Array = []
	var units_by_id: Dictionary = {}
	var sent: Array = []

	func add(id: int, team: int) -> void:
		var unit := FakeUnit.new(id, team)
		units.append(unit)
		units_by_id[id] = unit

	func submit(order: Dictionary) -> bool:
		sent.append(order)
		return true


## 玩家是第 2 方，與第 1 方同盟。
class ManySideWorld extends TwoSideWorld:
	func controls(team: int) -> String:
		return "player" if team == 2 else "ai"

	func hostile(a: int, b: int) -> bool:
		return a != b and not (mini(a, b) == 1 and maxi(a, b) == 2)


func run(name: String, _ctx: Dictionary) -> String:
	if name != "T20":
		return "未知案例：" + name
	var result: String = ""
	for check in [_default_colors, _side_colors, _many_sides, _two_sides, _scenario_table]:
		D3.set_sides([])
		result = check.call()
		if result != "":
			break
	D3.set_sides([])
	return result


func _default_colors() -> String:
	var d3: Dictionary = D3.data()
	if Shapes.team_color(0) != Color.DEEP_SKY_BLUE or Shapes.team_color(1) != Color.CORAL:
		return "前兩方應維持原本兩色"
	if Shapes.team_color(-1) != Color.SLATE_GRAY:
		return "無主應為中立灰"
	for team in range(-1, 20):
		if Shapes.team_color(team) != Mats.team_color(team, d3):
			return "2D、3D 顏色不一致：team %d" % team
	var seen: Array = [Color.SLATE_GRAY]
	for team in range(D3.TEAM_COLORS.size()):
		var color: Color = Shapes.team_color(team)
		for other in seen:
			if Vector3(color.r - other.r, color.g - other.g, color.b - other.b).length() < MIN_DIST:
				return "team %d 的色 %s 與 %s 太近" % [team, color, other]
		seen.append(color)
	for team in range(D3.TEAM_COLORS.size(), 20):
		if Shapes.team_color(team) in [Shapes.team_color(0), Shapes.team_color(1), Color.SLATE_GRAY]:
			return "超出色序的 team %d 不得撞前兩方或中立色" % team
	return ""


func _side_colors() -> String:
	D3.set_sides([{}, {"name": "x"}, {"color": "#112233"}, {"color": Color.WHITE}])
	if Shapes.team_color(0) != Color.DEEP_SKY_BLUE or Shapes.team_color(1) != Color.CORAL:
		return "沒填色的方應用預設"
	if Shapes.team_color(2) != Color("112233") or Mats.team_color(3, D3.data()) != Color.WHITE:
		return "場景指定色沒生效"
	D3.set_sides([])
	if Shapes.team_color(2) != D3.TEAM_COLORS[2]:
		return "清掉場景後應回預設色"
	return ""


func _many_sides() -> String:
	var world := ManySideWorld.new()
	world.add(1, 2)
	world.add(2, 1)
	world.add(3, 0)
	if not Commands.is_controllable(world, null, world.units_by_id[1]):
		return "controls 為 player 的第三方應可控"
	if Commands.is_controllable(world, null, world.units_by_id[3]):
		return "AI 的第 0 方不應可控"
	Commands.order_right(world, null, {"paused": false}, [1], 2, Vector2.ONE)
	if world.sent.size() != 1 or world.sent[0].type != "MOVE":
		return "點盟友應是 MOVE，實得 %s" % str(world.sent)
	world.sent.clear()
	Commands.order_right(world, null, {"paused": false}, [1], 3, Vector2.ONE)
	if world.sent.size() != 1 or world.sent[0].type != "ATTACK":
		return "點敵人應是 ATTACK，實得 %s" % str(world.sent)
	world.sent.clear()
	Commands.place(world, null, {"paused": false}, "wall", Vector2i.ONE)
	if world.sent[0].team != 2:
		return "建築應掛在玩家方 2，實得 %d" % world.sent[0].team
	return ""


func _two_sides() -> String:
	var world := TwoSideWorld.new()
	world.add(1, 0)
	world.add(2, 1)
	if not Commands.is_player(world, 0) or Commands.is_player(world, 1):
		return "沒有 controls 時應只有第 0 方是玩家"
	if not Commands.is_hostile(world, 0, 1) or Commands.is_hostile(world, 1, 1):
		return "沒有 hostile 時應以 team 不同判敵"
	if Commands.player_team(world) != 0:
		return "沒有 controls 時建築應掛第 0 方"
	return ""


func _scenario_table() -> String:
	for name in ["space", "sea", "squads"]:
		if not Scenarios.table().has(name):
			return "場景表缺 " + name
	for name in Scenarios.table():
		if Scenarios.make(name).get("units", []).is_empty():
			return "場景 %s 沒有單位" % name
	if Scenarios.make("") != Scenario.data():
		return "空名應回預設場景"
	if Scenarios.make("sea").env != "sea" or Scenarios.make("space").env != "space":
		return "分層場景的 env 錯"
	return ""
