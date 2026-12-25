extends RefCounted
## 佔領使用整數 tick；圈內有互相為敵的兩方（爭奪）或空圈就暫停進度，換佔領方時重新累積。

const Layers = preload("res://sim/layers.gd")
const Sides = preload("res://sim/sides.gd")


static func step(world) -> void:
	for point in world.points:
		_capture(world, point)
	if world.winner != -1:
		return
	if world.cfg.win_mode == "points":
		_points_win(world)
	else:
		world.point_hold_team = -1
		world.point_hold_ticks = 0
		# 活著的各方之間沒有敵人就結束；從頭到尾沒有敵人的中立方不算贏家。
		var living: Array = _teams(world, world.units.filter(func(unit: Variant) -> bool: return unit.alive))
		if not Sides.any_hostile(world, living):
			_win(world, living.filter(func(team: int) -> bool: return Sides.has_enemy(world, team)))


## 這些單位分屬哪幾方，升序。
static func _teams(world, units: Array) -> Array:
	var seen: Dictionary = {}
	for unit in units:
		seen[unit.team] = true
	return range(world.sides.size()).filter(func(team: int) -> bool: return seen.has(team))


static func _capture(world, point: Dictionary) -> void:
	var inside: Array = []
	for unit in world.units:
		if unit.alive and unit.layer == world.cfg.layers.capture_layer and not Layers.shifting(unit) and unit.pos.distance_to(point.pos) <= point.radius:
			inside.append(unit)
	var present: Array = _teams(world, inside)
	if present.is_empty() or Sides.any_hostile(world, present):
		return
	# 只有原主的敵人能搶；圈內都是原主自己或不打它的方，就替原主守著。
	var takers: Array = present
	if point.owner != -1:
		takers = present.filter(func(side: int) -> bool: return world.hostile(side, point.owner))
	if takers.is_empty():
		point.capture_team = point.owner
		point.capture_ticks = world.cfg.points.capture_ticks
		point.progress = 1.0
		return
	var team: int = point.capture_team if takers.has(point.capture_team) else takers[0]
	if point.capture_team != team:
		point.capture_team = team
		point.capture_ticks = 0
	point.capture_ticks += 1
	point.progress = minf(1.0, float(point.capture_ticks) / world.cfg.points.capture_ticks)
	if point.capture_ticks >= world.cfg.points.capture_ticks:
		point.owner = team
		world.events.append({"type": "capture", "point_id": point.id, "team": team})


static func _points_win(world) -> void:
	var owners: Array = []
	for point in world.points:
		if not owners.has(point.owner):
			owners.append(point.owner)
	owners.sort()
	# 全部據點都有主、而且各主互不為敵，才算佔滿；盟友分著佔也算。
	if owners.is_empty() or owners[0] == -1 or Sides.any_hostile(world, owners):
		world.point_hold_team = -1
		world.point_hold_ticks = 0
		return
	if world.point_hold_team != owners[0]:
		world.point_hold_team = owners[0]
		world.point_hold_ticks = 0
		# 本 tick 才取得全部據點，從下一個 tick 開始計完整持有時間。
		return
	world.point_hold_ticks += 1
	if world.point_hold_ticks >= world.cfg.points.hold_win_ticks:
		_win(world, owners)


static func _win(world, teams: Array) -> void:
	if teams.is_empty():
		return
	world.winner = teams[0]
	world.winners = teams
	world.events.append({"type": "win", "team": teams[0]})
