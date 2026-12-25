extends RefCounted
## 冷卻、索敵與命中依 id 順序結算；死亡立即停火，移除留給 tick 尾端。

const Layers = preload("res://sim/layers.gd")
const Statuses = preload("res://sim/statuses.gd")
const Neighbors = preload("res://sim/neighbors.gd")
## 平方距離超過射程平方這麼多倍，開根號後一定在射程外。
const LOOSE: float = 1.00001


static func step(world) -> void:
	var cfg: Dictionary = world.cfg
	var decay: float = cfg.suppression.decay_per_s * world.dt
	for unit in world.units:
		if not unit.alive:
			continue
		unit.suppression = maxf(0.0, unit.suppression - decay)
		for weapon in unit.weapons:
			weapon.cd_left = maxi(0, int(weapon.cd_left) - 1)
	world.near.muster(world)
	_detect_contact(world)
	for unit in world.units:
		if not unit.alive:
			continue
		if not unit.statuses.is_empty() and Statuses.blocked(unit):
			continue
		var target = _select_target(world, unit)
		# 指定攻擊的追擊目標由指令保留，不能被臨時索敵覆寫。
		if unit.order.get("type", "") != "ATTACK":
			unit.target_id = target.id if target != null else 0
		if target == null:
			continue
		if Layers.shifting(unit) and not cfg.layers.fire_while_shifting:
			continue
		if not cfg.fire_while_moving and not unit.pos.is_equal_approx(unit.prev_pos):
			continue
		unit.facing = unit.pos.angle_to_point(target.pos)
		_fire(world, unit, target)


## 冷卻好、射程內的武器各打一發；目標倒了就停。
static func _fire(world, unit, target) -> void:
	var cfg: Dictionary = world.cfg
	var distance: float = -1.0
	var multiplier: float = 1.0
	for weapon in unit.weapons:
		if weapon.cd_left > 0:
			continue
		var rule: Dictionary = cfg.weapons[weapon.kind]
		if not target.alive:
			break
		# 沒有武器要開火就不必算距離與掩體。
		if distance < 0.0:
			distance = Layers.dist(unit, target)
			multiplier = _cover_multiplier(world, unit.pos, target.pos, Layers.fire_layer(unit, target))
		if distance < rule.min_range or distance > rule.range:
			continue
		var cooldown: float = rule.cooldown_ticks
		if cfg.suppression_enabled and unit.suppression > cfg.suppression.threshold:
			cooldown *= cfg.suppression.cd_mult
		if not unit.statuses.is_empty():
			cooldown = Statuses.mod(unit, "cooldown", cooldown)
		weapon.cd_left = maxi(1, roundi(cooldown))
		var shot: Dictionary = {"type": "shot", "from": unit.pos, "to": target.pos, "weapon": weapon.kind}
		if Layers.count(cfg) > 1:
			shot["from_alt"] = unit.alt
			shot["to_alt"] = target.alt
		world.events.append(shot)
		hurt(world, target, rule.damage * multiplier)
		if cfg.suppression_enabled:
			target.suppression = minf(1.0, target.suppression + cfg.suppression.per_hit)


## 扣血的唯一入口（武器、技能、狀態、區域）：扣血、破冰、死亡事件；移除留給 tick 尾端。
static func hurt(world, target, amount: float) -> void:
	if not target.alive:
		return
	target.hp = maxf(0.0, target.hp - amount)
	if target.hp <= 0.0:
		target.alive = false
		world.events.append({"type": "death", "id": target.id})
	elif not target.statuses.is_empty():
		Statuses.on_damage(world, target, amount)


static func visible_enemies(world, unit) -> Array:
	var enemies: Array = []
	var foes: Array = range(world.sides.size()).map(func(team: int) -> bool: return world.hostile(unit.team, team))
	for other in world.units:
		if foes[other.team] and other.alive:
			enemies.append(other)
	return enemies


static func in_range(world, unit, target) -> bool:
	if not Layers.can_engage(world, unit, target):
		return false
	var distance: float = Layers.dist(unit, target)
	for weapon in unit.weapons:
		var rule: Dictionary = world.cfg.weapons[weapon.kind]
		if distance >= rule.min_range and distance <= rule.range:
			return true
	return false


