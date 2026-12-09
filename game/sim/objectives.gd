extends RefCounted
## 佔領使用整數 tick；爭奪或空圈暫停進度，換佔領方時重新累積。

const Layers = preload("res://sim/layers.gd")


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
		var present: Array = [false, false]
		for unit in world.units:
			if unit.alive:
				present[unit.team] = true
		if present[0] and not present[1]:
			_win(world, 0)
		elif present[1] and not present[0]:
			_win(world, 1)


static func _capture(world, point: Dictionary) -> void:
	var present: Array = [false, false]
	for unit in world.units:
		if unit.alive and unit.layer == world.cfg.layers.capture_layer and not Layers.shifting(unit) and unit.pos.distance_to(point.pos) <= point.radius:
			present[unit.team] = true
	if present[0] == present[1]:
		return
	var team: int = 0 if present[0] else 1
	if point.owner == team:
		point.capture_team = team
		point.capture_ticks = world.cfg.points.capture_ticks
		point.progress = 1.0
		return
	if point.capture_team != team:
		point.capture_team = team
		point.capture_ticks = 0
	point.capture_ticks += 1
	point.progress = minf(1.0, float(point.capture_ticks) / world.cfg.points.capture_ticks)
	if point.capture_ticks >= world.cfg.points.capture_ticks:
		point.owner = team
		world.events.append({"type": "capture", "point_id": point.id, "team": team})


static func _points_win(world) -> void:
	var team: int = -1
	if not world.points.is_empty():
		team = world.points[0].owner
		for point in world.points:
			if point.owner != team:
				team = -1
				break
	if team == -1:
		world.point_hold_team = -1
		world.point_hold_ticks = 0
		return
	if world.point_hold_team != team:
		world.point_hold_team = team
		world.point_hold_ticks = 0
		# 本 tick 才取得全部據點，從下一個 tick 開始計完整持有時間。
		return
	world.point_hold_ticks += 1
	if world.point_hold_ticks >= world.cfg.points.hold_win_ticks:
		_win(world, team)


static func _win(world, team: int) -> void:
	world.winner = team
	world.events.append({"type": "win", "team": team})