static func fire_clear(world, from: Vector2, to: Vector2, layer: int = 0) -> bool:
	return not world.cfg.buildings_block_fire or world.grids[layer].fire_clear(from, to)


## 指定攻擊的目標打得到就是它；否則是打得到的敵人裡最近的，同距取 id 小。
static func _select_target(world, unit):
	if unit.order.get("type", "") == "ATTACK":
		var ordered = world.units_by_id.get(unit.order.target_id)
		if ordered != null and ordered.alive and in_range(world, unit, ordered) and fire_clear(world, unit.pos, ordered.pos, Layers.fire_layer(unit, ordered)):
			return ordered
	var limit: float = _longest(world, unit)
	limit *= limit * LOOSE
	var from: Vector2 = unit.pos
	var nearest = null
	var best: float = INF
	var near: Neighbors = world.near
	for team in near.foes[unit.team]:
		var star: AStar2D = near.stars[team]
		var skipped := PackedInt32Array()
		# 由近到遠一台一台問：打不到的先遮住再問下一台，問完還原；死掉的一直遮著。
		while true:
			var id: int = star.get_closest_point(from)
			if id < 0:
				break
			var other = world.units_by_id[id]
			var distance: float = from.distance_squared_to(other.pos)
			if distance > limit or distance > best or (distance == best and id > nearest.id):
				break
			if other.alive:
				if in_range(world, unit, other) and fire_clear(world, from, other.pos, Layers.fire_layer(unit, other)):
					nearest = other
					best = distance
					break
				skipped.append(id)
			star.set_point_disabled(id)
		for id in skipped:
			star.set_point_disabled(id, false)
	return nearest


static func _longest(world, unit) -> float:
	var longest: float = 0.0
	for weapon in unit.weapons:
		longest = maxf(longest, world.cfg.weapons[weapon.kind].range)
	return longest


static func _cover_multiplier(world, from: Vector2, to: Vector2, layer: int = 0) -> float:
	if world.cfg.cover_enabled:
		var grid: Variant = world.grids[layer]
		if grid.open(from, to, 0.0):
			return 1.0
		for cell in grid.segment_cells(from, to):
			if grid.cover.get(cell, false) and grid.cell_center(cell).distance_to(to) <= world.cfg.combat.cover_dist:
				return world.cfg.combat.cover_mult
	return 1.0


## 每個敵人首次進入玩家的任一武器射程時只通知一次。玩家方照場景的 sides，不受 enemy_mode 影響。
static func _detect_contact(world) -> void:
	# watch[team]＝會看見這一方的玩家單位，照武器組合分堆；同一堆射程相同，問最近的一台就夠。用到才分。
	var watch: Dictionary = {}
	for enemy in world.units:
		if not enemy.alive or world.contacted_enemies.has(enemy.id):
			continue
		if not watch.has(enemy.team):
			watch[enemy.team] = _watchers(world, enemy.team)
		for squad in watch[enemy.team]:
			if _seen(world, enemy, squad):
				world.contacted_enemies[enemy.id] = true
				world.events.append({"type": "contact", "id": enemy.id})
				break


## 回傳 [{star, limit}]：star＝同一種武器組合的玩家單位，limit＝它們最長射程的平方（留餘量）。
static func _watchers(world, team: int) -> Array:
	var squads: Dictionary = {}
	for side in world.near.foes[team]:
		if world.sides[side].control != "player":
			continue
		for id in world.near.stars[side].get_point_ids():
			var player = world.units_by_id[id]
			var arms: Array = player.weapons.map(func(weapon: Dictionary) -> String: return weapon.kind)
			if not squads.has(arms):
				var reach: float = _longest(world, player)
				squads[arms] = {"star": AStar2D.new(), "limit": reach * reach * LOOSE}
			squads[arms].star.add_point(id, player.pos)
	return squads.values()


static func _seen(world, enemy, squad: Dictionary) -> bool:
	var star: AStar2D = squad.star
	var skipped := PackedInt32Array()
	var seen: bool = false
	while not seen:
		var id: int = star.get_closest_point(enemy.pos)
		if id < 0:
			break
		var player = world.units_by_id[id]
		if enemy.pos.distance_squared_to(player.pos) > squad.limit:
			break
		seen = in_range(world, player, enemy)
		star.set_point_disabled(id)
		skipped.append(id)
	for id in skipped:
		star.set_point_disabled(id, false)
	return seen
